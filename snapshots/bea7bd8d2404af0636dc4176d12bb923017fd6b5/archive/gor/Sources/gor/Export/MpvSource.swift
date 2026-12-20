// Export/MpvSource.swift
// Export station. mpv frame sources for the export render route: the ExportMpvFrameSource protocol, the producer that delivers its frames,
// and the concrete shipped-mpv process source. Pure move by concept from: ExportMpvRenderProducer.swift, ExportMpvProcessSource.swift.
// Bodies unchanged; one // MARK: - per origin file. Only `import` lines were hoisted and deduplicated.
// Uses: ExportRGBA64FrameFeed, PhotonLookSnapshot, RenderStatement, ExportMpvFrameSource, ExportMpvRawFrame, IPCClient, MPVLifeline
// Engine: none

import Foundation
#if canImport(Darwin)
import Darwin
#endif
import GorAVCore
#if canImport(ImageIO)
import ImageIO
#endif
#if canImport(CryptoKit)
import CryptoKit
#endif

// MARK: - ExportMpvRenderProducer.swift
// Export station (199el item 1). The export renderer's producer: it delivers the frames of a SECOND mpv instance (never the playing one) that renders the playing file with
// the playing player's look, and it states the render facts for its own job. It owns no process or GL code: frames and property readback come through the injected
// ExportMpvFrameSource (a shipped-mpv process driven over its own IPC socket, or a libmpv render context, whichever the build proves it can ship).
// Uses: ExportRGBA64FrameFeed, PhotonLookSnapshot, RenderStatement


/// One raw frame from the render instance. `rgba8` is 4 bytes per pixel R,G,B,A (the source converts from whatever mpv returned and says so here); `rgba64le` is the encoder's own layout.
public struct ExportMpvRawFrame {
    public enum Layout: Equatable { case rgba8, rgba64le }
    public var layout: Layout
    public var data: Data
    public var stride: Int          // bytes
    public var width: Int, height: Int
    public var pts: Int64           // ticks of the feed time base, exact (the source converts exactly or refuses)
    public var duration: Int64?
    public init(layout: Layout, data: Data, stride: Int, width: Int, height: Int, pts: Int64, duration: Int64? = nil) {
        self.layout = layout; self.data = data; self.stride = stride; self.width = width; self.height = height; self.pts = pts; self.duration = duration
    }
}

/// The second mpv instance. Everything here runs off the playing player: its own process or context, its own window (none), its own files.
public protocol ExportMpvFrameSource: AnyObject {
    /// Open `path` paused with the look applied: the snapshot's F1 properties verbatim, its scripts and script controls, the fixed render options of ExportMpvLook.fixedOptions,
    /// and an output raster of `width` x `height`. Throws when the instance cannot be started or the file does not open.
    func open(path: String, look: PhotonLookSnapshot, width: Int, height: Int) throws
    /// The value the instance itself reports for an mpv property (get_property as a string). Throws when it cannot answer.
    func readback(property: String) throws -> String
    /// The next frame in presentation order; nil = the instance reached the end of the file. Blocks; `cancel()` makes it throw.
    func nextFrame() throws -> ExportMpvRawFrame?
    func cancel()
    /// Terminal and idempotent: stops the instance and removes its files.
    func close()
    var closePending: Bool { get }
    /// Totals since the last call: frame-step, screenshot and decode in ms plus the frames they cover (199eo item 6). nil = the source does not measure.
    func takeCost() -> (step: Double, shot: Double, decode: Double, frames: Int)?
    /// Readback cost since the last call: the wait for the render to finish (glReadPixels blocks) plus the copy, and the
    /// frames they cover. nil = the source does not measure it.
    func takeReadbackCost() -> (ms: Double, frames: Int)?
}
public extension ExportMpvFrameSource { func takeCost() -> (step: Double, shot: Double, decode: Double, frames: Int)? { nil } }
public extension ExportMpvFrameSource { func takeReadbackCost() -> (ms: Double, frames: Int)? { nil } }

public enum ExportMpvRenderError: Error, Equatable {
    case lookNotApplied(property: String, wanted: String, got: String)
    case hdrSourceRefused
    case frame(String)
    case countMismatch(delivered: Int64, expected: Int64)
    case wrongState(String)
}

public enum ExportMpvLook {
    /// Options this renderer fixes whatever the look says. Display state is never baked (PhotonLookSnapshot.neverBaked): no OSD, no subtitles, no audio, no window scaling.
    /// target-prim is forced to bt.709: the qualified route is SDR BT.709 and an offscreen instance has no display to infer primaries from.
    public static let fixedOptions: [(String, String)] = [
        ("aid", "no"), ("sid", "no"), ("osd-level", "0"), ("keep-open", "always"), ("pause", "yes"), ("target-prim", "bt.709")]

    /// The snapshot's F1 properties that must read back unchanged from the instance (empty value = unset, nothing to compare).
    public static func expectedReadback(_ look: PhotonLookSnapshot) -> [(String, String)] {
        look.properties.filter { !$0.value.isEmpty }.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    /// The per-job proof that the look is applied: every set F1 property reads back equal. Throws on the first difference, naming it. Pure.
    public static func verify(look: PhotonLookSnapshot, readback: (String) throws -> String) throws {
        for (name, wanted) in expectedReadback(look) {
            let got = try readback(name)
            // glsl-shader-opts is compared with GR_ANIM_BUCKET removed (199eo item 2): the bucket moves every frame by design; every other option, including the scene-adaptive values, must still be the snapshot's.
            guard matches(name: name, got: got, wanted: wanted) else { throw ExportMpvRenderError.lookNotApplied(property: name, wanted: wanted, got: got) }
        }
    }

    /// One property's readback against the snapshot. A number compares NUMERICALLY: mpv prints a float option with six
    /// decimals, so the instance's text is a rounded form of the value the snapshot holds ("-0.22200088202953339" reads
    /// back "-0.222001") and comparing the text aborted a real film export at frame 0 (owner run 2026-12-19 02:46, 0/1168
    /// frames, 44 B written). Everything else compares as text through `comparable` (glsl-shader-opts without its bucket).
    public static func matches(name: String, got: String, wanted: String) -> Bool {
        if name == "glsl-shader-opts" { return shaderOptionsMatch(got: got, wanted: wanted) }
        if let g = scalarNumber(got), let w = scalarNumber(wanted) {
            return abs(g - w) <= numericTolerance(for: w)
        }
        return comparable(name, got) == comparable(name, wanted)
    }

    /// glsl-shader-opts is a map of photon option strings. The grain bucket is dropped (it moves every frame by design) and
    /// every remaining value compares NUMERICALLY when it is a number: mpv prints a shader option rounded
    /// ("GR_STRENGTH=3.800000" against the snapshot's "3.7999999523162842"), which is the same false look failure as the
    /// gamma case, one layer deeper - the JSON's values were still compared as text.
    public static func shaderOptionsMatch(got: String, wanted: String) -> Bool {
        guard let g = shaderOptionMap(got), let w = shaderOptionMap(wanted) else { return got == wanted }
        guard g.count == w.count else { return false }
        for (key, gv) in g {
            guard let wv = w[key] else { return false }
            if let gn = scalarNumber(gv), let wn = scalarNumber(wv) {
                if abs(gn - wn) > numericTolerance(for: wn) { return false }
            } else if gv != wv {
                return false
            }
        }
        return true
    }

    /// The map's entries without the bucket, every value as text (numbers keep their own text so the tolerance applies).
    public static func shaderOptionMap(_ text: String) -> [String: String]? {
        guard let m = (try? JSONSerialization.jsonObject(with: Data(text.utf8))) as? [String: Any] else { return nil }
        var out = [String: String]()
        for (k, v) in m where !k.hasSuffix("GR_ANIM_BUCKET") {
            if let s = v as? String { out[k] = s } else { out[k] = "\(v)" }
        }
        return out
    }

    /// The tolerance is half of the last decimal mpv prints (%.6f), with a relative floor for large values. It absorbs
    /// float formatting only: every photon control that changes the picture moves by 1e-4 or more, so a real look
    /// failure still refuses.
    public static let numericAbsoluteTolerance = 1e-6
    public static let numericRelativeTolerance = 1e-9

    public static func numericTolerance(for wanted: Double) -> Double {
        max(numericAbsoluteTolerance, abs(wanted) * numericRelativeTolerance)
    }

    /// A plain decimal number as a Double, or nil: booleans, property names, JSON and enums are never numbers here.
    public static func scalarNumber(_ text: String) -> Double? {
        guard text.range(of: "^-?[0-9]+(\\.[0-9]+)?([eE][+-]?[0-9]+)?$", options: .regularExpression) != nil,
              let d = Double(text), d.isFinite else { return nil }
        return d
    }

    /// The value as compared by verify: glsl-shader-opts without its GR_ANIM_BUCKET entry (re-encoded with sorted keys on both sides), everything else unchanged. Pure.
    public static func comparable(_ name: String, _ value: String) -> String {
        // a number is compared at mpv's own float precision: the snapshot can hold the float's full expansion ("1.5499999523162842") while the instance reads back "1.55" (owner run 2026-11-29, gamma)
        if name != "glsl-shader-opts", value.range(of: "^-?[0-9]+(\\.[0-9]+)?([eE][+-]?[0-9]+)?$", options: .regularExpression) != nil, let d = Double(value), d.isFinite { return Float(d).description }
        guard name == "glsl-shader-opts", let m = (try? JSONSerialization.jsonObject(with: Data(value.utf8))) as? [String: Any] else { return value }
        let kept = m.filter { !$0.key.hasSuffix("GR_ANIM_BUCKET") }
        return (try? JSONSerialization.data(withJSONObject: kept, options: [.sortedKeys])).flatMap { String(data: $0, encoding: .utf8) } ?? value
    }
    /// The canonical text of a scalar property (photon-common canonical_prop_string: true/false, integral numbers as %d, other numbers %.17g, strings as they are) as the native JSON value mpv's
    /// set_property takes: "true"/"false" -> Bool, an integer text below 2^53 -> Int, another number text -> Double, anything else -> String. Pure.
    public static func nativeValue(_ text: String) -> Any {
        if text == "true" { return true }
        if text == "false" { return false }
        if let i = Int64(text), i > -9_007_199_254_740_992, i < 9_007_199_254_740_992 { return i }
        if let d = Double(text), d.isFinite, text.range(of: "^-?[0-9]+(\\.[0-9]+)?([eE][+-]?[0-9]+)?$", options: .regularExpression) != nil { return d }
        return text
    }
    /// photon-grain's own clock: rate = fps when fps >= 5 else fps * 0.75 (gr_anim_rate), index = floor(pos * rate + (fps >= 5 ? 0.5 : 0)) (gr_anim_frame_index), bucket = index + gr_anim_offset.
    public static func grainRate(fps: Double) -> Double { fps >= 5 ? fps : fps * 0.75 }
    public static func grainBucket(seconds: Double, rate: Double, offset: Double) -> Double { (max(seconds, 0) * rate + (rate >= 5 ? 0.5 : 0)).rounded(.down) + offset }
    public static func bucketText(_ b: Double) -> String { String(format: "%.6f", b) }

    /// 3D (owner 2026-12-01 16:53: "the encode must hold the SBS pair I see in the player, with every 3D and Photon setting as I left it").
    /// The vr180-look shader draws the whole stereo frame into the output (a MAIN hook at OUTPUT size), so the output raster decides the layout.
    /// Factor on the film raster: flat 2D->3D side by side (pack 0 or 3) = 2 x 1, two film-size eyes each at the film aspect (full SBS);
    /// top/bottom (pack 1) = 1 x 2; anaglyph (pack 2), plain 2D, a stereo source (already packed) or no vr180-look leaf in the chain = 1 x 1. Pure, from the look only.
    public static func stereoFactor(look: PhotonLookSnapshot) -> (w: Int, h: Int) {
        guard let chain = look.properties["glsl-shaders"], let cd = chain.data(using: .utf8),
              let list = (try? JSONSerialization.jsonObject(with: cd)) as? [String],
              let leaf = list.last(where: { $0.range(of: "/vr180-look-shader-[ab]\\.glsl$", options: .regularExpression) != nil }) else { return (1, 1) }
        let prefix = ((leaf as NSString).lastPathComponent as NSString).deletingPathExtension
        guard let o = look.properties["glsl-shader-opts"], let od = o.data(using: .utf8),
              let opts = (try? JSONSerialization.jsonObject(with: od)) as? [String: Any] else { return (1, 1) }
        func num(_ key: String) -> Double {
            let v = opts[prefix + "/" + key]
            if let s = v as? String, let d = Double(s) { return d }
            if let n = v as? NSNumber { return n.doubleValue }
            return 0
        }
        guard num("vr_plain") < 0.5, num("vr_source_layout") < 2.5, num("vr_flat_mono") > 0.5 else { return (1, 1) }
        switch Int(num("vr_pack").rounded()) {
        case 1: return (1, 2)
        case 2: return (1, 1)
        default: return (2, 1)
        }
    }

    /// The render facts for an SDR source rendered by this instance. nil unless the source verdict is SDR and the look validates: an HDR source is refused, never guessed.
    /// colorPreservationValidated is false on purpose (no mastering display survives an SDR bake); the look modifies pixels; primaries are forced to bt.709, so no gamut remap.
    public static func plannedStatement(look: PhotonLookSnapshot, sourceVerdict: TransferKind?) -> RenderStatement? {
        guard sourceVerdict == .sdr, (try? look.validate()) != nil else { return nil }
        return RenderStatement(renderPath: .displayReferredSDR, transferIntent: .sdr, framesBakedAsSeen: true,
                               colorPreservationValidated: false, pixelsModifiedByLook: true, gamutRemappedByLook: false)
    }

    /// The per-run feed time base. `preferred` (the 1/1_000_000 wire clock) when every pts and duration of the plan is exact in it (unchanged behaviour for those plans); otherwise 1/L with L = the
    /// least common multiple of the plan's own reduced denominators (num forced to 1), which represents every pts and duration exactly by construction (a QuickTime 1/600 recording: L = 600,
    /// 16666.67 us frames are 10 ticks). Never rounded: refuses (timingNotRepresentable) when L does not fit an Int32 or a denominator is not positive.
    public static func feedTimeBase(for plan: ExportSourcePtsPlan, preferred: ExportTimeBase) throws -> ExportTimeBase {
        if (try? ticks(from: plan, timeBase: preferred)) != nil { return preferred }
        func gcd(_ a: Int64, _ b: Int64) -> Int64 { var x = a == .min ? Int64.max : abs(a), y = b == .min ? Int64.max : abs(b); while y != 0 { (x, y) = (y, x % y) }; return x == 0 ? 1 : x }
        var l: Int64 = 1
        func fold(_ num: Int64, _ den: Int64, _ what: String) throws {
            guard den > 0 else { throw PhotonExportProducerError.timingNotRepresentable("\(what): denominator \(den)") }
            let d = den / gcd(num, den)
            let (m, o) = l.multipliedReportingOverflow(by: d / gcd(l, d))
            guard !o, m <= Int64(Int32.max) else { throw PhotonExportProducerError.timingNotRepresentable("\(what): the plan's common denominator does not fit a 32-bit time base") }
            l = m
        }
        for e in plan.entries {
            try fold(e.ptsNum, e.ptsDen, "pts")
            if let dn = e.durationNum, let dd = e.durationDen { try fold(dn, dd, "duration") }
        }
        return ExportTimeBase(num: 1, den: Int32(l))
    }

    /// The plan's exact rationals as ticks of `timeBase`, one pts and one optional duration per frame, via the same conversion PhotonExportProducer uses (exact or refused).
    public static func ticks(from plan: ExportSourcePtsPlan, timeBase: ExportTimeBase) throws -> (pts: [Int64], durations: [Int64?]) {
        var pts: [Int64] = [], durs: [Int64?] = []
        for e in plan.entries {
            pts.append(try PhotonExportProducer.ticks(num: e.ptsNum, den: e.ptsDen, tb: timeBase, what: "pts"))
            if let dn = e.durationNum, let dd = e.durationDen { durs.append(try PhotonExportProducer.ticks(num: dn, den: dd, tb: timeBase, what: "duration")) } else { durs.append(nil) }
        }
        return (pts, durs)
    }

    /// 8-bit RGBA to RGBA64LE: each channel c becomes c * 257 (exact replicate of the byte into both halves), little-endian. Stride in = bytes per source row (>= 4 x width).
    public static func widenRGBA8(_ src: Data, stride: Int, width: Int, height: Int) throws -> Data {
        guard width > 0, height > 0, stride >= width * 4, src.count >= stride * (height - 1) + width * 4 else { throw ExportMpvRenderError.frame("rgba8 buffer too small for \(width)x\(height) stride \(stride)") }
        var out = Data(count: width * height * 8)
        out.withUnsafeMutableBytes { (d: UnsafeMutableRawBufferPointer) in
            src.withUnsafeBytes { (s: UnsafeRawBufferPointer) in
                var o = 0
                for y in 0..<height {
                    let row = y * stride
                    for x in 0..<(width * 4) { let v = s[row + x]; d[o] = v; d[o + 1] = v; o += 2 }
                }
            }
        }
        return out
    }
}

/// Where the second instance finds its binary and config dir (call site: AppDelegate.findMPV and AppDelegate.writableMPVConfigDir, the playing player's own).
public struct ExportMpvLocation { public let mpvPath: String; public let configDir: String; public init(mpvPath: String, configDir: String) { self.mpvPath = mpvPath; self.configDir = configDir } }

/// An ExportRGBA64FrameFeed over an ExportMpvFrameSource. SINGLE-RUN like the other producer: frames() is entered once. The render statement is set only after the instance has proved the
/// look (verify) for THIS job; before that it is nil.
public final class ExportMpvRenderProducer: ExportRGBA64FrameFeed {
    public let timeBase: ExportTimeBase
    public let sourceIdentity: ExportSourceIdentity
    public let expectedFrameCount: Int64
    private let source: ExportMpvFrameSource
    private let look: PhotonLookSnapshot
    private let mediaPath: String
    private let run: ExportProducerRunContext?
    private let sourceVerdict: TransferKind?
    private let lock = NSLock()
    private var claimed = false, stopRequested = false, releasedFlag = false
    private var statement: RenderStatement?
    /// One lifecycle row per phase (call site: ExportAsSeenAction.diagRow("render", $0), kind=export-lifecycle). Full text, any thread, never throws. Default: silent.
    private let log: (String) -> Void

    public init(source: ExportMpvFrameSource, look: PhotonLookSnapshot, mediaPath: String, timeBase: ExportTimeBase, sourceIdentity: ExportSourceIdentity,
                expectedFrameCount: Int64, sourceVerdict: TransferKind?, runContext: ExportProducerRunContext?, log: @escaping (String) -> Void = { _ in }) {
        self.log = log
        self.sourceVerdict = sourceVerdict
        self.source = source; self.look = look; self.mediaPath = mediaPath; self.timeBase = timeBase; self.sourceIdentity = sourceIdentity
        self.expectedFrameCount = expectedFrameCount; self.run = runContext
    }

    public var runContext: ExportProducerRunContext? { lock.lock(); defer { lock.unlock() }; return releasedFlag || stopRequested ? nil : run }
    /// nil until the instance proved the look for this job; then the statement of ExportMpvLook.plannedStatement (SDR only).
    public var renderStatement: RenderStatement? { lock.lock(); defer { lock.unlock() }; return statement }
    public var releasePending: Bool { source.closePending }

    public func release() {
        lock.lock(); let first = !releasedFlag; releasedFlag = true; lock.unlock()
        guard first else { return }
        log("render release: closing the second mpv instance")
        source.cancel(); source.close()
    }
    public func interrupt() {
        lock.lock(); stopRequested = true; lock.unlock()
        log("render interrupt: stop requested, cancelling the second mpv instance")
        source.cancel()
    }
    private var isInterrupted: Bool { lock.lock(); defer { lock.unlock() }; return stopRequested }

    public func frames(job: ExportJob, deliver: (ExportRGBA64Frame) throws -> Void) throws {
        lock.lock()
        guard !claimed else { lock.unlock(); throw ExportMpvRenderError.wrongState("frames is single-run: already admitted") }
        guard !releasedFlag else { lock.unlock(); throw ExportMpvRenderError.wrongState("frames after release") }
        claimed = true; lock.unlock()
        let t0 = Date()
        func secs() -> String { String(format: "%.1f", Date().timeIntervalSince(t0)) }
        var delivered: Int64 = 0
        var firstFrameSeconds: String? = nil
        // every terminal path writes exactly one row naming how it ended: done, stopped, or the typed failure
        defer {
            let ended = isInterrupted ? "stopped" : (delivered == expectedFrameCount ? "done" : "failed")
            log("render \(ended): delivered=\(delivered)/\(expectedFrameCount) firstFrameAfter=\(firstFrameSeconds ?? "none") s elapsed=\(secs()) s")
        }
        do {
        log("render start: frames=\(expectedFrameCount) raster=\(job.raster.w)x\(job.raster.h) path=\(mediaPath)")
        if isInterrupted { throw ExportPipelineError.stopped }
        guard let planned = ExportMpvLook.plannedStatement(look: look, sourceVerdict: sourceVerdict) else { throw ExportMpvRenderError.hdrSourceRefused }
        // The instance renders the look at job.raster itself (ExportMpvProcessSource: a window screenshot of that size), so mpv's scaler runs before photon-grain's OUTPUT hook and the grain is made at the export size, as playback makes it at the window size.
        try source.open(path: mediaPath, look: look, width: job.raster.w, height: job.raster.h)
        try ExportMpvLook.verify(look: look, readback: { try source.readback(property: $0) })
        lock.lock(); statement = planned; lock.unlock()
        log("render ready: instance open and look verified after \(secs()) s (this is the preparing time before the first frame)")
        var lastPTS: Int64? = nil
        var encodeMs = 0.0
        var lastLaneFrames = 0, lastLaneMs = 0.0
        var readbackMs = 0.0, readbackFrames = 0
        while let raw = try source.nextFrame() {
            if isInterrupted { throw ExportPipelineError.stopped }
            guard raw.width == job.raster.w, raw.height == job.raster.h else { throw ExportMpvRenderError.frame("raster \(raw.width)x\(raw.height) is not the planned \(job.raster.w)x\(job.raster.h)") }
            guard raw.pts >= 0 else { throw ExportFrameError.pts("negative pts \(raw.pts)") }
            if let l = lastPTS { guard raw.pts > l else { throw ExportFrameError.pts("pts \(raw.pts) after \(l)") } }
            lastPTS = raw.pts
            let data: Data, stride: Int
            switch raw.layout {
            case .rgba8: data = try ExportMpvLook.widenRGBA8(raw.data, stride: raw.stride, width: raw.width, height: raw.height); stride = raw.width * 8
            case .rgba64le:
                guard raw.stride >= raw.width * 8, raw.data.count >= raw.stride * (raw.height - 1) + raw.width * 8 else { throw ExportMpvRenderError.frame("rgba64 buffer too small") }
                data = raw.data; stride = raw.stride
            }
            let tEnc = Date()
            try deliver(ExportRGBA64Frame(data: data, stride: stride, width: raw.width, height: raw.height, pts: raw.pts, duration: raw.duration,
                                          colorTuple: .sdr709, ordinal: delivered))
            encodeMs += Date().timeIntervalSince(tEnc) * 1000
            if let rb = source.takeReadbackCost(), rb.frames > 0 { readbackMs += rb.ms; readbackFrames += rb.frames }
            delivered += 1
            // A cost row every 25 frames (199eo item 6): average ms per frame of each stage over those frames; encode = the deliver
            // call (scale, queue and encoder feed). The owner's 02:41 run was 48 frames long, so the old 100-frame cadence printed no
            // row at all and the tail could not be attributed. The final row is written once below, so every run is measurable.
            if delivered % 25 == 0, let c = source.takeCost(), c.frames > 0 {
                let n = Double(c.frames)
                // The stages are disjoint: on the libmpv path the source's "screenshot" column is render+readback, so the
                // readback is taken out of it here; the png path reports no readback and the column is left as it was.
                let rbPer = readbackFrames > 0 ? readbackMs / Double(readbackFrames) : 0
                // A negative here means the readback cost more than the whole screenshot column, which is a
                // real reading and must not vanish into a clamp: the row keeps the raw figure in render-clamped.
                let renderRaw = c.shot / n - rbPer
                let renderPer = renderRaw < 0 ? 0 : renderRaw
                let clampMark = renderRaw < 0 ? String(format: " render-clamped=%.1f", renderRaw) : ""
                // The encode column is the whole deliver call: the C bridge's sws conversion plus the encoder itself. The bridge
                // times the conversion on its own (gor_export_stage_cost), so this row prints it apart and leaves the encoder
                // call as the remainder. A window the bridge does not cover is never subtracted: the row stays the old one and
                // says how many frames the stage window actually had.
                let lane = ExportEncodeLaneSnapshot.last()
                let laneFrames = lane.frames - lastLaneFrames
                let laneMs = lane.ms - lastLaneMs
                lastLaneFrames = lane.frames; lastLaneMs = lane.ms
                let stage = ExportRunConstruction.drainStageCost()
                if let s = stage { ExportStageCostSnapshot.publish(.init(swsMs: s.swsMs, muxMs: s.muxMs, frames: s.frames)) }
                let stageCovers = stage.map { $0.frames > 0 && Int64($0.frames) == Int64(c.frames) } ?? false
                if let s = stage, stageCovers, laneFrames > 0 {
                    let sn = Double(s.frames)
                    let convPer = s.swsMs / sn, muxPer = s.muxMs / sn
                    // encode is the lane's own wall for this window (sws conversion plus the encoder call); encode-call
                    // takes the conversion out; handoff is what the producer waited for the slot.
                    let lanePer = laneMs / Double(laneFrames)
                    let laneMark = laneFrames == Int(c.frames) ? "" : String(format: " lane-frames=%d", laneFrames)
                    log(String(format: "render cost frames=%lld last%d ms/frame: frame-step=%.1f render=%.1f readback=%.1f decode=%.1f convert=%.1f encode-call=%.1f encode=%.1f handoff=%.1f mux=%.1f%@%@", delivered, c.frames, c.step / n, renderPer, rbPer, c.decode / n, convPer, lanePer - convPer, lanePer, encodeMs / n, muxPer, clampMark, laneMark))
                } else {
                    let stageMark = stage == nil ? "" : String(format: " stage-frames=%lld", Int64(stage!.frames))
                    log(String(format: "render cost frames=%lld last%d ms/frame: frame-step=%.1f render=%.1f readback=%.1f decode=%.1f encode=%.1f%@%@", delivered, c.frames, c.step / n, renderPer, rbPer, c.decode / n, encodeMs / n, clampMark, stageMark))
                }
                encodeMs = 0; readbackMs = 0; readbackFrames = 0
            }
            if firstFrameSeconds == nil { firstFrameSeconds = secs(); log("render first frame after \(firstFrameSeconds!) s pts=\(raw.pts)") }
        }
        // One last cost row whatever the frame count: a run shorter than the cadence above still reports where its time went.
        if let c = source.takeCost(), c.frames > 0 {
            let n = Double(c.frames)
            let rbPer = readbackFrames > 0 ? readbackMs / Double(readbackFrames) : 0
            let renderRaw = c.shot / n - rbPer
            let renderPer = renderRaw < 0 ? 0 : renderRaw
            let clampMark = renderRaw < 0 ? String(format: " render-clamped=%.1f", renderRaw) : ""
            // Same split as the cadence row above, on the final window.
            let stage = ExportRunConstruction.drainStageCost()
            if let s = stage { ExportStageCostSnapshot.publish(.init(swsMs: s.swsMs, muxMs: s.muxMs, frames: s.frames)) }
            let stageCovers = stage.map { $0.frames > 0 && Int64($0.frames) == Int64(c.frames) } ?? false
            // The final row measures the same window as the cadence row: the lane counters and the last printed values
            // live outside the cadence block, so this block reads and advances them itself.
            let lane = ExportEncodeLaneSnapshot.last()
            let laneFrames = lane.frames - lastLaneFrames
            let laneMs = lane.ms - lastLaneMs
            lastLaneFrames = lane.frames; lastLaneMs = lane.ms
            if let s = stage, stageCovers, laneFrames > 0 {
                let sn = Double(s.frames)
                let convPer = s.swsMs / sn, muxPer = s.muxMs / sn
                let lanePer = laneMs / Double(laneFrames)
                let laneMark = laneFrames == Int(c.frames) ? "" : String(format: " lane-frames=%d", laneFrames)
                log(String(format: "render cost frames=%lld final%d ms/frame: frame-step=%.1f render=%.1f readback=%.1f decode=%.1f convert=%.1f encode-call=%.1f encode=%.1f handoff=%.1f mux=%.1f%@%@", delivered, c.frames, c.step / n, renderPer, rbPer, c.decode / n, convPer, lanePer - convPer, lanePer, encodeMs / n, muxPer, clampMark, laneMark))
            } else {
                let stageMark = stage == nil ? "" : String(format: " stage-frames=%lld", Int64(stage!.frames))
                log(String(format: "render cost frames=%lld final%d ms/frame: frame-step=%.1f render=%.1f readback=%.1f decode=%.1f encode=%.1f%@%@", delivered, c.frames, c.step / n, renderPer, rbPer, c.decode / n, encodeMs / n, clampMark, stageMark))
            }
        }
        guard delivered == expectedFrameCount else { throw ExportMpvRenderError.countMismatch(delivered: delivered, expected: expectedFrameCount) }
        } catch {
            // the typed error text goes in a row of its own (the 13:14 run ended with only its type name in the logs, and the terminal line showed backendHung instead)
            log("render error: \(error)")
            throw error
        }
    }
}

// MARK: - ExportMpvPlayingState
// The playing mpv's own render state (199em item 2): the scripts it loads (its own load-scripts and scripts options plus the scripts directory, mpv's own autoload rule; there is no client-list property in this mpv, the 12:48 run proved it), its script-opts, its vf chain, its cscale, its osd raster. Nothing here is a constant of ours: every value is read from the playing instance, and a
public struct ExportMpvPlayingState: Equatable {
    public var vfJSON: String                   // `vf` as compact JSON with sorted keys ("" = empty chain)
    public var cscale: String                   // `cscale` ("" = not set on the playing mpv: not pinned, not compared)
    public var osdWidth: Int, osdHeight: Int    // `osd-dimensions` w/h (the playing window raster, logged next to the render instance's own)

    public init(vfJSON: String, cscale: String, osdWidth: Int, osdHeight: Int) {
        self.vfJSON = vfJSON; self.cscale = cscale; self.osdWidth = osdWidth; self.osdHeight = osdHeight
    }

    public enum ReadError: Error, Equatable { case missing([String]) }

    /// `query` returns mpv's native value for a property (JSON-decoded), or nil when the playing instance did not answer. EVERY required property is queried and ALL missing ones are named in one error.
    public static func read(query: (String) -> Any?) throws -> ExportMpvPlayingState {
        var missing: [String] = []
        let vf = query("vf") as? [Any]; if vf == nil { missing.append("vf") }
        let cs = (query("cscale") as? String) ?? ""
        let dims = query("osd-dimensions") as? [String: Any]
        let w = (dims?["w"] as? NSNumber)?.intValue, h = (dims?["h"] as? NSNumber)?.intValue
        if w == nil || h == nil { missing.append("osd-dimensions") }
        guard missing.isEmpty, let vf, let w, let h else { throw ReadError.missing(missing) }
        return ExportMpvPlayingState(vfJSON: vf.isEmpty ? "" : compactJSON(vf), cscale: cs, osdWidth: w, osdHeight: h)
    }

    static func compactJSON(_ v: Any) -> String {
        guard JSONSerialization.isValidJSONObject(v), let d = try? JSONSerialization.data(withJSONObject: v, options: [.sortedKeys]), let s = String(data: d, encoding: .utf8) else { return "" }
        return s
    }
}


// MARK: - ExportMpvProcessSource.swift
// Export station (199el item 1, route P1). The concrete ExportMpvFrameSource: a SECOND shipped-mpv process (never the playing one), own temp directory and IPC socket, started
// only for one export and ended with it or with gor (MPVLifeline). Frames come from `screenshot-to-file ... window` as PNG (a window of exactly the job raster, so mpv scales before the OUTPUT-hook grain), decoded WITHOUT colour conversion (the CGImage's own
// sample bytes, or a refusal), at most two PNG files exist at a time, each is size-capped and deleted right after it is read.
// The shaders-apply probe (probeShadersApply) proves the look reaches screenshot mode on this instance before any frame is delivered; a look with shaders that does not change
// the frame fails the job closed.

#if canImport(Darwin) && canImport(ImageIO)
public final class ExportMpvProcessSource: ExportMpvFrameSource {
    public struct Config {
        public var mpvPath: String
        public var configDir: String                 // the gor config dir the playing mpv uses (Photon scripts live in configDir/scripts)
        public var scriptOpts: [String]              // UNUSED (kept so callers compile)
        /// The playing mpv's vf and cscale (only those two are used; no script runs in this instance, 199eo item 1). nil = not pinned (tests only).
        public var playing: ExportMpvPlayingState?
        /// The grain clock (199eo item 2): GR_ANIM_BUCKET = floor(pts seconds * rate) + offset, set before every screenshot. nil = no grain clock (the look has no photon-grain bucket).
        public var grainRate: Double
        public var grainOffset: Double
        public var ptsTicks: [Int64]                 // the plan's presentation timestamps in ticks of `timeBase`, one per frame, strictly increasing
        public var timeBase: ExportTimeBase
        public var durationTicks: [Int64?]           // the plan's own per-frame durations (same count as ptsTicks), nil where the plan has none
        public var frameTimeoutSeconds: Double
        /// How long the instance may take to open the file and show its first frame. Separate from the per-frame timeout: a
        /// large film on a slow disk legitimately needs longer than 20 s to open, and the old shared constant refused it.
        public var loadTimeoutSeconds: Double
        /// Options that keep the second instance's window out of the way (all exist in mpv 0.41: window-minimized). Empty = none. If mpv rejects them the instance is started once more without them and that is logged.
        public var windowHideOptions: [String]
        /// true: frame 0 of the probe is kept as probe.png + probe-<layout>-<w>x<h>.raw in NSTemporaryDirectory()/gor-xm-probe (two files, overwritten each run) for tools/export_mpv_png_compare.py.
        public var keepProbeFrame: Bool
        public init(mpvPath: String, configDir: String, scriptOpts: [String], ptsTicks: [Int64], durationTicks: [Int64?], timeBase: ExportTimeBase, frameTimeoutSeconds: Double = 20,
                    loadTimeoutSeconds: Double = 60,
                    windowHideOptions: [String] = [], keepProbeFrame: Bool = false, playing: ExportMpvPlayingState? = nil, grainRate: Double = 0, grainOffset: Double = 0) {
            self.grainRate = grainRate; self.grainOffset = grainOffset
            self.playing = playing
            self.mpvPath = mpvPath; self.configDir = configDir; self.scriptOpts = scriptOpts; self.ptsTicks = ptsTicks; self.durationTicks = durationTicks; self.timeBase = timeBase
            self.frameTimeoutSeconds = frameTimeoutSeconds; self.loadTimeoutSeconds = loadTimeoutSeconds
            self.windowHideOptions = windowHideOptions; self.keepProbeFrame = keepProbeFrame
        }
    }

    private let cfg: Config
    private let diag: (String) -> Void
    private let lock = NSLock()
    private var process: Process?
    private var dir: String?
    private var socketPath: String?
    private var look: PhotonLookSnapshot?
    private var width = 0, height = 0
    private var index = 0
    private var requestId = 0
    private var cancelled = false, closed = false, closing = false
    private var lastTimePos: Double?
    private var settleRetried = 0, settleFrames = 0
    private var heldTail = 0
    private var optsMap: [String: String] = [:], bucketKey: String?
    private var costStep = 0.0, costShot = 0.0, costDecode = 0.0, costFrames = 0

    public init(config: Config, diag: @escaping (String) -> Void) { self.cfg = config; self.diag = diag }

    public var closePending: Bool { lock.lock(); defer { lock.unlock() }; return closing && (process?.isRunning ?? false) }

    // MARK: lifecycle
    public func open(path: String, look: PhotonLookSnapshot, width: Int, height: Int) throws {
        lock.lock(); guard process == nil, !closed else { lock.unlock(); throw ExportMpvRenderError.wrongState("render instance already opened or closed") }; lock.unlock()
        guard width > 0, height > 0, !cfg.ptsTicks.isEmpty, cfg.durationTicks.count == cfg.ptsTicks.count else { throw ExportMpvRenderError.frame("no raster or no planned frames") }
        let d = NSTemporaryDirectory() + "gor-xm-" + String(UUID().uuidString.prefix(8))
        try FileManager.default.createDirectory(atPath: d, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        let sock = d + "/i.sock"
        guard sock.utf8.count < 100 else { try? FileManager.default.removeItem(atPath: d); throw ExportMpvRenderError.frame("ipc socket path is too long for a unix socket") }
        // The playing player's launch recipe (AppDelegate launchMPVImplementation) minus everything that is display state: no audio, no osc, no subtitles, no window input.
        var args = [
            "--config-dir=\(cfg.configDir)", "--input-ipc-server=\(sock)", "--idle=yes", "--force-window=yes", "--keep-open=always", "--pause",
            // Frames are "window" screenshots of exactly width x height backing pixels: an explicit --geometry size is applied last (mpv 0.41 win_state.c) and is in backing pixels on macOS (mac/common.swift getWindowGeometry); keepaspect=no fills the window; the window-mode target is pinned to the "video"-mode target (sRGB, BT.709 via fixedOptions target-prim, no ICC, no dither), because vo_gpu_next.c video_screenshot applies the target options only in window mode.
            "--no-border", "--no-osc", "--no-input-default-bindings", "--no-native-fs", "--geometry=\(width)x\(height)+0+0", "--keepaspect=no", "--target-trc=srgb", "--target-peak=auto", "--icc-profile-auto=no", "--dither-depth=no", "--macos-app-activation-policy=prohibited",
            "--load-scripts=no", "--no-ontop", "--ao=null", "--rebase-start-time=no", "--save-position-on-quit=no", "--cache=no", "--hr-seek=yes",
            "--screenshot-format=png", "--screenshot-high-bit-depth=yes", "--screenshot-png-compression=1", "--screenshot-directory=\(d)",
            "--msg-level=all=error,shader=v", "--term-status-msg=", "--log-file=\(d)/render-mpv.log",
        ]
        for (k, v) in ExportMpvLook.fixedOptions { args.append("--\(k)=\(v)") }
        // Geometry is a launch option, not a later IPC set: mpv applies video-crop (and rotate/aspect) only when the next frame is presented, so a crop set while paused on
        // frame 0 left frame 0's screenshot at the full size (owner run 2026-11-29: 1440x1080 against the planned 1440x1064). The IPC apply and readback below stay as they are.
        for key in ["video-crop", "video-rotate", "video-aspect-override"] { if let v = look.properties[key], !v.isEmpty { args.append("--\(key)=\(v)") } }
        // No script runs in this instance (199eo item 1): the look is the snapshot (the 10 F1 properties, applied over IPC after the file is loaded) plus a per-frame GR_ANIM_BUCKET (grain clock).
        args.append(path)
        lock.lock(); self.dir = d; self.socketPath = sock; self.look = look; self.width = width; self.height = height; lock.unlock()
        func launch(_ extra: [String]) throws -> Process {
            let q = Process(); q.executableURL = URL(fileURLWithPath: cfg.mpvPath)
            q.arguments = Array(args.dropLast()) + extra + [path]
            q.standardOutput = FileHandle.nullDevice; q.standardError = FileHandle.nullDevice
            try? FileManager.default.removeItem(atPath: sock)
            try MPVLifeline.run(q)
            return q
        }
        var p: Process
        do { p = try launch(cfg.windowHideOptions) } catch { removeDir(); throw ExportMpvRenderError.frame("second mpv instance did not start: \(error)") }
        // Publish the process at once: a close() landing before publication would read process == nil and kill nothing, and the
        // closed flag is already consumed, so the release chain's later close() returns early and the instance leaks until gor exits.
        lock.lock(); process = p; lock.unlock()
        if !cfg.windowHideOptions.isEmpty {
            // an option this mpv does not know makes it exit at start: say so and start once more without the window options
            let probeEnd = Date().addingTimeInterval(1.5)
            while Date() < probeEnd, p.isRunning, !FileManager.default.fileExists(atPath: sock) { usleep(20_000) }
            if !p.isRunning && !FileManager.default.fileExists(atPath: sock) {
                diag("export-render: mpv exited at start with \(cfg.windowHideOptions); starting again without window options (the window may be visible)")
                do { p = try launch([]) } catch { removeDir(); throw ExportMpvRenderError.frame("second mpv instance did not start: \(error)") }
                lock.lock(); process = p; lock.unlock()
            }
        }
        // A close() that landed before publication killed nothing: honour it now, on the live process (the instance is idle, EOF on
        // the lifeline is its own quit request).
        lock.lock(); let alreadyClosed = closed; lock.unlock()
        if alreadyClosed { MPVLifeline.close(for: p); removeDir(); throw ExportPipelineError.stopped }
        // wait for the socket, then for the file to be loaded and paused at its first frame: the LOAD timeout, not the
        // per-frame one (a large film on a slow disk took longer than 20 s and was refused as "did not load")
        let end = Date().addingTimeInterval(cfg.loadTimeoutSeconds)
        while !FileManager.default.fileExists(atPath: sock) {
            if !p.isRunning || Date() > end || isCancelled { close(); throw ExportMpvRenderError.frame("second mpv instance has no ipc socket") }
            usleep(20_000)
        }
        while true {
            if isCancelled { close(); throw ExportPipelineError.stopped }
            if let v = try? propertyString("time-pos"), Double(v) != nil, (try? propertyString("pause")) == "yes", (try? propertyString("idle-active")) == "no" { break }
            if !p.isRunning || Date() > end { close(); throw ExportMpvRenderError.frame("second mpv instance did not load the file within \(Int(cfg.frameTimeoutSeconds)) s") }
            usleep(30_000)
        }
        try applyLook(look)
        try pinPlayingState()
        diag("export-render: instance up pid=\(p.processIdentifier) dir=\(d) frames=\(cfg.ptsTicks.count) raster=\(width)x\(height)")
        try probeShadersApply(look: look)
    }

    // MARK: playing state (vf, cscale)
    /// After the look pin: the playing mpv's vf chain and cscale are set whole, then read back and compared (no script runs here, so nothing else touches them).
    /// A difference fails the job by name. The same comparison runs every 50 frames with the shader files (checkShadersUnchanged).
    private func pinPlayingState() throws {
        guard let playing = cfg.playing else { return }
        if playing.vfJSON.isEmpty { _ = try command(["set_property", "vf", [Any]()]) }
        else if let list = (try? JSONSerialization.jsonObject(with: Data(playing.vfJSON.utf8))) as? [Any] { _ = try command(["set_property", "vf", list]) }
        else { throw ExportMpvRenderError.frame("the playing vf chain is not a JSON array") }
        if !playing.cscale.isEmpty { _ = try command(["set_property", "cscale", playing.cscale]) }
        try checkPlayingState()
        diag("export-render: pinned vf=\(playing.vfJSON.isEmpty ? "none" : String(playing.vfJSON.prefix(160))) cscale=\(playing.cscale.isEmpty ? "unset on the playing mpv (not pinned)" : playing.cscale)")
    }
    private func checkPlayingState() throws {
        guard let playing = cfg.playing else { return }
        let vf = try readback(property: "vf")
        guard vf == (playing.vfJSON.isEmpty ? "" : Self.reCanon(playing.vfJSON)) else { throw ExportMpvRenderError.lookNotApplied(property: "vf", wanted: String(playing.vfJSON.prefix(200)), got: String(vf.prefix(200))) }
        if !playing.cscale.isEmpty {
            let cs = try readback(property: "cscale")
            guard cs == playing.cscale else { throw ExportMpvRenderError.lookNotApplied(property: "cscale", wanted: playing.cscale, got: cs) }
        }
        // the ten look properties must still be the snapshot's (a script of this instance re-deriving one fails the job here, not silently after frames)
        if let look { try ExportMpvLook.verify(look: look, readback: { try self.readback(property: $0) }) }
    }
    private static func reCanon(_ json: String) -> String { (try? JSONSerialization.jsonObject(with: Data(json.utf8))).flatMap { canonicalString($0) } ?? json }

    /// The value in the playing mpv's canonical form (see canonicalString): read natively, so lists and maps compare with the snapshot's own text.
    public func readback(property: String) throws -> String {
        let r = try command(["get_property", property])
        guard let text = Self.canonicalString(r["data"]) else { throw ExportMpvRenderError.frame("property \(property) has a value type the look cannot compare") }
        return text
    }

    public func cancel() { lock.lock(); cancelled = true; lock.unlock() }
    private var isCancelled: Bool { lock.lock(); defer { lock.unlock() }; return cancelled }

    public func close() {
        lock.lock(); if closed { lock.unlock(); return }; closed = true; closing = true; cancelled = true
        let p = process; lock.unlock()
        if let p {
            MPVLifeline.close(for: p)   // EOF on the lifeline is mpv's own quit request
            DispatchQueue.global().async { [weak self] in
                let deadline = Date().addingTimeInterval(2)
                while p.isRunning && Date() < deadline { usleep(50_000) }
                if p.isRunning { kill(p.processIdentifier, SIGKILL); p.waitUntilExit() }
                self?.removeDir()
                self?.lock.lock(); self?.closing = false; self?.lock.unlock()
            }
        } else { removeDir(); lock.lock(); closing = false; lock.unlock() }
    }
    private func removeDir() { lock.lock(); let d = dir; dir = nil; lock.unlock(); if let d { try? FileManager.default.removeItem(atPath: d) } }

    // MARK: IPC (one connection per command; replies matched by request_id)
    private func command(_ args: [Any], timeout: Double = 10) throws -> [String: Any] {
        lock.lock(); requestId += 1; let rid = requestId; let sock = socketPath; lock.unlock()
        guard let sock, let data = try? JSONSerialization.data(withJSONObject: ["command": args, "request_id": rid] as [String: Any]), let line = String(data: data, encoding: .utf8) else { throw ExportMpvRenderError.frame("ipc command could not be formed") }
        for reply in IPCClient.socketRoundtrip(path: sock, payload: line, timeout: timeout) {
            guard let jd = reply.data(using: .utf8), let obj = (try? JSONSerialization.jsonObject(with: jd)) as? [String: Any], (obj["request_id"] as? Int) == rid else { continue }
            guard (obj["error"] as? String) == "success" else { throw ExportMpvRenderError.frame("mpv refused \(args.first ?? "?"): \(obj["error"] as? String ?? "no error field")") }
            return obj
        }
        throw ExportMpvRenderError.frame("no reply from the render instance for \(args.first ?? "?")")
    }
    private func propertyString(_ name: String) throws -> String {
        let r = try command(["get_property_string", name])
        guard let s = r["data"] as? String else { throw ExportMpvRenderError.frame("property \(name) has no string value") }
        return s
    }

    // MARK: look
    private var shaderDigests: [String: String] = [:]
    /// The snapshot's 10 F1 properties as the values the playing mpv reported (photon-common.lua canonical_prop_string): glsl-shaders = compact JSON array of paths, glsl-shader-opts = compact
    /// JSON object, scalars = their canonical text. glsl-shader-opts goes first (the shader reads its opts when it is set), then glsl-shaders, then the scalars.
    private func applyLook(_ look: PhotonLookSnapshot) throws {
        let order = ["glsl-shader-opts", "glsl-shaders"] + look.properties.keys.filter { $0 != "glsl-shader-opts" && $0 != "glsl-shaders" }.sorted()
        for name in order {
            guard let value = look.properties[name], !value.isEmpty else { continue }
            if name == "glsl-shaders" {
                guard let data = value.data(using: .utf8), let list = (try? JSONSerialization.jsonObject(with: data)) as? [String], !list.isEmpty else { throw ExportMpvRenderError.frame("glsl-shaders is not a JSON array of paths") }
                for path in list {
                    let resolved = path.hasPrefix("~~/") ? cfg.configDir + "/" + path.dropFirst(3) : path
                    guard resolved.hasPrefix("/"), let digest = Self.fileDigest(resolved) else { throw ExportMpvRenderError.frame("shader file \(path) cannot be resolved or read: the look cannot be reproduced") }
                    shaderDigests[resolved] = digest
                }
                _ = try command(["set_property", name, list])
            } else if name == "glsl-shader-opts" {
                guard let data = value.data(using: .utf8), let map = (try? JSONSerialization.jsonObject(with: data)) as? [String: String] else { throw ExportMpvRenderError.frame("glsl-shader-opts is not a JSON object of strings") }
                optsMap = map
                bucketKey = map.keys.first { $0.hasSuffix("GR_ANIM_BUCKET") }
                _ = try command(["set_property", name, map])
            } else {
                try setScalar(name, value)
            }
        }
        diag("export-render: look applied properties=\(order.filter { (look.properties[$0] ?? "").isEmpty == false }.joined(separator: ",")) shaderFiles=\(shaderDigests.count)")
    }
    /// A scalar F1 property from its canonical text, set as the NATIVE value (a flag takes a JSON bool, an int an int, a float a number, a choice or path a string). set_property_string was the
    /// 13:46 failure: mpv's flag/int/float options refuse the canonical text "false" / "true" / "203.5" through it ("unsupported format", reproduced on mpv 0.34.1: deinterlace "false" and "true"
    /// refused, gamma "0.5" refused). If mpv refuses the native value, the text is tried once through set_property_string; a refusal of both names the property, the value and both errors.
    private func setScalar(_ name: String, _ text: String) throws {
        do { _ = try command(["set_property", name, ExportMpvLook.nativeValue(text)]); return }
        catch let first as ExportMpvRenderError {
            do { _ = try command(["set_property_string", name, text]) }
            catch let second as ExportMpvRenderError { throw ExportMpvRenderError.frame("look property \(name)=\(text) refused by mpv as native value (\(first)) and as text (\(second))") }
        }
    }
    /// The shader files the look names are written by the playing session's scripts (photon-grain-shader-a/b.glsl are rewritten when controls change). They are hashed at open and re-hashed
    /// during the run; a change fails the job closed, so a frame is never baked with a shader other than the one the look named.
    private func checkShadersUnchanged() throws {
        try checkPlayingState()
        for (path, digest) in shaderDigests where Self.fileDigest(path) != digest { throw ExportMpvRenderError.frame("shader file \(path) changed on disk during the export: the look moved") }
    }
    static func fileDigest(_ path: String) -> String? {
        guard let d = try? Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe), d.count <= 4 << 20 else { return nil }
        return SHA256.hash(data: d).map { String(format: "%02x", $0) }.joined()
    }
    /// photon-common.lua canonical_prop_string, over the native value mpv's IPC returns: nil/null/empty container -> "", bool -> true/false, integral number < 2^53 -> %d else %.17g,
    /// string -> itself, array -> compact JSON, object -> compact JSON with bytewise-sorted keys. Inside containers strings are escaped as the script does (control bytes, quote, backslash -> \u00xx).
    static func canonicalString(_ v: Any?) -> String? {
        func esc(_ s: String) -> String { "\"" + s.unicodeScalars.map { u in (u.value < 0x20 || u.value == 0x7f || u == "\"" || u == "\\") ? String(format: "\\u%04x", u.value) : String(u) }.joined() + "\"" }
        func num(_ n: NSNumber) -> String { let d = n.doubleValue; return (d == d.rounded() && abs(d) < 9007199254740992) ? String(Int64(d)) : String(format: "%.17g", d) }
        func enc(_ v: Any?) -> String {
            switch v {
            case nil, is NSNull: return "null"
            case let n as NSNumber: return CFGetTypeID(n) == CFBooleanGetTypeID() ? (n.boolValue ? "true" : "false") : num(n)
            case let s as String: return esc(s)
            case let a as [Any]: return "[" + a.map { enc($0) }.joined(separator: ",") + "]"
            case let m as [String: Any]: return "{" + m.keys.sorted { Array($0.utf8).lexicographicallyPrecedes(Array($1.utf8)) }.map { esc($0) + ":" + enc(m[$0]) }.joined(separator: ",") + "}"
            default: return "null"
            }
        }
        switch v {
        case nil, is NSNull: return ""
        case let n as NSNumber: return CFGetTypeID(n) == CFBooleanGetTypeID() ? (n.boolValue ? "true" : "false") : num(n)
        case let s as String: return s
        case let a as [Any]: return a.isEmpty ? "" : enc(a)
        case let m as [String: Any]: return m.isEmpty ? "" : enc(m)
        default: return nil
        }
    }

    // MARK: frames
    public func nextFrame() throws -> ExportMpvRawFrame? {
        if isCancelled { throw ExportPipelineError.stopped }
        let i = index
        // End of plan (199eo item 3): no frame-step and no eof wait past the last planned frame; the producer's delivered==expected check is the end proof.
        if i >= cfg.ptsTicks.count { try checkShadersUnchanged(); return nil }
        var held = false
        if i > 0 {
            let tStep = Date()
            _ = try command(["frame-step"])
            let end = Date().addingTimeInterval(cfg.frameTimeoutSeconds)
            // frame-step can stall on the last frames of a file (owner run 2026-11-28: frame 71 of 73). Only when the frame has
            // not arrived by the END of its timeout is an exact seek forced: the old fixed 2 s fired while a slow 4K seek was
            // still in flight and could land on a different frame than the plan's.
            let target = Double(cfg.ptsTicks[i]) * Double(cfg.timeBase.num) / Double(cfg.timeBase.den)
            var seekAt: Date? = end
            while true {
                if isCancelled { throw ExportPipelineError.stopped }
                let text = try propertyString("playback-time")
                if let t = Double(text), t != lastTimePos { lastTimePos = t; break }
                if let s = seekAt, Date() > s {
                    // the last planned frame can sit past what mpv shows (container end trim, owner run 2026-11-28: 1.1667 s instead of 1.2167 s); hold the frame on screen, as a player does at end of file
                    if i == cfg.ptsTicks.count - 1 || (try? propertyString("eof-reached")) == "yes" {
                        heldTail += 1
                        if heldTail > 3 { throw ExportMpvRenderError.frame("frame \(i): mpv is at end of file with \(cfg.ptsTicks.count - i) planned frames left") }
                        held = true; break
                    }
                    _ = try command(["seek", String(format: "%.6f", target), "absolute+exact"]); seekAt = nil
                }
                if Date() > end { throw ExportMpvRenderError.frame("frame \(i) did not arrive within \(Int(cfg.frameTimeoutSeconds)) s (frame-step, then seek to \(target) s)") }
                usleep(2_000)
            }
            lock.lock(); costStep += ms(tStep); lock.unlock()
        } else {
            let text = try propertyString("playback-time")
            lastTimePos = Double(text)
        }
        // the instance's own time must match the planned pts to within half a frame step of the time base's own tick (or 1 ms), never silently re-labelled
        let planned = Double(cfg.ptsTicks[i]) * Double(cfg.timeBase.num) / Double(cfg.timeBase.den)
        if !held, let t = lastTimePos, abs(t - planned) > max(0.001, Double(cfg.timeBase.num) / Double(cfg.timeBase.den)) {
            throw ExportMpvRenderError.frame("frame \(i): instance time \(t) s is not the planned \(planned) s")
        }
        if i % 50 == 0 { try checkShadersUnchanged() }
        let frame = try shot(pts: cfg.ptsTicks[i], dur: cfg.durationTicks[i])
        lock.lock(); index += 1; costFrames += 1; lock.unlock()
        return frame
    }

    /// Grain clock (199eo item 2): the bucket of this frame, set through glsl-shader-opts before the screenshot (photon-grain does it from time-pos in the playing mpv). Scene-adaptive values keep
    /// their capture value. No grain bucket and no rate = nothing to set.
    private func setBucket(pts: Int64) throws {
        guard cfg.grainRate > 0 else { return }
        let seconds = Double(pts) * Double(cfg.timeBase.num) / Double(cfg.timeBase.den)
        let key = bucketKey ?? "photon-grain/GR_ANIM_BUCKET"
        optsMap[key] = ExportMpvLook.bucketText(ExportMpvLook.grainBucket(seconds: seconds, rate: cfg.grainRate, offset: cfg.grainOffset))
        _ = try command(["set_property", "glsl-shader-opts", optsMap])
    }
    /// The last error-level lines of the render instance's own log (empty log = "none").
    private func mpvLogTail() -> String {
        lock.lock(); let d = dir; lock.unlock()
        guard let d, let txt = try? String(contentsOfFile: d + "/render-mpv.log", encoding: .utf8) else { return "no log" }
        let lines = txt.split(separator: "\n").filter { $0.contains("][e]") || $0.contains("][w]") || $0.contains("][f]") }.suffix(4)
        return lines.isEmpty ? "none" : lines.joined(separator: " / ")
    }
    private func ms(_ t: Date) -> Double { Date().timeIntervalSince(t) * 1000 }
    /// Totals since the last call (frame-step, screenshot, decode in ms, frames), for the one-row-per-100-frames cost line.
    public func takeCost() -> (step: Double, shot: Double, decode: Double, frames: Int)? {
        lock.lock(); defer { lock.unlock(); costStep = 0; costShot = 0; costDecode = 0; costFrames = 0 }
        return (costStep, costShot, costDecode, costFrames)
    }

    private func shot(pts: Int64, dur: Int64? = nil) throws -> ExportMpvRawFrame {
        lock.lock(); let d = dir; let w = width, h = height; let n = index; lock.unlock()
        guard let d else { throw ExportMpvRenderError.wrongState("no temp directory") }
        let file = d + "/f\(n % 2).png"
        try? FileManager.default.removeItem(atPath: file)
        defer { try? FileManager.default.removeItem(atPath: file) }
        try setBucket(pts: pts)
        // Settle check on frame 0 and every 50th only (199eo item 6): shot twice, accepted when both decodes are byte-identical; otherwise up to 3 more shots (50 ms apart), each compared with the
        // one before; never stable = the job fails closed. Other frames are shot once; the grain bucket is set per frame, so a per-render random seed would show on frame 0 and every 50th.
        var previous = try shotOnce(file: file, n: n, w: w, h: h, pts: pts, dur: dur)
        if n % 50 == 0 {
            var attempts = 0
            while true {
                let again = try shotOnce(file: file, n: n, w: w, h: h, pts: pts, dur: dur)
                if again.layout == previous.layout, again.data == previous.data { break }
                attempts += 1
                guard attempts <= 3 else { throw ExportMpvRenderError.frame("frame \(n) did not settle: four consecutive screenshots differ (a per-render random shader seed would do this)") }
                usleep(50_000); previous = again
            }
            lock.lock(); settleFrames += 1; if attempts > 0 { settleRetried += 1 }; let sf = settleFrames, sr = settleRetried; lock.unlock()
            // The per-check attempt count, so the settle cap can be measured instead of assumed: neededRetry only says
            // a check needed one, never how many shots it took. The render path prints the same number (LibmpvSource.swift:647 retries=).
            diag("export-render: settle checks=\(sf) neededRetry=\(sr) attempts=\(attempts) at frame \(n)")
        }
        return previous
    }
    private func shotOnce(file: String, n: Int, w: Int, h: Int, pts: Int64, dur: Int64?) throws -> ExportMpvRawFrame {
        try? FileManager.default.removeItem(atPath: file)
        let t0 = Date()
        // The 14:41 run: frame 0 (3 shots) worked, frame 1's screenshot-to-file answered "error running command" right after frame-step. mpv's reason was lost (stderr is discarded), so the instance now
        // writes its own log (render-mpv.log, error level and up) and a failed shot names its last lines. A shot that fails is retried up to 5 times, 100 ms apart (the frame may not be presented yet),
        // and a retried shot only counts when playback-time is still the planned frame's; every retry is logged.
        var tries = 0
        while true {
            do { _ = try command(["screenshot-to-file", file, "window"], timeout: cfg.frameTimeoutSeconds); break }
            catch {
                tries += 1
                let why = mpvLogTail()
                diag("export-render: screenshot-to-file failed frame \(n) try \(tries): \(error) | mpv log: \(why)")
                guard tries < 5, !isCancelled else { throw ExportMpvRenderError.frame("\(error) after \(tries) tries; mpv said: \(why)") }
                try? FileManager.default.removeItem(atPath: file)
                usleep(100_000)
            }
        }
        if tries > 0, let t = Double(try propertyString("playback-time")), let l = lastTimePos, t != l { throw ExportMpvRenderError.frame("frame \(n): playback-time moved to \(t) s while the screenshot was retried (was \(l) s)") }
        let shotMs = ms(t0)
        let cap = Int64(w) * Int64(h) * 8 + 65_536
        let size = ((try? FileManager.default.attributesOfItem(atPath: file))?[.size] as? NSNumber)?.int64Value ?? -1
        guard size > 0 else { throw ExportMpvRenderError.frame("screenshot file missing for frame \(n)") }
        guard size <= cap else { throw ExportMpvRenderError.frame("screenshot file \(size) B exceeds the \(cap) B cap") }
        let t1 = Date()
        var f = try Self.decodePNG(path: file, expectWidth: w, expectHeight: h, pts: pts)
        lock.lock(); costShot += shotMs; costDecode += ms(t1); lock.unlock()
        f.duration = dur
        return f
    }

    /// PNG -> raw frame with NO colour conversion: the CGImage's own decoded samples are read from its data provider (8-bit RGB/RGBA, or 16-bit RGB/RGBA big-endian -> RGBA64LE).
    /// Anything else (palette, gray, indexed, other order, alpha that is not opaque) is refused.
    static func decodePNG(path: String, expectWidth: Int, expectHeight: Int, pts: Int64) throws -> ExportMpvRawFrame {
        guard let src = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil), CGImageSourceGetCount(src) == 1,
              let img = CGImageSourceCreateImageAtIndex(src, 0, [kCGImageSourceShouldCache: false] as CFDictionary) else { throw ExportMpvRenderError.frame("screenshot is not a readable PNG") }
        guard img.width == expectWidth, img.height == expectHeight else { throw ExportMpvRenderError.frame("screenshot \(img.width)x\(img.height) is not the planned \(expectWidth)x\(expectHeight)") }
        guard let cs = img.colorSpace, cs.model == .rgb else { throw ExportMpvRenderError.frame("screenshot is not an RGB image") }
        let bpc = img.bitsPerComponent, bpp = img.bitsPerPixel
        let alpha = img.alphaInfo
        let hasAlpha = (alpha == .last || alpha == .premultipliedLast || alpha == .first || alpha == .premultipliedFirst)
        let skip = (alpha == .noneSkipLast || alpha == .noneSkipFirst)
        let alphaFirst = (alpha == .first || alpha == .premultipliedFirst || alpha == .noneSkipFirst)
        let channels = (bpp == bpc * 4) ? 4 : (bpp == bpc * 3 ? 3 : 0)
        let order = img.bitmapInfo.intersection(.byteOrderMask)
        let desc = "bpc=\(bpc) bpp=\(bpp) alpha=\(alpha.rawValue) byteOrder=\(order.rawValue) float=\(img.bitmapInfo.contains(.floatComponents)) \(img.width)x\(img.height)"
        guard channels != 0, (channels == 4) == (hasAlpha || skip) else { throw ExportMpvRenderError.frame("screenshot layout \(desc) is not RGB or RGBA") }
        guard bpc == 8 || bpc == 16 else { throw ExportMpvRenderError.frame("screenshot is \(bpc) bits per component (\(desc))") }
        guard !img.bitmapInfo.contains(.floatComponents) else { throw ExportMpvRenderError.frame("screenshot has float components (\(desc))") }
        // ImageIO decides the in-memory layout, not the PNG file (which is always big-endian, R,G,B[,A]): a 16-bit CGImage commonly arrives as 16-bit LITTLE-endian samples
        // (byteOrder16Little; the 13:5x run: "not big-endian"), and an 8-bit one as BGRA words (byteOrder32Little + alpha first). Read the layout the image states and map each sample to
        // R,G,B; a layout that cannot be mapped is refused with every field printed.
        var little = false
        if bpc == 8 {
            guard order == [] || order == .byteOrderDefault || order == .byteOrder32Little || order == .byteOrder32Big else { throw ExportMpvRenderError.frame("screenshot 8-bit byte order is not default or 32-bit (\(desc))") }
            little = channels == 4 && order == .byteOrder32Little
        } else {
            little = order == .byteOrder16Little || order == .byteOrder32Little
        }
        // component positions in memory order, before any 32-bit little-endian reversal (8-bit words)
        var cr = 0, cg = 1, cb = 2, ca = 3
        if channels == 4 && alphaFirst { cr = 1; cg = 2; cb = 3; ca = 0 }
        if bpc == 8 && little { cr = 3 - cr; cg = 3 - cg; cb = 3 - cb; ca = 3 - ca }
        guard let cfData = img.dataProvider?.data, let base = CFDataGetBytePtr(cfData) else { throw ExportMpvRenderError.frame("screenshot has no sample data") }
        let stride = img.bytesPerRow, w = img.width, h = img.height, bytesPer = bpc / 8
        guard CFDataGetLength(cfData) >= stride * (h - 1) + w * channels * bytesPer else { throw ExportMpvRenderError.frame("screenshot sample data is short") }
        var out = Data(count: w * h * (bpc == 8 ? 4 : 8))
        var opaqueFailure = false
        let pos = [cr, cg, cb]
        out.withUnsafeMutableBytes { (o: UnsafeMutableRawBufferPointer) in
            var q = 0
            for y in 0..<h {
                let row = base + y * stride
                for x in 0..<w {
                    let px = row + x * channels * bytesPer
                    if bpc == 8 {
                        o[q] = px[pos[0]]; o[q + 1] = px[pos[1]]; o[q + 2] = px[pos[2]]
                        if channels == 4 && hasAlpha && px[ca] != 255 { opaqueFailure = true }
                        o[q + 3] = 255; q += 4
                    } else {
                        // output is little-endian RGBA64: low byte first, whichever order the image states
                        for c in 0..<3 {
                            let s = px + pos[c] * 2
                            o[q + c * 2] = little ? s[0] : s[1]; o[q + c * 2 + 1] = little ? s[1] : s[0]
                        }
                        if channels == 4 && hasAlpha { let s = px + ca * 2; if !(s[0] == 255 && s[1] == 255) { opaqueFailure = true } }
                        o[q + 6] = 255; o[q + 7] = 255; q += 8
                    }
                }
            }
        }
        guard !opaqueFailure else { throw ExportMpvRenderError.frame("screenshot alpha is not opaque; the bake would depend on a background") }
        return ExportMpvRawFrame(layout: bpc == 8 ? .rgba8 : .rgba64le, data: out, stride: w * (bpc == 8 ? 4 : 8), width: w, height: h, pts: pts)
    }

    // MARK: probe
    /// Proves, on THIS instance, that the look reaches `screenshot-to-file window`: logs the glsl-shaders readback, shoots the first frame with the look, clears glsl-shaders, shoots again,
    /// restores the snapshot's value and returns to the first frame. A look WITH shaders whose two frames are byte-identical fails the job (the look would not be baked). A look
    /// without shaders skips the comparison. The differing-sample count and max channel difference are logged for the owner's Mac.
    func probeShadersApply(look: PhotonLookSnapshot) throws {
        let wanted = look.properties["glsl-shaders"] ?? ""
        let got = try readback(property: "glsl-shaders")
        diag("export-render: probe glsl-shaders wanted=\(wanted) readback=\(got)")
        guard !wanted.isEmpty else { diag("export-render: probe skipped, the look has no shaders"); return }
        let withLook = try shot(pts: cfg.ptsTicks[0])
        if cfg.keepProbeFrame { keepProbe(withLook) }
        _ = try command(["set_property", "glsl-shaders", [Any]()])   // an empty list (mpv 0.34 turns "" into a list holding one empty path)
        let without = try shot(pts: cfg.ptsTicks[0])
        guard let wantedList = (try? JSONSerialization.jsonObject(with: Data(wanted.utf8))) as? [String] else { throw ExportMpvRenderError.frame("glsl-shaders is not a JSON array of paths") }
        _ = try command(["set_property", "glsl-shaders", wantedList])
        let (diff, maxAbs) = Self.diffCount(withLook, without)
        diag("export-render: probe frame0 with-look vs shaders-cleared differing samples=\(diff) maxAbs=\(maxAbs)")
        let restored = try readback(property: "glsl-shaders")
        guard restored == got else { throw ExportMpvRenderError.lookNotApplied(property: "glsl-shaders", wanted: got, got: restored) }
        guard diff > 0 else { throw ExportMpvRenderError.frame("the look's shaders did not change the screenshot frame: the look would not be baked") }
        _ = try command(["seek", "0", "absolute+exact"])
        let end = Date().addingTimeInterval(cfg.frameTimeoutSeconds)
        while true {
            let paused = try propertyString("pause"), time = try propertyString("playback-time")
            if paused == "yes", Double(time) != nil { break }
            if Date() > end { throw ExportMpvRenderError.frame("the instance did not return to the first frame after the probe") }
            usleep(20_000)
        }
        lastTimePos = nil
    }

    /// Frame 0 of the probe (decoded by this class) plus a fresh PNG of the same displayed frame, for tools/export_mpv_png_compare.py: two fixed names, overwritten each run, nothing else kept.
    private func keepProbe(_ f: ExportMpvRawFrame) {
        let k = NSTemporaryDirectory() + "gor-xm-probe"
        try? FileManager.default.createDirectory(atPath: k, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        for old in (try? FileManager.default.contentsOfDirectory(atPath: k)) ?? [] { try? FileManager.default.removeItem(atPath: k + "/" + old) }
        let raw = "\(k)/probe-\(f.layout == .rgba8 ? "rgba8" : "rgba64le")-\(f.width)x\(f.height).raw"
        guard (try? f.data.write(to: URL(fileURLWithPath: raw))) != nil, (try? command(["screenshot-to-file", k + "/probe.png", "window"], timeout: cfg.frameTimeoutSeconds)) != nil else { diag("export-render: probe frame could not be kept"); return }
        diag("export-render: probe frame kept in \(k) (probe.png + \(raw.split(separator: "/").last ?? ""))")
    }

    /// Count of differing channel bytes (same layout required) and the largest byte difference.
    static func diffCount(_ a: ExportMpvRawFrame, _ b: ExportMpvRawFrame) -> (Int, Int) {
        guard a.layout == b.layout, a.data.count == b.data.count else { return (a.data.count, 255) }
        var n = 0, m = 0
        a.data.withUnsafeBytes { (x: UnsafeRawBufferPointer) in b.data.withUnsafeBytes { (y: UnsafeRawBufferPointer) in
            for i in 0..<x.count where x[i] != y[i] { n += 1; m = max(m, abs(Int(x[i]) - Int(y[i]))) }
        } }
        return (n, m)
    }

    /// One bounded pass at launch: a gor crash leaves the per-run gor-xm-<id> temp dirs behind (every managed exit removes its own).
    /// Remove any gor-xm-* entry untouched for over an hour (a live export's dir gains and loses a PNG every frame, so a stale mtime
    /// marks a leftover). gor-xm-probe is the debugging keepsake and is never touched. One log line per removed dir.
    static func sweepStaleTempDirs(log: (String) -> Void) {
        let tmp = NSTemporaryDirectory()
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: tmp) else { return }
        let staleBefore = Date().addingTimeInterval(-3600)
        for name in names where name.hasPrefix("gor-xm-") && name != "gor-xm-probe" {
            let path = tmp + name
            let modified = ((try? FileManager.default.attributesOfItem(atPath: path))?[.modificationDate] as? Date) ?? .distantPast
            guard modified < staleBefore else { continue }
            try? FileManager.default.removeItem(atPath: path)
            log("export-render: removed stale temp dir \(name)")
        }
    }
}
#endif
