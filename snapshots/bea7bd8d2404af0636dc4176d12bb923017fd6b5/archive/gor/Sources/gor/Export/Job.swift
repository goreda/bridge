// Export/Job.swift
// Export station (199eh, 199ek). Pure move by concept from: ExportJob.swift, ExportJobRunner.swift, ExportSource.swift, ExportFrameSource.swift, ExportFeedReceipt.swift, ExportReceiptConsumption.swift, ExportCaptureFence.swift, ContainerMap.swift, StreamInventory.swift.
// Bodies unchanged; one // MARK: - per origin file. Only `import` lines were hoisted and deduplicated.

import Foundation
import GorAVCore
#if canImport(Glibc)
import Glibc
#elseif canImport(Darwin)
import Darwin
#endif
#if canImport(CryptoKit)
import CryptoKit
#endif

// MARK: - ExportJob.swift
// Picture/ExportJob.swift
// Uses: none
// Engine: none
// Merged (199ee, pure concatenation, bodies unchanged) from: ExportJob.swift, ExportSettings.swift, ExportOutputNaming.swift, ExportLimits.swift, ExportBudget.swift, ExportContainerPlan.swift, ExportJobRecord.swift, ExportRunResult.swift, ExportRefusal.swift, ExportFileSystem.swift, ExportOpenGuard.swift, ExportFitBox.swift

// MARK: - ExportJob.swift
// Picture/ExportJob.swift
// Owns planning one export job: preflight, fingerprint, segments and the resume gate.
// Uses: none
// Engine: none

public struct ExportJob {
    public let source: ExportSource
    public let look: PhotonLookSnapshot
    public let profile: ExportProfile
    public let budget: ExportBudget
    public let mux: ExportMuxPlan
    public let raster: (w: Int, h: Int)
    public let output: (final: String, partial: String)
    public let args: ExportEncoderArgs
    public let crf: Int
    public let notes: [String]
    public let fingerprint: String
    /// The colour plan this job was planned with (CP1 output): codec-context fields, VUI pairs,
    /// side-data operations and metadata dispositions. The args already carry its CLI rendering;
    /// the in-process host consumes the typed mapping directly. Not part of the fingerprint: the
    /// plan derives from fingerprinted inputs plus render evidence, and the args render it.
    public let colour: ColorPlan

    private struct FingerprintInput: Codable {
        var source: ExportSource; var look: PhotonLookSnapshot; var profile: ExportProfile; var crf: Int
        var raster: [Int]; var muxExt: String; var args: [String]; var capBytes: Int64; var videoRateBps: Int64
    }

    /// Preflight + plan. gor quality plans at CRF 18 until a calibration runner exists (199el item 2).
    public static func plan(source: ExportSource, look: PhotonLookSnapshot, profile: ExportProfile,
                            freeBytes: Int64, artifactBytes: Int64, exists: (String) -> Bool,
                            colour: ColorPlan) throws -> ExportJob {
        try source.validate()
        try look.validate()
        guard source.isLocal else { throw ExportRefusal.sourceNotLocal }
        guard profile.quality.isValid else { throw ExportRefusal.invalidQuality("\(profile.quality)") }
        let budget = try ExportBudget(source: source)
        try budget.checkDisk(freeBytes: freeBytes, artifactBytes: artifactBytes)
        try budget.checkEstimate(freeBytes: freeBytes, artifactBytes: artifactBytes,
                                 lossless: profile.quality == .crf(0))   // owner 2026-12-19: refuse at the start when it cannot fit
        let crf: Int
        switch profile.quality {
        case .crf(let c): crf = c
        case .gor: crf = 18   // 199el item 2: default CRF 18 until a calibration runner exists
        }
        
        // 3D (owner 2026-12-01 16:53): a stereo look encodes the stereo frame (ExportMpvLook.stereoFactor: full SBS 2W x H, top/bottom W x 2H);
        // the resolution box applies per eye, so each eye keeps the size a 2D export of the same film gets.
        let eye = try ExportFitBox.fit(width: source.width, height: source.height, resolution: profile.resolution)
        let sf = ExportMpvLook.stereoFactor(look: look)
        guard eye.w * sf.w <= ExportLimits.maxDimension, eye.h * sf.h <= ExportLimits.maxDimension else { throw ExportRefusal.limitExceeded(name: "3D frame", bound: "\(ExportLimits.maxDimension) px") }
        let raster = (w: eye.w * sf.w, h: eye.h * sf.h)
        
        let mux = try ExportContainerPlan.plan(source: source, codec: profile.codec)
        let args = try ExportEncoderSettings.build(profile: profile, crf: crf, source: source, budget: budget, raster: raster, mux: mux, colour: colour)
        let out = try ExportOutputNaming.choose(source: source, ext: mux.ext, resolution: profile.resolution, exists: exists)
        var notes = args.notes
        if case .gor = profile.quality { notes.append("gor quality is CRF 18 until a calibration runner exists") }
        if let r = mux.reason { notes.append("container: source container cannot carry all streams (\(r)); output is mkv") }
        notes.append("mkv output keeps presentation times exact only for sources whose frame times sit on the 1 ms grid; other sources are refused by the encoder, never rounded")
        notes.append("container allow-list is a planner table: a muxer preflight on the real streams is still required")
        let input = FingerprintInput(source: source, look: look, profile: profile, crf: crf, raster: [raster.w, raster.h],
                                     muxExt: mux.ext, args: args.arguments, capBytes: budget.capBytes, videoRateBps: budget.videoRateBps)
        guard let data = try? JSONEncoder.sorted.encode(input), let fp = String(data: data, encoding: .utf8) else {
            throw ExportRefusal.invalidLook("fingerprint could not be built")
        }
        return ExportJob(source: source, look: look, profile: profile, budget: budget, mux: mux, raster: raster,
                         output: out, args: args, crf: crf, notes: notes, fingerprint: fp, colour: colour)
    }

    public func segmentTasks() -> [ExportSegmentTask] {
        let n = ExportJobRecord.segmentCount(duration: source.durationSeconds) ?? 1   // validated at plan time
        return (0..<n).map { i in
            let s = Double(i) * ExportJobRecord.segmentSeconds
            return ExportSegmentTask(index: i, prerollStart: max(0, s - ExportJobRecord.prerollSeconds), start: s,
                               end: min(source.durationSeconds, s + ExportJobRecord.segmentSeconds))
        }
    }

    public func segmentPath(_ index: Int) -> String { output.partial + ".seg" + String(format: "%06d", index) }

    public func newRecord() -> ExportJobRecord {
        ExportJobRecord(fingerprint: fingerprint, segmentCount: segmentTasks().count, partialPath: output.partial, receipts: [])
    }

    /// Skip only the contiguous prefix of segments whose receipt is in the record AND equals a runtime-verified receipt
    /// (same index, path, bytes, digest) AND names this job's segment path. Anything else restarts or redoes.
    /// Resume is DISABLED: the 30 s pre-roll is an assumption, not proof that the adaptive Photon state equals an
    /// uninterrupted run, and a receipt proves segment file identity only. A record, if present, always restarts.
    /// Enable only with a versioned adaptive-state checkpoint contract backed by evidence.
    public static let resumeEnabled = false

    public func resumePlan(record: ExportJobRecord?, verified: [ExportSegmentReceipt]) -> ExportResumePlan {
        let tasks = segmentTasks()
        guard record != nil else { return .fresh(tasks: tasks) }
        guard ExportJob.resumeEnabled else { return .restart(reason: ExportRefusal.resumeDisabled.description, tasks: tasks) }
        return receiptResume(record: record, verified: verified)
    }

    func receiptResume(record: ExportJobRecord?, verified: [ExportSegmentReceipt]) -> ExportResumePlan {
        let tasks = segmentTasks()
        guard let r = record else { return .fresh(tasks: tasks) }
        guard r.fingerprint == fingerprint else { return .restart(reason: "job changed since the record was written", tasks: tasks) }
        guard r.segmentCount == tasks.count else { return .restart(reason: "record does not match the segment plan", tasks: tasks) }
        guard r.partialPath == output.partial else { return .restart(reason: "record partial path is not this job's partial", tasks: tasks) }
        var claimed: [Int: ExportSegmentReceipt] = [:]
        for rc in r.receipts {
            guard rc.index >= 0, rc.index < tasks.count else { return .restart(reason: "receipt index out of range", tasks: tasks) }
            if let old = claimed[rc.index], old != rc { return .restart(reason: "conflicting receipts for a segment", tasks: tasks) }
            claimed[rc.index] = rc
        }
        var prefix = 0
        while let rc = claimed[prefix], rc.path == segmentPath(prefix), rc.bytes > 0, !rc.digest.isEmpty, verified.contains(rc) { prefix += 1 }
        if prefix == 0 { return .fresh(tasks: tasks) }
        return .resume(tasks: Array(tasks[prefix...]), skipped: Array(0..<prefix))
    }
}

extension JSONEncoder {
    fileprivate static var sorted: JSONEncoder { let e = JSONEncoder(); e.outputFormatting = [.sortedKeys]; return e }
}

// MARK: - ExportSettings.swift
// Picture/ExportSettings.swift
// Persists the Export Settings choices (codec, resolution, quality) and turns them into the profile the plan consumes.
// Uses: none
// Engine: none

/// Minimal key-value store (UserDefaults in the app, a dictionary in tests).
public protocol ExportSettingsBacking: AnyObject {
    func string(forKey key: String) -> String?
    func set(_ value: String?, forKey key: String)
}

public enum ExportSettings {
    public static let codecKey = "exportCodec", resolutionKey = "exportResolution", qualityKey = "exportQuality"
    public static let speedKey = "exportSpeed"
    /// The stored speed row. A missing value is `.archive`: the preset this build has always used.
    public static func speed(from store: ExportSettingsBacking) -> ExportSpeed {
        if let s = store.string(forKey: speedKey), let v = ExportSpeed(rawValue: s) { return v }
        return .archive
    }
    /// Frame path (EXPORT-PLAN step 2, owner design 2026-11-30 04:08): "png" = window screenshots (ExportMpvProcessSource), "libmpv" = render API (ExportLibmpvRenderSource).
    public static let framePathKey = "exportFramePath", framePaths = ["png", "libmpv"]

    /// Missing or unknown stored value = "libmpv" (the render API). "png" stays selectable and unchanged.
    /// Why the default moved: the png path takes one window screenshot per frame, which writes and reads a
    /// 16-bit PNG through disk - about 38 MB each way for one 3840x2160 frame, measured 1.17 s to encode and
    /// 0.65 s to decode on a single core, i.e. the fixed ~1 s per frame the owner measured (fps=1.00,
    /// 7.85x realtime, ~13 h for a 90-minute film). The libmpv path renders the same look into an FBO at the
    /// same raster and reads the pixels directly: no PNG, no per-frame disk round-trip, no window to throttle.
    public static func framePath(from store: ExportSettingsBacking) -> String {
        if let s = store.string(forKey: framePathKey), framePaths.contains(s) { return s }
        return "libmpv"
    }

    /// Stored values that are missing or not one of the allowed choices fall back to the default (x265, source, crf 18); nothing else is invented.
    public static func profile(from store: ExportSettingsBacking) -> ExportProfile {
        var p = ExportProfile()
        if let s = store.string(forKey: codecKey), let c = ExportCodec(rawValue: s) { p.codec = c }
        if let s = store.string(forKey: resolutionKey), let r = ExportResolution(rawValue: s) { p.resolution = r }
        if let s = store.string(forKey: qualityKey), let q = quality(from: s) { p.quality = q }
        p.speed = speed(from: store)
        // The fast path IS the hardware HEVC encoder (owner 2026-12-19 03:43). A profile that names it and still says x264
        // would hand the guard an 8-bit plan for a 10-bit encoder, so the row settles the codec here, once, instead of
        // every consumer having to reconcile the pair.
        if p.speed.isHardware { p.codec = .x265 }
        return p
    }

    public static func save(_ p: ExportProfile, to store: ExportSettingsBacking) {
        store.set(p.codec.rawValue, forKey: codecKey)
        store.set(p.resolution.rawValue, forKey: resolutionKey)
        store.set(text(p.quality), forKey: qualityKey)
        store.set(p.speed.rawValue, forKey: speedKey)
    }

    public static func text(_ q: ExportQuality) -> String {
        switch q { case .gor: return "gor"; case .crf(let c): return "crf\(c)" }
    }

    public static func quality(from s: String) -> ExportQuality? {
        if s == "gor" { return .gor }
        guard s.hasPrefix("crf"), let c = Int(s.dropFirst(3)), ExportQuality.allowedCRF.contains(c) else { return nil }
        return .crf(c)
    }

    public static func resolutionTitle(_ r: ExportResolution) -> String { r.nameTag ?? "Source" }
    public static func qualityTitle(_ q: ExportQuality) -> String {
        switch q { case .gor: return "gor"; case .crf(let c): return c == 12 ? "CRF 12 Archive" : "CRF \(c)" }
    }
}

// MARK: - ExportOutputNaming.swift
// Picture/ExportOutputNaming.swift
// Owns the output file name, collision suffixes and the partial name.
// Uses: none
// Engine: none

public enum ExportOutputNaming {
    /// <stem>-gor.<ext> or <stem>-gor-<N>p.<ext>; -2, -3, ... before the extension on collision.
    /// A name is taken if the final file OR its .partial exists. Never returns an existing name.
    public static func choose(source: ExportSource, ext: String, resolution: ExportResolution,
                              exists: (String) -> Bool, maxTries: Int = 999) throws -> (final: String, partial: String) {
        let tag = resolution.nameTag.map { "-gor-\($0)" } ?? "-gor"
        let dir = source.directory
        for n in 1...max(1, maxTries) {
            let suffix = n == 1 ? "" : "-\(n)"
            let name = "\(source.stem)\(tag)\(suffix).\(ext)"
            let full = (dir as NSString).appendingPathComponent(name)
            if !exists(full) && !exists(full + ".partial") { return (full, full + ".partial") }
        }
        throw ExportRefusal.noFreeOutputName
    }
}

// MARK: - ExportLimits.swift
// Picture/ExportLimits.swift
// Named implementation bounds and non-trapping numeric helpers for export planning.
// Uses: none
// Engine: none

public enum ExportLimits {
    public static let maxBytes: Int64 = 1 << 50            // 1 PiB
    public static let minDuration = 0.01
    public static let maxDuration = 10_000_000.0           // about 115 days
    public static let maxDimension = 32768
    public static let maxLightLevel = 65535
    /// Double -> Int64 without trapping; nil if not finite or out of range.
    public static func int64(_ d: Double) -> Int64? {
        guard d.isFinite, d > -9.0e18, d < 9.0e18 else { return nil }
        return Int64(d)
    }
    public static func add(_ a: Int64, _ b: Int64) throws -> Int64 {
        let (r, o) = a.addingReportingOverflow(b); if o { throw ExportRefusal.numericOverflow("sum") }; return r
    }
    public static func mul(_ a: Int64, _ b: Int64) throws -> Int64 {
        let (r, o) = a.multipliedReportingOverflow(by: b); if o { throw ExportRefusal.numericOverflow("product") }; return r
    }
}

// MARK: - ExportBudget.swift
// Picture/ExportBudget.swift
// Owns the source-derived byte figures (informational), the disk floor and the final size check of an export.
// Uses: none
// Engine: none

/// Byte figures from the source, informational only since 2026-11-30 (owner: grain must survive the encode, CRF alone sets quality).
/// No encoder rate and no output size cap is derived from them any more: the old 4x-source cap fed vbv-maxrate and crushed Photon grain on small sources.
/// Disk safety instead: the volume must keep `diskFloorBytes` free before the run (checkDisk), and the runner stops when it falls below that (checked every `diskCheckEveryBytes` written).
public struct ExportBudget: Equatable {
    public static let capMultiple: Int64 = 4
    public static let muxReserveFraction: Double = 0.01
    public static let diskMultiple: Double = 1.1
    /// The run never takes the volume below this many free bytes: checked before start and every diskCheckEveryBytes written.
    public static let diskFloorBytes: Int64 = 2 * 1024 * 1024 * 1024
    public static let diskCheckEveryBytes: Int64 = 64 * 1024 * 1024
    /// Free bytes on the volume holding `path` (important-usage capacity, as the preflight reads it); nil when it cannot be read.
    public static func freeBytes(near path: String) -> Int64? {
        let dir = URL(fileURLWithPath: path).deletingLastPathComponent()
        guard let v = try? dir.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]), let free = v.volumeAvailableCapacityForImportantUsage else { return nil }
        return free
    }
    /// vbv values are written in whole kbit/s; below this the floor would exceed R, so such budgets are refused.
    public static let minRateBps: Int64 = 1000

    public let capBytes: Int64
    /// The source duration this budget was derived from; the lossless estimate is duration x bytes per second.
    public let durationSeconds: Double
    public let copiedBytes: Int64
    public let muxReserveBytes: Int64
    public let videoBudgetBytes: Int64     // B
    public let videoRateBps: Int64         // R, floored so it never rounds up past B

    public init(source: ExportSource) throws {
        try source.validate()
        let cap = try ExportLimits.mul(ExportBudget.capMultiple, source.bytes)
        guard let reserve = ExportLimits.int64((Double(cap) * ExportBudget.muxReserveFraction).rounded(.up)) else { throw ExportRefusal.numericOverflow("mux reserve") }
        let copied = try source.copiedStreamBytesBound()
        let b = max(0, cap - copied - reserve)  // informational since 2026-11-30: no encoder rate and no output cap is derived from it
        guard let rate = ExportLimits.int64((Double(b) * 8.0 / (source.durationSeconds + 2.0)).rounded(.down)) else { throw ExportRefusal.numericOverflow("video rate") }
        capBytes = cap; copiedBytes = copied; muxReserveBytes = reserve; videoBudgetBytes = b; videoRateBps = rate
        durationSeconds = source.durationSeconds
    }

    /// Typed peak-disk components. Nothing here proves a disk peak: the segment figure holds only if the runtime enforces a
    /// cumulative segment byte limit (VBV does not), and artifacts (probe clips, PNG frame captures, temp files) are the
    /// caller's measured or enforced bound, never derived from the compressed estimate.
    public struct PeakDisk: Equatable {
        public let segmentCapBytes: Int64      // B: the cumulative segment limit the runtime must enforce
        public let finalMuxBytes: Int64        // the 2x cap: the final .partial mux
        public let artifactBytes: Int64        // probe, calibration and frame-capture files alive at the same time
        public let totalBytes: Int64           // sum, before margin
        public let requiredFreeBytes: Int64    // total x 1.1
    }

    /// Segments are kept until the final mux is committed, so segments, mux and artifacts coexist.
    public func peakDisk(artifactBytes: Int64) throws -> PeakDisk {
        guard artifactBytes >= 0, artifactBytes <= ExportLimits.maxBytes else { throw ExportRefusal.invalidFreeBytes(artifactBytes) }
        let total = try ExportLimits.add(try ExportLimits.add(videoBudgetBytes, capBytes), artifactBytes)
        guard let need = ExportLimits.int64((Double(total) * ExportBudget.diskMultiple).rounded(.up)) else { throw ExportRefusal.numericOverflow("required free bytes") }
        return PeakDisk(segmentCapBytes: videoBudgetBytes, finalMuxBytes: capBytes, artifactBytes: artifactBytes, totalBytes: total, requiredFreeBytes: need)
    }

    public func checkDisk(freeBytes: Int64, artifactBytes: Int64) throws {
        guard freeBytes >= 0 else { throw ExportRefusal.invalidFreeBytes(freeBytes) }
        guard artifactBytes >= 0, artifactBytes <= ExportLimits.maxBytes else { throw ExportRefusal.invalidFreeBytes(artifactBytes) }
        let need = try ExportLimits.add(ExportBudget.diskFloorBytes, artifactBytes)   // the output size is not knowable at a CRF; the runner also stops at the floor
        if freeBytes < need { throw ExportRefusal.insufficientDisk(freeBytes: freeBytes, neededBytes: need) }
    }

    /// Owner rule 2026-12-19 02:27, from the cap incident: if the volume cannot hold the export, say so before the first
    /// frame, never after hours of encoding, and never take the volume below the reserve. The output size of a CRF plan is
    /// not knowable, so the estimate is the source-derived multiple this budget already carries (the same figure that was
    /// once the ceiling and that landed within 36,853 B of a real 165,731,071 B output); the reserve is `diskFloorBytes`,
    /// the figure the running job also stops at. `checkDisk` keeps its own contract and this adds the estimate on top.
    /// `measuredRatio` is the last published run's output-bytes-per-source-byte at this build (ExportSizeMeasurement). It is
    /// a MEASUREMENT, and it is preferred: the source multiple below is a fixed default that misses by several times in both
    /// directions (a 41 MB source produced 453 MB; a 30 GB remux re-encodes to a fraction of it), so on its own it both
    /// refused exports that fit and passed exports that did not.
    /// A lossless export (CRF 0) has no CRF to size it and no measured ratio to lean on: film content lands at roughly
    /// 100 Mbit/s, so its estimate is duration x that figure. It is the TOP of the measured band (60-150 Mbit/s on
    /// grain-heavy 1080p), so the refusal is conservative in the direction that matters: it never promises room it cannot
    /// hold, and a refusal on this path says lossless instead of a generic shortfall.
    public static let losslessBytesPerSecond: Int64 = 12_500_000

    public func checkEstimate(freeBytes: Int64, artifactBytes: Int64, measuredRatio: Double = 0, lossless: Bool = false) throws {
        guard freeBytes >= 0 else { throw ExportRefusal.invalidFreeBytes(freeBytes) }
        guard artifactBytes >= 0, artifactBytes <= ExportLimits.maxBytes else { throw ExportRefusal.invalidFreeBytes(artifactBytes) }
        var estimate = capBytes
        if measuredRatio.isFinite, measuredRatio > 0, let m = ExportLimits.int64(measuredRatio * Double(ExportBudget.sourceBytesForEstimate)) { estimate = max(m, copiedBytes) }
        if lossless, durationSeconds.isFinite, durationSeconds > 0,
           let m = ExportLimits.int64(durationSeconds * Double(ExportBudget.losslessBytesPerSecond)) { estimate = max(estimate, m) }
        let need = try ExportLimits.add(try ExportLimits.add(ExportBudget.diskFloorBytes, artifactBytes), estimate)
        if freeBytes < need {
            throw ExportRefusal.insufficientDiskForEstimate(freeBytes: freeBytes, estimatedBytes: estimate,
                                                            reserveBytes: ExportBudget.diskFloorBytes,
                                                            shortfallBytes: need - freeBytes, lossless: lossless)
        }
    }

    /// The source size the measured ratio is applied to. Set once per run before the preflight's disk decision; 0 means the
    /// ratio cannot be applied and the fixed multiple is used.
    public private(set) static var sourceBytesForEstimate: Int64 = 0
    public static func noteSourceBytesForEstimate(_ bytes: Int64) { sourceBytesForEstimate = max(0, bytes) }

    /// Operation-boundary check: the budget is immutable and not decodable, and each use re-derives it from the source.
    public func revalidate(for source: ExportSource) throws {
        guard try ExportBudget(source: source) == self else { throw ExportRefusal.invalidSource("budget does not match its source") }
    }

    /// Final size gate on the measured .partial file (whole mux). Necessary, not sufficient: it does not prove the file is
    /// complete or playable; full-stream validation and the atomic no-clobber commit belong to the runtime. Zero or negative is refused.
    public func verifyFinal(measuredBytes: Int64) throws {
        guard measuredBytes > 0 else { throw ExportRefusal.invalidMeasuredBytes(measuredBytes) }
    }
}

// MARK: - ExportSizeMeasurement
/// The measured output-to-source size ratio of the last published export, per build. The disk decision needs an estimate
/// of an output size a CRF plan does not state; a fixed multiple of the source is a default, not a measurement, and it
/// misses in both directions. This is the one number the product can actually measure about itself.
public enum ExportSizeMeasurement {
    public static let ratioKey = "gor.export.sizeRatio"
    private static let lock = NSLock()

    public static func measuredRatio() -> Double {
        lock.lock(); defer { lock.unlock() }
        let v = UserDefaults.standard.double(forKey: ratioKey)
        return v.isFinite && v > 0 ? v : 0
    }

    /// Only a published run teaches the next one, and only when both figures are real.
    public static func recordPublished(outputBytes: Int64, sourceBytes: Int64) {
        guard outputBytes > 0, sourceBytes > 0 else { return }
        let ratio = Double(outputBytes) / Double(sourceBytes)
        guard ratio.isFinite, ratio > 0 else { return }
        lock.lock(); UserDefaults.standard.set(ratio, forKey: ratioKey); lock.unlock()
    }
}

// MARK: - ExportContainerPlan.swift
// Picture/ExportContainerPlan.swift
// Owns choosing the output container from the actual stream codecs.
// Uses: none
// Engine: none

public struct ExportMuxPlan: Equatable {
    public var ext: String
    public var fellBackToMKV: Bool
    public var reason: String?
    /// The tables below are a conservative planner allow-list, not muxer capability evidence.
    /// Item 5 must run an actual muxer preflight on the real streams before encoding.
    public let requiresMuxPreflight = true
}

public enum ExportContainerPlan {
    struct Caps { var audio: Set<String>; var subtitle: Set<String>; var attachment: Set<String>; var picture: Set<String>; var keepsEmptyTracks = false }
    static let mkv = Caps(
        audio: ["aac", "mp3", "mp2", "ac3", "eac3", "dts", "truehd", "flac", "opus", "vorbis", "alac", "pcm_s16le", "pcm_s24le", "pcm_s32le"],
        subtitle: ["subrip", "srt", "ass", "ssa", "webvtt", "mov_text", "hdmv_pgs_subtitle", "dvd_subtitle", "dvb_subtitle"],
        attachment: ["*"], picture: ["mjpeg", "png"], keepsEmptyTracks: true)   // matroska stores any attachment by filename + mimetype (fonts, vtt, nfo, images): the codec id is irrelevant; it also keeps a track with no packets (owner test cut 2026-11-29)
    static let mp4 = Caps(audio: ["aac", "mp3", "ac3", "eac3", "alac"], subtitle: ["mov_text"], attachment: [], picture: ["mjpeg", "png"])
    static let ts = Caps(audio: ["aac", "mp3", "mp2", "ac3", "eac3"], subtitle: [], attachment: [], picture: [])
    static let mp4Family: Set<String> = ["mp4", "m4v", "mov"]
    static let tsFamily: Set<String> = ["ts", "m2ts", "mts"]

    /// nil if the stream is supported; otherwise why not. Unknown codec is never "supported".
    static func problem(_ st: ExportSourceStream, _ caps: Caps) -> String? {
        // A track with no packets (measured 0 bytes): mp4/mov write no trak for it (FFmpeg movenc.c mov_write_moov writes a track only when entry > 0 or the file is fragmented),
        // so the written file would lack the stream and the final check would refuse it after the whole encode. Only a container that keeps empty tracks may carry it.
        if st.kind != .attachment && st.evidence == .measured && st.bytes == 0 && !caps.keepsEmptyTracks { return "\(st.kind.rawValue) track with no packets (mp4/mov drop an empty track)" }
        if st.kind == .video { return nil }   // the primary video is re-encoded
        if st.kind == .attachment && caps.attachment.contains("*") { return nil }   // mkv: any attachment, even one ffprobe names "unknown"
        guard let c = st.codec?.lowercased(), !c.isEmpty else { return "\(st.kind.rawValue) stream with unknown codec" }
        switch st.kind {
        case .audio: return caps.audio.contains(c) ? nil : "audio codec \(c)"
        case .subtitle: return caps.subtitle.contains(c) ? nil : "subtitle codec \(c)"
        case .attachment: return caps.attachment.contains(c) ? nil : "attachment \(c)"
        case .attachedPicture: return caps.picture.contains(c) ? nil : "attached picture \(c)"
        case .data: return "data stream \(c)"
        case .video: return nil
        }
    }
    static func firstProblem(_ s: ExportSource, _ caps: Caps) -> String? { s.streams.compactMap { problem($0, caps) }.first }

    /// Same container when every copied stream is on its allow-list; mkv with a reason when the source container
    /// cannot take them but mkv's list does; otherwise refuse as unresolved (no guess, no silent drop).
    public static func plan(source: ExportSource, codec: ExportCodec) throws -> ExportMuxPlan {
        let ext = source.ext
        // One planner/backend route (Ops audit 199ee): the provider recipe builds only the mp4, mov and matroska
        // muxers (no mpegts), and ExportOpenGuard.containers admits only mkv/mp4/m4v/mov, so a TS-family plan was
        // always refused late, before encode. Refuse it here instead, at the planner, with the same typed refusal
        // family. Caps.ts stays unused until the provider ships an mpegts muxer.
        if tsFamily.contains(ext) { throw ExportRefusal.muxUnresolved("container '\(ext)' is TS-family: the provider recipe ships no mpegts muxer (mp4/mov/matroska only)") }
        let own: Caps? = ext == "mkv" ? mkv : mp4Family.contains(ext) ? mp4 : nil
        if let c = own, firstProblem(source, c) == nil { return ExportMuxPlan(ext: ext, fellBackToMKV: false, reason: nil) }
        // A source container with no muxer here (avi, flv, wmv...): mp4 first, because mp4 keeps any frame rate exact, while mkv
        // output refuses frame times off its 1 ms grid (24 fps = 1/24 s is not on it). mkv stays the fallback for what mp4 cannot carry.
        if own == nil, firstProblem(source, mp4) == nil { return ExportMuxPlan(ext: "mp4", fellBackToMKV: false, reason: nil) }
        let why = own.flatMap { firstProblem(source, $0) } ?? (own == nil ? "container '\(ext)' not handled by the planner" : "")
        if let p = firstProblem(source, mkv) { throw ExportRefusal.muxUnresolved("\(p) (source container \(ext))") }
        return ExportMuxPlan(ext: "mkv", fellBackToMKV: true, reason: why)
    }
}

// MARK: - ExportJobRecord.swift
// Picture/ExportJobRecord.swift
// Owns segment receipts, the job record and the resume plan types.
// Uses: none
// Engine: none

/// A segment file that the runtime has verified on disk (item 5 does the I/O; the planner only compares).
public struct ExportSegmentReceipt: Codable, Equatable {
    public var index: Int
    public var path: String
    public var bytes: Int64
    public var digest: String        // content digest computed by the runtime
    public init(index: Int, path: String, bytes: Int64, digest: String) { self.index = index; self.path = path; self.bytes = bytes; self.digest = digest }
}

/// Resume bookkeeping: 60 s closed-GOP segments, each rendered with a 30 s Photon pre-roll.
public struct ExportJobRecord: Codable, Equatable {
    public static let segmentSeconds = 60.0
    public static let prerollSeconds = 30.0

    public var fingerprint: String
    public var segmentCount: Int
    public var partialPath: String
    public var receipts: [ExportSegmentReceipt]    // claimed complete; trusted only when matched by verified receipts

    /// nil when the duration is not valid (never traps on huge/NaN/negative durations).
    public static func segmentCount(duration: Double) -> Int? {
        guard duration.isFinite, duration > 0, duration <= ExportLimits.maxDuration else { return nil }
        return max(1, Int((duration / segmentSeconds).rounded(.up)))
    }
}

public struct ExportSegmentTask: Equatable {
    public var index: Int
    public var prerollStart: Double     // where Photon state warms up (not encoded)
    public var start: Double            // first encoded pts
    public var end: Double
}

public enum ExportResumePlan: Equatable {
    case fresh(tasks: [ExportSegmentTask])
    case resume(tasks: [ExportSegmentTask], skipped: [Int])
    case restart(reason: String, tasks: [ExportSegmentTask])
}

// MARK: look pin and run binding

/// The identity of one export run's captured look: who asked (token), which captured look (pin), and the two epochs. They are different counters.
/// `captureLookEpoch` is nil for an interactive snapshot. `replayEpoch` is the positive per-run epoch the scripts acknowledge frames under.
/// This is a context beside the job fingerprint, not part of it: the fingerprint keeps its meaning (a format change would be an explicit version bump).
public struct ExportRunBinding: Equatable {
    public var requestToken: String
    public var captureLookEpoch: Int64?
    public var replayEpoch: Int64
    public var lookPinSha256: String
    public init(requestToken: String, captureLookEpoch: Int64?, replayEpoch: Int64, lookPinSha256: String) {
        self.requestToken = requestToken; self.captureLookEpoch = captureLookEpoch; self.replayEpoch = replayEpoch; self.lookPinSha256 = lookPinSha256
    }

    /// Every field must be real; nothing is defaulted.
    public func validate() throws {
        guard !requestToken.isEmpty else { throw ExportRefusal.invalidLook("run binding: empty request token") }
        guard replayEpoch > 0 else { throw ExportRefusal.invalidLook("run binding: replay epoch must be positive") }
        if let c = captureLookEpoch { guard c > 0 else { throw ExportRefusal.invalidLook("run binding: capture epoch must be positive when present") } }
        guard PhotonValueText.isSHA256Hex(lookPinSha256) else { throw ExportRefusal.invalidLook("run binding: look pin is not a SHA-256") }
    }

    /// The job's captured look must be the pinned one, and the feed must have delivered under this run's replay epoch only.
    /// A feed that delivered nothing has no epoch and proves nothing.
    public func verify(job: ExportJob, feed: ExportFeedReceipt) throws {
        try validate()
        guard job.look.pinSha256 == lookPinSha256 else { throw ExportRefusal.invalidLook("run binding: the job's look is not the pinned look") }
        guard let e = feed.lookEpoch else { throw ExportRefusal.invalidLook("run binding: the feed reported no look epoch") }
        guard e == replayEpoch else { throw ExportRefusal.invalidLook("run binding: the feed delivered under epoch \(e), the run is epoch \(replayEpoch)") }
    }
}

extension PhotonLookSnapshot {
    /// The grain clock (anim_rate, anim_offset) travels in the snapshot for the render instance but is NOT part of the pin: it is playback state, not look identity. photon-grain's rate follows the
    /// feed's fps (24 until the first feed after a load, then the film's fps) and its offset moves on every scene cut, so a pin over it made the 13:57 run fail the fence right after a file load.
    static let unpinnedControls: Set<String> = ["anim_rate", "anim_offset", "_rev"]   /// _rev: a script's own revision counter; photon-chrome bumps it while idle (owner runs 2026-11-28: 22->289, 79->324 with no input), so it is not look identity
    func pinnedControls(_ m: [String: String]) -> [String: String] { m.filter { !Self.unpinnedControls.contains($0.key) } }
    /// The first field in which this look differs from `other` (pinned fields only), as text, for a refusal that names it. nil = no difference in what the pin covers.
    public func firstDifference(from other: PhotonLookSnapshot) -> String? {
        func clip(_ s: String?) -> String { s.map { $0.count > 80 ? String($0.prefix(80)) + "..." : $0 } ?? "(absent)" }
        for n in Set(scripts.keys).union(other.scripts.keys).sorted() {
            let a = scripts[n].map(pinnedControls) ?? [:], b = other.scripts[n].map(pinnedControls) ?? [:]
            for k in Set(a.keys).union(b.keys).sorted() where a[k] != b[k] { return "scripts[\(n)].\(k) captured=\(clip(a[k])) live=\(clip(b[k]))" }
        }
        for k in Set(properties.keys).union(other.properties.keys).sorted() where properties[k] != other.properties[k] { return "properties[\(k)] captured=\(clip(properties[k])) live=\(clip(other.properties[k]))" }
        if renderIdentity.mpvBuild != other.renderIdentity.mpvBuild { return "renderIdentity.mpvBuild captured=\(clip(renderIdentity.mpvBuild)) live=\(clip(other.renderIdentity.mpvBuild))" }
        if renderIdentity.providerLockSHA256 != other.renderIdentity.providerLockSHA256 { return "renderIdentity.providerLockSHA256 differs" }
        for k in Set(renderIdentity.scriptHashes.keys).union(other.renderIdentity.scriptHashes.keys).sorted() where renderIdentity.scriptHashes[k] != other.renderIdentity.scriptHashes[k] { return "renderIdentity.scriptHashes[\(k)] differs" }
        return nil
    }
    /// Defined bytes of the captured look: a tag, then every field length-framed (8-byte big-endian length, then UTF-8), maps in sorted key order.
    /// Independent of JSON key order and of Swift dictionary order.
    public var canonicalBytes: [UInt8] {
        var out = [UInt8]()
        func put(_ s: String) { let u = Array(s.utf8); var n = UInt64(u.count); var b = [UInt8](repeating: 0, count: 8)
            for i in (0..<8).reversed() { b[i] = UInt8(n & 0xff); n >>= 8 }; out += b; out += u }
        func map(_ m: [String: String]) { put(String(m.count)); for k in m.keys.sorted() { put(k); put(m[k]!) } }
        put("gor-photon-look-v1"); put(String(schemaVersion))
        put(String(scripts.count))
        for n in scripts.keys.sorted() { put(n); map(pinnedControls(scripts[n]!)) }
        map(properties)
        put(renderIdentity.mpvBuild); put(renderIdentity.providerLockSHA256); map(renderIdentity.scriptHashes)
        return out
    }

    /// SHA-256 over `canonicalBytes`: the pin of an immutable captured look.
    public var pinSha256: String { var h = SHA256Core(); h.update(canonicalBytes); return h.finishHex() }
}

/// The one SHA-256 of the export domain (incremental, portable, no CryptoKit). Digests of known vectors are tested; it is not a canonical format by itself.
struct SHA256Core {
    private var st: [UInt32] = [0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]
    private var block = [UInt8](); private var total: UInt64 = 0
    private static let k: [UInt32] = [
        0x428a2f98,0x71374491,0xb5c0fbcf,0xe9b5dba5,0x3956c25b,0x59f111f1,0x923f82a4,0xab1c5ed5,0xd807aa98,0x12835b01,0x243185be,0x550c7dc3,0x72be5d74,0x80deb1fe,0x9bdc06a7,0xc19bf174,
        0xe49b69c1,0xefbe4786,0x0fc19dc6,0x240ca1cc,0x2de92c6f,0x4a7484aa,0x5cb0a9dc,0x76f988da,0x983e5152,0xa831c66d,0xb00327c8,0xbf597fc7,0xc6e00bf3,0xd5a79147,0x06ca6351,0x14292967,
        0x27b70a85,0x2e1b2138,0x4d2c6dfc,0x53380d13,0x650a7354,0x766a0abb,0x81c2c92e,0x92722c85,0xa2bfe8a1,0xa81a664b,0xc24b8b70,0xc76c51a3,0xd192e819,0xd6990624,0xf40e3585,0x106aa070,
        0x19a4c116,0x1e376c08,0x2748774c,0x34b0bcb5,0x391c0cb3,0x4ed8aa4a,0x5b9cca4f,0x682e6ff3,0x748f82ee,0x78a5636f,0x84c87814,0x8cc70208,0x90befffa,0xa4506ceb,0xbef9a3f7,0xc67178f2]
    mutating func update<C: Collection>(_ d: C) where C.Element == UInt8 {
        total += UInt64(d.count); block.append(contentsOf: d)
        var i = 0
        while block.count - i >= 64 { compress(block[i..<i + 64]); i += 64 }
        block.removeFirst(i)
    }
    private mutating func compress(_ c: ArraySlice<UInt8>) {
        var w = [UInt32](repeating: 0, count: 64); let b = Array(c)
        for i in 0..<16 { w[i] = UInt32(b[4*i]) << 24 | UInt32(b[4*i+1]) << 16 | UInt32(b[4*i+2]) << 8 | UInt32(b[4*i+3]) }
        func r(_ x: UInt32, _ n: UInt32) -> UInt32 { (x >> n) | (x << (32 - n)) }
        for i in 16..<64 {
            let s0 = r(w[i-15], 7) ^ r(w[i-15], 18) ^ (w[i-15] >> 3), s1 = r(w[i-2], 17) ^ r(w[i-2], 19) ^ (w[i-2] >> 10)
            w[i] = w[i-16] &+ s0 &+ w[i-7] &+ s1
        }
        var v = st
        for i in 0..<64 {
            let s1 = r(v[4], 6) ^ r(v[4], 11) ^ r(v[4], 25), ch = (v[4] & v[5]) ^ (~v[4] & v[6])
            let t1 = v[7] &+ s1 &+ ch &+ SHA256Core.k[i] &+ w[i]
            let s0 = r(v[0], 2) ^ r(v[0], 13) ^ r(v[0], 22), mj = (v[0] & v[1]) ^ (v[0] & v[2]) ^ (v[1] & v[2])
            let t2 = s0 &+ mj
            v = [t1 &+ t2, v[0], v[1], v[2], v[3] &+ t1, v[4], v[5], v[6]]
        }
        for i in 0..<8 { st[i] = st[i] &+ v[i] }
    }
    mutating func finishHex() -> String {
        let bits = total &* 8
        var pad: [UInt8] = [0x80]; while (block.count + pad.count) % 64 != 56 { pad.append(0) }
        for i in (0..<8).reversed() { pad.append(UInt8((bits >> (UInt64(i) * 8)) & 0xff)) }
        let t = total; update(pad); total = t
        return st.map { String(format: "%08x", $0) }.joined()
    }
}

// MARK: - ExportRunResult.swift
// Picture/ExportRunResult.swift
// The explicit outcome of one export run: published, cancelled or failed, with what was kept.
// Uses: none
// Engine: none

public enum ExportStopReason: Equatable { case cancelled, quit }

public enum ExportFailure: Equatable {
    case admission(String)
    case overrun(component: String, writtenBytes: Int64, limitBytes: Int64)
    case backend(String)
    case muxInvalid(String)
    case sizeGate(String)
    case publishCollision(String)
    case writer(String)
    case backendHung(String)          // the pipeline did not return after stop; its thread is abandoned, the partial is kept
    case fenceReadHung(String)        // the capture fence's live evidence read did not return within its bound; the read's thread is abandoned, the scope is kept
    case changedBeforePublish(String)
    case publishedUnclean(finalPath: String, detail: String)   // the final EXISTS at finalPath (not only a partial), but readback/cleanup/durability was not clean
}

public enum ExportRunResult: Equatable {
    case published(path: String, bytes: Int64)
    case stopped(ExportStopReason, partialPath: String?, bytes: Int64)      // partial retained (nil when the stop landed before any partial was created), nothing published
    case failed(ExportFailure, partialPath: String?, bytes: Int64)         // partial retained when it was created
}

/// What the run measured. Container overhead is a derived identity (whole file - packet bytes), not an estimate and not a limit.
public struct ExportRunReceipt: Equatable {
    public let wholeFileBytes: Int64
    public let videoPacketBytes: Int64
    public let copiedPacketBytes: Int64
    /// Set when the publish succeeded but only our private staging cleanup was left over (empty directory). Not a durability statement.
    public var cleanupNote: String?
    /// The encoder/muxer libraries this run actually used, read from the loaded libraries (never a constant). nil when the
    /// provider is not linked in. The build identity of x265 belongs in the receipt: whether the encoder that made the file
    /// has assembly, and which version it is, is a fact about the run, and finding it in a log months later is not.
    public let provider: ExportProviderPin?
    public init(wholeFileBytes: Int64, videoPacketBytes: Int64, copiedPacketBytes: Int64, cleanupNote: String? = nil,
                provider: ExportProviderPin? = nil) {
        self.wholeFileBytes = wholeFileBytes; self.videoPacketBytes = videoPacketBytes; self.copiedPacketBytes = copiedPacketBytes
        self.cleanupNote = cleanupNote; self.provider = provider
    }
    /// One line for the run receipt, verbatim from the probe (x265 prints its own build info, so "noasm" and "10bit" show up here).
    public var providerLine: String? { provider?.receiptLine }
    /// whole file - (video + copied packet bytes); nil when any value is negative or the arithmetic overflows or the packets exceed the file.
    public var containerOverheadBytes: Int64? {
        guard wholeFileBytes >= 0, videoPacketBytes >= 0, copiedPacketBytes >= 0 else { return nil }
        let (packets, o1) = videoPacketBytes.addingReportingOverflow(copiedPacketBytes)
        guard !o1, packets <= wholeFileBytes else { return nil }
        return wholeFileBytes - packets
    }
}

// MARK: - ExportRefusal.swift
// Picture/ExportRefusal.swift
// Typed reasons an export is refused or a plan is rejected.
// Uses: none
// Engine: none

public enum ExportRefusal: Error, Equatable, CustomStringConvertible {
    case sourceNotLocal
    case invalidDuration
    case invalidQuality(String)
    case insufficientDisk(freeBytes: Int64, neededBytes: Int64)
    case insufficientDiskForEstimate(freeBytes: Int64, estimatedBytes: Int64, reserveBytes: Int64, shortfallBytes: Int64, lossless: Bool = false)
    case budgetNonPositive(budgetBytes: Int64)
    case x264DisabledForHDR
    case hdrNeedsTenBitFramePath(bits: Int)
    case invalidLook(String)
    case outputExceedsCap(measuredBytes: Int64, capBytes: Int64)
    case noFreeOutputName
    case invalidSource(String)
    case numericOverflow(String)
    case invalidMeasuredBytes(Int64)
    case invalidFreeBytes(Int64)
    case invalidRaster
    case muxUnresolved(String)
    case limitExceeded(name: String, bound: String)   // explicit implementation bound, not a physical limit
    case streamSizeUnresolved(String)
    /// The typed measurement outcomes of the stream inventory, kept distinct at the preflight boundary
    /// (design ruling, 2026-11-26): never flattened into one unresolved answer.
    case inventorySourceChanged(String)
    case inventoryProbeUnavailable(String)
    case inventoryDeadline(String)
    case inventoryCancelled(String)
    case inventoryMeasurementFailed(String)
    case unsupportedVideoLayout(videoStreams: Int)
    case budgetTooLow(rateBps: Int64)
    case resumeDisabled
    case incompleteLook(String)
    case noMedia
    case mediaChangedDuringCapture
    case cannotMeetCapAtQuality(measuredBytes: Int64, capBytes: Int64)
    case encoderUnavailable(String)   // the linked provider does not carry the encoder this profile names

    public var description: String {
        switch self {
        case .sourceNotLocal: return "source is not fully local"
        case .invalidDuration: return "source duration is not positive and finite"
        case .invalidQuality(let s): return "invalid quality: \(s)"
        case .insufficientDisk(let f, let n): return "free disk \(f) B is below the required \(n) B (the free-space floor plus temp files)"
        case .insufficientDiskForEstimate(let f, let e, let r, let s, let lossless):
            return (lossless ? "not enough disk space for a LOSSLESS export (CRF 0 produces about 100 Mbit/s): " : "not enough disk space for this export: ")
                + "estimated \(e) B, \(f) B free, the \(r) B reserve has to stay free, short by \(s) B"
        case .budgetNonPositive(let b): return "byte budget \(b) B leaves no room for video"
        case .x264DisabledForHDR: return "x264 is 8-bit and is disabled for HDR sources"
        case .hdrNeedsTenBitFramePath(let b): return "HDR export needs a frame path of >= 10 bits, have \(b)"
        case .invalidLook(let s): return "invalid Photon look: \(s)"
        case .outputExceedsCap(let m, let c): return "measured output \(m) B exceeds the 2x cap \(c) B: no success presented"
        case .noFreeOutputName: return "no free output name"
        case .invalidSource(let f): return "invalid source metadata: \(f)"
        case .numericOverflow(let w): return "numeric overflow: \(w)"
        case .invalidMeasuredBytes(let b): return "measured output size \(b) B is not a valid size"
        case .invalidFreeBytes(let b): return "free disk figure \(b) is invalid"
        case .invalidRaster: return "invalid source raster"
        case .limitExceeded(let n, let b): return "\(n) is above the planner's implementation bound of \(b) (a software limit, not a physical one)"
        case .streamSizeUnresolved(let k): return "the size of a copied \(k) stream is unknown: measure its packet payload bytes first"
        case .inventorySourceChanged(let p): return "the source changed while its streams were measured: \(p)"
        case .inventoryProbeUnavailable(let p): return "no usable ffprobe for measuring the streams of \(p) (vendored pending, homebrew, usr-local)"
        case .inventoryDeadline(let p): return "the stream measurement of \(p) exceeded its monotonic budget"
        case .inventoryCancelled(let p): return "the stream measurement of \(p) was cancelled"
        case .inventoryMeasurementFailed(let s): return "stream measurement failed typed: \(s)"
        case .unsupportedVideoLayout(let n): return "\(n) video streams: exactly one selected primary video is supported; extra video tracks are refused, not dropped"
        case .budgetTooLow(let r): return "video rate budget \(r) bit/s is below the 1000 bit/s minimum the encoder settings can express"
        case .resumeDisabled: return "resume is disabled until a versioned adaptive-state checkpoint contract exists"
        case .muxUnresolved(let s): return "container choice unresolved pending a muxer preflight: \(s)"
        case .cannotMeetCapAtQuality(let m, let c): return "cannot meet the 2x cap at the selected quality: measured \(m) B against \(c) B"
        case .noMedia: return "no media is playing"
        case .mediaChangedDuringCapture: return "the playing media changed while the export inputs were captured"
        case .incompleteLook(let s): return "Photon look snapshot incomplete: \(s)"
        case .encoderUnavailable(let s): return "encoder not available: \(s)"
        }
    }
}

// MARK: - ExportFileSystem.swift
// Picture/ExportFileSystem.swift
// The file operations an export run needs, with the partial held as one retained handle: exclusive create, append, fstat size and identity, no-replace publish.
// Uses: none
// Engine: none

public enum ExportFileError: Error, Equatable {
    case exists(String)
    case failed(String)
    case shortWrite(written: Int, detail: String)    // `written` bytes DID reach the file before the failure
    case afterPublish(String)                        // the final name exists (our inode) but cleanup or durability failed: NOT a clean publish
    case partialReplaced(String)                     // the path no longer names the file this writer created
}

/// The one retained handle to the .partial this run created. The descriptor stays open until the run is over (published or failed):
/// size and identity are live fstat reads while it is open, never path reads.
public protocol ExportPartialFile: AnyObject {
    var path: String { get }
    /// Writes all bytes at `offset` (pwrite, the file is not O_APPEND) or throws .shortWrite(written:) with how many reached the file.
    func write(_ bytes: Data, at offset: Int64) throws
    /// fstat size of the retained descriptor.
    func size() -> Int64?
    /// fstat (device, inode) of the retained descriptor.
    func identity() -> (device: UInt64, inode: UInt64)?
    /// fsync, descriptor stays open (publish needs it). Throws on failure.
    func sync() throws
    /// True while the lexical `path` still names the same device/inode as the open handle (lstat, no follow). A verify that opens `path` is only
    /// meaningful while this holds; it is checked before verify and at the commit point.
    func pathNamesHandle() -> Bool
    /// The retained descriptor while open (the verification phase reads the written file through it, never through a path); nil when closed or not a real file.
    var descriptor: Int32? { get }
    /// Leftover of our own private staging after a successful publish (e.g. an empty directory that could not be removed); nil = nothing left.
    var cleanupNote: String? { get }
    /// Closes the descriptor; size()/identity() then return what fstat said at close. Idempotent.
    func close()
}

public extension ExportPartialFile {
    func pathNamesHandle() -> Bool { true }
    var descriptor: Int32? { nil }
    var cleanupNote: String? { nil }
}

public protocol ExportFileSystem: AnyObject {
    func exists(_ path: String) -> Bool
    /// Must fail with .exists if the path exists (also a symlink).
    func createExclusive(_ path: String) throws -> ExportPartialFile
    /// Publishes the partial to `to` without replacing anything. Throws .partialReplaced if the partial's path no longer names the same
    /// file (device/inode) as the handle or is a symlink, .exists if `to` exists. On success the partial path is gone.
    func publish(_ file: ExportPartialFile, to: String) throws
}

// MARK: - ExportOpenGuard.swift
// Picture/ExportOpenGuard.swift
// The one technical gate for what the in-process encode path may open: mkv/mp4/m4v/mov, copied streams allowed, limited SDR BT.709, x264 8-bit or x265 10-bit 4:2:0, config and plan colour in agreement.
// Uses: ExportMuxExpectation, ExportEncoderConfig, CodecContextColorFields, ExportCodec
// Engine: gorav

/// A technical source-preparation limit. mkv, mp4, m4v and mov are admitted with copied streams (architect 199dz item 1); the final verify of each written file is the proof, not this gate.
/// Pure value checks with no I/O. ExportRunConstruction.make() and a backend's open() both call this one function, so a direct open cannot bypass construction and the table is not copied.
public enum ExportOpenGuard {
    // FFmpeg 7.1 AVCOL_* ints for the only qualified tuple: BT.709 primaries, BT.709 transfer, BT.709 matrix, limited (MPEG) range.
    static let bt709 = 1, limitedRange = 1

    /// Output containers the in-process route may open. Copied streams are admitted in all of them (architect 199dz item 1: other streams copied); every route still ends in the backend's final verify.
    public static let containers: Set<String> = ["mkv", "mp4", "m4v", "mov"]

    /// `hardware` admits the one extra tuple the fast path needs: hevc_videotoolbox encodes p010le at 10 bit. Container,
    /// colour tuple and the rest of the admission are unchanged.
    public static func check(expect: ExportMuxExpectation, codec: ExportCodec, pixelFormat: String, bitDepth: Int, colour: CodecContextColorFields, hardware: Bool = false) throws {
        let ext = expect.ext.lowercased()
        guard containers.contains(ext) else { throw ExportPipelineError.backend("container .\(expect.ext) is not admitted: only mkv, mp4, m4v and mov") }
        if hardware {
            // The fast path states the same 10-bit 4:2:0 picture in two spellings: the plan calls it yuv420p10le and the
            // hardware encoder takes p010le, and the bridge converts between them. Both call sites of this guard (the
            // plan-side one and the backend's own) are admitted on that pair, and nothing else is.
            guard pixelFormat == "yuv420p10le" || pixelFormat == "p010le", bitDepth == 10 else {
                throw ExportPipelineError.backend("hevc_videotoolbox needs 10-bit 4:2:0 (yuv420p10le in the plan, p010le at the encoder), config has \(pixelFormat)/\(bitDepth)-bit")
            }
            guard colour.bitDepth == 10, colour.pixelFormat == "yuv420p10le" else {
                throw ExportPipelineError.backend("plan colour \(colour.pixelFormat)/\(colour.bitDepth)-bit is not the 10-bit 4:2:0 tuple the fast path encodes")
            }
        } else {
            let wantFmt = codec == .x264 ? "yuv420p" : "yuv420p10le", wantDepth = codec == .x264 ? 8 : 10
            guard pixelFormat == wantFmt, bitDepth == wantDepth else {
                throw ExportPipelineError.backend("\(codec.rawValue) needs \(wantFmt)/\(wantDepth)-bit, config has \(pixelFormat)/\(bitDepth)-bit")
            }
            guard colour.bitDepth == bitDepth, colour.pixelFormat == pixelFormat else {
                throw ExportPipelineError.backend("plan colour \(colour.pixelFormat)/\(colour.bitDepth)-bit does not match the encoder config \(pixelFormat)/\(bitDepth)-bit")
            }
        }
        guard colour.colorPrimaries == bt709, colour.colorTransferCharacteristic == bt709, colour.colorspace == bt709, colour.colorRange == limitedRange else {
            throw ExportPipelineError.backend("only limited SDR BT.709/709/709 is qualified, plan has \(colour.colorPrimaries)/\(colour.colorTransferCharacteristic)/\(colour.colorspace) range \(colour.colorRange)")
        }
    }
}

// MARK: - ExportFitBox.swift
// Picture/ExportFitBox.swift
// Owns export raster geometry: the effective display raster as a rational aspect, then the best even raster inside a resolution box.
// Uses: none
// Engine: none

/// Pure geometry. The display raster is derived once, from exactly one basis:
/// the player's effective video output parameters (already cropped, rotated and aspect-corrected),
/// or, only when no effective parameters exist, container metadata. The two bases never combine,
/// so a transform the player applied is never applied again.
/// The target aspect is carried as an exact ratio; rounding to even dimensions never redefines it.
/// A resolution box is the output size, up or down from the display raster (Photon grain is made at the output size); a raster that cannot hold the aspect is refused.
public enum ExportFitBox {
    /// Largest accepted relative aspect error of the output against the exact display aspect.
    public static let maxAspectError = 0.01
    /// Largest-raster candidates at or below this error are taken as is; above it, slightly smaller rasters are searched for a closer aspect.
    static let preferredAspectError = 0.001
    /// How many even steps below each limit that search covers.
    static let searchSteps = 8

    public struct Crop: Equatable {
        public var x: Int, y: Int, width: Int, height: Int
        public init(x: Int, y: Int, width: Int, height: Int) { self.x = x; self.y = y; self.width = width; self.height = height }
    }

    /// Container metadata, used only when the player reports no effective parameters.
    /// An aspect override is not accepted here: its order against crop depends on the player version, so it
    /// must arrive through the effective basis.
    public struct Metadata: Equatable {
        public var codedWidth: Int, codedHeight: Int
        public var crop: Crop?
        public var rotationDegrees: Int
        public var pixelAspectNumerator: Int, pixelAspectDenominator: Int
        public init(codedWidth: Int, codedHeight: Int, crop: Crop? = nil, rotationDegrees: Int = 0,
                    pixelAspectNumerator: Int = 1, pixelAspectDenominator: Int = 1) {
            self.codedWidth = codedWidth; self.codedHeight = codedHeight; self.crop = crop; self.rotationDegrees = rotationDegrees
            self.pixelAspectNumerator = pixelAspectNumerator; self.pixelAspectDenominator = pixelAspectDenominator
        }
    }

    /// An exact ratio, for example the player's own effective pixel or display aspect.
    public struct Aspect: Equatable {
        public var numerator: Int, denominator: Int
        public init(numerator: Int, denominator: Int) { self.numerator = numerator; self.denominator = denominator }
    }

    public enum Basis: Equatable {
        /// Sample size and display size as the player reports them after its own crop, rotation and aspect.
        /// `aspect` is the player's exact effective display aspect when it reports one. Without it the aspect is
        /// taken from the rounded display size, which is only an integer approximation (`Display.aspectIsExact` is false).
        case effective(width: Int, height: Int, displayWidth: Int, displayHeight: Int, aspect: Aspect? = nil)
        case metadata(Metadata)
    }

    /// The display raster: its size, its exact aspect, and whether square-pixel correction needed more samples than the source has.
    public struct Display: Equatable {
        public var width: Int, height: Int
        public var aspectNumerator: Int, aspectDenominator: Int
        /// False when the ratio comes from rounded display dimensions rather than an exact source ratio.
        public var aspectIsExact: Bool
        public var upscalesSamples: Bool
    }

    /// A fitted raster with the actual relative aspect error against the display aspect (not a tolerance).
    public struct Fitted: Equatable {
        public var w: Int, h: Int
        public var aspectError: Double
    }

    public static func display(_ basis: Basis) throws -> Display {
        switch basis {
        case let .effective(w, h, dw, dh, exact):
            guard valid(w), valid(h), valid(dw), valid(dh) else { throw ExportRefusal.invalidRaster }
            if let a = exact {
                guard validRatio(a.numerator), validRatio(a.denominator) else { throw ExportRefusal.invalidRaster }
                let g = gcd(a.numerator, a.denominator)
                return Display(width: dw, height: dh, aspectNumerator: a.numerator / g, aspectDenominator: a.denominator / g, aspectIsExact: true, upscalesSamples: dw > w || dh > h)
            }
            return Display(width: dw, height: dh, aspectNumerator: dw, aspectDenominator: dh, aspectIsExact: false, upscalesSamples: dw > w || dh > h)
        case let .metadata(m):
            guard valid(m.codedWidth), valid(m.codedHeight), valid(m.pixelAspectNumerator), valid(m.pixelAspectDenominator) else { throw ExportRefusal.invalidRaster }
            var w = m.codedWidth, h = m.codedHeight
            if let c = m.crop {
                guard c.x >= 0, c.y >= 0, valid(c.width), valid(c.height),
                      c.x <= m.codedWidth - c.width, c.y <= m.codedHeight - c.height else { throw ExportRefusal.invalidRaster }
                w = c.width; h = c.height
            }
            // Exact ratio first (each product is at most 2^30), sizes after.
            var an = w * m.pixelAspectNumerator, ad = h * m.pixelAspectDenominator
            let g = gcd(an, ad); an /= g; ad /= g
            let sar = Double(m.pixelAspectNumerator) / Double(m.pixelAspectDenominator)
            var dw = w, dh = h
            if sar >= 1 { dw = try bounded(Double(w) * sar) } else { dh = try bounded(Double(h) / sar) }
            let up = dw > w || dh > h
            switch ((m.rotationDegrees % 360) + 360) % 360 {
            case 0, 180: return Display(width: dw, height: dh, aspectNumerator: an, aspectDenominator: ad, aspectIsExact: true, upscalesSamples: up)
            case 90, 270: return Display(width: dh, height: dw, aspectNumerator: ad, aspectDenominator: an, aspectIsExact: true, upscalesSamples: up)
            default: throw ExportRefusal.invalidRaster
            }
        }
    }

    /// Largest even raster inside the box (source: inside the display raster). Full-height and full-width candidates come first;
    /// only when their aspect error is above `preferredAspectError` are slightly smaller ones searched. Smallest error wins, ties to the larger area. Refuses when the best error exceeds `maxAspectError`.
    /// A bounded candidate heuristic, not the globally closest aspect: very small inputs can lose pixels or be refused,
    /// and the returned `aspectError` is the achieved value, with no fidelity claim beyond it.
    public static func fitReport(_ d: Display, resolution: ExportResolution) throws -> Fitted {
        // Pixel sizes are bounded by the pixel maximum; the aspect ratio only has to be a positive, bounded ratio.
        guard valid(d.width), valid(d.height), validRatio(d.aspectNumerator), validRatio(d.aspectDenominator) else { throw ExportRefusal.invalidRaster }
        // Each axis is capped by the box: the requested output size, up or down from the display raster (source = the display raster itself); the aspect decides the rest.
        var wLimit = d.width, hLimit = d.height
        if let box = resolution.box { wLimit = box.w; hLimit = box.h }
        let ratio = Double(d.aspectNumerator) / Double(d.aspectDenominator)
        var best: (w: Int, h: Int, err: Double)?
        func consider(_ w: Int, _ h: Int) {
            guard w >= 2, h >= 2, w % 2 == 0, h % 2 == 0, w <= wLimit, h <= hLimit else { return }
            let err = abs(Double(w) / Double(h) / ratio - 1)
            if let b = best, err > b.err + 1e-12 || (abs(err - b.err) <= 1e-12 && w * h <= b.w * b.h) { return }
            best = (w, h, err)
        }
        let h0 = hLimit / 2 * 2, w0 = wLimit / 2 * 2
        func search(_ steps: Int) {
            for k in 0..<steps {
                let h = h0 - 2 * k, w = w0 - 2 * k
                if h >= 2 { consider(nearestEven(Double(h) * ratio), h) }
                if w >= 2 { consider(w, nearestEven(Double(w) / ratio)) }
            }
        }
        search(1)
        if best == nil || best!.err > preferredAspectError { search(searchSteps) }
        guard let b = best, b.err <= maxAspectError else { throw ExportRefusal.invalidRaster }
        return Fitted(w: b.w, h: b.h, aspectError: b.err)
    }

    public static func fit(_ d: Display, resolution: ExportResolution) throws -> (w: Int, h: Int) {
        let f = try fitReport(d, resolution: resolution)
        return (f.w, f.h)
    }

    /// The one entry point for a job: display raster from one basis, then the fit.
    public static func raster(_ basis: Basis, resolution: ExportResolution) throws -> (w: Int, h: Int) {
        try fit(try display(basis), resolution: resolution)
    }

    public static func raster(report basis: Basis, resolution: ExportResolution) throws -> Fitted {
        try fitReport(try display(basis), resolution: resolution)
    }

    /// Square-pixel source of the given size: effective basis with display equal to samples.
    public static func fit(width: Int, height: Int, resolution: ExportResolution) throws -> (w: Int, h: Int) {
        try raster(.effective(width: width, height: height, displayWidth: width, displayHeight: height, aspect: Aspect(numerator: width, denominator: height)), resolution: resolution)
    }

    private static func valid(_ v: Int) -> Bool { v >= 1 && v <= ExportLimits.maxDimension }
    /// Ratio terms are products of two dimensions at most, so they may exceed the pixel maximum.
    private static func validRatio(_ v: Int) -> Bool { v >= 1 && v <= ExportLimits.maxDimension * ExportLimits.maxDimension }
    private static func nearestEven(_ v: Double) -> Int { v.isFinite && v < 1e9 ? Int((v / 2).rounded()) * 2 : 0 }
    private static func gcd(_ a: Int, _ b: Int) -> Int { b == 0 ? a : gcd(b, a % b) }
    private static func bounded(_ v: Double) throws -> Int {
        guard v.isFinite, v >= 1, v <= Double(ExportLimits.maxDimension) else { throw ExportRefusal.invalidRaster }
        return Int(v.rounded())
    }
}

// MARK: - ExportJobRunner.swift
// Picture/ExportJobRunner.swift: merged with ExportAdmission.swift (pure move)


// MARK: - ExportJobRunner
// Picture/ExportJobRunner.swift
// Runs one planned export job: admission, retained-descriptor .partial writer, hard total byte counter, bounded joins, one publish commit point; never resumes.
// Uses: none
// Engine: none

/// One run per runner. Resume is disabled: a run starts from an empty exclusive .partial; an existing .partial or final refuses admission.
/// A failed or stopped partial is never deleted (evidence for the byte/disk budget). The partial's descriptor stays open until the run ends.
/// Admission is NOT released while a pipeline thread (run or verify) has not returned: a stuck backend keeps the scope until it is joined.
public final class ExportJobRunner {
    private enum State { case idle, running, verifying, committing, done }
    private let job: ExportJob
    private let fs: ExportFileSystem
    private let pipeline: ExportPipeline
    private let admission: ExportAdmission
    private let sourceUnchanged: () -> Bool
    private let captureFence: ExportCaptureFence?
    private let captureFenceSeconds: Double
    private let graceSeconds: Double
    private let verifySeconds: Double
    private let lock = NSLock()      // state and accounting decisions. Sink write/seek I/O never runs under it. NOT claimed: the commit section still calls file.pathNamesHandle/size, sourceUnchanged, the current-token read and fs.publish under it, and run()'s hung-return kept() calls file.size outside the bounded worker; a stop() racing a blocked call there is unmeasured
    private let ioLock = NSLock()    // serializes sink writes/seeks among pipeline threads; stop() and the commit never take it while a write is blocked
    private var state = State.idle
    private var stopReason: ExportStopReason?
    private var written: Int64 = 0          // extent: high-water mark of the file
    private var position: Int64 = 0
    private var overrun: (component: String, limit: Int64)?
    private var nextDiskCheck: Int64 = 0    // next written extent at which the runner reads the volume's free space
    private var writerError: String?
    private var pipelineStoppedItself = false
    private var admitted = false, runExited = false, released = false, workers = 0
    private var cleanup: (() -> Void)?
    private var verifyDeadlinePassed = false
    private let requireVideoEndProof: Bool
    private let copyProof: ((ExportPartialFile) -> String?)?
    private let plannedCopiedStreams: Int
    private let copyProofInterrupt: (() -> Void)?
    /// Observational only (arch-199ek 2b): reports the sink extent after each successful write, after both sink
    /// locks are released. The write path never depends on it; nil = no progress consumer.
    private let onBytesWritten: ((Int64) -> Void)?
    public private(set) var receipt: ExportRunReceipt?

    /// `sourceUnchanged` re-checks the source file identity at the commit point. `verifySeconds` bounds verifyMux.
    /// `captureFence` binds the preflight's published look capture (accepted identity, run receipt, expected encode raster) to this
    /// run; it is verified before the first frame is admitted and again at the commit point. There is no public unfenced
    /// construction: checks that are not about the capture fence use `forTestingWithoutCaptureFence`. The fence's live
    /// evidence is read in a bounded worker (`captureFenceSeconds`), never while the runner lock is held; only immutable
    /// values are compared under the commit lock.
    public convenience init(job: ExportJob, fileSystem: ExportFileSystem, pipeline: ExportPipeline, admission: ExportAdmission,
                sourceUnchanged: @escaping () -> Bool, captureFence: ExportCaptureFence, captureFenceSeconds: Double = 10,
                graceSeconds: Double = 5, verifySeconds: Double = 120, requireVideoEndProof: Bool = false,
                copyProof: ((ExportPartialFile) -> String?)? = nil, plannedCopiedStreams: Int = 0, copyProofInterrupt: (() -> Void)? = nil,
                onBytesWritten: ((Int64) -> Void)? = nil) {
        self.init(job: job, fileSystem: fileSystem, pipeline: pipeline, admission: admission, sourceUnchanged: sourceUnchanged,
                  captureFenceOptional: captureFence, captureFenceSeconds: captureFenceSeconds, graceSeconds: graceSeconds,
                  verifySeconds: verifySeconds, requireVideoEndProof: requireVideoEndProof, copyProof: copyProof,
                  plannedCopiedStreams: plannedCopiedStreams, copyProofInterrupt: copyProofInterrupt,
                  onBytesWritten: onBytesWritten)
    }

    /// The internal test construction path for checks that are not about the capture fence (byte accounting, publish,
    /// timelines): an explicitly unfenced runner. Not public; the production construction (ExportRunConstruction.make)
    /// uses the convenience initializer above, which always binds a fence.
    static func forTestingWithoutCaptureFence(job: ExportJob, fileSystem: ExportFileSystem, pipeline: ExportPipeline, admission: ExportAdmission,
                sourceUnchanged: @escaping () -> Bool, graceSeconds: Double = 5, verifySeconds: Double = 120, requireVideoEndProof: Bool = false,
                copyProof: ((ExportPartialFile) -> String?)? = nil, plannedCopiedStreams: Int = 0, copyProofInterrupt: (() -> Void)? = nil) -> ExportJobRunner {
        ExportJobRunner(job: job, fileSystem: fileSystem, pipeline: pipeline, admission: admission, sourceUnchanged: sourceUnchanged,
                        captureFenceOptional: nil, captureFenceSeconds: 0, graceSeconds: graceSeconds, verifySeconds: verifySeconds,
                        requireVideoEndProof: requireVideoEndProof, copyProof: copyProof, plannedCopiedStreams: plannedCopiedStreams,
                        copyProofInterrupt: copyProofInterrupt)
    }

    private init(job: ExportJob, fileSystem: ExportFileSystem, pipeline: ExportPipeline, admission: ExportAdmission,
                sourceUnchanged: @escaping () -> Bool, captureFenceOptional: ExportCaptureFence?, captureFenceSeconds: Double,
                graceSeconds: Double, verifySeconds: Double, requireVideoEndProof: Bool,
                copyProof: ((ExportPartialFile) -> String?)?, plannedCopiedStreams: Int, copyProofInterrupt: (() -> Void)?,
                onBytesWritten: ((Int64) -> Void)? = nil) {
        self.requireVideoEndProof = requireVideoEndProof; self.copyProof = copyProof; self.plannedCopiedStreams = plannedCopiedStreams; self.copyProofInterrupt = copyProofInterrupt
        self.job = job; self.fs = fileSystem; self.pipeline = pipeline; self.admission = admission
        self.sourceUnchanged = sourceUnchanged; self.captureFence = captureFenceOptional; self.captureFenceSeconds = captureFenceSeconds
        self.graceSeconds = graceSeconds; self.verifySeconds = verifySeconds
        self.onBytesWritten = onBytesWritten
    }

    /// Safe from any thread. Wins if it arrives before the commit point; interrupts the pipeline; the partial is kept.
    public func stop(_ reason: ExportStopReason) {
        lock.lock()
        let first = stopReason == nil && state != .done && state != .committing
        if first { stopReason = reason }
        lock.unlock()
        if first { pipeline.interrupt(); copyProofInterrupt?() }
    }

    public var writtenBytes: Int64 { lock.lock(); defer { lock.unlock() }; return written }
    private var halted: Bool { stopReason != nil || overrun != nil || writerError != nil }
    private static func now() -> Double { Double(DispatchTime.now().uptimeNanoseconds) / 1e9 }     // monotonic

    /// The scope (admission + descriptors) is handed back exactly once, when run() has exited AND every worker thread has returned. Caller holds `lock`.
    private func shouldRelease() -> Bool { if admitted, runExited, workers == 0, !released { released = true; return true }; return false }
    private func releaseScope() { cleanup?(); admission.release() }
    private func workerFinished() { lock.lock(); workers -= 1; let r = shouldRelease(); lock.unlock(); if r { releaseScope() } }

    /// A pending native close keeps the scope: a worker that polls the pipeline's closePending counts like any running worker, so admission, sink and descriptors are
    /// handed back only after the pipeline reports its close finished. There is no deadline: a close that never ends keeps the scope (typed backendHung), never a silent release.
    private func holdScopeWhileClosePending() {
        lock.lock(); workers += 1; lock.unlock()
        DispatchQueue.global(qos: .utility).async { [self] in
            while pipeline.closePending { Thread.sleep(forTimeInterval: 0.02) }
            workerFinished()
        }
    }

    private enum Join { case ok, deadline, abandoned }
    /// Runs `body` on its own thread and waits. `.abandoned`: no return within grace after a halt or the deadline. `.deadline`: `maxSeconds` passed
    /// (terminal even when the thread returns inside the grace; grace is only for shutdown). A running worker keeps the scope until it returns.
    private func bounded(maxSeconds: Double?, interrupt: (() -> Void)? = nil, _ body: @escaping () -> Void) -> Join {
        let done = DispatchSemaphore(value: 0)
        lock.lock(); workers += 1; lock.unlock()
        DispatchQueue.global(qos: .userInitiated).async { [self] in body(); done.signal(); workerFinished() }
        let start = Self.now(); var haltedAt: Double?; var deadline = false
        while done.wait(timeout: .now() + 0.01) == .timedOut {
            lock.lock(); let h = halted; lock.unlock()
            let t = Self.now()
            if h, haltedAt == nil { haltedAt = t }
            if let m = maxSeconds, !deadline, t - start > m {
                deadline = true; lock.lock(); verifyDeadlinePassed = true; lock.unlock(); (interrupt ?? { self.pipeline.interrupt() })()
                if haltedAt == nil { haltedAt = t }
            }
            if let ha = haltedAt, t - ha > graceSeconds { return .abandoned }
        }
        lock.lock(); let late = verifyDeadlinePassed; lock.unlock()
        return maxSeconds != nil && late ? .deadline : .ok
    }

    /// Safe drop of a runner that was built and will never run: closes the handed-off pipeline resources once. Nothing is in flight (state is .idle), so no native call can be running; a runner that
    /// already started is not touched (its own run() owns teardown). Idempotent.
    public func discard() {
        lock.lock(); guard state == .idle else { lock.unlock(); return }; state = .done; lock.unlock()
        pipeline.release()
    }
    deinit { if state == .idle { pipeline.release() } }

    public func run() -> ExportRunResult {
        lock.lock()
        guard state == .idle else { lock.unlock(); return .failed(.admission("this runner already ran"), partialPath: nil, bytes: 0) }
        state = .running; lock.unlock()
        guard admission.admit() else { setDone(); pipeline.release(); return .failed(.admission("another export is running"), partialPath: nil, bytes: 0) }
        lock.lock(); admitted = true; lock.unlock()
        defer { lock.lock(); runExited = true; state = .done; let r = shouldRelease(); lock.unlock(); if r { releaseScope() } }
        // Hand-off teardown, declared AFTER the scope-exit defer so it runs BEFORE it: release() closes the backend once (idempotent); if that leaves a native close pending, the scope is held (workers+1)
        // until closePending clears, exactly like the other terminal paths, so admission and descriptors are never handed back while a close is still running.
        defer { pipeline.release(); if pipeline.closePending { holdScopeWhileClosePending() } }
        // The capture/run fence is asserted before any output is created and before the first frame is admitted: a stale,
        // mismatched or unverifiable producer run never produces a partial. The live read is bounded and runs outside the
        // runner lock, so a stuck producer read cannot block a stop: a halt abandons the read after the grace and the run
        // ends as a fast terminal cancel. Cancellation itself stays ExportJobRunner.stop, not a fence verdict.
        if let fence = captureFence {
            if let stored = fence.verifyStored(job: job) { return .failed(.admission("capture fence: \(stored)"), partialPath: nil, bytes: 0) }
            var evidence: ExportLookCapture??
            let join = bounded(maxSeconds: captureFenceSeconds) { evidence = fence.readLiveEvidence() }
            if join != .ok {
                lock.lock(); let sr = stopReason; lock.unlock()
                if let sr = sr { return .stopped(sr, partialPath: nil, bytes: 0) }   // stopped before any partial existed: no artifact path is reported
                return .failed(.fenceReadHung("capture fence live read did not return within \(Int(captureFenceSeconds)) s at admission; the scope is kept until the read returns"), partialPath: nil, bytes: 0)
            }
            if let refusal = fence.verifyLiveEvidence(job: job, live: evidence!) {
                return .failed(.admission("capture fence: \(refusal)"), partialPath: nil, bytes: 0)
            }
            // The pipeline's feed must be bound to the same producer run the fence verified (run id + export epoch legs
            // included). A feed naming another run, or none, is refused at admission: make's one-shot comparison is not
            // the only binding check.
            guard pipeline.feedRunContext == fence.runContext else {
                return .failed(.admission("capture fence: the pipeline's feed is not bound to the captured producer run"), partialPath: nil, bytes: 0)
            }
        }
        let plannedPartial = job.output.partial, final = job.output.final
        // The write path below only had the Int64 overflow guard and the disk floor, so a budget could be written past
        // until the extent overflowed (ExportJobRunnerChecks 190, 254, 368 showed a cap+1 byte output published as
        // success). The ceiling is therefore the VOLUME's headroom, never a source-derived figure: a CRF plan has no
        // output size cap (ExportBudget's own contract calls the source multiples informational), and 4x the source
        // refused a legitimate output 36,853 B short of it while 43.5 GB stayed free.
        if fs.exists(final) || fs.exists(plannedPartial) { return .failed(.admission("output name is taken"), partialPath: nil, bytes: 0) }
        let file: ExportPartialFile
        do { file = try fs.createExclusive(plannedPartial) } catch { return .failed(.writer("cannot create \(plannedPartial)"), partialPath: nil, bytes: 0) }
        let partialPath = file.path          // where the filesystem actually keeps it (a private staging directory on disk)

        // Measured where the bytes really go (the filesystem may stage the partial in a private directory), after the
        // file exists and before the first write. Unreadable free space keeps only the overflow guard: the periodic disk
        // check below still stops the run when the floor is reached.
        let totalCap: Int64 = ExportBudget.freeBytes(near: partialPath)
            .map { max(0, min(ExportLimits.maxBytes, $0 - ExportBudget.diskFloorBytes)) } ?? ExportLimits.maxBytes
        lock.lock(); cleanup = { file.close() }; lock.unlock()
        func kept(_ f: ExportFailure) -> ExportRunResult { .failed(f, partialPath: partialPath, bytes: file.size() ?? writtenBytes) }

        // The sink: runner-owned seekable output. `written` is the extent (high-water mark); overwrites do not grow it.
        let sink = RunSink(
            write: { [self] data in
                // I/O is serialized by ioLock, never by the state lock: stop() takes only the state lock (held for short decisions), so a blocked file.write can be
                // interrupted and stop() returns at once. The descriptor stays owned by this worker (counted in `workers`) until it returns: nothing frees it.
                ioLock.lock(); defer { ioLock.unlock() }
                lock.lock()
                guard state == .running, !halted else { lock.unlock(); throw ExportPipelineError.stopped }
                let n = Int64(data.count), (end, over) = position.addingReportingOverflow(n)
                if over { overrun = ("total", ExportLimits.maxBytes); lock.unlock(); pipeline.interrupt(); throw ExportPipelineError.stopped }
                // The extent, not the write count: an overwrite that crosses the cap is an overrun too.
                if end > totalCap { overrun = ("total", totalCap); lock.unlock(); pipeline.interrupt(); throw ExportPipelineError.stopped }
                let at = position; lock.unlock()
                var shortWrite: (Int, String)?, otherError: String?, live: Int64?
                do { try file.write(data, at: at); live = file.size() }
                catch ExportFileError.shortWrite(let k, let why) { shortWrite = (k, why) }
                catch { otherError = "\(error)" }
                lock.lock()
                var haltNow = false, progressBytes: Int64?
                if let (k, why) = shortWrite { written = max(written, at + Int64(k)); writerError = "short write (\(k) of \(n) B): \(why)"; haltNow = true }
                else if let e = otherError { writerError = e; haltNow = true }
                else {
                    position = end; written = max(written, end); progressBytes = written
                    if let lv = live { if lv >= nextDiskCheck { nextDiskCheck = lv + ExportBudget.diskCheckEveryBytes; if let free = ExportBudget.freeBytes(near: partialPath), free < ExportBudget.diskFloorBytes { overrun = ("disk free space", ExportBudget.diskFloorBytes); written = max(written, lv); haltNow = true } } }
                    else { writerError = "fstat of the partial failed after a write"; haltNow = true }
                }
                lock.unlock()
                if let p = progressBytes { onBytesWritten?(p) }                              // outside both locks; observational only
                if haltNow { pipeline.interrupt(); throw ExportPipelineError.stopped }       // a pipeline that swallows the error is told to stop
            },
            seek: { [self] offset in
                ioLock.lock(); defer { ioLock.unlock() }
                lock.lock()
                guard state == .running, !halted else { lock.unlock(); throw ExportPipelineError.stopped }
                if offset < 0 || offset > written { writerError = "seek to \(offset) outside 0...\(written) (a hole or negative offset)"; lock.unlock(); pipeline.interrupt(); throw ExportPipelineError.stopped }
                position = offset; lock.unlock()
            },
            position: { [self] in lock.lock(); defer { lock.unlock() }; return position },
            extent: { [self] in lock.lock(); defer { lock.unlock() }; return written })

        var packets: ExportPacketReceipt?, backendError: String?
        let pipelineJoin = bounded(maxSeconds: nil) { [pipeline, job] in
            do { packets = try pipeline.run(job: job, sink: sink) }
            catch ExportPipelineError.stopped { self.lock.lock(); if !self.halted { self.pipelineStoppedItself = true }; self.lock.unlock() }
            catch ExportPipelineError.backend(let m) { backendError = m }
            catch { backendError = "\(error)" }
        }
        let pipelineJoined = pipelineJoin == .ok
        lock.lock()
        let w = written, o = overrun, we = writerError, sr = stopReason, itself = pipelineStoppedItself
        if pipelineJoined, state == .running { state = .verifying }       // no sink bytes after the pipeline returned
        else if !pipelineJoined { state = .done }                           // late callbacks from an abandoned pipeline are refused
        lock.unlock()
        if !pipelineJoined { return kept(.backendHung("pipeline did not return \(Int(graceSeconds)) s after stop; admission kept until it does")) }
        // Every run, successful or not, asks its feed and backend to close inside the pipeline (the release row), and the second mpv instance needs up to its 2 s quit window, then a kill. Wait a bounded 10 s for
        // that close before calling it a hang. The 13:14 and 13:46 runs showed it for a failed run (a 4 s wait was added for those only); the 15:26 Codemagic run showed it for a SUCCESSFUL run: 73/73 frames
        // delivered and the muxed partial complete, then backendHung at once, so the file was never verified or published. Still pending after 10 s = the hang is real and reported as before.
        if pipeline.closePending { let until = Date().addingTimeInterval(10); while pipeline.closePending, Date() < until { usleep(50_000) } }
        if pipeline.closePending { lock.lock(); state = .done; lock.unlock(); holdScopeWhileClosePending(); return kept(.backendHung("backend close is still pending after the pipeline returned; scope kept until it finishes\(backendError.map { "; the run's own error: " + $0 } ?? "")")) }
        if let we = we { return kept(.writer(we)) }
        if let o = o { return kept(.overrun(component: o.component, writtenBytes: w, limitBytes: o.limit)) }
        if let sr = sr { return .stopped(sr, partialPath: partialPath, bytes: file.size() ?? w) }
        if let b = backendError { return kept(.backend(b)) }
        if itself { return kept(.backend("pipeline stopped itself without a reason")) }
        guard let pk = packets else { return kept(.backend("pipeline returned no packet receipt")) }
        do { try file.sync() } catch { return kept(.writer("fsync: \(error)")) }
        guard let measured = file.size() else { return kept(.writer("partial size unreadable")) }
        // The pin comes from the libraries linked into this process, read every time: the receipt names the encoder that made
        // the file. The backend type exists only when the provider is compiled in (canImport(gorencode)); without it the receipt
        // stays silent instead of naming a type that is not in the build.
        #if canImport(gorencode)
        let providerPin = ExportLibavBackend.linkedProviderPin
        #else
        let providerPin: ExportProviderPin? = nil
        #endif
        let rc = ExportRunReceipt(wholeFileBytes: measured, videoPacketBytes: pk.videoPacketBytes, copiedPacketBytes: pk.copiedPacketBytes,
                                  provider: providerPin)
        guard rc.containerOverheadBytes != nil else {
            return kept(.muxInvalid("packet bytes (\(pk.videoPacketBytes) + \(pk.copiedPacketBytes)) exceed the file's \(measured) B, or are negative / overflow"))
        }
        guard file.pathNamesHandle() else { return kept(.changedBeforePublish("the partial path no longer names the open file; verify would read another file")) }
        var verifyError: String?
        let verifyJoin = bounded(maxSeconds: verifySeconds) { [pipeline, job] in
            do { try pipeline.verifyMux(partialPath: partialPath, job: job) } catch { verifyError = "\(error)" }
        }
        if verifyJoin == .abandoned { lock.lock(); state = .done; lock.unlock(); return kept(.backendHung("verifyMux did not return in time; scope kept until it does")) }
        if verifyJoin == .deadline { lock.lock(); state = .done; lock.unlock(); return kept(.backendHung("verifyMux exceeded its deadline; a late return is not trusted")) }
        if pipeline.closePending { let until = Date().addingTimeInterval(10); while pipeline.closePending, Date() < until { usleep(50_000) } }
        if pipeline.closePending { lock.lock(); state = .done; lock.unlock(); holdScopeWhileClosePending(); return kept(.backendHung("backend close is still pending after verify; scope kept until it finishes")) }
        if let v = verifyError { return kept(.muxInvalid(v)) }
        // Read only after the WHOLE verify returned without error: a thrown or timed-out verify never reaches here, so a stale true cannot help.
        let endEvidence = pipeline.videoEndVerified
        if endEvidence == false { return kept(.muxInvalid("the muxed video end could not be proven against the producer's video end")) }
        if requireVideoEndProof && endEvidence != true { return kept(.muxInvalid("no video end evidence after verify; the container length is not a substitute")) }

        // The copied-stream set comes from the immutable plan, not from byte accounting: a planned set with 0 bytes still needs its proof, and copied bytes with no plan are refused too.
        // The proof runs after encode, mux and native cleanup with admission and the source held, in a bounded worker like verify; a late or abandoned proof is never trusted.
        // The sink is already refusing writes (state verifying), so the retained .partial descriptor is read-only in effect.
        if plannedCopiedStreams > 0 || rc.copiedPacketBytes > 0 {
            guard let proof = copyProof else { return kept(.muxInvalid("copied streams are planned or in the output but no copy timeline proof was bound")) }
            var why: String?
            let proofJoin = bounded(maxSeconds: verifySeconds, interrupt: { [self] in copyProofInterrupt?(); pipeline.interrupt() }) { why = proof(file) }
            if proofJoin == .abandoned { lock.lock(); state = .done; lock.unlock(); return kept(.backendHung("copy timeline proof did not return in time; scope kept until it does")) }
            if proofJoin == .deadline { lock.lock(); state = .done; lock.unlock(); return kept(.backendHung("copy timeline proof exceeded its deadline; a late result is not trusted")) }
            if let w = why { return kept(.muxInvalid("copy timeline not proven: \(w)")) }
        }

        // The capture fence's live evidence is read here, OUTSIDE the commit lock, bounded and interruptible: the runner
        // lock is never held across an adapter callback, so a blocked capture read cannot deadlock a main-thread stop.
        // A stop during the read wins as a fast terminal cancel; a read that never returns is a typed hung verdict with
        // the scope kept. Only the immutable evidence value crosses into the critical section below.
        var commitEvidence: ExportLookCapture??
        if let fence = captureFence {
            let join = bounded(maxSeconds: captureFenceSeconds) { commitEvidence = fence.readLiveEvidence() }
            if join != .ok {
                lock.lock(); let sr = stopReason; lock.unlock()
                if let sr = sr { return .stopped(sr, partialPath: partialPath, bytes: file.size() ?? measured) }
                return kept(.fenceReadHung("capture fence live read did not return within \(Int(captureFenceSeconds)) s at the commit point; the scope is kept until the read returns"))
            }
        }
        // Commit point. Two shapes, never both:
        // - Without an owned commit: stop, source identity, descriptor readback, token check and publish run under the state lock, as before (no owner queue is involved).
        // - With an owned commit (fence.ownedCommit): the owner transition is entered with NO runner lock held. Inside it, a short claim under the state lock decides stop-vs-commit: a stop
        //   before the claim wins and keeps the partial; after the claim state is .committing, stop returns at once and never undoes the publish. The state lock is released BEFORE any
        //   check I/O or fs.publish, and is never held across the owner-queue sync. Lock order: owner queue, then (briefly) state lock; nothing takes them the other way round.
        func steps() -> ExportRunResult? {
            guard file.pathNamesHandle() else { return kept(.changedBeforePublish("the partial path no longer names the open file")) }
            guard sourceUnchanged() else { return kept(.changedBeforePublish("source file changed during the run")) }
            if let fence = captureFence, let refusal = fence.verifyLiveEvidence(job: job, live: commitEvidence!) { return kept(.changedBeforePublish("capture fence at commit: \(refusal)")) }
            if let fence = captureFence, let refusal = fence.verifyCurrentToken(job: job) { return kept(.changedBeforePublish("capture fence token at publish: \(refusal)")) }
            guard let live = file.size(), live == measured, live == written else { return kept(.sizeGate("partial is \(file.size() ?? -1) B now; measured \(measured) B, counted \(written) B")) }
            do { try job.budget.verifyFinal(measuredBytes: live) } catch { return kept(.sizeGate("\(error)")) }
            do { try fs.publish(file, to: final) }
            catch ExportFileError.exists { return kept(.publishCollision(final)) }
            catch ExportFileError.partialReplaced(let m) { return kept(.changedBeforePublish("partial was replaced: \(m)")) }
            catch ExportFileError.afterPublish(let m) { return kept(.publishedUnclean(finalPath: final, detail: m)) }
            catch { return kept(.writer("publish failed: \(error)")) }
            return nil
        }
        var failure: ExportRunResult?
        if let owned = captureFence?.ownedCommit {
            var ran = false
            let refusal = owned {
                ran = true
                lock.lock()
                if let sr = stopReason { lock.unlock(); failure = .stopped(sr, partialPath: partialPath, bytes: file.size() ?? measured); return }
                state = .committing
                lock.unlock()                      // claimed: stop() now returns immediately and cannot undo the publish
                failure = steps()
            }
            if let refusal { return kept(.changedBeforePublish("owned commit refused before the publish (nothing was published): \(refusal)")) }
            if !ran { return kept(.changedBeforePublish("owned commit did not run its body (nothing was published)")) }
        } else {
            lock.lock(); defer { lock.unlock() }
            if let sr = stopReason { return .stopped(sr, partialPath: partialPath, bytes: file.size() ?? measured) }
            state = .committing
            failure = steps()
        }
        if let failure { return failure }
        let live = written   // the gate inside steps() required live == measured == written
        lock.lock(); defer { lock.unlock() }
        var done = rc; done.cleanupNote = file.cleanupNote; receipt = done
        return .published(path: final, bytes: live)
    }

    private final class RunSink: ExportSink {
        let w: (Data) throws -> Void, s: (Int64) throws -> Void, p: () -> Int64, e: () -> Int64
        init(write: @escaping (Data) throws -> Void, seek: @escaping (Int64) throws -> Void, position: @escaping () -> Int64, extent: @escaping () -> Int64) { w = write; s = seek; p = position; e = extent }
        func write(_ data: Data) throws { try w(data) }
        func seek(to offset: Int64) throws { try s(offset) }
        var position: Int64 { p() }
        var extent: Int64 { e() }
    }

    private func setDone() { lock.lock(); state = .done; lock.unlock() }
}

// MARK: - ExportAdmission
// Picture/ExportAdmission.swift
// Admits at most one export run at a time.
// Uses: none
// Engine: none

public final class ExportAdmission {
    private let lock = NSLock(); private var busy = false
    public init() {}
    public func admit() -> Bool { lock.lock(); defer { lock.unlock() }; if busy { return false }; busy = true; return true }
    public func release() { lock.lock(); busy = false; lock.unlock() }
    public var isBusy: Bool { lock.lock(); defer { lock.unlock() }; return busy }
}

// MARK: - ExportSource.swift
// Picture/ExportSource.swift
// Describes a source film for export planning, with stream size evidence and validation.
// Uses: none
// Engine: none

public enum ExportTransfer: String, Codable { case sdr, pq, hlg }

public struct ExportMasterDisplay: Codable, Equatable {
    // Chromaticity in 0.00002 units, luminance in 0.0001 cd/m2 units (x265 master-display convention).
    public var gx, gy, bx, by, rx, ry, wpx, wpy: Int
    public var lumaMax, lumaMin: Int
    public init(gx: Int, gy: Int, bx: Int, by: Int, rx: Int, ry: Int, wpx: Int, wpy: Int, lumaMax: Int, lumaMin: Int) {
        self.gx = gx; self.gy = gy; self.bx = bx; self.by = by; self.rx = rx; self.ry = ry
        self.wpx = wpx; self.wpy = wpy; self.lumaMax = lumaMax; self.lumaMin = lumaMin
    }
    public var x265String: String {
        "G(\(gx),\(gy))B(\(bx),\(by))R(\(rx),\(ry))WP(\(wpx),\(wpy))L(\(lumaMax),\(lumaMin))"
    }
    public var isPlausible: Bool {
        let ch = [gx, gy, bx, by, rx, ry, wpx, wpy]
        return ch.allSatisfy { $0 >= 0 && $0 <= 50000 } && lumaMax > 0 && lumaMin >= 0 && lumaMax > lumaMin
    }
}

public enum ExportStreamKind: String, Codable { case video, audio, subtitle, attachment, attachedPicture, data }

/// How `bytes` was obtained. Only `measured` (stored packet payload bytes, disjoint per stream) is exact.
public enum ExportSizeEvidence: String, Codable { case measured, estimated, unknown }

public struct ExportSourceStream: Codable, Equatable {
    public var kind: ExportStreamKind
    public var codec: String?       // actual codec id (aac, ac3, subrip, ...). nil/empty = unknown: container choice is unresolved
    public var bytes: Int64         // meaningful only for measured/estimated
    public var evidence: ExportSizeEvidence
    /// ffprobe color_transfer of a video stream, verbatim; nil = not probed (never a default).
    public var colorTransferTag: String?
    public init(kind: ExportStreamKind, codec: String? = nil, bytes: Int64 = 0, evidence: ExportSizeEvidence = .unknown, colorTransferTag: String? = nil) {
        self.kind = kind; self.codec = codec; self.bytes = bytes; self.evidence = evidence; self.colorTransferTag = colorTransferTag
    }
}

public struct ExportSource: Codable, Equatable {
    public var path: String            // absolute path of the source file
    public var bytes: Int64            // size of the source file
    public var mtimeNs: Int64          // integer nanoseconds since the epoch, exactly as fstat reports them (no Double, no tolerance)
    public var durationSeconds: Double
    public var width: Int              // display raster after rotation/crop/aspect (F1), square pixels
    public var height: Int
    public var isLocal: Bool           // fully local, not a placeholder/cloud/network stub
    public var transfer: ExportTransfer
    public var masterDisplay: ExportMasterDisplay?   // from source, nil = unknown
    public var measuredMaxCLL: Int?            // highest baked peak, must be measured, never a control setting
    public var measuredMaxFALL: Int?
    public var hasDolbyVision: Bool
    public var hasHDR10Plus: Bool
    public var streams: [ExportSourceStream]  // all streams of the source, video included
    public var frameBitDepth: Int       // bits per component the frame path carries
    public init(path: String, bytes: Int64, mtimeNs: Int64, durationSeconds: Double, width: Int, height: Int,
                isLocal: Bool = true, transfer: ExportTransfer = .sdr, masterDisplay: ExportMasterDisplay? = nil,
                measuredMaxCLL: Int? = nil, measuredMaxFALL: Int? = nil, hasDolbyVision: Bool = false,
                hasHDR10Plus: Bool = false, streams: [ExportSourceStream] = [], frameBitDepth: Int = 16) {
        self.path = path; self.bytes = bytes; self.mtimeNs = mtimeNs; self.durationSeconds = durationSeconds
        self.width = width; self.height = height; self.isLocal = isLocal; self.transfer = transfer
        self.masterDisplay = masterDisplay; self.measuredMaxCLL = measuredMaxCLL; self.measuredMaxFALL = measuredMaxFALL
        self.hasDolbyVision = hasDolbyVision; self.hasHDR10Plus = hasHDR10Plus; self.streams = streams
        self.frameBitDepth = frameBitDepth
    }
    public var isHDR: Bool { transfer != .sdr }
    public var ext: String { (URL(fileURLWithPath: path).pathExtension).lowercased() }
    public var stem: String { URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent }
    public var directory: String { URL(fileURLWithPath: path).deletingLastPathComponent().path }
    /// Streams that are copied (everything except the video stream that is re-encoded).
    /// Upper bound for the copied (non-video) streams. All measured: their exact sum. Any estimated stream: an estimate proves
    /// nothing, so the whole source file size is charged (copied payloads are disjoint parts of the file). Any unknown: refused.
    /// Call `validate()` first.
    public func copiedStreamBytesBound() throws -> Int64 {
        var t: Int64 = 0
        var estimated = false
        for st in streams where st.kind != .video {
            switch st.evidence {
            case .measured: t = try ExportLimits.add(t, st.bytes)
            case .estimated: estimated = true
            case .unknown: throw ExportRefusal.streamSizeUnresolved(st.kind.rawValue)
            }
        }
        return estimated ? bytes : t
    }

    /// Typed refusal for any metadata that could make planning trap or lie.
    public func validate() throws {
        func bad(_ f: String) -> ExportRefusal { .invalidSource(f) }
        guard path.hasPrefix("/"), path.count > 1 else { throw bad("path") }
        guard bytes >= 1 else { throw bad("bytes") }
        guard bytes <= ExportLimits.maxBytes else { throw ExportRefusal.limitExceeded(name: "source size", bound: "1 PiB") }
        guard mtimeNs > 0 else { throw bad("mtime") }
        guard durationSeconds.isFinite, durationSeconds >= ExportLimits.minDuration else { throw ExportRefusal.invalidDuration }
        guard durationSeconds <= ExportLimits.maxDuration else { throw ExportRefusal.limitExceeded(name: "duration", bound: "10,000,000 s") }
        guard width >= 1, height >= 1 else { throw bad("dimensions") }
        guard width <= ExportLimits.maxDimension, height <= ExportLimits.maxDimension else { throw ExportRefusal.limitExceeded(name: "dimension", bound: "32768 px") }
        guard (1...32).contains(frameBitDepth) else { throw bad("frameBitDepth") }
        var measuredTotal: Int64 = 0
        for st in streams {
            guard st.bytes >= 0, st.bytes <= ExportLimits.maxBytes else { throw bad("stream bytes") }
            if st.evidence == .measured { measuredTotal = try ExportLimits.add(measuredTotal, st.bytes) }   // disjoint stored payload only
        }
        guard measuredTotal <= bytes else { throw bad("measured stream payloads add up to more than the file size") }
        let videos = streams.filter { $0.kind == .video }.count
        guard videos == 1 else { throw ExportRefusal.unsupportedVideoLayout(videoStreams: videos) }   // extra video tracks: refused, never dropped silently
        for v in [measuredMaxCLL, measuredMaxFALL] { if let v = v, !(0...ExportLimits.maxLightLevel).contains(v) { throw bad("light level") } }
    }
}

// MARK: - ExportFrameSource.swift
// Picture/ExportFrameSource.swift
// Names the two candidate frame paths and records what the Codemagic measurement saw for each. Frames themselves travel through the existing ExportRGBA64FrameFeed; there is no second feed protocol.
// Uses: none
// Engine: mpv

public enum ExportFramePath: String, CaseIterable, Codable, Equatable { case libmpvRenderAPI = "libmpv-render-api", screenshotRawFrameStep = "screenshot-raw-frame-step" }

/// What the Codemagic measurement records per path. The winner is chosen from these numbers, not from this code.
public struct ExportFramePathMeasurement: Codable, Equatable {
    public var path: ExportFramePath
    public var frames: Int
    public var seconds: Double
    public var exactPTSMatches: Int
    public var bytesPerFrame: Int
    public init(path: ExportFramePath, frames: Int, seconds: Double, exactPTSMatches: Int, bytesPerFrame: Int) {
        self.path = path; self.frames = frames; self.seconds = seconds; self.exactPTSMatches = exactPTSMatches; self.bytesPerFrame = bytesPerFrame
    }
    public var framesPerSecond: Double { seconds > 0 ? Double(frames) / seconds : 0 }
    public var ptsExact: Bool { frames > 0 && exactPTSMatches == frames }
}

// MARK: - ExportFeedReceipt.swift
// Picture/ExportFeedReceipt.swift
// Owns the value type a frame feed reports about one run, which ExportRunBinding.verify checks against the job.
// Uses: ExportSourceIdentity
// Engine: none

public struct ExportFeedReceipt: Equatable {
    public var framesDelivered: Int64
    public var expectedFrames: Int64
    public var firstPTS: Int64?, lastPTS: Int64?
    public var lookEpoch: Int64?
    public var sourceIdentity: ExportSourceIdentity
    public var raster: [Int]
    public var reachedEOF: Bool
}

// MARK: - ExportReceiptConsumption.swift
// Picture/ExportReceiptConsumption.swift
// COLOUR's pure helper at the producer's receipt validate/deliver point: the ONE narrow comparison nobody
// else owns - the readback receipt's typed provenance legs against the immutable frame plan entry's recorded
// original rational PTS. The real Photon types are consumed directly (GorAVCore dependency); no parallel DTO.
//
// Scope (relayed ruling 2026-11-26, not independently authenticated): a nil result means THIS NARROW
// COMPARISON PASSED - never "all typed legs qualified". Identity legs (session/generation/sequence/
// surfaceRevision), run/epoch labels, planned raster, payload span+sha256 and contract equality are owned by
// PhotonExportProducer.validate; descriptor capture, ptsDen > 0, the surface-revision witness and the
// single-use authorization are owned by the readback core; overlay/alpha by the contract. None of those is
// re-decided here as a second policy. The provenance origin leg is recorded on the receipt but the plan
// carries no origin expectation, so no origin claim is made here either.
//
// Narrow scope of CLAIMS: nothing is promoted - no As-Seen/framesBakedAsSeen, no original-PTS-complete, no
// opaque, no validation. The colour evidence fields stay nil and colorPreservationValidated stays false
// regardless of the result; this helper only refuses or stays silent.
// Uses: GorAVCore (PhotonExportReadbackReceipt, ExportPtsPlanEntry)
// Engine: none

/// Why the receipt's provenance did not bind to the immutable plan. Either way: typed, fail-closed, no claims.
public enum ExportReceiptConsumptionRefusal: Equatable {
    /// The frame plan entry carries no recorded rational PTS (a non-positive denominator
    /// is not a recorded instant): fail-closed, never a guess.
    case ownerPTSMissing
    /// The receipt's original rational PTS does not denote the plan entry's instant. The comparison is by
    /// cross-multiplication: the same instant written in another timebase IS a match (the frame owner's recorded
    /// timebase need not equal the plan's — the plan is pts-only and the owner records in its own time_base).
    /// A non-positive receipt denominator can never equal a recorded instant, and an overflow in the
    /// cross-product refuses rather than guesses.
    case provenanceMismatch
}

public enum ExportReceiptConsumption {
    /// The narrow provenance comparison. nil = this comparison passed (read the scope above: not a
    /// qualification statement, not evidence promotion).
    public static func provenanceMatchesPlan(receipt: PhotonExportReadbackReceipt,
                                             plan: ExportPtsPlanEntry) -> ExportReceiptConsumptionRefusal? {
        guard plan.ptsDen > 0 else { return .ownerPTSMissing }
        let r = receipt.provenance
        guard r.ptsDen > 0 else { return .provenanceMismatch }
        let lhs = r.ptsNum.multipliedReportingOverflow(by: plan.ptsDen), rhs = plan.ptsNum.multipliedReportingOverflow(by: r.ptsDen)
        guard !lhs.overflow, !rhs.overflow, lhs.partialValue == rhs.partialValue else { return .provenanceMismatch }
        return nil
    }
}

// MARK: - ExportCaptureFence.swift
// Picture/ExportCaptureFence.swift
// Owns the capture/run fence: the bond between one planned export job and the published typed look capture
// (ExportLookCapture) it was planned from, asserted before frame admission and re-asserted at the commit point.
// Uses: ExportJob, ExportLookCapture, ExportAcceptedIdentity, PhotonLoadReceipt, PhotonLookSnapshot.pinSha256
// Engine: none

/// The fence carries the preflight's published capture through the real export invocation and checks live evidence
/// against it. It verifies the run identity (the host-epoch-bound accepted identity: session, opening, path, and the
/// scripts' run id) and the full consistency of the live capture against the stored one and the job. It is NOT a
/// producer-settlement proof: the accepted identity is a reply-epoch binding and the receipt stays a run-identity
/// floor. The missing real producer settlement is a named admission gap, and nothing here upgrades a diagnostic
/// receipt property into settlement.
///
/// Threading contract: the fence performs no I/O itself except inside `readLiveEvidence`, which the caller (the
/// runner) wraps in a bounded, interruptible worker and never calls while holding a lock. `verifyStored` and
/// `verifyLiveEvidence` are pure value comparisons, safe under any lock.
/// The typed producer-run context: the accepted host load identity (session, opening, path), the scripts' run id
/// and the captured look pin. One concrete context per run; a feed that cannot bind to one is not a feed for export
/// (no default, no .any). Per-frame epoch evidence rides this context: when a real feed lands it is constructed with
/// it and reports the run it delivered under (ExportFeedReceipt evolves at that wiring; no dead fields before it).
/// It is run identity only: it carries no producer-settlement proof - that stays a named admission gap.
public struct ExportProducerRunContext: Equatable {
    public var identity: ExportAcceptedIdentity
    /// The scripts' process-lifetime run id (load_receipt.run_id). Never a colon composite: the export epoch is its
    /// own typed leg below (PLAYBACK wire mapping: run_id + epoch, both already on the wire).
    public var runId: String
    /// The export epoch (reset/ready/ack/fail carry it; the snapshot envelope carries the capture-start value).
    /// Every reset advances it strictly, so ANY advance invalidates an older context by plain inequality; nil means
    /// no export epoch was active. Separate from loadGen: within-run load_gen moves are deliberately not staleness.
    public var exportEpoch: Int64?
    public var lookPinSha256: String
    public init(identity: ExportAcceptedIdentity, runId: String, exportEpoch: Int64?, lookPinSha256: String) {
        self.identity = identity; self.runId = runId; self.exportEpoch = exportEpoch; self.lookPinSha256 = lookPinSha256
    }
    /// The run context a verified capture defines; nil when the capture has no verified run identity.
    public init?(capture: ExportLookCapture) {
        guard capture.producerRunVerified, let id = capture.acceptedIdentity else { return nil }
        self.init(identity: id, runId: capture.loadReceipt.runId, exportEpoch: capture.exportEpoch, lookPinSha256: capture.look.pinSha256)
    }
}

public struct ExportCaptureFence {
    /// The capture the job was planned from (the preflight result's typed capture). Carried, never re-derived.
    public var capture: ExportLookCapture
    /// Re-reads the live capture through the same adapter call the preflight used, with the same expected encode
    /// raster. May block (IPC, main dispatch); the caller must bound it and must not hold the runner lock across it.
    /// A nil answer means the producer cannot be queried now: refused, never guessed.
    public var liveCapture: () -> ExportLookCapture?
    /// The queue-owned current producer-run token. MUST be non-blocking: a read of queue-owned state with no IPC, no
    /// dispatch and no lock that can wait on a capture in flight. The runner calls it under its commit lock at the
    /// publish transition; a blocking implementation re-introduces the deadlock the bounded live read was moved out of.
    /// nil = the current token is unknown: refused, never guessed.
    public var currentRunToken: () -> ExportProducerRunContext?
    /// The prepared binding from the owner barrier (capture C + run R at a strictly newer epoch), or nil for the capture-only fence. C is never rewritten: the stored job/look/raster/source
    /// comparisons stay on `capture`; the feed and the publish-time token must equal R.
    public var prepared: ExportPreparedRun?
    /// Optional owned commit: runs the given body (token check, size gate and publish) as one owner-queue transition and returns a refusal when the body did NOT run
    /// (ExportLeasePixelSource.commitUnderOwner). nil = the runner keeps the non-atomic currency check only, as before (the named admission gap).
    public var ownedCommit: ((() -> Void) -> ExportOwnedCommitRefusal?)?

    public init(capture: ExportLookCapture, liveCapture: @escaping () -> ExportLookCapture?,
                currentRunToken: @escaping () -> ExportProducerRunContext?, prepared: ExportPreparedRun? = nil,
                ownedCommit: ((() -> Void) -> ExportOwnedCommitRefusal?)? = nil) {
        self.capture = capture; self.liveCapture = liveCapture; self.currentRunToken = currentRunToken; self.prepared = prepared; self.ownedCommit = ownedCommit
    }

    /// What the feed and the publish-time token must equal: the prepared run R when a binding is held, else the capture's own context. nil exactly when the capture has no
    /// verified run identity (verifyStored then refuses, so a fence verdict never runs without one).
    public var runContext: ExportProducerRunContext? { prepared?.run ?? ExportProducerRunContext(capture: capture) }
    /// The context the stored capture C defines (never replaced by the prepared run).
    public var captureContext: ExportProducerRunContext? { ExportProducerRunContext(capture: capture) }
    /// C <-> binding: the binding's capture leg is exactly C's context; the run leg has the same identity, run id and pin and a valid epoch strictly newer than C's (nil means 0).
    func preparedBindingRefusal() -> ExportRefusal? {
        guard let p = prepared else { return nil }
        guard let c = captureContext, p.capture == c else {
            return .invalidLook("capture fence: the prepared binding's capture context is not the planned capture")
        }
        guard p.run.identity == c.identity, p.run.runId == c.runId, p.run.lookPinSha256 == c.lookPinSha256 else {
            return .invalidLook("capture fence: the prepared run is for another identity, run or look pin than the planned capture")
        }
        guard let e = p.run.exportEpoch, ExportRunValidation.validEpoch(e), e > (c.exportEpoch ?? 0) else {
            return .invalidLook("capture fence: the prepared run epoch is missing, invalid or not strictly newer than the capture epoch")
        }
        return nil
    }

    /// The static bond: this job must be the job planned from this capture. A mismatch means the capture and the
    /// plan were paired wrongly (or the inputs moved under the capture): refused, never reconciled.
    public func verifyStored(job: ExportJob) -> ExportRefusal? {
        if let b = preparedBindingRefusal() { return b }
        guard capture.mediaPath == job.source.path else {
            return .invalidLook("capture fence: the capture is for \(capture.mediaPath), the job is for \(job.source.path)")
        }
        guard capture.look.pinSha256 == job.look.pinSha256 else {
            return .invalidLook("capture fence: the job's look is not the captured look (pin differs)")
        }
        guard let expected = capture.raster.expectedEncode else {
            return .incompleteLook("capture fence: the capture carries no expected encode raster")
        }
        guard expected.width == job.raster.w, expected.height == job.raster.h else {
            return .mediaChangedDuringCapture
        }
        guard let capId = capture.sourceIdentity else {
            return .incompleteLook("capture fence: the capture recorded no source file identity; a replaced file cannot be told from the captured one")
        }
        guard capId.bytes == job.source.bytes, capId.mtimeNs == job.source.mtimeNs else {
            return .mediaChangedDuringCapture
        }
        // dev/inode equality against the freshly read planned identity is the construction seam's check (it owns that
        // read); the fence compares what the job itself proves (bytes, mtime).
        guard capture.producerRunVerified, let bound = capture.acceptedIdentity else {
            return .incompleteLook("capture fence: the capture has no verified producer run identity; the run identity floor is missing and real producer settlement is a named admission gap, not something to assume")
        }
        guard bound.path == job.source.path else {
            return .invalidLook("capture fence: the accepted identity is for \(bound.path), the job is for \(job.source.path)")
        }
        guard capture.loadReceipt.loadPath == job.source.path else {
            return .invalidLook("capture fence: the load receipt is for another load path")
        }
        if case .unknown = capture.loadReceipt.loadGen {
            return .incompleteLook("capture fence: the load receipt generation is explicit-unknown; it is never a freshness proof and admission does not guess it")
        }
        return nil
    }

    /// One bounded read of the live evidence. The fence never wraps this itself; the runner owns the bound and the
    /// cancellation path. Only the returned immutable value may cross into the commit critical section.
    public func readLiveEvidence() -> ExportLookCapture? { liveCapture() }

    /// Pure comparison of one piece of live evidence against the stored capture and the job: no I/O, safe under any
    /// lock. The live capture must agree with the stored one on everything the run binds: media path, look pin,
    /// expected encode raster, accepted identity, run id, receipt path; both runs verified, both generations known.
    /// The loadGen VALUE is deliberately not compared: a within-run load_gen move is not provable staleness.
    public func verifyLiveEvidence(job: ExportJob, live: ExportLookCapture?) -> ExportRefusal? {
        if let stored = verifyStored(job: job) { return stored }
        guard let bound = capture.acceptedIdentity else { return nil }    // unreachable: verifyStored refused above
        guard let live else {
            return .incompleteLook("capture fence: the live producer capture is unavailable at run time; refusing instead of treating silence as unchanged")
        }
        guard live.producerRunVerified, let liveIdentity = live.acceptedIdentity else {
            return .incompleteLook("capture fence: the live producer run identity cannot be verified now; refusing instead of falling back to the stored one")
        }
        guard live.mediaPath == job.source.path else {
            return .invalidLook("capture fence: the live capture is for \(live.mediaPath), the job is for \(job.source.path)")
        }
        /// The live look pin is NOT compared here: the frames were rendered by the second mpv instance from the captured look (applied and read back by ExportMpvLook.verify, re-checked every 50 frames), so the live player's adaptive scripts (photon-grain auto strength, photon-chrome _rev) drifting during the export do not change the file. Owner runs 2026-11-28/29: _rev 22->289 and 79->324, grain amount 0.7287->0.7633, all with no input.
        guard let liveRaster = live.raster.expectedEncode, liveRaster.width == job.raster.w, liveRaster.height == job.raster.h else {
            return .mediaChangedDuringCapture
        }
        guard liveIdentity == bound else {
            return .mediaChangedDuringCapture    // the playing opening (session, opening id or path) is no longer the captured one
        }
        if let r = prepared?.run.exportEpoch, live.exportEpoch != r {
            return .mediaChangedDuringCapture    // the scripts' live epoch is not the prepared run's epoch (a later reset, or no export epoch): never silently dropped
        }
        guard live.loadReceipt.runId == capture.loadReceipt.runId else {
            return .invalidLook("capture fence: the scripts' run id changed since the capture (captured \(capture.loadReceipt.runId), live \(live.loadReceipt.runId)); the captured look is stale")
        }
        guard live.loadReceipt.loadPath == job.source.path else {
            return .invalidLook("capture fence: the live load receipt is for another load path")
        }
        if case .unknown = live.loadReceipt.loadGen {
            return .incompleteLook("capture fence: the live load receipt generation is explicit-unknown at run time")
        }
        return nil
    }

    /// The publish-transition currency check: reads the queue-owned current token and compares it to the stored run
    /// context. Non-blocking by the token's contract, so it is safe under the runner's commit lock; it closes the
    /// window between the bounded evidence read and publish. Pure comparison, no I/O beyond the token read. It is a currency CHECK, not atomic owner commit authorization:
    /// a reset can still land between this read and the publish (open gap, not closed here).
    public func verifyCurrentToken(job: ExportJob) -> ExportRefusal? {
        if let stored = verifyStored(job: job) { return stored }
        guard let ctx = runContext else { return nil }    // unreachable: verifyStored refused above
        guard let token = currentRunToken() else {
            return .incompleteLook("capture fence: the queue-owned producer run token is unavailable at the publish transition; refusing instead of trusting only the pre-lock evidence")
        }
        guard token == ctx else {
            return .mediaChangedDuringCapture    // the producer run moved after the live evidence was read
        }
        return nil
    }
}

// MARK: - ContainerMap.swift

enum MuxStreamKind: String, Equatable { case video, audio, subtitle, attachment, attachedPicture, data }

/// One stream as read from the real demuxer. `isSelectedPrimaryVideo` marks the single video stream the encoder replaces.
struct MuxStream: Equatable {
    var index: Int
    var mapID: String                   // stable mapping id chosen by the caller (e.g. the -map spec); binds source to written stream
    var kind: MuxStreamKind
    var codecID: String
    var timeBaseNum: Int
    var timeBaseDen: Int
    var dispositions: Set<String>
    var tags: [String: String]          // language, title and any other stream tag, keys lowercased
    var attachmentSHA256: String?       // required for attachment streams
    var packetCount: Int?               // compared against written output when both sides know it
    var isSelectedPrimaryVideo: Bool
    init(index: Int, mapID: String? = nil, kind: MuxStreamKind, codecID: String, timeBaseNum: Int = 1, timeBaseDen: Int = 1000,
         dispositions: Set<String> = [], tags: [String: String] = [:], attachmentSHA256: String? = nil,
         packetCount: Int? = nil, isSelectedPrimaryVideo: Bool = false) {
        self.index = index; self.mapID = mapID ?? "s\(index)"; self.kind = kind; self.codecID = codecID; self.timeBaseNum = timeBaseNum; self.timeBaseDen = timeBaseDen
        self.dispositions = dispositions; self.tags = tags; self.attachmentSHA256 = attachmentSHA256
        self.packetCount = packetCount; self.isSelectedPrimaryVideo = isSelectedPrimaryVideo
    }
}

struct MuxChapter: Equatable {
    var start: Int64
    var end: Int64
    var timeBaseNum: Int
    var timeBaseDen: Int
    var title: String?
    init(start: Int64, end: Int64, timeBaseNum: Int = 1, timeBaseDen: Int = 1000, title: String? = nil) {
        self.start = start; self.end = end; self.timeBaseNum = timeBaseNum; self.timeBaseDen = timeBaseDen; self.title = title
    }
    /// Cross-multiplied equality so 0/1000 and 0/90000 time bases compare by instant, not by tick count.
    func sameInterval(_ o: MuxChapter) -> Bool {
        func eq(_ a: Int64, _ an: Int, _ ad: Int, _ b: Int64, _ bn: Int, _ bd: Int) -> Bool {
            let l = a.multipliedReportingOverflow(by: Int64(an)); let r = b.multipliedReportingOverflow(by: Int64(bn))
            guard !l.overflow, !r.overflow else { return false }
            let l2 = l.partialValue.multipliedReportingOverflow(by: Int64(bd)); let r2 = r.partialValue.multipliedReportingOverflow(by: Int64(ad))
            return !l2.overflow && !r2.overflow && l2.partialValue == r2.partialValue
        }
        return eq(start, timeBaseNum, timeBaseDen, o.start, o.timeBaseNum, o.timeBaseDen)
            && eq(end, timeBaseNum, timeBaseDen, o.end, o.timeBaseNum, o.timeBaseDen) && title == o.title
    }
}

/// The one stream/chapter/metadata inventory for an export. BUILD builds it from the demuxer; nothing else mirrors it.
struct MuxSource: Equatable {
    var ext: String
    var streams: [MuxStream]
    var chapters: [MuxChapter]
    var globalMetadata: [String: String]    // keys lowercased
    init(ext: String, streams: [MuxStream], chapters: [MuxChapter] = [], globalMetadata: [String: String] = [:]) {
        self.ext = ext.lowercased(); self.streams = streams; self.chapters = chapters; self.globalMetadata = globalMetadata
    }
}

/// What one container keeps, as MEASURED with real FFmpeg by tools/mux_matrix.py for `measuredReceipts`.
/// Anything not listed is "not known to be kept", never "kept". Not a muxer capability claim for any other build.
struct ContainerCapabilities: Equatable {
    var format: String
    var ext: String
    var validExts: Set<String>
    var video: Set<String>
    var audio: Set<String>
    var subtitle: Set<String>
    var attachment: Set<String>
    var picture: Set<String>
    var chapters: Bool
    var globalKeys: Set<String>             // keys measured to read back equal; any other key is unproven, so a loss
    var streamTags: Set<String>             // audio/subtitle stream tags read back equal
    var videoTags: Set<String>              // primary video stream tags read back equal
    var streamDispositions: Set<String>
    var videoDispositions: Set<String>

    /// Receipts of the exact binaries the tables were measured on (provider.json of tools/mux_matrix.py: binary hash, build
    /// configuration hash, mux policy). A friendly name or version string is not an identity. Any other receipt means the
    /// tables are only a proposal and the written file must prove every property.
    static let measuredReceipts: Set<MuxProviderReceipt> = [
        MuxProviderReceipt(binarySHA256: "36d94a605d612e4090d1b8aec889d0c0801c6eafb1593c90f5c0dfd2e2966a45",
                           buildConfigSHA256: "c50e4f5411d07726c39389b4e28c6e017d5d6dca818f490d264bfe942595f6c0", policy: "standard")]

    static let matroska = ContainerCapabilities(
        format: "matroska", ext: "mkv", validExts: ["mkv"], video: ["h264", "hevc"],
        audio: ["aac", "ac3", "eac3", "mp3", "mp2", "opus", "flac", "alac", "dts"], subtitle: ["subrip", "ass"],
        attachment: ["ttf"], picture: [], chapters: true, globalKeys: ["title", "artist", "custom_key"],
        streamTags: ["language", "title"], videoTags: ["language", "title"],
        streamDispositions: ["default", "forced", "hearing_impaired"], videoDispositions: ["default", "forced", "hearing_impaired"])
    static let mp4 = ContainerCapabilities(
        format: "mp4", ext: "mp4", validExts: ["mp4", "m4v"], video: ["h264", "hevc"],
        audio: ["aac", "ac3", "eac3", "mp3", "alac", "opus"], subtitle: ["mov_text"], attachment: [], picture: [],
        chapters: true, globalKeys: ["title", "artist"],
        streamTags: ["language"], videoTags: [], streamDispositions: ["default"], videoDispositions: ["default"])
    static let mov = ContainerCapabilities(
        format: "mov", ext: "mov", validExts: ["mov"], video: ["h264", "hevc"],
        audio: ["aac", "ac3", "eac3", "mp3", "alac"], subtitle: ["mov_text"], attachment: [], picture: [],
        chapters: true, globalKeys: ["title", "artist"],
        streamTags: ["language"], videoTags: [], streamDispositions: ["default"], videoDispositions: ["default"])
    static let mpegts = ContainerCapabilities(
        format: "mpegts", ext: "ts", validExts: ["ts"], video: ["h264", "hevc"],
        audio: ["aac", "ac3", "eac3", "mp3", "mp2", "dts", "opus"], subtitle: [], attachment: [], picture: [],
        chapters: false, globalKeys: [],
        streamTags: ["language"], videoTags: [], streamDispositions: ["hearing_impaired"], videoDispositions: [])

    /// nil for an extension with no known same-container target. m2ts and mts are not mapped: the muxer writes a plain
    /// 188-byte stream, so those sources take the explicit Matroska fallback with `.unsupportedContainer` as the reason.
    /// A real 192-byte M2TS mode needs its own qualification, not an extension rename.
    static func table(for ext: String) -> ContainerCapabilities? {
        switch ext.lowercased() {
        case "mkv": return .matroska
        case "mp4", "m4v": return .mp4
        case "mov": return .mov
        case "ts": return .mpegts
        default: return nil
        }
    }
}

struct MuxProviderReceipt: Hashable {
    var binarySHA256: String
    var buildConfigSHA256: String
    var policy: String                      // "standard" or "experimental" (-strict -2)
}

/// Muxer probe wrapper (gorav: avformat_query_codec). With a measured provider nil means "no objection";
/// with an unmeasured provider a stream needs an explicit true. A true result proves the muxer accepts the codec id only;
/// it says nothing about tags, dispositions, chapters or attachments, which stay table-proposed and need written-output proof.
typealias MuxCodecProbe = (_ format: String, _ kind: MuxStreamKind, _ codecID: String) -> Bool?

enum MuxLoss: Equatable, CustomStringConvertible {
    case unsupportedContainer(ext: String)
    case stream(index: Int, kind: MuxStreamKind, codecID: String)
    case tag(index: Int, key: String)
    case disposition(index: Int, name: String)
    case chapters(count: Int)
    case globalKey(String)
    case mismatch(String)

    var description: String {
        switch self {
        case .unsupportedContainer(let e): return "source container '\(e)' has no known same-container target"
        case .stream(let i, let k, let c): return "\(k.rawValue) stream #\(i) (\(c))"
        case .tag(let i, let k): return "tag '\(k)' of stream #\(i)"
        case .disposition(let i, let n): return "disposition '\(n)' of stream #\(i)"
        case .chapters(let n): return "\(n) chapters"
        case .globalKey(let k): return "global metadata key '\(k)'"
        case .mismatch(let s): return s
        }
    }
}

/// Invalid input never becomes a plan.
enum MuxInputError: Error, Equatable {
    case noPrimaryVideo
    case multiplePrimaryVideo
    case primaryIsNotVideo(index: Int)
    case negativeIndex(Int)
    case duplicateIndex(Int)
    case missingMapID(index: Int)
    case duplicateMapID(String)
    case primaryVideoCodecMissing
    case invalidTimeBase(index: Int)
    case invalidChapter(position: Int)
    case attachmentWithoutDigest(index: Int)
    case unsupportedOutputVideoCodec(String)
    case noProviderReceiptNoProbe
}

struct MuxPlan: Equatable {
    var format: String
    var ext: String
    var fellBack: Bool
    var fallbackReason: [MuxLoss]           // what the source container could not keep (never empty when fellBack)
    var copiedStreams: [Int]                // every non-primary source stream index, in order: nothing is dropped
    var outputVideoCodec: String            // the primary output codec the written file must carry
    var provider: MuxProviderReceipt?
    var tableMeasuredForProvider: Bool      // false: eligibility came from the provider probe alone; the table is only a proposal
    /// This plan is an eligibility proposal. The encoder must still run the provider's actual preflight and then
    /// call `ContainerMap.verifyWritten` on the written file before reporting success.
    let requiresProviderPreflight = true
    let requiresWrittenOutputProof = true
}

struct MuxRefusal: Error, Equatable, CustomStringConvertible {
    var attempts: [Attempt]
    struct Attempt: Equatable { var format: String; var losses: [MuxLoss] }
    var description: String {
        "no container keeps everything: " + attempts.map { "\($0.format) lacks " + $0.losses.map(\.description).joined(separator: ", ") }.joined(separator: "; ")
    }
}

enum ContainerMap {
    /// Closed first scope: chapter times must be non-negative. A negative origin can be legitimate after a defined
    /// timestamp mapping; none is defined yet, so it is refused explicitly rather than guessed.
    static func validate(_ s: MuxSource, outputVideoCodec: String) throws {
        var seen = Set<Int>()
        var maps = Set<String>()
        for st in s.streams {
            if st.index < 0 { throw MuxInputError.negativeIndex(st.index) }
            if !seen.insert(st.index).inserted { throw MuxInputError.duplicateIndex(st.index) }
            if st.mapID.isEmpty { throw MuxInputError.missingMapID(index: st.index) }
            if !maps.insert(st.mapID).inserted { throw MuxInputError.duplicateMapID(st.mapID) }
            if st.timeBaseNum <= 0 || st.timeBaseDen <= 0 { throw MuxInputError.invalidTimeBase(index: st.index) }
            if st.kind == .attachment && (st.attachmentSHA256 ?? "").isEmpty { throw MuxInputError.attachmentWithoutDigest(index: st.index) }
        }
        let marked = s.streams.filter(\.isSelectedPrimaryVideo)
        guard let p = marked.first else { throw MuxInputError.noPrimaryVideo }
        guard marked.count == 1 else { throw MuxInputError.multiplePrimaryVideo }
        guard p.kind == .video else { throw MuxInputError.primaryIsNotVideo(index: p.index) }
        guard !p.codecID.isEmpty else { throw MuxInputError.primaryVideoCodecMissing }
        guard !outputVideoCodec.isEmpty else { throw MuxInputError.unsupportedOutputVideoCodec(outputVideoCodec) }
        for (i, c) in s.chapters.enumerated() where c.start < 0 || c.end < c.start || c.timeBaseNum <= 0 || c.timeBaseDen <= 0 {
            throw MuxInputError.invalidChapter(position: i)
        }
    }

    /// Everything `caps` cannot keep for `s`. Empty means eligible, not verified.
    static func losses(_ s: MuxSource, _ caps: ContainerCapabilities, outputVideoCodec: String,
                       probe: MuxCodecProbe?, probeIsAuthority: Bool) -> [MuxLoss] {
        var out: [MuxLoss] = []
        func probeOK(_ k: MuxStreamKind, _ c: String) -> Bool {
            let v = probe?(caps.format, k, c)
            return probeIsAuthority ? v == true : v != false
        }
        if !caps.video.contains(outputVideoCodec.lowercased()) || !probeOK(.video, outputVideoCodec.lowercased()) {
            out.append(.stream(index: s.streams.first(where: \.isSelectedPrimaryVideo)?.index ?? 0, kind: .video, codecID: outputVideoCodec))
        }
        for st in s.streams {
            let codec = st.codecID.lowercased()
            let tagKeys: Set<String>, dispKeys: Set<String>
            if st.isSelectedPrimaryVideo {
                tagKeys = caps.videoTags; dispKeys = caps.videoDispositions
            } else {
                let table: Set<String>
                switch st.kind {
                case .audio: table = caps.audio
                case .subtitle: table = caps.subtitle
                case .attachment: table = caps.attachment
                case .attachedPicture: table = caps.picture
                case .video, .data: table = []
                }
                if codec.isEmpty || !table.contains(codec) || !probeOK(st.kind, codec) {
                    out.append(.stream(index: st.index, kind: st.kind, codecID: codec)); continue
                }
                tagKeys = caps.streamTags; dispKeys = caps.streamDispositions
            }
            for k in st.tags.keys.sorted() where !tagKeys.contains(k) { out.append(.tag(index: st.index, key: k)) }
            for d in st.dispositions.sorted() where !dispKeys.contains(d) { out.append(.disposition(index: st.index, name: d)) }
        }
        if !s.chapters.isEmpty && !caps.chapters { out.append(.chapters(count: s.chapters.count)) }
        for k in s.globalMetadata.keys.sorted() where !caps.globalKeys.contains(k) { out.append(.globalKey(k)) }
        return out
    }

    /// Same container when it keeps every stream, tag, disposition, chapter and global key; else Matroska when it does;
    /// else refuse. There is no consent path: no loss is accepted by this planner.
    static func plan(source: MuxSource, outputVideoCodec: String, provider: MuxProviderReceipt?, probe: MuxCodecProbe?) throws -> MuxPlan {
        try validate(source, outputVideoCodec: outputVideoCodec)
        let measured = provider.map { ContainerCapabilities.measuredReceipts.contains($0) } ?? false
        if !measured && probe == nil { throw MuxInputError.noProviderReceiptNoProbe }
        let own = ContainerCapabilities.table(for: source.ext)
        var candidates: [ContainerCapabilities] = []
        if let o = own { candidates.append(o) }
        if own?.format != "matroska" { candidates.append(.matroska) }
        var attempts: [MuxRefusal.Attempt] = []
        var ownLosses: [MuxLoss] = own == nil ? [.unsupportedContainer(ext: source.ext)] : []
        for c in candidates {
            let l = losses(source, c, outputVideoCodec: outputVideoCodec, probe: probe, probeIsAuthority: !measured)
            if l.isEmpty {
                let same = c.format == own?.format
                let ext = same && c.validExts.contains(source.ext) ? source.ext : c.ext
                return MuxPlan(format: c.format, ext: ext, fellBack: !same, fallbackReason: same ? [] : ownLosses,
                               copiedStreams: source.streams.filter { !$0.isSelectedPrimaryVideo }.map(\.index),
                               outputVideoCodec: outputVideoCodec.lowercased(), provider: provider, tableMeasuredForProvider: measured)
            }
            if c.format == own?.format { ownLosses = l }
            attempts.append(.init(format: c.format, losses: l))
        }
        throw MuxRefusal(attempts: attempts)
    }

    /// Compare the written file's read-back inventory with the source and the plan. Non-empty = not a success.
    /// Streams bind by `mapID`, never by position. A missing packet count on either side
    /// is UNKNOWN and fails; there is no waiver. Packet payload equality and time-base drift remain gorav's to prove; inventory alone is not success.
    static func verifyWritten(plan: MuxPlan, source: MuxSource, written: MuxSource) -> [MuxLoss] {
        var out: [MuxLoss] = []
        do { try validate(written, outputVideoCodec: plan.outputVideoCodec) } catch { return [.mismatch("written inventory invalid: \(error)")] }
        let want = source.streams.filter { !$0.isSelectedPrimaryVideo }
        let got = Dictionary(uniqueKeysWithValues: written.streams.filter { !$0.isSelectedPrimaryVideo }.map { ($0.mapID, $0) })
        let planned = Set(plan.copiedStreams)
        for w in want where planned.contains(w.index) {
            guard let g = got[w.mapID] else { out.append(.stream(index: w.index, kind: w.kind, codecID: w.codecID)); continue }
            if w.kind != g.kind || w.codecID.lowercased() != g.codecID.lowercased() {
                out.append(.stream(index: w.index, kind: w.kind, codecID: w.codecID)); continue
            }
            for (k, v) in w.tags where g.tags[k] != v { out.append(.tag(index: w.index, key: k)) }
            for d in w.dispositions where !g.dispositions.contains(d) { out.append(.disposition(index: w.index, name: d)) }
            if w.kind == .attachment && w.attachmentSHA256 != g.attachmentSHA256 { out.append(.mismatch("attachment #\(w.index) bytes differ")) }
            if let a = w.packetCount, let b = g.packetCount { if a != b { out.append(.mismatch("stream #\(w.index) packets \(a) -> \(b)")) } }
            else { out.append(.mismatch("stream #\(w.index) packet count unknown: copy not proven")) }
        }
        if got.count != planned.count { out.append(.mismatch("written file has \(got.count) copied streams, plan has \(planned.count)")) }
        if let wp = source.streams.first(where: \.isSelectedPrimaryVideo), let gp = written.streams.first(where: \.isSelectedPrimaryVideo) {
            if gp.kind != .video || gp.codecID.lowercased() != plan.outputVideoCodec { out.append(.mismatch("primary output codec \(gp.codecID) is not planned \(plan.outputVideoCodec)")) }
            for (k, v) in wp.tags where gp.tags[k] != v { out.append(.tag(index: wp.index, key: k)) }
            for d in wp.dispositions where !gp.dispositions.contains(d) { out.append(.disposition(index: wp.index, name: d)) }
        }
        if source.chapters.count != written.chapters.count || !zip(source.chapters, written.chapters).allSatisfy({ $0.sameInterval($1) }) {
            out.append(.chapters(count: source.chapters.count))
        }
        for (k, v) in source.globalMetadata where written.globalMetadata[k] != v { out.append(.globalKey(k)) }
        if written.ext != plan.ext { out.append(.mismatch("written extension \(written.ext) is not planned \(plan.ext)")) }
        return out
    }
}

// MARK: - StreamInventory.swift

/// Identity of the exact open file that was measured (fstat of the descriptor the probes read through).
/// Read again after the last probe: any difference means the numbers describe another file.
struct SourceIdentity: Equatable {
    var device: UInt64
    var inode: UInt64
    var size: UInt64
    var mtimeNanos: Int64

    /// Refuses when the platform gives no inode: an identity without a file number would not bind anything.
    static func read(fd: Int32) throws -> SourceIdentity {
        var st = stat()
        guard fstat(fd, &st) == 0, st.st_size >= 0 else { throw InventoryRefusal.sourceUnreadable }
        guard st.st_ino != 0 else { throw InventoryRefusal.identityUnavailable }
        #if canImport(Glibc)
        let ns = Int64(st.st_mtim.tv_sec) &* 1_000_000_000 &+ Int64(st.st_mtim.tv_nsec)
        #else
        let ns = Int64(st.st_mtimespec.tv_sec) &* 1_000_000_000 &+ Int64(st.st_mtimespec.tv_nsec)
        #endif
        return SourceIdentity(device: UInt64(bitPattern: Int64(st.st_dev)), inode: UInt64(st.st_ino), size: UInt64(st.st_size), mtimeNanos: ns)
    }
}

/// Every way the measurement can refuse. None is downgraded to a default value.
enum InventoryRefusal: Error, Equatable {
    case sourceUnreadable
    case identityUnavailable                    // no inode: nothing to bind the measurement to
    case sourceChanged                          // identity before probes != identity after
    case fdSemanticsUnproven                    // /dev/fd/N offset sharing is not proven on this platform (macOS: NOT_RUN): typed unsupported
    case fdCursorUnavailable                    // the retained fd cannot report or restore its read offset (not seekable)
    case shortRead(stream: Int, packetEnd: UInt64, fileSize: UInt64)   // a packet reaches past the end of the file
    case unknownPacketByteCount(stream: Int)    // a packet without a size
    case malformedPacket(stream: Int)           // a field is present but not a number
    case arithmeticOverflow(stream: Int)        // a sum or product would wrap
    case unknownTimeBase(stream: Int)
    case streamsWithoutPackets(stream: Int)
    case unwitnessedDataStream(stream: Int)     // zero-packet data stream without the chapter-track witness
    case packetCap(limit: Int)                  // more packets than the bounded memory allows
    case outputTooLarge(limit: Int)             // a probe wrote more bytes than allowed
    case probeFailed(status: Int32)
    case probeOutputInvalid(String)
    case probeUnavailable                      // no usable ffprobe (vendored pending, then homebrew/usr-local): typed, never a guessed path
    case deadlineExceeded                       // the ONE monotonic budget of the whole measurement
    case cancelled
    case onMainThread
    case attachmentDigestMissing(stream: Int)
    case payloadProofUnavailable(stream: Int)
    case unsupportedCopy(stream: Int, kind: MuxStreamKind, codecID: String)
}

/// One stream with every number MEASURED from packets; no optional means no guess.
struct MeasuredStream: Equatable {
    var stream: MuxStream
    var payloadBytes: UInt64
    var firstPTS: Int64?
    var lastPTS: Int64?
    var keyPackets: Int
    var untimedPackets: Int
    /// SHA-256 over the stream's packet payloads in packet order, computed by the provider (ffmpeg streamhash on the copied
    /// packets). nil = not measured; `compareCopies` then refuses to call the copy proven.
    var payloadSHA256: String? = nil
    /// Per-packet pts and dts in the stream's own time base, packet order. Int64.min = absent. Kept only for copied streams.
    var ptsList: [Int64]? = nil
    var dtsList: [Int64]? = nil
    /// Container-declared start and codec priming of this stream (ffprobe start_pts, initial_padding). Compared, never assumed.
    var startPTS: Int64? = nil
    var initialPadding: Int? = nil
    /// ffprobe color_transfer, verbatim, video streams only.
    var colorTransferTag: String? = nil
}

/// A tag the muxer writes itself. Original key spelling and value are kept; nothing is dropped unseen.
struct DerivedTag: Equatable { var originalKey: String; var value: String }

struct StreamInventory: Equatable {
    var identity: SourceIdentity
    var ext: String
    var streams: [MeasuredStream]
    var chapters: [MuxChapter]
    var globalMetadata: [String: String]
    /// Tags the muxer writes itself, per stream index ("g" for the file), key = lowercased key. Qualification (research
    /// direction, architect 2026-11-25 14:16): a key NAME alone does not make a value worthless. ENCODER may be re-stamped by
    /// the muxer; DURATION, BPS and the NUMBER_OF_* counters must be recomputed from the real output and are checked against
    /// it (`derivedTagReport`). Kept here, not in `MuxStream.tags`.
    var derivedTags: [String: [String: DerivedTag]] = [:]
    /// The ONE zero-packet data stream allowed per mov/mp4 file, and only with a full witness: codec bin_data with tag 'text', the
    /// file's chapters present, nb_frames == chapter count, time base == chapter time base, duration_ts == last chapter end. Any
    /// other zero-packet data stream is refused (unwitnessedDataStream). The track's own samples are not hashed: chapter titles
    /// and times are the chapters list; that residual is stated, not hidden.
    var chapterTrackIndexes: [Int] = []
    /// ffprobe format_name of the source ("matroska,webm", "mov,mp4,m4a,3gp,3g2,mj2", "mpegts"). Binds framing and chapter-track rules.
    var formatName: String = ""
    static let derivedTagKeys: Set<String> = ["duration", "encoder", "bps", "number_of_frames", "number_of_bytes",
                                              "_statistics_writing_app", "_statistics_writing_date_utc", "_statistics_tags"]

    var isTS: Bool { formatName.contains("mpegts") }

    var muxSource: MuxSource {
        MuxSource(ext: ext, streams: streams.map(\.stream), chapters: chapters, globalMetadata: globalMetadata)
    }

    // MARK: bounded packet accumulation (pure, fed line by line)

    struct PacketTotals {
        var n = 0, keys = 0, untimed = 0
        var bytes: UInt64 = 0
        var first: Int64?, last: Int64?
        var pts: [Int64] = [], dts: [Int64] = []
    }

    /// Line-fed accumulator: memory is per-stream counters plus per-packet timestamps of KEPT streams only, under `maxStoredPackets`.
    struct PacketAccumulator {
        var totals: [Int: PacketTotals] = [:]
        var stored = 0
        let fileSize: UInt64
        let keepTimesFor: Set<Int>
        let maxStoredPackets: Int
        init(fileSize: UInt64, keepTimesFor: Set<Int>, maxStoredPackets: Int = 5_000_000) {
            self.fileSize = fileSize; self.keepTimesFor = keepTimesFor; self.maxStoredPackets = maxStoredPackets
        }
        /// One ffprobe compact packet line: key=value|key=value ... (ffprobe orders fields itself; nothing is positional).
        mutating func feed<S: StringProtocol>(_ line: S) throws {
            if line.isEmpty { return }
            var si: Int?, size: UInt64?, pos: UInt64?, pts: Int64?, dts: Int64?, flags = ""
            var sizeBad = false, otherBad = false
            for kv in line.split(separator: "|") {
                guard let eq = kv.firstIndex(of: "=") else { continue }
                let k = kv[kv.startIndex..<eq], v = kv[kv.index(after: eq)...]
                switch k {
                case "stream_index": si = Int(v)
                case "size": size = UInt64(v); sizeBad = size == nil
                case "pos": if v != "N/A" { pos = UInt64(v); if pos == nil { otherBad = true } }
                case "pts": if v != "N/A" { pts = Int64(v); if pts == nil { otherBad = true } }
                case "dts": if v != "N/A" { dts = Int64(v); if dts == nil { otherBad = true } }
                case "flags": flags = String(v)
                default: break
                }
            }
            guard let stream = si else { throw InventoryRefusal.probeOutputInvalid("packet line without stream_index") }
            guard let sz = size, !sizeBad else { throw InventoryRefusal.unknownPacketByteCount(stream: stream) }
            if otherBad { throw InventoryRefusal.malformedPacket(stream: stream) }
            if let p = pos {
                let (end, o) = p.addingReportingOverflow(sz)
                if o { throw InventoryRefusal.arithmeticOverflow(stream: stream) }
                if end > fileSize { throw InventoryRefusal.shortRead(stream: stream, packetEnd: end, fileSize: fileSize) }
            }
            var a = totals[stream] ?? PacketTotals()
            let (nb, ob) = a.bytes.addingReportingOverflow(sz)
            if ob { throw InventoryRefusal.arithmeticOverflow(stream: stream) }
            a.bytes = nb; a.n += 1
            if flags.contains("K") { a.keys += 1 }
            if let t = pts ?? dts { a.first = Swift.min(a.first ?? t, t); a.last = Swift.max(a.last ?? t, t) } else { a.untimed += 1 }
            if keepTimesFor.contains(stream) {
                if stored >= maxStoredPackets { throw InventoryRefusal.packetCap(limit: maxStoredPackets) }
                stored += 1
                a.pts.append(pts ?? Int64.min); a.dts.append(dts ?? Int64.min)
            }
            totals[stream] = a
        }
    }

    // MARK: building (pure)

    static func build(streamsJSON: Data, packets: PacketAccumulator, ext: String, identity: SourceIdentity, primaryVideoIndex: Int?,
                      attachmentDigest: (Int) throws -> String?) throws -> StreamInventory {
        guard let root = (try? JSONSerialization.jsonObject(with: streamsJSON)) as? [String: Any],
              let raw = root["streams"] as? [[String: Any]] else { throw InventoryRefusal.probeOutputInvalid("no streams array") }
        var out: [MeasuredStream] = []
        var derived: [String: [String: DerivedTag]] = [:]
        var chapterTracks: [Int] = []
        let hasChapters = !((root["chapters"] as? [[String: Any]]) ?? []).isEmpty
        for s in raw {
            guard let idx = s["index"] as? Int else { throw InventoryRefusal.probeOutputInvalid("stream without index") }
            let kind = Self.kind(of: s)
            let tb = (s["time_base"] as? String ?? "").split(separator: "/").compactMap { Int($0) }
            guard tb.count == 2, tb[0] > 0, tb[1] > 0 else { throw InventoryRefusal.unknownTimeBase(stream: idx) }
            var disp = Set<String>()
            for (k, v) in (s["disposition"] as? [String: Any]) ?? [:] where (v as? Int) == 1 { disp.insert(k) }
            var tags: [String: String] = [:]
            for (k, v) in (s["tags"] as? [String: Any]) ?? [:] {
                guard let v = v as? String else { continue }
                if derivedTagKeys.contains(k.lowercased()) { derived[String(idx), default: [:]][k.lowercased()] = DerivedTag(originalKey: k, value: v) }
                else { tags[k.lowercased()] = v }
            }
            let a = packets.totals[idx]
            var digest: String?
            if kind == .attachment { digest = try attachmentDigest(idx); if (digest ?? "").isEmpty { throw InventoryRefusal.attachmentDigestMissing(stream: idx) } }
            if kind != .attachment && (a?.n ?? 0) == 0 {
                if kind == .data {
                    let chs = (root["chapters"] as? [[String: Any]]) ?? []
                    let fmt = ((root["format"] as? [String: Any])?["format_name"] as? String) ?? ""
                    let lastEnd = (chs.last?["end"] as? NSNumber)?.int64Value
                    let ctb = (chs.last?["time_base"] as? String) ?? ""
                    let ok = fmt.contains("mov") && hasChapters && chapterTracks.isEmpty
                        && (s["codec_name"] as? String) == "bin_data" && (s["codec_tag_string"] as? String) == "text"
                        && Int(s["nb_frames"] as? String ?? "") == chs.count
                        && (s["time_base"] as? String) == ctb && (s["duration_ts"] as? NSNumber)?.int64Value == lastEnd
                    if ok { chapterTracks.append(idx); continue }
                    throw InventoryRefusal.unwitnessedDataStream(stream: idx)
                }
                // throw InventoryRefusal.streamsWithoutPackets(stream: idx)
                // A subtitle, audio or second video track with no packets is a real, measured state (an unused forced-subtitle track, an empty commentary
                // track, a cut with no subtitle event): it is kept with 0 packets and 0 bytes, copied as an empty track, and proven by the same packet count,
                // byte total and payload hash on both sides. Only data streams keep the chapter-track witness rule above.
            }
            let ms = MuxStream(index: idx, kind: kind, codecID: (s["codec_name"] as? String ?? "").lowercased(), timeBaseNum: tb[0], timeBaseDen: tb[1],
                               dispositions: disp, tags: tags, attachmentSHA256: digest, packetCount: a?.n ?? 0, isSelectedPrimaryVideo: idx == primaryVideoIndex)
            var m = MeasuredStream(stream: ms, payloadBytes: a?.bytes ?? 0, firstPTS: a?.first, lastPTS: a?.last, keyPackets: a?.keys ?? 0, untimedPackets: a?.untimed ?? 0)
            if packets.keepTimesFor.contains(idx) { m.ptsList = a?.pts ?? []; m.dtsList = a?.dts ?? [] }
            m.startPTS = (s["start_pts"] as? NSNumber)?.int64Value; m.initialPadding = s["initial_padding"] as? Int
            if kind == .video { m.colorTransferTag = s["color_transfer"] as? String }
            out.append(m)
        }
        var chapters: [MuxChapter] = []
        for c in (root["chapters"] as? [[String: Any]]) ?? [] {
            let tb = (c["time_base"] as? String ?? "").split(separator: "/").compactMap { Int($0) }
            guard tb.count == 2, let st = (c["start"] as? NSNumber)?.int64Value, let en = (c["end"] as? NSNumber)?.int64Value else {
                throw InventoryRefusal.probeOutputInvalid("chapter") }
            chapters.append(MuxChapter(start: st, end: en, timeBaseNum: tb[0], timeBaseDen: tb[1], title: ((c["tags"] as? [String: Any])?["title"]) as? String))
        }
        var g: [String: String] = [:]
        for (k, v) in ((root["format"] as? [String: Any])?["tags"] as? [String: Any]) ?? [:] {
            guard let v = v as? String else { continue }
            if derivedTagKeys.contains(k.lowercased()) { derived["g", default: [:]][k.lowercased()] = DerivedTag(originalKey: k, value: v) } else { g[k.lowercased()] = v }
        }
        return StreamInventory(identity: identity, ext: ext, streams: out, chapters: chapters, globalMetadata: g, derivedTags: derived, chapterTrackIndexes: chapterTracks,
                               formatName: ((root["format"] as? [String: Any])?["format_name"] as? String) ?? "")
    }

    /// Convenience for tests and small inputs: the same accumulator, fed from whole text.
    static func parse(streamsJSON: Data, packetsCSV: String, ext: String, identity: SourceIdentity, primaryVideoIndex: Int?,
                      attachmentDigest: (Int) throws -> String?) throws -> StreamInventory {
        guard let root = (try? JSONSerialization.jsonObject(with: streamsJSON)) as? [String: Any], let raw = root["streams"] as? [[String: Any]] else {
            throw InventoryRefusal.probeOutputInvalid("no streams array") }
        let keep = Set(raw.compactMap { $0["index"] as? Int })     // all streams: the primary video timeline is checked too
        var acc = PacketAccumulator(fileSize: identity.size, keepTimesFor: keep)
        for line in packetsCSV.split(whereSeparator: \.isNewline) { try acc.feed(line) }
        return try build(streamsJSON: streamsJSON, packets: acc, ext: ext, identity: identity, primaryVideoIndex: primaryVideoIndex, attachmentDigest: attachmentDigest)
    }

    private static func kind(of s: [String: Any]) -> MuxStreamKind {
        if (s["disposition"] as? [String: Any])?["attached_pic"] as? Int == 1 { return .attachedPicture }
        switch s["codec_type"] as? String {
        case "video": return .video
        case "audio": return .audio
        case "subtitle": return .subtitle
        case "attachment": return .attachment
        default: return .data
        }
    }

    /// One `streamhash` line: "<output index>,<type>,SHA256=<64 lowercase hex>". Provider output that does not match exactly, repeats
    /// an index or names an unknown one is a controlled refusal, never a trap or a partial hash set.
    static func acceptStreamHash(line l: String, copied: [Int], into hashes: inout [Int: String]) throws {
        let f = l.split(separator: ",", maxSplits: 2).map(String.init)
        guard f.count == 3, let k = Int(f[0]), k >= 0, k < copied.count, f[2].hasPrefix("SHA256=") else { throw InventoryRefusal.probeOutputInvalid("streamhash line") }
        let h = String(f[2].dropFirst(7))
        guard h.utf8.count == 64, h.utf8.allSatisfy({ ($0 >= 48 && $0 <= 57) || ($0 >= 97 && $0 <= 102) }) else { throw InventoryRefusal.probeOutputInvalid("streamhash value") }
        if hashes[copied[k]] != nil { throw InventoryRefusal.probeOutputInvalid("streamhash duplicate index") }
        hashes[copied[k]] = h
    }

    // MARK: copy proof (pure)

    /// For every copied stream the written file must carry the same packets: count, payload bytes (with the one measured framing
    /// case), the provider's payload SHA-256, and the pts/dts of EVERY packet in order relative to the stream's first packet,
    /// to one tick of the coarser time base. Equal counts, bytes and span alone prove nothing. Anything missing is "not proven".
    /// Result of a copy proof. `proven` carries evidence notes (deviations inside the bound) that a caller reports but never
    /// mistakes for extra problems; `notProven` carries every reason. A consumer must switch on this, not on an empty array.
    enum CopyProofStatus: Equatable { case proven(notes: [String]); case notProven(issues: [String]) }

    /// Cross-stream timeline identity (every stream shifted by the same rational amount, chapters shifted with them) is NOT decided
    /// here: this proof allows no shift at all, per stream, so a common shift surfaces as unsupportedTimestamp on every stream.
    /// The BUILD adapter must not turn that into success by applying its own offset.
    static func copyProof(source: StreamInventory, written: StreamInventory, planned: [Int], mapping: [Int: Int], primary: (Int, Int)? = nil) -> CopyProofStatus {
        let all = compareCopiesRaw(source: source, written: written, planned: planned, mapping: mapping, primary: primary)
        let issues = all.filter { !$0.hasPrefix("note ") }
        return issues.isEmpty ? .proven(notes: all.filter { $0.hasPrefix("note ") }) : .notProven(issues: issues)
    }

    /// Issues only (notes excluded). Empty means every check passed.
    static func compareCopies(source: StreamInventory, written: StreamInventory, planned: [Int], mapping: [Int: Int], primary: (Int, Int)? = nil) -> [String] {
        compareCopiesRaw(source: source, written: written, planned: planned, mapping: mapping, primary: primary).filter { !$0.hasPrefix("note ") }
    }

    static func compareCopiesRaw(source: StreamInventory, written: StreamInventory, planned: [Int], mapping: [Int: Int], primary: (Int, Int)? = nil) -> [String] {
        var issues: [String] = []
        let known = Set(source.streams.map(\.stream.index))
        for p in planned where !known.contains(p) { issues.append("planned stream #\(p) is not in the source inventory") }
        if Set(planned).count != planned.count { issues.append("planned list has duplicates") }
        // Explicit source index -> written index. A planned stream without a mapping entry, or whose written index is absent, is an issue.
        let wByIndex = Dictionary(uniqueKeysWithValues: written.streams.map { ($0.stream.index, $0) })
        if Set(mapping.values).count != mapping.count { issues.append("mapping is not one-to-one") }
        for s in source.streams where planned.contains(s.stream.index) {
            let i = s.stream.index
            guard let wi = mapping[i] else { issues.append("stream #\(i): no output mapping given"); continue }
            guard let w = wByIndex[wi], w.stream.kind == s.stream.kind, w.stream.codecID == s.stream.codecID else { issues.append("stream #\(i): not in written file as output stream #\(wi) of the same kind and codec"); continue }
            if s.stream.kind == .attachment { continue }
            if s.stream.packetCount != w.stream.packetCount { issues.append("stream #\(i): packets \(s.stream.packetCount ?? -1) -> \(w.stream.packetCount ?? -1)") }
            // Framing: an AAC stream in MPEG-TS is ADTS-framed, elsewhere raw. When the framing differs the byte totals cannot
            // match, and the proof is the canonical payload hash (both sides read through aac_adtstoasc, which parses and removes
            // the 7 or 9 byte header and fails on a stream that is not ADTS). No byte arithmetic is accepted in its place.
            let framingDiffers = s.stream.codecID == "aac" && source.isTS != written.isTS
            if !framingDiffers && s.payloadBytes != w.payloadBytes { issues.append("stream #\(i): payload bytes \(s.payloadBytes) -> \(w.payloadBytes)") }
            if s.untimedPackets != w.untimedPackets { issues.append("stream #\(i): untimed packets \(s.untimedPackets) -> \(w.untimedPackets)") }
            guard let sh = s.payloadSHA256, let wh = w.payloadSHA256 else { issues.append("stream #\(i): payload hash not measured, copy not proven"); continue }
            if sh != wh { issues.append("stream #\(i): payload hash differs") }
            issues += timelineIssues(s, w, label: "stream #\(i)")
        }
        if let (ps, pw) = primary {
            if let sv = source.streams.first(where: { $0.stream.index == ps }), let wv = written.streams.first(where: { $0.stream.index == pw }), wv.stream.kind == .video {
                issues += primaryVideoIssues(sv, wv, label: "primary video #\(ps) -> #\(pw)")
            } else { issues.append("primary video #\(ps) -> #\(pw): not in written file") }
        }
        return issues
    }

    /// av_rescale_q with AV_ROUND_NEAR_INF: round(a * (bn/bd) / (cn/cd)) as exact integers; nil when it does not fit.
    static func rescale(_ a: Int64, from: (n: Int64, d: Int64), to: (n: Int64, d: Int64)) -> Int64? {
        let (m, o1) = from.n.multipliedReportingOverflow(by: to.d), (den, o2) = from.d.multipliedReportingOverflow(by: to.n)
        guard !o1, !o2, m > 0, den > 0 else { return nil }
        let mag = a.magnitude, d = UInt64(den)
        let (hi, lo) = mag.multipliedFullWidth(by: UInt64(m))
        let (lo2, c) = lo.addingReportingOverflow(d / 2)
        let hi2 = hi &+ (c ? 1 : 0)
        guard hi2 < d else { return nil }
        let q = d.dividingFullWidth((high: hi2, low: lo2)).quotient
        guard q <= UInt64(Int64.max) else { return nil }
        return a < 0 ? -Int64(q) : Int64(q)
    }

    /// Timeline model of a stream copy, measured on ffmpeg 4.4.2. For EVERY packet, in order, the written timestamp must equal the
    /// source timestamp rescaled to the written time base (exact integer rounding) within ONE tick of the coarser of the two time
    /// bases (a 1/1000 source quantizes to 0.5 ms; the mov muxer re-derives audio timestamps from sample durations). There is NO
    /// constant-offset allowance: a shifted timeline (muxer delay, start-at-zero normalization) is `offsetTicks` and refused as
    /// unsupportedTimestamp, because a per-stream shift breaks A/V/sub/chapter sync and video PTS must equal source PTS.
    /// Absent (Int64.min) must be absent on both sides. Returns the first packet outside the bound, the offset of the first timed
    /// packet in written ticks when it is outside the bound, and the largest deviation seen as evidence.
    static func copyTimestampModel(_ a: [Int64], _ sa: MuxStream, _ b: [Int64], _ sb: MuxStream, sourceAbsentIsDerived: Bool = false) -> (badPacket: Int?, offsetTicks: Int64?, maxDeviation: Int64) {
        let (sn, sd, wn, wd) = (Int64(sa.timeBaseNum), Int64(sa.timeBaseDen), Int64(sb.timeBaseNum), Int64(sb.timeBaseDen))
        let (t1, o1) = sn.multipliedReportingOverflow(by: wd), (t2, o2) = wn.multipliedReportingOverflow(by: sd)
        let (unit, o3) = sd.multipliedReportingOverflow(by: wn)
        if o1 || o2 || o3 || unit <= 0 { return (0, nil, 0) }
        let tolNum = Swift.max(t1, t2)
        let tol = tolNum / unit + (tolNum % unit == 0 ? 0 : 1)          // one coarser tick, in written ticks, rounded up
        var maxDev: Int64 = 0, firstDelta: Int64?
        for k in 0..<a.count {
            // Source dts absent on this packet and written dts present: allowed only for dts (the muxer derives it); its validity is checked separately.
            if sourceAbsentIsDerived && a[k] == Int64.min && b[k] != Int64.min { continue }
            if (a[k] == Int64.min) != (b[k] == Int64.min) { return (k, firstDelta, maxDev) }
            if a[k] == Int64.min { continue }
            guard let r = rescale(a[k], from: (sn, sd), to: (wn, wd)) else { return (k, firstDelta, maxDev) }
            let (d, o) = b[k].subtractingReportingOverflow(r)
            if o { return (k, firstDelta, maxDev) }
            if firstDelta == nil { firstDelta = d }
            if d.magnitude > UInt64(tol) { return (k, firstDelta, maxDev) }
            maxDev = Swift.max(maxDev, Int64(d.magnitude))
        }
        return (nil, nil, maxDev)
    }

    /// Output decode-order validity: dts present on every packet when required, non-decreasing in packet order, never after its pts.
    static func writtenDTSValidity(_ wp: [Int64], _ wd: [Int64], label: String, required: Bool) -> [String] {
        var prev = Int64.min
        for k in 0..<wd.count {
            if wd[k] == Int64.min { if required { return ["\(label): written dts of packet \(k) is absent"] }; continue }
            if wd[k] < prev { return ["\(label): written dts of packet \(k) goes backwards"] }
            if wp[k] != Int64.min && wd[k] > wp[k] { return ["\(label): written dts of packet \(k) is after its pts"] }
            prev = wd[k]
        }
        return []
    }

    /// The re-encoded primary video. Packet order is decode order and the B-frame structure legitimately changes, so packets are NOT
    /// paired by index. Timestamp-sequence proof (not decoded-frame identity, which needs separate evidence; valid while the backend writes one packet per frame): the presentation-order pts: the sorted pts of source and written must match one for
    /// one within one coarser tick (same frames at the same times, none added or dropped), and the written dts must be a valid
    /// decode order (present, non-decreasing, never after its pts). Source dts is not compared.
    /// Public pure boundary, fail-closed: non-positive timebases, overflow or an unrepresentable tolerance all return an issue string.
    static func startPTSIssue(_ a: Int64, _ b: Int64, from s: MuxStream, to w: MuxStream) -> String? {
        let (sn, sd, wn, wd) = (Int64(s.timeBaseNum), Int64(s.timeBaseDen), Int64(w.timeBaseNum), Int64(w.timeBaseDen))
        guard sn > 0, sd > 0, wn > 0, wd > 0 else { return "cannot be checked: non-positive timebase" }
        let (t1, o1) = sn.multipliedReportingOverflow(by: wd), (t2, o2) = wn.multipliedReportingOverflow(by: sd)
        let (unit, o3) = sd.multipliedReportingOverflow(by: wn)
        guard !o1, !o2, !o3, unit > 0 else { return "cannot be checked: timebase arithmetic overflows" }
        let tol = Swift.max(t1, t2) / unit + 1
        guard let r = rescale(a, from: (sn, sd), to: (wn, wd)) else { return "cannot be checked: rescale overflows" }
        let (d, o) = b.subtractingReportingOverflow(r)
        if o { return "differs (difference overflows)" }
        return d.magnitude > UInt64(tol) ? "differs" : nil
    }

    static func primaryVideoIssues(_ s: MeasuredStream, _ w: MeasuredStream, label: String) -> [String] {
        guard let sp = s.ptsList, let wp = w.ptsList, let wd = w.dtsList else { return ["\(label): per-packet timestamps not measured, timeline not proven"] }
        if sp.contains(Int64.min) || wp.contains(Int64.min) { return ["\(label): a video packet has no pts"] }
        if sp.count != wp.count { return ["\(label): frame count \(sp.count) -> \(wp.count)"] }
        var issues: [String] = []
        let ss = sp.sorted(), ws = wp.sorted()
        let m = copyTimestampModel(ss, s.stream, ws, w.stream)
        if let bad = m.badPacket {
            if ss.contains(where: { $0 < 0 }) { issues.append("\(label): negativeSourcePTS: presentation frame \(bad) is outside the bound (no clamp)") }
            else if let off = m.offsetTicks, bad == 0 { issues.append("\(label): unsupportedTimestamp: video pts shifted by \(off) ticks of \(w.stream.timeBaseNum)/\(w.stream.timeBaseDen) at the first frame; video PTS must equal the source PTS") }
            else { issues.append("\(label): presentation frame \(bad) pts is outside the bound (rescaled source, one coarser tick)") }
        } else if m.maxDeviation > 0 { issues.append("note \(label): max presentation pts deviation \(m.maxDeviation) ticks, inside one coarser tick") }
        issues += writtenDTSValidity(wp, wd, label: label, required: true)
        return issues
    }

    /// Timeline checks shared by copied streams and the replaced primary video (whose written video PTS must equal source PTS).
    static func timelineIssues(_ s: MeasuredStream, _ w: MeasuredStream, label: String) -> [String] {
        var issues: [String] = []
        guard let sp = s.ptsList, let sd = s.dtsList, let wp = w.ptsList, let wd = w.dtsList else { return ["\(label): per-packet timestamps not measured, timeline not proven"] }
        if sp.count != wp.count || sd.count != wd.count { return ["\(label): timestamp list length differs"] }
        // Negative source PTS is never clamped: it is compared like any other value, and a muxer that cannot carry it shows up as a
        // packet outside the bound, reported as negativeSourcePTS.
        let negative = sp.contains { $0 != Int64.min && $0 < 0 }
        // pts: exact per packet. dts: every packet the source HAS a dts for keeps the same bound; packets without one are not
        // compared (matroska gives none for the first packets) and the written dts is checked for validity separately.
        let sourceDTSPartial = sd.contains { $0 == Int64.min }
        var series = [("pts", sp, wp, false), ("dts", sd, wd, sourceDTSPartial)]
        if !sd.contains(where: { $0 != Int64.min }) { series.removeLast() }          // no source dts at all: nothing to compare
        for (name, a, b, derived) in series {
            let m = copyTimestampModel(a, s.stream, b, w.stream, sourceAbsentIsDerived: derived)
            if let bad = m.badPacket {
                if negative && name == "pts" { issues.append("\(label): negativeSourcePTS: packet \(bad) is outside the bound and the source has negative PTS (no clamp, no support in this container)") }
                else if let off = m.offsetTicks, bad == (a.firstIndex(where: { $0 != Int64.min }) ?? -1) {
                    issues.append("\(label): unsupportedTimestamp: \(name) shifted by \(off) ticks of \(w.stream.timeBaseNum)/\(w.stream.timeBaseDen) at the first packet; the timeline must be written unshifted")
                } else { issues.append("\(label): \(name) of packet \(bad) is outside the bound (rescaled source, one coarser tick)") }
            } else if m.maxDeviation > 0 { issues.append("note \(label): max \(name) deviation \(m.maxDeviation) ticks from the rescaled source, inside one coarser tick") }
        }
        issues += writtenDTSValidity(wp, wd, label: label, required: sourceDTSPartial || !sd.contains { $0 != Int64.min })
        if (s.initialPadding ?? 0) != (w.initialPadding ?? 0) { issues.append("\(label): initial_padding \(s.initialPadding ?? 0) -> \(w.initialPadding ?? 0)") }
        if let a = s.startPTS, let b = w.startPTS {
            if let bad = startPTSIssue(a, b, from: s.stream, to: w.stream) { issues.append("\(label): start_pts \(a) -> \(b) \(bad)") }
        } else if (s.startPTS == nil) != (w.startPTS == nil) { issues.append("\(label): start_pts present on one side only") }
        return issues
    }

    /// Derived tags are expected to be regenerated by the muxer. Reported for every key; a regenerated NUMBER_OF_FRAMES or
    /// NUMBER_OF_BYTES must equal what the written file actually measures, otherwise it is an issue.
    static func derivedTagReport(source: StreamInventory, written: StreamInventory) -> [String] {
        var lines: [String] = []
        for (scope, tags) in source.derivedTags.sorted(by: { $0.key < $1.key }) {
            for (k, t) in tags.sorted(by: { $0.key < $1.key }) {
                let w = written.derivedTags[scope]?[k]?.value
                lines.append("expected-regenerated \(scope == "g" ? "file" : "stream #\(scope)") \(t.originalKey): source=\(t.value) written=\(w ?? "absent")")
            }
        }
        for m in written.streams {
            let tags = written.derivedTags[String(m.stream.index)] ?? [:]
            if let f = tags["number_of_frames"]?.value, f != String(m.stream.packetCount ?? -1) { lines.append("ISSUE stream #\(m.stream.index) NUMBER_OF_FRAMES \(f) != measured \(m.stream.packetCount ?? -1)") }
            if let b = tags["number_of_bytes"]?.value, b != String(m.payloadBytes) { lines.append("ISSUE stream #\(m.stream.index) NUMBER_OF_BYTES \(b) != measured \(m.payloadBytes)") }
        }
        return lines
    }
}

// MARK: probing (off the main thread, one monotonic deadline, process group, bounded output)

final class InventoryCancel: @unchecked Sendable {
    private let lock = NSLock(); private var flag = false
    var isCancelled: Bool { lock.lock(); defer { lock.unlock() }; return flag }
    func cancel() { lock.lock(); flag = true; lock.unlock() }
}

/// The single time budget of one measurement. Monotonic (system uptime), never wall clock.
struct InventoryBudget {
    let endNanos: UInt64
    init(seconds: TimeInterval) { endNanos = DispatchTime.now().uptimeNanoseconds &+ UInt64(Swift.max(0, seconds) * 1e9) }
    var remaining: TimeInterval { let n = DispatchTime.now().uptimeNanoseconds; return n >= endNanos ? 0 : Double(endNanos - n) / 1e9 }
    var expired: Bool { DispatchTime.now().uptimeNanoseconds >= endNanos }
}

enum StreamInventoryProbe {
    static let maxProbeOutputBytes = 8 << 30      // total stdout of one probe; packet lines of a 90 GB film stay far below
    static let maxJSONBytes = 16 << 20
    static let maxLineBytes = 1 << 20

    /// Runs `executable` in its own process group with stdout read live in this thread: no reader thread, no unbounded Data.
    /// `childFD` (optional) is handed to the child as descriptor 3 so the probe reads the SAME open file that was fstat'ed.
    /// On deadline, cancel or output cap the whole group is SIGKILLed and the pipe closed, so no descendant can hold us.
    /// The posix_spawn handle types differ by platform: on Darwin they are opaque NULLABLE handles (no zero-argument initializer: `posix_spawn_file_actions_t()` does not
    /// exist there), on Glibc they are structs with a zero initializer. The `_init` calls below then fill them on both.
    #if canImport(Darwin)
    typealias SpawnFileActions = posix_spawn_file_actions_t?
    typealias SpawnAttr = posix_spawnattr_t?
    static func emptyFileActions() -> SpawnFileActions { nil }
    static func emptyAttr() -> SpawnAttr { nil }
    #else
    typealias SpawnFileActions = posix_spawn_file_actions_t
    typealias SpawnAttr = posix_spawnattr_t
    static func emptyFileActions() -> SpawnFileActions { posix_spawn_file_actions_t() }
    static func emptyAttr() -> SpawnAttr { posix_spawnattr_t() }
    #endif
    /// The four spawn-handle primitives. The default is the real libc calls; a test passes failing initializers to prove the cleanup (a seam, not a shim: the product path is unchanged).
    struct SpawnPrimitives {
        var initFileActions: (inout SpawnFileActions) -> Int32 = { posix_spawn_file_actions_init(&$0) }
        var initAttr: (inout SpawnAttr) -> Int32 = { posix_spawnattr_init(&$0) }
        var destroyFileActions: (inout SpawnFileActions) -> Void = { _ = posix_spawn_file_actions_destroy(&$0) }
        var destroyAttr: (inout SpawnAttr) -> Void = { _ = posix_spawnattr_destroy(&$0) }
        static let real = SpawnPrimitives()
    }

    static func run(executable: URL, args: [String], childFD: Int32?, budget: InventoryBudget, cancel: InventoryCancel,
                    maxBytes: Int, mergeStderr: Bool = false, spawn prim: SpawnPrimitives = .real,
                    onChunk: (UnsafeBufferPointer<UInt8>) throws -> Void) throws {
        if Thread.isMainThread { throw InventoryRefusal.onMainThread }
        if cancel.isCancelled { throw InventoryRefusal.cancelled }
        if budget.expired { throw InventoryRefusal.deadlineExceeded }
        if let c = childFD { _ = lseek(c, 0, SEEK_SET) }   // /dev/fd/N may share the offset (macOS): every child starts at 0
        var fds: [Int32] = [0, 0]
        guard pipe(&fds) == 0 else { throw InventoryRefusal.probeFailed(status: -1) }
        let rd = fds[0], wr = fds[1]
        _ = fcntl(rd, F_SETFD, FD_CLOEXEC); _ = fcntl(wr, F_SETFD, FD_CLOEXEC)
        // Each init is checked. A handle is destroyed only if ITS init succeeded (never an uninitialized one), and every failed init closes both pipe ends.
        var fa = emptyFileActions()
        let faRC = prim.initFileActions(&fa)
        guard faRC == 0 else { close(rd); close(wr); throw InventoryRefusal.probeFailed(status: faRC) }
        defer { prim.destroyFileActions(&fa) }
        var attr = emptyAttr()
        let attrRC = prim.initAttr(&attr)
        guard attrRC == 0 else { close(rd); close(wr); throw InventoryRefusal.probeFailed(status: attrRC) }
        defer { prim.destroyAttr(&attr) }
        posix_spawn_file_actions_adddup2(&fa, wr, 1)
        if mergeStderr { posix_spawn_file_actions_adddup2(&fa, wr, 2) } else { posix_spawn_file_actions_addopen(&fa, 2, "/dev/null", O_WRONLY, 0) }
        var moved: Int32 = -1
        if let c = childFD {
            moved = fcntl(c, F_DUPFD_CLOEXEC, 10)            // keep the parent's copy out of the way of fd 3
            if moved < 0 { close(rd); close(wr); throw InventoryRefusal.sourceUnreadable }
            posix_spawn_file_actions_adddup2(&fa, moved, 3)  // dup2 clears close-on-exec on the child's fd 3
        }
        #if canImport(Glibc)
        posix_spawnattr_setflags(&attr, Int16(POSIX_SPAWN_SETPGROUP))
        #else
        posix_spawnattr_setflags(&attr, Int16(POSIX_SPAWN_SETPGROUP))
        #endif
        posix_spawnattr_setpgroup(&attr, 0)
        let argv: [UnsafeMutablePointer<CChar>?] = ([executable.path] + args).map { strdup($0) } + [nil]
        defer { for p in argv { free(p) } }
        var pid: pid_t = 0
        let rc = posix_spawn(&pid, executable.path, &fa, &attr, argv, environ)
        close(wr); if moved >= 0 { close(moved) }
        guard rc == 0 else { close(rd); throw InventoryRefusal.probeFailed(status: Int32(rc)) }
        func killGroup() { _ = killpg(pid, SIGKILL) }
        func reap() { var st: Int32 = 0; while waitpid(pid, &st, 0) < 0 && errno == EINTR {} }
        var failure: Error?
        var total = 0
        var buf = [UInt8](repeating: 0, count: 1 << 16)
        loop: while true {
            if cancel.isCancelled { failure = InventoryRefusal.cancelled; break }
            if budget.expired { failure = InventoryRefusal.deadlineExceeded; break }
            var p = pollfd(fd: rd, events: Int16(POLLIN), revents: 0)
            let pr = poll(&p, 1, 50)
            if pr < 0 { if errno == EINTR { continue }; failure = InventoryRefusal.probeFailed(status: -2); break }
            if pr == 0 { continue }
            let n = buf.withUnsafeMutableBytes { read(rd, $0.baseAddress, $0.count) }
            if n < 0 { if errno == EINTR { continue }; failure = InventoryRefusal.probeFailed(status: -3); break }
            if n == 0 { break loop }
            total += n
            if total > maxBytes { failure = InventoryRefusal.outputTooLarge(limit: maxBytes); break }
            do { try buf.withUnsafeBufferPointer { try onChunk(UnsafeBufferPointer(rebasing: $0[0..<n])) } } catch { failure = error; break }
        }
        close(rd)
        if let f = failure { killGroup(); reap(); throw f }
        // EOF reached: wait for the leader within the same budget, then clear the group.
        var status: Int32 = 0
        while true {
            let w = waitpid(pid, &status, WNOHANG)
            if w == pid { break }
            if w < 0 && errno != EINTR { killGroup(); throw InventoryRefusal.probeFailed(status: -4) }
            if cancel.isCancelled || budget.expired { killGroup(); reap(); throw cancel.isCancelled ? InventoryRefusal.cancelled : InventoryRefusal.deadlineExceeded }
            usleep(10_000)
        }
        killGroup()                                        // leftovers of the group never outlive the probe
        guard (status & 0x7f) == 0, ((status >> 8) & 0xff) == 0 else { throw InventoryRefusal.probeFailed(status: (status >> 8) & 0xff) }
    }

    /// Splits chunks into lines with a bounded partial line.
    struct LineSplitter {
        private var partial: [UInt8] = []
        mutating func feed(_ chunk: UnsafeBufferPointer<UInt8>, _ line: (String) throws -> Void) throws {
            var start = 0
            for i in 0..<chunk.count where chunk[i] == 10 {
                partial.append(contentsOf: chunk[start..<i]); start = i + 1
                try line(String(decoding: partial, as: UTF8.self)); partial.removeAll(keepingCapacity: true)
            }
            partial.append(contentsOf: chunk[start...])
            if partial.count > StreamInventoryProbe.maxLineBytes { throw InventoryRefusal.outputTooLarge(limit: StreamInventoryProbe.maxLineBytes) }
        }
        mutating func finish(_ line: (String) throws -> Void) throws { if !partial.isEmpty { try line(String(decoding: partial, as: UTF8.self)); partial.removeAll() } }
    }

    /// Measure one open file: fstat, streams probe, packet probe (streamed), optional payload proof, fstat again.
    /// One `seconds` budget covers every step. `attachmentDigest(index, remainingSeconds)` must honor the remaining time; the
    /// budget is re-checked after it returns.
    static func measure(file: URL, ffprobe: URL, ffmpegForPayloadProof: URL? = nil, primaryVideoIndex: Int?,
                        seconds: TimeInterval, cancel: InventoryCancel, maxStoredPackets: Int = 5_000_000,
                        attachmentDigest: @escaping @Sendable (Int, TimeInterval) throws -> String?) throws -> StreamInventory {
        if Thread.isMainThread { throw InventoryRefusal.onMainThread }
        let fd = open(file.path, O_RDONLY | O_CLOEXEC)
        guard fd >= 0 else { throw InventoryRefusal.sourceUnreadable }
        defer { close(fd) }
        // This route opens its OWN fd, nobody else shares its cursor, so no gate and no restore are needed.
        return try measureCore(fd: fd, ext: file.pathExtension, ffprobe: ffprobe, ffmpegForPayloadProof: ffmpegForPayloadProof, primaryVideoIndex: primaryVideoIndex,
                               seconds: seconds, cancel: cancel, maxStoredPackets: maxStoredPackets, attachmentDigest: attachmentDigest)
    }

    /// Same measurement on a descriptor the CALLER owns (borrowed: never opened, closed or re-resolved from a path here). Research fallback only:
    /// it does not replace C's in-process inventory port. Must be a regular file. Every probe child reads this same open file as /dev/fd/3 and
    /// moves the shared read cursor, so the caller must hold an EXCLUSIVE cursor phase for the whole call (no other reader of that fd) and keep the
    /// fd open. The cursor is saved first and restored on every path (success, throw, cancel, deadline). A descriptor that cannot report or restore
    /// its offset throws fdCursorUnavailable. Only Linux is run: elsewhere this throws fdSemanticsUnproven BEFORE any probe, so no
    /// identity-bound success is claimed on unproven /dev/fd semantics. Identity is fstat before and after. `ext` is the container extension the caller knows.
    static func measure(fd: Int32, ext: String, ffprobe: URL, ffmpegForPayloadProof: URL? = nil, primaryVideoIndex: Int?,
                        seconds: TimeInterval, cancel: InventoryCancel, maxStoredPackets: Int = 5_000_000,
                        attachmentDigest: @escaping @Sendable (Int, TimeInterval) throws -> String?) throws -> StreamInventory {
        if Thread.isMainThread { throw InventoryRefusal.onMainThread }
        guard fd >= 0, fcntl(fd, F_GETFD) >= 0 else { throw InventoryRefusal.sourceUnreadable }
        var stt = stat()
        guard fstat(fd, &stt) == 0, (stt.st_mode & S_IFMT) == S_IFREG else { throw InventoryRefusal.sourceUnreadable }
        #if !os(Linux)
        throw InventoryRefusal.fdSemanticsUnproven
        #else
        let saved = lseek(fd, 0, SEEK_CUR)
        guard saved >= 0 else { throw InventoryRefusal.fdCursorUnavailable }
        var result: StreamInventory?
        var failure: Error?
        do { result = try measureCore(fd: fd, ext: ext, ffprobe: ffprobe, ffmpegForPayloadProof: ffmpegForPayloadProof, primaryVideoIndex: primaryVideoIndex,
                                      seconds: seconds, cancel: cancel, maxStoredPackets: maxStoredPackets, attachmentDigest: attachmentDigest) } catch { failure = error }
        let restored = lseek(fd, saved, SEEK_SET) == saved
        if let f = failure { throw f }
        guard restored else { throw InventoryRefusal.fdCursorUnavailable }
        return result!
        #endif
    }

    private static func measureCore(fd: Int32, ext: String, ffprobe: URL, ffmpegForPayloadProof: URL? = nil, primaryVideoIndex: Int?,
                        seconds: TimeInterval, cancel: InventoryCancel, maxStoredPackets: Int = 5_000_000,
                        attachmentDigest: @escaping @Sendable (Int, TimeInterval) throws -> String?) throws -> StreamInventory {
        if Thread.isMainThread { throw InventoryRefusal.onMainThread }
        let budget = InventoryBudget(seconds: seconds)
        guard fd >= 0, fcntl(fd, F_GETFD) >= 0 else { throw InventoryRefusal.sourceUnreadable }
        var stt = stat()
        guard fstat(fd, &stt) == 0, (stt.st_mode & S_IFMT) == S_IFREG else { throw InventoryRefusal.sourceUnreadable }
        let before = try SourceIdentity.read(fd: fd)
        let src = "file:/dev/fd/3"
        var json = Data()
        try run(executable: ffprobe, args: ["-v", "error", "-show_streams", "-show_chapters", "-show_format", "-of", "json", src], childFD: fd, budget: budget, cancel: cancel, maxBytes: maxJSONBytes) {
            json.append(contentsOf: $0) }
        guard let root = (try? JSONSerialization.jsonObject(with: json)) as? [String: Any], let raw = root["streams"] as? [[String: Any]] else { throw InventoryRefusal.probeOutputInvalid("no streams array") }
        let keep = Set(raw.compactMap { $0["index"] as? Int })
        var acc = StreamInventory.PacketAccumulator(fileSize: before.size, keepTimesFor: keep, maxStoredPackets: maxStoredPackets)
        var split = LineSplitter()
        try run(executable: ffprobe, args: ["-v", "error", "-show_entries", "packet=stream_index,pos,pts,dts,size,flags", "-of", "compact=p=0", src], childFD: fd, budget: budget, cancel: cancel, maxBytes: maxProbeOutputBytes) { chunk in
            try split.feed(chunk) { try acc.feed($0) } }
        try split.finish { try acc.feed($0) }
        var inv = try StreamInventory.build(streamsJSON: json, packets: acc, ext: ext, identity: before, primaryVideoIndex: primaryVideoIndex) { idx in
            // Watchdog: the callback runs on its own queue and we wait only for the remaining budget. A callback that hangs costs
            // us a bounded wait and a typed refusal, never the deadline. The callback still must stop itself (it gets the seconds):
            // production digests must run their own process group or bounded read, not an unbounded closure.
            final class Box: @unchecked Sendable { var r: Result<String?, Error>? }
            let box = Box(); let sem = DispatchSemaphore(value: 0); let rem = budget.remaining
            DispatchQueue.global(qos: .utility).async { box.r = Result { try attachmentDigest(idx, rem) }; sem.signal() }
            if sem.wait(timeout: .now() + rem) == .timedOut { throw InventoryRefusal.deadlineExceeded }
            return try box.r!.get()
        }
        if let ffmpeg = ffmpegForPayloadProof {
            let copied = inv.streams.filter { !$0.stream.isSelectedPrimaryVideo && $0.stream.kind != .attachment }.map(\.stream.index)
            if !copied.isEmpty {
                var args = ["-v", "error", "-nostdin", "-i", src]
                for i in copied { args += ["-map", "0:\(i)"] }
                args += ["-c", "copy"]
                let strip = inv.isTS ? Set(inv.streams.filter { $0.stream.codecID == "aac" }.map(\.stream.index)) : []
                for (k, i) in copied.enumerated() where strip.contains(i) { args += ["-bsf:\(k)", "aac_adtstoasc"] }
                args += ["-f", "streamhash", "-hash", "sha256", "-"]
                var hashes: [Int: String] = [:]; var sp = LineSplitter()
                func take(_ l: String) throws { try StreamInventory.acceptStreamHash(line: l, copied: copied, into: &hashes) }
                try run(executable: ffmpeg, args: args, childFD: fd, budget: budget, cancel: cancel, maxBytes: maxJSONBytes) { chunk in try sp.feed(chunk, take) }
                try sp.finish(take)
                for k in inv.streams.indices where hashes[inv.streams[k].stream.index] != nil { inv.streams[k].payloadSHA256 = hashes[inv.streams[k].stream.index] }
                if let miss = copied.first(where: { hashes[$0] == nil }) { throw InventoryRefusal.payloadProofUnavailable(stream: miss) }
            }
        }
        guard try SourceIdentity.read(fd: fd) == before else { throw InventoryRefusal.sourceChanged }
        return inv
    }

    /// Attachment payload digest for `measure(fd:)`: ffmpeg writes ONLY that attachment stream's bytes to stdout
    /// (`-dump_attachment:<index> /dev/stdout -t 0 -f null -`), hashed incrementally here. Own process group, own deadline slice,
    /// output capped at `maxBytes` (larger = outputTooLarge). Reads the same retained fd as /dev/fd/3. ONLY for stream indexes of kind
    /// attachment (measure calls it for nothing else): ffmpeg dumps codec extradata for any other stream index, which is not an attachment.
    static func attachmentDigestProvider(fd: Int32, ffmpeg: URL, cancel: InventoryCancel, maxBytes: Int = 64 << 20) -> @Sendable (Int, TimeInterval) throws -> String? {
        return { index, remaining in
            let budget = InventoryBudget(seconds: remaining)
            var h = SHA256Core(); var n = 0
            try run(executable: ffmpeg, args: ["-v", "error", "-nostdin", "-y", "-dump_attachment:\(index)", "/dev/stdout", "-i", "file:/dev/fd/3", "-t", "0", "-f", "null", "-"],
                    childFD: fd, budget: budget, cancel: cancel, maxBytes: maxBytes) { chunk in n += chunk.count; h.update(chunk) }
            return n == 0 ? nil : h.finishHex()      // an empty attachment is not proof: nil keeps the caller's refusal
        }
    }

    static func measureAsync(file: URL, ffprobe: URL, ffmpegForPayloadProof: URL? = nil, primaryVideoIndex: Int?, seconds: TimeInterval,
                             attachmentDigest: @escaping @Sendable (Int, TimeInterval) throws -> String?) async throws -> StreamInventory {
        let cancel = InventoryCancel()
        return try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (c: CheckedContinuation<StreamInventory, Error>) in
                DispatchQueue.global(qos: .userInitiated).async {
                    do { c.resume(returning: try measure(file: file, ffprobe: ffprobe, ffmpegForPayloadProof: ffmpegForPayloadProof,
                                                         primaryVideoIndex: primaryVideoIndex, seconds: seconds, cancel: cancel, attachmentDigest: attachmentDigest)) }
                    catch { c.resume(throwing: error) }
                }
            }
        } onCancel: { cancel.cancel() }
    }
}

extension ContainerMap {
    /// Plan from a measured inventory. An unsupported copy case surfaces as MuxRefusal (typed, per attempted container) from
    /// `plan`; this wrapper only refuses a copied stream without a codec id.
    static func plan(inventory: StreamInventory, outputVideoCodec: String, provider: MuxProviderReceipt?, probe: MuxCodecProbe?) throws -> MuxPlan {
        for m in inventory.streams where !m.stream.isSelectedPrimaryVideo && m.stream.codecID.isEmpty {
            throw InventoryRefusal.unsupportedCopy(stream: m.stream.index, kind: m.stream.kind, codecID: "")
        }
        return try plan(source: inventory.muxSource, outputVideoCodec: outputVideoCodec, provider: provider, probe: probe)
    }
}

/// Mux options MEASURED (ffmpeg 4.4.2, tests StreamInventoryRemuxTests) to write the source timeline unshifted. Without them
/// ffmpeg normalizes the start to 0 (a 10 s start becomes 0) and the mpegts muxer adds 1.48 s: both are refused by `copyProof`.
enum MuxTimelineOptions {
    static func args(format: String) -> [String] {
        ["-copyts", "-avoid_negative_ts", "disabled"] + (format == "mpegts" ? ["-muxdelay", "0", "-muxpreload", "0"] : [])
    }
}

// MARK: - Last sample duration provenance (research on libav 4.4.2: no exact stts final duration is available)

/// What was OBSERVED about the last packet duration of a stream. None of these proves an exact source value or a cause: this
/// ffprobe 4.4.2 path never returned the stts final delta in the fixtures measured. Research diagnostic only: for inputs where
/// exact provenance is missing, not a generic preflight gate (it costs two packet scans, a box log and a whole-file SHA-256).
enum LastDurationObservation: String, Equatable {
    case differsWithIgnoreEditlist  // observation only: the default-open value differs from the earlier delta and from the -ignore_editlist value; the cause is NOT proven
    case matchesPreviousDelta   // observation only: the value equals the pts delta of the last two packets; that it was derived from it is NOT proven
    case zeroOrAbsent           // duration 0, negative, N/A or missing (mkv, fragmented)
    case unavailableUnverified  // nothing above is observed (one packet, or no relation found)
}

struct LastSampleDurationReport: Equatable {
    var streamIndex: Int
    var packetCount: Int
    var lastPTS: Int64?
    var reportedLastDuration: Int64?               // default open, as ffprobe says; NOT exact
    var ignoreEditlistLastDuration: Int64?
    var previousDelta: Int64?
    /// Count of packets before the last whose duration field differs from the pts difference to the next packet. 0 only means
    /// those two agree. It does not prove the durations exact (decode order, gaps, overlaps and demuxer derivation can all agree).
    var nonLastDurationMismatches: Int
    var lastSampleDurationUnavailable: LastDurationObservation
}

struct SourceDurationProvenance: Equatable {
    var container: String                          // ffprobe format_name
    var fileSHA256: String
    var identity: SourceIdentity
    var hasEditListBox: Bool?                      // from libav's own box log; nil = log not available within its cap
    var isFragmented: Bool?                        // moof box seen; nil as above
    var editListChangedPackets: Bool               // default-open packets differ from -ignore_editlist packets
    var streams: [LastSampleDurationReport]
}

struct DurationPacketAccumulator {
    struct S: Equatable { var n = 0; var pts: Int64?; var dur: Int64?; var prevPTS: Int64?; var mismatches = 0 }
    var s: [Int: S] = [:]
    mutating func feed<L: StringProtocol>(_ line: L) throws {
        if line.isEmpty { return }
        var si: Int?, pts: Int64?, dur: Int64?
        for kv in line.split(separator: "|") {
            guard let eq = kv.firstIndex(of: "=") else { continue }
            let k = kv[kv.startIndex..<eq], v = kv[kv.index(after: eq)...]
            switch k {
            case "stream_index": si = Int(v)
            case "pts": pts = v == "N/A" ? nil : Int64(v)
            case "duration": dur = v == "N/A" ? nil : Int64(v)
            default: break
            }
        }
        guard let i = si else { throw InventoryRefusal.probeOutputInvalid("duration line without stream_index") }
        var e = s[i] ?? S()
        if e.n > 0, let pp = e.pts, let d = e.dur, let np = pts {
            let (diff, o) = np.subtractingReportingOverflow(pp)
            if o || diff != d { e.mismatches += 1 }
        } else if e.n > 0 { e.mismatches += 1 }
        e.prevPTS = e.pts; e.pts = pts; e.dur = dur; e.n += 1
        s[i] = e
    }
}

extension StreamInventory {
    /// Pure classification into observations. Never returns an exact value and never names a cause.
    static func classifyLastDuration(streamIndex: Int, packetCount: Int, lastPTS: Int64?, prevPTS: Int64?, lastDuration: Int64?,
                                     ignoreEditlistLastDuration: Int64?, mismatches: Int) -> LastSampleDurationReport {
        var delta: Int64?
        if let a = lastPTS, let b = prevPTS { let (d, o) = a.subtractingReportingOverflow(b); if !o { delta = d } }
        let reason: LastDurationObservation
        if lastDuration == nil || lastDuration! <= 0 { reason = .zeroOrAbsent }
        else if let d = delta, d == lastDuration! { reason = .matchesPreviousDelta }
        else if let ie = ignoreEditlistLastDuration, ie != lastDuration! { reason = .differsWithIgnoreEditlist }
        else { reason = .unavailableUnverified }
        return LastSampleDurationReport(streamIndex: streamIndex, packetCount: packetCount, lastPTS: lastPTS, reportedLastDuration: lastDuration,
                                        ignoreEditlistLastDuration: ignoreEditlistLastDuration, previousDelta: delta,
                                        nonLastDurationMismatches: mismatches, lastSampleDurationUnavailable: reason)
    }

    /// libav's own box log (-v trace): only the presence of elst and moof is read; no container is parsed here.
    static func boxPresence(traceLog: String) -> (elst: Bool, moof: Bool) {
        (traceLog.contains("type:'elst'"), traceLog.contains("type:'moof'"))
    }
}

extension StreamInventoryProbe {
    static func measureLastSampleDurations(file: URL, ffprobe: URL, seconds: TimeInterval, cancel: InventoryCancel) throws -> SourceDurationProvenance {
        if Thread.isMainThread { throw InventoryRefusal.onMainThread }
        let budget = InventoryBudget(seconds: seconds)
        let fd = open(file.path, O_RDONLY | O_CLOEXEC)
        guard fd >= 0 else { throw InventoryRefusal.sourceUnreadable }
        defer { close(fd) }
        let before = try SourceIdentity.read(fd: fd)
        let src = "file:/dev/fd/3"
        func packets(_ extra: [String]) throws -> DurationPacketAccumulator {
            var acc = DurationPacketAccumulator(), split = LineSplitter()
            try run(executable: ffprobe, args: ["-v", "error"] + extra + ["-show_entries", "packet=stream_index,pts,duration", "-of", "compact=p=0", src],
                    childFD: fd, budget: budget, cancel: cancel, maxBytes: maxProbeOutputBytes) { chunk in try split.feed(chunk) { try acc.feed($0) } }
            try split.finish { try acc.feed($0) }
            return acc
        }
        let normal = try packets([]), noEdit = try packets(["-ignore_editlist", "1"])
        var fmt = Data()
        try run(executable: ffprobe, args: ["-v", "error", "-show_entries", "format=format_name", "-of", "default=nw=1:nk=1", src], childFD: fd, budget: budget, cancel: cancel, maxBytes: 4096) { fmt.append(contentsOf: $0) }
        var log = Data(); var boxes: (elst: Bool, moof: Bool)?
        do {
            try run(executable: ffprobe, args: ["-v", "trace", "-show_entries", "format=format_name", "-of", "default=nw=1:nk=1", src], childFD: fd, budget: budget, cancel: cancel, maxBytes: 4 << 20, mergeStderr: true) { log.append(contentsOf: $0) }
            boxes = StreamInventory.boxPresence(traceLog: String(decoding: log, as: UTF8.self))
        } catch InventoryRefusal.outputTooLarge { boxes = nil }
        let sha = try sha256Hex(fd: fd, budget: budget, cancel: cancel)
        let after = try SourceIdentity.read(fd: fd)
        guard after == before else { throw InventoryRefusal.sourceChanged }
        let reports = normal.s.keys.sorted().map { i -> LastSampleDurationReport in
            let a = normal.s[i]!
            return StreamInventory.classifyLastDuration(streamIndex: i, packetCount: a.n, lastPTS: a.pts, prevPTS: a.prevPTS, lastDuration: a.dur,
                                        ignoreEditlistLastDuration: noEdit.s[i]?.dur, mismatches: a.mismatches)
        }
        return SourceDurationProvenance(container: String(decoding: fmt, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines),
                                        fileSHA256: sha, identity: before, hasEditListBox: boxes?.elst, isFragmented: boxes?.moof,
                                        editListChangedPackets: normal.s != noEdit.s, streams: reports)
    }

    /// SHA-256 of the open file, read with pread in 1 MiB steps; deadline and cancel are checked between steps.
    /// Darwin uses CryptoKit's SHA-256 (the same digest, lowercase hex): SHA256Core is a byte-array reference implementation (a heap copy and two array allocations per
    /// 64-byte block) that needs tens of seconds for the running executable, which kept the encoder capability read unfinished past its 4 s bound (owner log 20261128-113314-032b).
    static func sha256Hex(fd: Int32, budget: InventoryBudget, cancel: InventoryCancel) throws -> String {
        #if canImport(CryptoKit)
        var h = CryptoKit.SHA256()
        #else
        var h = SHA256Core()
        #endif
        var buf = [UInt8](repeating: 0, count: 1 << 20); var off: off_t = 0
        while true {
            if cancel.isCancelled { throw InventoryRefusal.cancelled }
            if budget.expired { throw InventoryRefusal.deadlineExceeded }
            let n = buf.withUnsafeMutableBytes { pread(fd, $0.baseAddress, $0.count, off) }
            if n < 0 { if errno == EINTR { continue }; throw InventoryRefusal.sourceUnreadable }
            if n == 0 { break }
            #if canImport(CryptoKit)
            buf.withUnsafeBytes { h.update(bufferPointer: UnsafeRawBufferPointer(rebasing: $0[0..<n])) }
            #else
            h.update(buf[0..<n])
            #endif
            off += off_t(n)
        }
        #if canImport(CryptoKit)
        return h.finalize().map { String(format: "%02x", $0) }.joined()
        #else
        return h.finishHex()
        #endif
    }
}


// MARK: - Packet timeline comparison policy (over C's gor_export_packet_timeline summary; pure, no provider call)

/// Mirror of the per-stream summary C's gor_export_packet_timeline returns (field names follow its probe output). The adapter fills it.
struct PacketTimelineSummary: Equatable {
    var index: Int, type: Int
    var nativeTBNum: Int, nativeTBDen: Int       // C's NATIVE stream time base (r27 summary tbNum/tbDen). NOT the common hash base.
    var startTime: Int64, initialPadding: Int
    var packets: Int64, noPTS: Int64, noDTS: Int64, key: Int64, discard: Int64, corrupt: Int64, zeroDuration: Int64
    var sideDataPackets: Int64, sideDataBytes: Int64
    var dtsMonotonic: Bool
    var inexactRescales: Int64               // packets where a field was not exactly representable in the common time base
    var overflowRescales: Int64?             // packets where the exact quotient left Int64. nil = the provider does not report it: never .proven
    var commonSHA: String                    // (pts, dts, flags) per packet in the common time base (r27: duration is NOT in it)
    var sideDataSHA: String
    /// Duration evidence, separate (r27). Any nil = the provider schema lacks it (r26): unsupported, never defaulted.
    var durationInexact: Int64? = nil
    var durationOverflow: Int64? = nil
    var durationCommonSHA: String? = nil
    var commonHashIsExact: Bool { inexactRescales == 0 && overflowRescales == 0 }
    var durationHashIsExact: Bool? { guard let i = durationInexact, let o = durationOverflow else { return nil }; return i == 0 && o == 0 }
}

enum TimelineVerdict: Equatable {
    case proven
    case refused([String])                   // typed reasons; never downgraded to a note
}

/// Side data is refused by default. `.equalDigest` is one explicit rule the adapter selects for a conversion it has qualified
/// (the digest, packet count and byte count must all be equal); it is not a statement that other conversions are fine.
enum SideDataRule: Equatable { case refuseAny, equalDigest }

/// What the adapter claims about where the timeline came from. Typed and checked here, but still the adapter's evidence: it must be
/// built from the retained-fd inventory receipt, the identity read around the timeline call, and the provider pin of the actual run.
struct TimelineBinding: Equatable {
    var inventoryIdentity: SourceIdentity?       // from StreamInventory.identity of the measured source
    var timelineSourceIdentity: SourceIdentity?  // fstat of the same fd/file around the packet-timeline call
    var providerPin: String?                     // the exact provider receipt id used for the SOURCE timeline
    var writtenProviderPin: String?              // ... for the WRITTEN timeline
    /// The common time base the hashes were computed in, one explicit receipt field per timeline. nil = the provider does not carry it: refused, never inferred
    /// from the native time base (a correct exact common hash may have different native bases on the two sides).
    var sourceCommonTB: Rational? = nil
    var writtenCommonTB: Rational? = nil
    var problem: String? {
        guard let a = inventoryIdentity, let b = timelineSourceIdentity else { return "missing inventory or timeline identity receipt" }
        if a != b { return "timeline source identity differs from the inventory receipt" }
        guard let p = providerPin, !p.isEmpty, let q = writtenProviderPin, !q.isEmpty else { return "provider pin missing" }
        if p != q { return "source and written timelines come from different providers" }
        guard let c = sourceCommonTB, let d = writtenCommonTB, c.isValid, d.isValid else { return "commonTimeBaseMissing: the receipt carries no explicit common time base for both timelines" }
        if c != d { return "commonTimeBaseDiffers: source \(c.num)/\(c.den) written \(d.num)/\(d.den)" }
        return nil
    }
}

struct Rational: Equatable {
    var num: Int, den: Int
    var isValid: Bool { num > 0 && den > 0 }
}

enum TimelinePolicy {
    /// Source vs written for ONE copied stream, both summaries taken in the SAME common time base. Conservative: only the cases
    /// below can pass; everything else is a typed refusal with its reason.
    /// - the counts and flag counts must be equal; dts monotonic on both; no packet without pts/dts (no guessing)
    /// - any inexact or overflowing rescale on either side refuses (no rounding, no clamp, no tolerance)
    /// - the source identity must be bound (retained fd + receipt) and the summaries must be the planned source/written stream indexes
    /// - start_time and initial_padding must be equal in the common base
    /// - side data on either side: refused unless an explicit `SideDataRule` accepts it. Codec/container-specific normalization is a separate
    ///   adapter rule that must name the codec and container conversion; there is no general exception here
    /// - the (pts, dts, flags) digest must be equal; duration is judged on its own separate digest (above). Duration is derived by demuxers and differs legitimately
    ///   across containers (mkv audio 0 vs mp4 1024); a difference is refused as `durationDiffers`, never explained away.
    static func nativeStartIssue(_ s: PacketTimelineSummary, _ w: PacketTimelineSummary) -> String? {
        guard s.nativeTBNum > 0, s.nativeTBDen > 0, w.nativeTBNum > 0, w.nativeTBDen > 0 else { return "native time base invalid" }
        if s.startTime == Int64.min || w.startTime == Int64.min { return s.startTime == w.startTime ? nil : "\(s.startTime) -> \(w.startTime) (no-PTS marker on one side)" }
        // a/b = s.start*sn/sd vs w.start*wn/wd  <=>  s.start*sn*wd == w.start*wn*sd
        func mul(_ v: Int64, _ a: Int, _ b: Int) -> Int64? {
            let (p, o1) = v.multipliedReportingOverflow(by: Int64(a)); if o1 { return nil }
            let (q, o2) = p.multipliedReportingOverflow(by: Int64(b)); return o2 ? nil : q }
        guard let l = mul(s.startTime, s.nativeTBNum, w.nativeTBDen), let rr = mul(w.startTime, w.nativeTBNum, s.nativeTBDen) else { return "overflow comparing native start_time exactly" }
        return l == rr ? nil : "\(s.startTime)@\(s.nativeTBNum)/\(s.nativeTBDen) -> \(w.startTime)@\(w.nativeTBNum)/\(w.nativeTBDen) differ"
    }
    static func verdict(source s: PacketTimelineSummary, written w: PacketTimelineSummary, sideData: SideDataRule = .refuseAny,
                        sourceIndex: Int, writtenIndex: Int, binding: TimelineBinding) -> TimelineVerdict {
        var r: [String] = []
        if let why = binding.problem { r.append("sourceIdentityNotBound: \(why)") }
        if s.index != sourceIndex || w.index != writtenIndex { r.append("streamMappingDiffers: summaries are streams \(s.index)/\(w.index), the plan maps \(sourceIndex)/\(writtenIndex)") }
        if s.overflowRescales == nil || w.overflowRescales == nil { r.append("overflowCounterUnavailable: the provider does not report rescale overflow; exactness cannot be claimed") }
        else if s.overflowRescales! != 0 || w.overflowRescales! != 0 { r.append("rescaleOverflow: source \(s.overflowRescales!), written \(w.overflowRescales!) packets left Int64; the digest is not an exact proof") }
        if s.type != w.type { r.append("streamTypeDiffers \(s.type) -> \(w.type)") }
        if s.packets != w.packets { r.append("packetCount \(s.packets) -> \(w.packets)") }
        if s.noPTS != 0 || w.noPTS != 0 { r.append("packetWithoutPTS source \(s.noPTS) written \(w.noPTS)") }
        if s.noDTS != w.noDTS { r.append("packetWithoutDTS source \(s.noDTS) written \(w.noDTS)") }
        if s.key != w.key || s.discard != w.discard || s.corrupt != w.corrupt { r.append("packetFlagCounts key \(s.key)/\(w.key) discard \(s.discard)/\(w.discard) corrupt \(s.corrupt)/\(w.corrupt)") }
        if !s.dtsMonotonic || !w.dtsMonotonic { r.append("dtsNotMonotonic source \(s.dtsMonotonic) written \(w.dtsMonotonic)") }
        if s.inexactRescales != 0 || w.inexactRescales != 0 { r.append("unsupportedTimestamp: not exactly representable in the common time base (source \(s.inexactRescales), written \(w.inexactRescales) packets); no rounding") }
        // Native start_time: an exact rational comparison in each side's own native base (no common-base assumption, no rounding).
        if let why = nativeStartIssue(s, w) { r.append("startTime \(why)") }
        if s.initialPadding != w.initialPadding { r.append("initialPadding \(s.initialPadding) -> \(w.initialPadding)") }
        if s.sideDataPackets != 0 || w.sideDataPackets != 0 {
            let ok: Bool
            switch sideData {
            case .refuseAny: ok = false
            case .equalDigest: ok = s.sideDataSHA == w.sideDataSHA && s.sideDataPackets == w.sideDataPackets && s.sideDataBytes == w.sideDataBytes
            }
            if !ok { r.append("sideDataUnsupported: source \(s.sideDataPackets) packets, written \(w.sideDataPackets); rule \(sideData)") }
        }
        if s.commonSHA != w.commonSHA { r.append("timelineDigestDiffers (pts, dts, flags)") }
        // Duration is separate evidence and never implied by the timeline digest. Equal and exact on both sides = proven. A difference
        // is NOT accepted here: container-derived durations (mkv audio 0 vs mp4 1024) need a separate exact-duration proof that does not exist.
        if let a = s.durationHashIsExact, let b = w.durationHashIsExact, let sa = s.durationCommonSHA, let sb = w.durationCommonSHA {
            if !(a && b) { r.append("durationNotExact: duration not exactly representable in the common base (source \(s.durationInexact!)/\(s.durationOverflow!), written \(w.durationInexact!)/\(w.durationOverflow!))") }
            else if sa != sb { r.append("durationDiffers: needs a separate exact-duration proof (container-derived durations differ legitimately)") }
        } else { r.append("durationEvidenceUnavailable: provider reports no separate duration hash/counters (r26 schema)") }
        return r.isEmpty ? .proven : .refused(r)
    }
}

/// Bounded typed measurement for the export panel (design ruling, relayed 2026-11-26). Input: the planned file
/// path, the caller's INDEPENDENTLY observed expected identity (App's own stat of the path — a path/stat
/// identity, NEVER mpv's opened-file identity, never labeled that), ONE monotonic measurement budget (seconds)
/// and a cancel.
/// Output: the bound [ExportSourceStream] via `exportStreams(boundTo:)`; the fstat before/after binding runs
/// inside `measure` and the measured identity must equal the caller's expected identity, else a typed refusal
/// (.sourceChanged) — a stale or hand-built inventory is never mapped as measured.
/// primaryVideoIndex nil = primary unknown: NO stream is stamped selected (never the 0 constant); nothing in the
/// mux/open/copy rules is relaxed — with no selected stamp every stream reads as non-primary downstream, so
/// selection-requiring branches keep (or gain) their typed refusals while every safely computable measure
/// (kinds, codecs, payload bytes) is preserved.
/// ffprobe resolution lives HERE (the caller never names a binary): the vendored ffmpeg/bin/ffprobe
/// (documented PENDING gap: the vendored ffmpeg is not shipped yet, so this candidate resolves only once it
/// is), then /opt/homebrew/bin/ffprobe, then /usr/local/bin/ffprobe; none executable = typed .probeUnavailable,
/// never a guessed path. Payload proof (ffmpeg) is out of scope for this entry: sizes only; downstream copy
/// comparisons keep refusing unproven copies.
/// Timing: ONE monotonic InventoryBudget is the only clock of the MEASUREMENT — it starts inside measureCore
/// and covers the probe children and every measured step; the binary resolution and the open() before it are
/// unbudgeted synchronous fs steps (their non-interruptibility is a separate fact from any process-cleanup
/// proof). ffprobe (~6 s) plus the look capture (~5 s) can exceed the preflight's 8 s timeout, so the
/// preflight drops a result that lands after its own timeout — a drop or .cancelled is typed and
/// distinguishable from .deadlineExceeded, and neither proves by itself that the producer's child processes
/// stopped (process-group cleanup is run()'s own contract).
extension StreamInventoryProbe {
    static let defaultFFprobeCandidates: [String] = [
        Bundle.main.resourceURL?.appendingPathComponent("vendor/ffmpeg/bin/ffprobe").path ?? "vendor/ffmpeg/bin/ffprobe",
        "/opt/homebrew/bin/ffprobe",
        "/usr/local/bin/ffprobe",
    ]
    /// First executable candidate wins; none = nil (the caller turns that into the typed refusal).
    static func resolveFFprobe(candidates: [String] = defaultFFprobeCandidates) -> URL? {
        candidates.first(where: { FileManager.default.isExecutableFile(atPath: $0) }).map { URL(fileURLWithPath: $0) }
    }
    static func measureForExport(path: String, expected: SourceIdentity, primaryVideoIndex: Int?, seconds: TimeInterval, cancel: InventoryCancel,
                                 ffprobe: URL? = nil, ffprobeCandidates: [String] = defaultFFprobeCandidates) throws -> [ExportSourceStream] {
        guard let ffprobe = ffprobe ?? resolveFFprobe(candidates: ffprobeCandidates) else { throw InventoryRefusal.probeUnavailable }
        let inv = try measure(file: URL(fileURLWithPath: path), ffprobe: ffprobe, primaryVideoIndex: primaryVideoIndex,
                              seconds: seconds, cancel: cancel, attachmentDigest: { index, remaining in
            // The attachment's own bytes (ffmpeg -dump_attachment), read through a second descriptor that must be the same file the caller
            // observed (expected identity); a different file refuses typed. No ffmpeg beside ffprobe = nil, and build() keeps its refusal.
            let ff = ffprobe.deletingLastPathComponent().appendingPathComponent("ffmpeg")
            guard FileManager.default.isExecutableFile(atPath: ff.path) else { return nil }
            let fd = open(path, O_RDONLY | O_CLOEXEC)
            guard fd >= 0 else { throw InventoryRefusal.sourceUnreadable }
            defer { close(fd) }
            guard try SourceIdentity.read(fd: fd) == expected else { throw InventoryRefusal.sourceChanged }
            return try attachmentDigestProvider(fd: fd, ffmpeg: ff, cancel: cancel)(index, remaining)
        })
        return try inv.exportStreams(boundTo: expected)
    }
}

/// (1) The preflight adapter's typed view of this inventory (design ruling, relayed 2026-11-26): kinds map
/// 1:1, an unnamed codec stays nil (never invented), `bytes` is the measured packet payload sum with
/// `.measured` evidence. StreamInventory is memberwise-constructible, so "measured" is a PRODUCTION CALL-SITE
/// guarantee, not a type guarantee: the binding stays visible because the caller passes the identity it
/// planned/measured against and a mismatch refuses typed (.sourceChanged); never map a stale or hand-built
/// inventory as if it were the measured one.
extension StreamInventory {
    /// ffprobe `color_transfer` of the primary video stream (the selected primary video, else the first video stream); nil when ffprobe printed none.
    var primaryColorTransfer: String? {
        (streams.first { $0.stream.isSelectedPrimaryVideo && $0.stream.kind == .video } ?? streams.first { $0.stream.kind == .video })?.colorTransferTag
    }
    func exportStreams(boundTo expected: SourceIdentity) throws -> [ExportSourceStream] {
        guard identity == expected else { throw InventoryRefusal.sourceChanged }
        let primaryIndex = (streams.first { $0.stream.isSelectedPrimaryVideo && $0.stream.kind == .video } ?? streams.first { $0.stream.kind == .video })?.stream.index
        return try streams.map { m in
            guard let b = Int64(exactly: m.payloadBytes) else { throw InventoryRefusal.arithmeticOverflow(stream: m.stream.index) }
            let kind: ExportStreamKind
            switch m.stream.kind {
            case .video: kind = .video
            case .audio: kind = .audio
            case .subtitle: kind = .subtitle
            case .attachment: kind = .attachment
            case .attachedPicture: kind = .attachedPicture
            case .data: kind = .data
            }
            return ExportSourceStream(kind: kind, codec: m.stream.codecID.isEmpty ? nil : m.stream.codecID, bytes: b, evidence: .measured, colorTransferTag: m.stream.index == primaryIndex ? m.colorTransferTag : nil)
        }
    }
}
