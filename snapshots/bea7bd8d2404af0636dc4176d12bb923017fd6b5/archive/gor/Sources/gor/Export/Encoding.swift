// Export/Encoding.swift
// Export station (199eh, 199ek). Pure move by concept from: ExportEncoder.swift, ExportLibavBackend.swift, PhotonExportProducer.swift. 199el item 2 removed ExportCalibrator.swift / ExportCalibrationRun.swift / ExportPipelineCalibrationSampler.swift / ExportFramesBakedChainVerifier.swift (gates whose producers do not exist).
// Bodies unchanged; one // MARK: - per origin file. Only `import` lines were hoisted and deduplicated.

import Foundation
#if canImport(gorencode)
import gorencode
#endif
import GorAVCore

// MARK: - ExportEncoder.swift
// Picture/ExportEncoder.swift
// Uses: ExportProviderPin, StreamInventoryProbe, ExportCapabilitySource
// Engine: none
// Merged (199ee, pure concatenation, bodies unchanged) from: ExportEncoderCapability.swift, ExportEncoderCapabilityBinding.swift, ExportEncoderConfig.swift, ExportEncoderSettings.swift, ExportCapability.swift, ExportCapabilityDerived.swift, ExportEncodePipeline.swift, ExportPipeline.swift, ExportRunConstruction.swift

// MARK: - ExportEncoderCapability.swift
// Picture/ExportEncoderCapability.swift
// Lane A: the encoder leg of the Export As Seen capability seam. Present only when the build-bound render-stack declaration, the exact artifact and the really linked provider all agree.
// Uses: ExportProviderPin, StreamInventoryProbe, ExportCapabilitySource
// Engine: none

/// provider/render-stack-v1.json: generated from the real build output by tools/export_render_stack.py (never hand-written, never a constant in the app).
/// It binds one artifact (SHA-256 of the executable), the provider identity the build linked (read from the linked libraries by a probe built from the same archives),
/// the admitted encoder set and the admitted colour tuple. The app re-reads the provider from the libraries it really linked and compares; a declaration that
/// disagrees with the artifact or with the linked libraries is a wrong or stale declaration and the leg is absent.
public struct ExportRenderStackDeclaration: Codable, Equatable {
    public static let schemaID = "gor.render-stack.v1"
    /// Where the declaration lives, relative to a resource root: <root>/provider/render-stack-v1.json. GORResources.renderStackDeclarationURL resolves the root (release set, then sibling Resources);
    /// tools/package_render_stack.py writes the same relative path. Never inside the signed bundle: the declaration binds the signed executable's hash.
    public static let directoryName = "provider"
    public static let fileName = "render-stack-v1.json"
    public struct Artifact: Codable, Equatable { public var name: String; public var sha256: String; public var size: Int64 }
    public struct Provider: Codable, Equatable {
        public var ffmpegVersion: String
        public var avcodecVersion: UInt32, avformatVersion: UInt32, avutilVersion: UInt32, swscaleVersion: UInt32, swresampleVersion: UInt32
        public var x264Build: Int
        public var x265Version: String
        public var license: String
        public var avcodecConfigurationSHA256: String
    }
    public struct Encoder: Codable, Equatable { public var codec: String; public var bitDepth: Int; public var containers: [String] }
    public struct Colour: Codable, Equatable { public var primaries: Int; public var transfer: Int; public var matrix: Int; public var range: String }
    public var schema: String
    public var artifact: Artifact
    public var provider: Provider
    public var encoders: [Encoder]
    public var colour: Colour
    /// Informational build evidence (archive SHA-256 under the prefix). Not compared at run time: the linked libraries are what the app can read.
    public var archives: [String: String]?
}

/// Everything the encoder leg is decided from. Pure data plus two closures so the decision is testable without libav and never reads a constant for "linked".
public struct ExportEncoderEvidence {
    public var declarationData: Data?
    public var pin: ExportProviderPin?
    /// Reasons the linked provider is not the measured one (ExportLibavBackend.providerMismatch); empty = measured provider.
    public var providerMismatch: [String]
    /// nil = the (codec, container) pair is linked and muxable; otherwise the reason.
    public var availability: (String, String) -> String?
    public var artifactSHA256: String?
    public var artifactSize: Int64?
    public init(declarationData: Data?, pin: ExportProviderPin?, providerMismatch: [String], availability: @escaping (String, String) -> String?, artifactSHA256: String?, artifactSize: Int64?) {
        self.declarationData = declarationData; self.pin = pin; self.providerMismatch = providerMismatch; self.availability = availability
        self.artifactSHA256 = artifactSHA256; self.artifactSize = artifactSize
    }
}

public enum ExportEncoderVerdict: Equatable {
    case present([String: String])
    case absent(String)
}

public enum ExportEncoderCapabilityCore {
    /// The admitted encoder set: x264 8-bit and x265 10-bit into matroska, limited SDR BT.709/709/709 (standing decisions; any other declaration is refused, not widened).
    static let admittedEncoders: [(codec: String, depth: Int)] = [("libx264", 8), ("libx265", 10)]
    static let admittedContainers = ["matroska"]

    static func configSHA256(_ s: String) -> String { var h = SHA256Core(); h.update(Array(s.utf8)); return h.finishHex() }

    /// Provider side of a declaration for a pin (used by tests and by the Swift-side declaration check; the generator derives the same fields from the C probe).
    static func providerFields(_ p: ExportProviderPin) -> ExportRenderStackDeclaration.Provider {
        .init(ffmpegVersion: p.ffmpegVersion, avcodecVersion: p.libavcodecVersion, avformatVersion: p.libavformatVersion, avutilVersion: p.libavutilVersion,
              swscaleVersion: p.libswscaleVersion, swresampleVersion: p.libswresampleVersion, x264Build: p.x264Build, x265Version: p.x265Version,
              license: p.license, avcodecConfigurationSHA256: configSHA256(p.avcodecConfiguration))
    }

    /// First failing check wins; reasons are lowercase fragments in the panel's "Not available yet:" style.
    public static func evaluate(_ e: ExportEncoderEvidence) -> ExportEncoderVerdict {
        guard let pin = e.pin else { return .absent("encoder library not linked") }
        guard let data = e.declarationData else { return .absent("render-stack declaration missing") }
        guard let d = try? JSONDecoder().decode(ExportRenderStackDeclaration.self, from: data) else { return .absent("render-stack declaration unreadable") }
        guard d.schema == ExportRenderStackDeclaration.schemaID else { return .absent("render-stack declaration schema not supported") }
        guard let sha = e.artifactSHA256, let size = e.artifactSize else { return .absent("artifact hash could not be read") }
        guard d.artifact.sha256 == sha, d.artifact.size == size else { return .absent("render-stack declaration is for a different build") }
        guard e.providerMismatch.isEmpty else { return .absent("linked encoder library is not the measured provider") }
        guard d.provider == providerFields(pin) else { return .absent("render-stack declaration does not match the linked encoder library") }
        guard d.encoders.count == admittedEncoders.count else { return .absent("render-stack declaration lists an encoder set this build does not admit") }
        for (i, want) in admittedEncoders.enumerated() {
            let got = d.encoders[i]
            guard got.codec == want.codec, got.bitDepth == want.depth, got.containers == admittedContainers else {
                return .absent("render-stack declaration lists an encoder set this build does not admit")
            }
            for c in got.containers { if let why = e.availability(got.codec, c) { return .absent("\(got.codec) into \(c) not available: \(why)") } }
        }
        guard d.colour == .init(primaries: 1, transfer: 1, matrix: 1, range: "limited") else { return .absent("render-stack declaration colour tuple is not limited BT.709") }
        return .present(["declaration": String(sha.prefix(8)), "artifact": String(sha.prefix(8)), "ffmpeg": pin.ffmpegVersion, "x264": String(pin.x264Build),
                         "x265": pin.x265Version, "license": pin.license, "encoders": "libx264/8,libx265/10"])
    }
}

/// The encoder lane's seam conformer. It reports the encoder leg from real evidence and only that leg: the other three legs belong to other lanes and read absent
/// here, so the composition root must merge per leg (take this source's encoderLinked, the others from their lanes) and never present this source alone as readiness.
/// The cache is an immutable snapshot swapped under a lock; reading it never does I/O. refresh hops to a utility queue (hashing the artifact and reading the declaration are I/O) and delivers on main.
public final class LinkedEncoderCapabilitySource: ExportCapabilitySource {
    public static let otherLanes = "not reported by the encoder lane"
    private let lock = NSLock()
    private var cache: ExportCapability
    private let evidence: () -> ExportEncoderEvidence
    private let queue: DispatchQueue
    public init(queue: DispatchQueue = DispatchQueue(label: "gor.export.encoder-capability", qos: .utility), evidence: @escaping () -> ExportEncoderEvidence) {
        self.queue = queue; self.evidence = evidence
        cache = Self.snapshot(.absent("encoder capability not evaluated yet"))
    }
    static func snapshot(_ v: ExportEncoderVerdict) -> ExportCapability {
        let leg: ExportCapabilityLeg
        switch v { case .present(let ev): leg = .present(ev); case .absent(let r): leg = .absent(r) }
        return ExportCapability(encoderLinked: leg, startProviderAssigned: .absent(otherLanes), frameSealChannel: .absent(otherLanes))
    }
    public var cachedSnapshot: ExportCapability { lock.lock(); defer { lock.unlock() }; return cache }
    public func refresh(deliverOnMain: @escaping (ExportCapability) -> Void) {
        queue.async { [weak self] in
            guard let self = self else { return }
            let snap = Self.snapshot(ExportEncoderCapabilityCore.evaluate(self.evidence()))
            self.lock.lock(); self.cache = snap; self.lock.unlock()
            DispatchQueue.main.async { deliverOnMain(snap) }
        }
    }
}

/// Artifact identity read off-main: SHA-256 of the file (bounded, cancellable) and its size. nil on any failure; the leg then reads absent.
public enum ExportArtifactIdentity {
    /// The hash of a file that did not change identity (path, device, inode, size) is kept for the life of the process: the running executable is read once, not on every
    /// refresh, and a read that outlived its refresh bound still fills the cache for the next one. Only a completed hash is stored; a failed or over-budget read is not.
    private static let cacheLock = NSLock()
    private static var cache: [String: String] = [:]
    public static func read(path: String, seconds: TimeInterval = 120) -> (sha256: String, size: Int64)? {
        let fd = open(path, O_RDONLY | O_CLOEXEC)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        var st = stat()
        guard fstat(fd, &st) == 0, (st.st_mode & S_IFMT) == S_IFREG else { return nil }
        let key = "\(path)|\(UInt64(st.st_dev))|\(UInt64(st.st_ino))|\(Int64(st.st_size))"
        cacheLock.lock(); let hit = cache[key]; cacheLock.unlock()
        if let hit { return (hit, Int64(st.st_size)) }
        guard let h = try? StreamInventoryProbe.sha256Hex(fd: fd, budget: InventoryBudget(seconds: seconds), cancel: InventoryCancel()) else { return nil }
        cacheLock.lock(); cache[key] = h; cacheLock.unlock()
        return (h, Int64(st.st_size))
    }
}

// MARK: - ExportEncoderCapabilityBinding.swift
// Picture/ExportEncoderCapabilityBinding.swift
// Lane A -> the capability source: the encoder evidence reader that BoundExportCapability.bind takes. linked is true only when the packaged declaration matches the signed executable and the linked provider.
// Uses: ExportEncoderCapabilityCore, ExportEncoderDeclaration, ExportLibavBackend
// Engine: none

public enum ExportEncoderCapabilityBinding {
    /// The verdict as the source's declaration. `linked` is the verdict's presence, never a constant; an absent verdict keeps its own reason (the panel shows it).
    public static func declaration(_ v: ExportEncoderVerdict) -> ExportEncoderDeclaration {
        switch v {
        case .present(let ev): return ExportEncoderDeclaration(linked: true, evidence: ev)
        case .absent(let r): return ExportEncoderDeclaration(linked: false, reason: r)
        }
    }
    /// Reader over any evidence supplier (tests, or the real one below). Runs only inside the source's off-main refresh: the evidence supplier does the I/O.
    public static func reader(evidence: @escaping () -> ExportEncoderEvidence) -> () -> ExportEncoderDeclaration? {
        { declaration(ExportEncoderCapabilityCore.evaluate(evidence())) }
    }
#if canImport(gorencode)
    /// The product reader: the linked libraries, the running executable's hash and the declaration file that `declaration()` names (GORResources.renderStackDeclarationURL in the app).
    /// Bind with: ctrl.exportCapabilitySource.bind { $0.encoder = ExportEncoderCapabilityBinding.reader(declaration: { GORResources.renderStackDeclarationURL() }) }
    public static func reader(declaration url: @escaping () -> URL?, artifactPath: String? = nil) -> () -> ExportEncoderDeclaration? {
        reader(evidence: { ExportLibavBackend.encoderEvidence(declaration: url(), artifactPath: artifactPath) })
    }
#else
    /// No provider linked into this build: the honest answer is a typed not-linked, not nil and not a guess.
    public static func reader(declaration url: @escaping () -> URL?, artifactPath: String? = nil) -> () -> ExportEncoderDeclaration? {
        { ExportEncoderDeclaration(linked: false, reason: "encoder library not linked") }
    }
#endif
}

// MARK: - ExportEncoderConfig.swift
// Picture/ExportEncoderConfig.swift
// Typed in-process encoder settings translated from the planner's ExportEncoderArgs. Pure Foundation; no libav calls, no CLI.
// Uses: ExportEncoderSettings, ExportJob
// Engine: none

public enum ExportEncoderConfigError: Error, Equatable {
    case unknownArgument(String)
    case missingValue(String)
    case badValue(flag: String, value: String)
    case missing(String)
    case hdrWithX264
    case pixelFormatMismatch(String)
}

public struct ExportMasterDisplayText: Equatable { public var text: String }

public struct ExportEncoderConfig: Equatable {
    public var codec: ExportCodec
    public var width: Int, height: Int
    public var bitDepth: Int
    public var pixelFormat: String
    public var crf: Int
    public var preset: String
    public var tune: String?
    public var h264Profile: String?
    public var vbvMaxrateKbps: Int64
    public var vbvBufsizeKbps: Int64
    public var transfer: ExportTransfer
    public var colorPrimaries: String?
    public var colorMatrix: String?
    public var repeatHeaders: Bool
    public var hdr10Opt: Bool
    public var masterDisplay: String?       // x265 string, passed to the encoder as-is
    public var maxCLL: Int?, maxFALL: Int?
    /// VUI full-range flag as the plan stated it ("limited"/"full"); nil = not stated. Carried, never dropped.
    public var colorRange: String? = nil
    public var hvc1Tag: Bool
    /// True when the args name a hardware encoder (hevc_videotoolbox). The C bridge then sets p010le and q:v and skips
    /// crf/preset/tune, which that encoder does not have: setting them fails its open.
    public var hardware: Bool = false
    /// The hardware quality knob (q:v) when `hardware` is true; unused otherwise.
    public var hardwareQuality: Int = 0
    /// Any param the planner emitted that this translator does not model. Refused, never dropped.
}

public enum ExportEncoderTranslator {
    /// Translate the planner args. Every argument must be understood: an unknown flag or x26x param throws.
    public static func translate(_ a: ExportEncoderArgs) throws -> ExportEncoderConfig {
        var w = 0, h = 0, codec: ExportCodec?, pix: String?, preset: String?, tune: String?, prof: String?, crf: Int?, hvc1 = false
        var hardwareQ: Int?, hardware = false
        var params: [(String, String)] = []
        var i = 0
        let v = a.arguments
        func value(_ f: String) throws -> String { i += 1; guard i < v.count else { throw ExportEncoderConfigError.missingValue(f) }; return v[i] }
        while i < v.count {
            let f = v[i]
            switch f {
            case "-s":
                let s = try value(f); let p = s.split(separator: "x")
                guard p.count == 2, let ww = Int(p[0]), let hh = Int(p[1]), ww > 0, hh > 0 else { throw ExportEncoderConfigError.badValue(flag: f, value: s) }
                w = ww; h = hh
            case "-c:v":
                let s = try value(f)
                switch s {
                case "libx264": codec = .x264
                case "libx265": codec = .x265
                case "hevc_videotoolbox": codec = .x265; hardware = true   // the fast path: HEVC in hardware, the same mux route
                default: throw ExportEncoderConfigError.badValue(flag: f, value: s)
                }
            case "-profile:v": prof = try value(f)
            case "-pix_fmt": pix = try value(f)
            case "-preset": preset = try value(f)
            case "-tune": tune = try value(f)
            case "-crf":
                let s = try value(f); guard let c = Int(s) else { throw ExportEncoderConfigError.badValue(flag: f, value: s) }; crf = c
            case "-q:v":
                let s = try value(f); guard let q = Int(s), q >= 1, q <= 100 else { throw ExportEncoderConfigError.badValue(flag: f, value: s) }; hardwareQ = q
            case "-x264-params", "-x265-params":
                for kv in try value(f).split(separator: ":") {
                    let p = kv.split(separator: "=", maxSplits: 1).map(String.init)
                    guard p.count == 2, !p[0].isEmpty else { throw ExportEncoderConfigError.badValue(flag: f, value: String(kv)) }
                    params.append((p[0], p[1]))
                }
            case "-tag:v":
                let s = try value(f); guard s == "hvc1" else { throw ExportEncoderConfigError.badValue(flag: f, value: s) }; hvc1 = true
            default: throw ExportEncoderConfigError.unknownArgument(f)
            }
            i += 1
        }
        guard let c = codec else { throw ExportEncoderConfigError.missing("-c:v") }
        guard w > 0, h > 0 else { throw ExportEncoderConfigError.missing("-s") }
        guard let px = pix else { throw ExportEncoderConfigError.missing("-pix_fmt") }
        // A hardware encoder has no preset and no crf: it states q:v instead. Everything else still has to state both.
        let pr: String, q: Int
        if hardware {
            guard let hq = hardwareQ else { throw ExportEncoderConfigError.missing("-q:v") }
            pr = preset ?? ""; q = hq
        } else {
            guard let pp = preset else { throw ExportEncoderConfigError.missing("-preset") }
            guard let cc = crf else { throw ExportEncoderConfigError.missing("-crf") }
            pr = pp; q = cc
        }
        let depth: Int
        switch (c, px) {
        case (.x264, "yuv420p"): depth = 8
        case (.x265, "yuv420p10le"): depth = 10
        case (.x265, "p010le") where hardware: depth = 10
        default: throw ExportEncoderConfigError.pixelFormatMismatch("\(c.rawValue) with \(px)")
        }
        var cfg = ExportEncoderConfig(codec: c, width: w, height: h, bitDepth: depth, pixelFormat: px, crf: hardware ? 0 : q, preset: pr, tune: tune, h264Profile: prof,
                                      vbvMaxrateKbps: 0, vbvBufsizeKbps: 0, transfer: .sdr, colorPrimaries: nil, colorMatrix: nil,
                                      repeatHeaders: false, hdr10Opt: false, masterDisplay: nil, maxCLL: nil, maxFALL: nil, colorRange: nil, hvc1Tag: hvc1,
                                      hardware: hardware, hardwareQuality: hardware ? q : 0)
        var sawMax = false, sawBuf = false
        for (k, val) in params {
            switch k {
            case "vbv-maxrate": guard let n = Int64(val), n > 0 else { throw ExportEncoderConfigError.badValue(flag: k, value: val) }; cfg.vbvMaxrateKbps = n; sawMax = true
            case "vbv-bufsize": guard let n = Int64(val), n > 0 else { throw ExportEncoderConfigError.badValue(flag: k, value: val) }; cfg.vbvBufsizeKbps = n; sawBuf = true
            case "colorprim": cfg.colorPrimaries = val
            case "colormatrix": cfg.colorMatrix = val
            case "transfer":
                switch val { case "smpte2084": cfg.transfer = .pq; case "arib-std-b67": cfg.transfer = .hlg; case "bt709": cfg.transfer = .sdr; default: throw ExportEncoderConfigError.badValue(flag: k, value: val) }
            case "range":
                guard val == "limited" || val == "full" else { throw ExportEncoderConfigError.badValue(flag: k, value: val) }
                cfg.colorRange = val
            case "repeat-headers": cfg.repeatHeaders = val == "1"
            case "hdr10-opt": cfg.hdr10Opt = val == "1"
            case "master-display": cfg.masterDisplay = val
            case "max-cll":
                let p = val.split(separator: ",").compactMap { Int($0) }
                guard p.count == 2, p[0] > 0, p[1] > 0, p[1] <= p[0] else { throw ExportEncoderConfigError.badValue(flag: k, value: val) }
                cfg.maxCLL = p[0]; cfg.maxFALL = p[1]
            default: throw ExportEncoderConfigError.unknownArgument("x26x param \(k)")
            }
        }
        guard sawMax == sawBuf else { throw ExportEncoderConfigError.missing("vbv-maxrate and vbv-bufsize must be stated together") }   // vbv is optional: the export plan states none (CRF alone)
        // HDR means the stated signal is HDR: an explicitly stated SDR BT.709 tuple (the plan's
        // source-approved explicit SDR VUI) is not HDR; bt2020 primaries/matrix or HDR static
        // metadata are. A hand-built HDR-on-x264 or 8-bit HDR arg set still refuses here.
        let hdr = cfg.transfer != .sdr || cfg.masterDisplay != nil || cfg.maxCLL != nil ||
                  (cfg.colorPrimaries != nil && cfg.colorPrimaries != "bt709") ||
                  (cfg.colorMatrix != nil && cfg.colorMatrix != "bt709") ||
                  (cfg.colorRange != nil && cfg.colorRange != "limited")
        if hdr && c == .x264 { throw ExportEncoderConfigError.hdrWithX264 }
        if hdr && depth < 10 { throw ExportEncoderConfigError.pixelFormatMismatch("HDR needs 10-bit") }
        return cfg
    }
}

// MARK: - ExportEncoderSettings.swift
// Picture/ExportEncoderSettings.swift
// Owns the planner-shaped x264 and x265 settings for a profile.
// Uses: none
// Engine: none

/// CLI-shaped settings for the PLANNER only. Item 5 must translate these into libavcodec/x26x settings
/// in-process and test that translation; it must not spawn a second ffmpeg encode from this list.
public struct ExportEncoderArgs: Equatable {
    public var arguments: [String]
    public var notes: [String]          // limitations the UI must show
    public var pixelFormat: String
}

public enum ExportEncoderSettings {
    /// vbv values in kbit/s, floored so rounding never raises the rate above R.
    static func kbps(_ bps: Int64) -> Int64 { max(1, bps / 1000) }

    /// `colour` is the ColorPlan computed for this exact job (CP1: the pipeline/preflight calls
    /// ExportColorWiring.planColor with the decoded source signal, the look snapshot and the render
    /// statement). The hand-written colour table is deleted: every colour parameter is the plan's
    /// own rendering. Explicit SDR VUI on both codecs is a deliberate behaviour delta, not a
    /// native pixel qualification.
    public static func build(profile: ExportProfile, crf: Int, source: ExportSource, budget: ExportBudget, raster: (w: Int, h: Int), mux: ExportMuxPlan, colour: ColorPlan) throws -> ExportEncoderArgs {
        try budget.revalidate(for: source)
        guard ExportQuality.allowedCRF.contains(crf) else { throw ExportRefusal.invalidQuality("CRF \(crf)") }
        guard raster.w >= 2, raster.h >= 2, raster.w % 2 == 0, raster.h % 2 == 0 else { throw ExportRefusal.invalidRaster }
        guard colour.codec.rawValue == profile.codec.rawValue else { throw ExportRefusal.invalidLook("colour plan is for \(colour.codec), profile asks \(profile.codec)") }
        // Equivalent effective plan->frame-path guard, from plan fields only (never bare Source.isHDR):
        // ColorPlan.plan already refuses HDR on <10-bit at the resolved signal (ColorPlan.swift:576-578);
        // this keeps the invariant at the args boundary for any hand-built plan.
        if colour.signal.isHighDynamicRange, colour.mapping.codecContext.bitDepth < 10 {
            throw ExportRefusal.hdrNeedsTenBitFramePath(bits: colour.mapping.codecContext.bitDepth)
        }
        // No vbv (owner 2026-11-30): CRF alone sets quality. The old source-derived vbv-maxrate (from a 4x-source byte cap) overrode CRF and crushed Photon grain; disk safety is the runner's free-space floor.
        var notes: [String] = ["CRF alone sets quality: no rate or size cap; the run stops only if the disk falls below the free-space floor",
                               "settings are planner-shaped; the in-process encoder must translate and test them"]
        notes.append(contentsOf: colour.notes)
        notes.append(contentsOf: colour.dispositions.map(ExportEncoderSettings.dispositionNote))
        var args: [String] = ["-s", "\(raster.w)x\(raster.h)"]
        switch profile.codec {
        case .x264:
            let colourParams = colour.mapping.vuiParameterPairs.map { "\($0.key)=\($0.value)" }
            args += ["-c:v", "libx264", "-profile:v", "high", "-pix_fmt", "yuv420p", "-preset", profile.speed.preset, "-tune", "grain",
                     "-crf", String(crf), "-x264-params", colourParams.joined(separator: ":")]
            return ExportEncoderArgs(arguments: args, notes: notes, pixelFormat: "yuv420p")
        case .x265:
            // The fast path (owner 2026-12-19 03:43): hardware HEVC. No crf, no preset, no tune: its quality knob is q:v
            // and it encodes p010le. Size is not a goal on this row; wall time is.
            if profile.speed.isHardware {
                args += ["-c:v", "hevc_videotoolbox", "-profile:v", "main10", "-pix_fmt", "p010le",
                         "-q:v", String(ExportSpeed.hardwareQuality)]
                if ExportContainerPlan.mp4Family.contains(mux.ext) { args += ["-tag:v", "hvc1"] }
                return ExportEncoderArgs(arguments: args,
                                         notes: notes + ["encoder: hevc_videotoolbox (hardware), q:v \(ExportSpeed.hardwareQuality), 10-bit p010le: the fast path, size is not the goal"],
                                         pixelFormat: "p010le")
            }
            var p: [String] = []
            p += colour.mapping.vuiParameterPairs.map { "\($0.key)=\($0.value)" }
            p += colour.mapping.x265Params.map { "\($0.key)=\($0.value)" }
            for sd in colour.mapping.sideData {
                switch sd {
                case .attachMasteringDisplay(let md): p.append("master-display=\(md.x265String)")
                case .attachContentLightLevel(let stats): p.append("max-cll=\(stats.x265Value)")
                case .dropDolbyVisionConfigurationRecord, .dropDolbyVisionRPUFrames, .dropDynamicHDRPlusFrames: break  // drop plans have no CLI shape; the dispositions carry the note
                }
            }
            args += ["-c:v", "libx265", "-pix_fmt", "yuv420p10le", "-preset", profile.speed.preset, "-tune", "grain",
                     "-crf", String(crf), "-x265-params", p.joined(separator: ":")]
            if ExportContainerPlan.mp4Family.contains(mux.ext) { args += ["-tag:v", "hvc1"] }   // QuickTime tag, mp4/mov only
            return ExportEncoderArgs(arguments: args, notes: notes, pixelFormat: "yuv420p10le")
        }
    }

    /// Plain-words rendering of a plan disposition for the UI notes list.
    static func dispositionNote(_ d: MetadataDisposition) -> String {
        switch d {
        case .retainMasteringDisplay(let r): return "mastering display written: \(r)"
        case .omitMasteringDisplay(let r): return "mastering display not written: \(r)"
        case .writeMeasuredLight(let m): return "MaxCLL/MaxFALL written from the whole-output measurement (\(m.maxCLL)/\(m.maxFALL))"
        case .retainSourceLight(let m, let r): return "source MaxCLL/MaxFALL retained (\(m.maxCLL)/\(m.maxFALL)): \(r)"
        case .omitLightStatistics(let r): return "MaxCLL/MaxFALL not written: \(r)"
        case .invalidateDolbyVisionRPU(let r): return "Dolby Vision: \(r)"
        case .invalidateHDR10Plus(let r): return "HDR10+: \(r)"
        }
    }
}

// MARK: - ExportCapability.swift
// Picture/ExportCapability.swift
// The typed capability seam for Export As Seen: every readiness leg is present-or-reason, never a static true.
// Uses: none
// Engine: none

/// One capability leg. `.present` carries a small evidence map from the lane that proved it (empty when the
/// lane has nothing to cite); `.absent` always carries the real reason. A reason-less absent is a bug.
public enum ExportCapabilityLeg: Equatable {
    case present([String: String])
    case absent(String)
    public var isPresent: Bool { if case .present = self { return true }; return false }
    public var reason: String? { if case .absent(let r) = self { return r }; return nil }
    public var evidence: [String: String] { if case .present(let e) = self { return e }; return [:] }
}

/// An immutable snapshot of the three legs (199el item 2 dropped the frames-baked chain leg: its producer never existed). The UI reads only snapshots;
/// computing one (probe/declaration I/O) happens off-main in the source's refresh, never on a UI read.
/// The snapshot type names the file (structure gate F1).
public struct ExportCapability: Equatable {
    public let encoderLinked: ExportCapabilityLeg
    public let startProviderAssigned: ExportCapabilityLeg
    public let frameSealChannel: ExportCapabilityLeg
    public init(encoderLinked: ExportCapabilityLeg, startProviderAssigned: ExportCapabilityLeg,
                frameSealChannel: ExportCapabilityLeg) {
        self.encoderLinked = encoderLinked; self.startProviderAssigned = startProviderAssigned
        self.frameSealChannel = frameSealChannel
    }
    /// Start is offered only when ALL THREE legs are present: encoder really linked, real
    /// Start provider assigned, native frame/seal channel composed. No static true.
    public var startCapable: Bool {
        encoderLinked.isPresent && startProviderAssigned.isPresent && frameSealChannel.isPresent
    }
    /// The absent legs as (name, reason) pairs, in display order. Reasons are lowercase fragments, matching
    /// the panel's existing "Not available yet:" item style.
    public var absentLegs: [(name: String, reason: String)] {
        var out: [(String, String)] = []
        if let r = encoderLinked.reason { out.append(("encoder linked", r)) }
        if let r = startProviderAssigned.reason { out.append(("start provider assigned", r)) }
        if let r = frameSealChannel.reason { out.append(("frame/seal channel", r)) }
        return out
    }
}

/// The seam Lane E defines and the lanes conform to (Lane A: encoder/declaration evidence, Lane B: frame/seal
/// channel, Lane C: frames-baked chain). UI reads are I/O-free by contract: the source computes once off-main
/// into the immutable cached snapshot, the panel reads only the cache, and a refresh replaces it.
public protocol ExportCapabilitySource {
    /// The cached immutable snapshot. Reading it is I/O-free and non-blocking; the UI reads only this.
    var cachedSnapshot: ExportCapability { get }
    /// Recompute the state off-main (all probe/declaration I/O belongs here), replace the cache, and deliver
    /// the new snapshot on main.
    func refresh(deliverOnMain: @escaping (ExportCapability) -> Void)
}

/// Today's truthful state until the lanes bind their evidence: every leg absent with its real reason, except
/// the provider-assignment leg, which reflects the composition root's actual assignment. The default holds no
/// I/O, so its refresh delivers inline; conformers with real probes must hop off-main first.
public struct UnboundExportCapability: ExportCapabilitySource {
    public let providerAssigned: Bool
    public init(providerAssigned: Bool) { self.providerAssigned = providerAssigned }
    public var cachedSnapshot: ExportCapability {
        ExportCapability(encoderLinked: .absent("no build-bound capability declaration yet"),
                         startProviderAssigned: providerAssigned ? .present(["assignment": "composition root"]) : .absent("no start provider assigned at the composition root"),
                         frameSealChannel: .absent("no native frame/seal channel composed yet"))
    }
    public func refresh(deliverOnMain: @escaping (ExportCapability) -> Void) { deliverOnMain(cachedSnapshot) }
}

// MARK: - ExportCapabilityDerived.swift
// Picture/ExportCapabilityDerived.swift
// The capability source built from the evidence the lanes bind: each leg is present only when its evidence says so, else absent with a reason.
// Uses: Foundation, Picture/ExportCapability
// Engine: none

/// What the build declares about the encoder (Lane D). `linked` is a statement the build makes, not a probe result.
public struct ExportEncoderDeclaration: Equatable {
    public let linked: Bool
    public let evidence: [String: String]
    /// Why the encoder is not linked, when the reader knows (lowercase fragment). nil falls back to the generic reason.
    public let reason: String?
    public init(linked: Bool, evidence: [String: String] = [:], reason: String? = nil) { self.linked = linked; self.evidence = evidence; self.reason = reason }
}

/// What the player reports about the native frame/seal channel (Lane B/C): `composed` is true only when a channel object really exists.
public struct ExportChannelEvidence: Equatable {
    public let composed: Bool
    public let evidence: [String: String]
    public init(composed: Bool, evidence: [String: String] = [:]) { self.composed = composed; self.evidence = evidence }
}

/// The evidence readers. Each returns nil when its lane has not bound anything (that is "absent", never a guess). The readers may do I/O:
/// they are called only from the source's off-main refresh, never from a UI read.
public struct ExportCapabilityEvidence {
    public var encoder: () -> ExportEncoderDeclaration?
    public var channel: () -> ExportChannelEvidence?
    public init(encoder: @escaping () -> ExportEncoderDeclaration? = { nil },
                channel: @escaping () -> ExportChannelEvidence? = { nil }) {
        self.encoder = encoder; self.channel = channel
    }
    /// Nothing bound: every evidence leg is absent.
    public static let unbound = ExportCapabilityEvidence()
}

/// Derives the three legs from evidence. Pure, no I/O of its own. A leg is present only on affirmative evidence;
/// every absent leg carries the reason a person can act on (lowercase fragment, panel item style).
public enum ExportCapabilityDerivation {
    public static let reasonNoDeclaration = "no build-bound capability declaration yet"
    public static let reasonNotLinked = "the encoder is not linked in this build"
    public static let reasonNoProvider = "no start provider assigned at the composition root"
    public static let reasonNoChannel = "no native frame/seal channel composed yet"
    public static let reasonChannelNotComposed = "the native frame/seal channel is not composed"

    public static func encoderLeg(_ d: ExportEncoderDeclaration?) -> ExportCapabilityLeg {
        guard let d else { return .absent(reasonNoDeclaration) }
        return d.linked ? .present(d.evidence) : .absent(d.reason ?? reasonNotLinked)
    }
    public static func providerLeg(assigned: Bool) -> ExportCapabilityLeg {
        assigned ? .present(["assignment": "composition root"]) : .absent(reasonNoProvider)
    }
    public static func channelLeg(_ c: ExportChannelEvidence?) -> ExportCapabilityLeg {
        guard let c else { return .absent(reasonNoChannel) }
        return c.composed ? .present(c.evidence) : .absent(reasonChannelNotComposed)
    }
    public static func derive(evidence e: ExportCapabilityEvidence, providerAssigned: Bool) -> ExportCapability {
        ExportCapability(encoderLinked: encoderLeg(e.encoder()), startProviderAssigned: providerLeg(assigned: providerAssigned),
                         frameSealChannel: channelLeg(e.channel()))
    }
}

/// The real capability source. `cachedSnapshot` is a lock-protected read with no I/O: the three evidence legs come from the last refresh
/// (all absent until the first refresh finishes), and the provider leg is read live through `providerAssigned` (a lock-protected flag).
/// `refresh` runs the evidence readers on `computeQueue`, replaces the cache, then delivers the new snapshot on `deliverQueue` (main by default).
/// Lanes bind their readers with `bind`; a later refresh picks them up.
/// Runs `body` on `queue` and waits at most `seconds` for its answer; nil = it did not answer in time (the body may still finish later, its result is dropped).
/// Replaces a blocking `queue.sync` in an evidence reader: the reader thread is never parked on a busy queue for longer than the bound. Never call it from `queue` itself (it would only time out).
private final class ExportBoundedCell<T> { let l = NSLock(); var v: T? }
public func exportBoundedCall<T>(seconds: TimeInterval, on queue: DispatchQueue, _ body: @escaping () -> T) -> T? {
    let cell = ExportBoundedCell<T>(); let sem = DispatchSemaphore(value: 0)
    queue.async { let r = body(); cell.l.lock(); cell.v = r; cell.l.unlock(); sem.signal() }
    guard sem.wait(timeout: .now() + seconds) == .success else { return nil }
    cell.l.lock(); defer { cell.l.unlock() }
    return cell.v
}

public final class BoundExportCapability: ExportCapabilitySource {
    private let lock = NSLock()
    private var evidence: ExportCapabilityEvidence
    private var cache: ExportCapability
    private let providerAssigned: () -> Bool
    private let computeQueue: DispatchQueue
    private let deliverQueue: DispatchQueue
    /// Wall-clock bound for ONE refresh, shared by the three evidence readers (they run in parallel). A reader that has not answered by then
    /// reads as a typed absent leg for this refresh, so the panel decision always arrives; the straggler keeps running but never writes the cache.
    public static let legBoundSeconds: TimeInterval = 4
    private let legBound: TimeInterval
    private let readerQueue = DispatchQueue(label: "gor.export.capability.readers", qos: .utility, attributes: .concurrent)
    private var inFlight = Set<String>()   // reader names whose last read has not returned yet; guarded by lock
    private var legDiagSink: ((String, TimeInterval, String) -> Void)?   // guarded by lock
    /// Diagnostic row per leg that did not answer: (leg name, bound in seconds, reason). Called on the refresh thread, never on main; keep it cheap and non-blocking.
    public func setLegDiag(_ sink: @escaping (String, TimeInterval, String) -> Void) { lock.lock(); legDiagSink = sink; lock.unlock() }
    private func diag(_ name: String, _ reason: String) {
        lock.lock(); let sink = legDiagSink; lock.unlock()
        sink?(name, legBound, reason)
    }

    public init(evidence: ExportCapabilityEvidence = .unbound, providerAssigned: @escaping () -> Bool,
                computeQueue: DispatchQueue = DispatchQueue(label: "gor.export.capability", qos: .utility),
                deliverQueue: DispatchQueue = .main,
                legBound: TimeInterval = BoundExportCapability.legBoundSeconds) {
        self.evidence = evidence; self.providerAssigned = providerAssigned
        self.computeQueue = computeQueue; self.deliverQueue = deliverQueue; self.legBound = legBound
        // First state: nothing computed, so no evidence leg may claim anything.
        self.cache = ExportCapabilityDerivation.derive(evidence: .unbound, providerAssigned: false)
    }

    /// A lane binds (or replaces) its evidence readers. Takes effect at the next refresh.
    public func bind(_ update: (inout ExportCapabilityEvidence) -> Void) {
        lock.lock(); update(&evidence); lock.unlock()
    }

    public var cachedSnapshot: ExportCapability {
        lock.lock(); let c = cache; lock.unlock()
        return ExportCapability(encoderLinked: c.encoderLinked,
                                startProviderAssigned: ExportCapabilityDerivation.providerLeg(assigned: providerAssigned()),
                                frameSealChannel: c.frameSealChannel)
    }

    /// One reader read, started on its own concurrent queue so a reader that never returns cannot hold computeQueue or any other reader.
    /// A reader whose previous read is still running is not started again (no thread pile-up on repeated clicks): it reads as unanswered.
    private final class LegRun<T> {
        private let l = NSLock(); private var v: T?
        let sem = DispatchSemaphore(value: 0)
        var skipped: String?
        func set(_ x: T?) { l.lock(); v = x; l.unlock() }
        func get() -> T? { l.lock(); defer { l.unlock() }; return v }
    }
    private func start<T>(_ name: String, _ read: @escaping () -> T?) -> LegRun<T> {
        let run = LegRun<T>()
        lock.lock()
        if inFlight.contains(name) { lock.unlock(); run.skipped = "the previous \(name) read has not finished"; return run }
        inFlight.insert(name); lock.unlock()
        readerQueue.async { [self] in
            run.set(read())
            lock.lock(); inFlight.remove(name); lock.unlock()
            run.sem.signal()
        }
        return run
    }
    private func collect<T>(_ name: String, _ run: LegRun<T>, deadline: DispatchTime) -> (value: T?, unanswered: String?) {
        if let s = run.skipped { diag(name, s); return (nil, s) }
        if run.sem.wait(timeout: deadline) == .success { return (run.get(), nil) }
        let why = "\(name) evidence did not answer within \(Int(legBound.rounded(.up))) s"
        diag(name, why)
        return (nil, why)
    }

    public func refresh(deliverOnMain: @escaping (ExportCapability) -> Void) {
        computeQueue.async { [self] in
            lock.lock(); let readers = evidence; lock.unlock()
            let deadline = DispatchTime.now() + legBound
            let e = start("encoder", readers.encoder), c = start("channel", readers.channel)
            let enc = collect("encoder", e, deadline: deadline), ch = collect("channel", c, deadline: deadline)
            // Plain statements, no nested ?? / ternary inference (type-checker limit): a leg that did not answer becomes a typed negative reading.
            var encDecl: ExportEncoderDeclaration? = enc.value
            if let why = enc.unanswered { encDecl = ExportEncoderDeclaration(linked: false, reason: why) }
            var chEv: ExportChannelEvidence? = ch.value
            if ch.unanswered != nil { chEv = ExportChannelEvidence(composed: false) }
            let answered = ExportCapabilityEvidence(encoder: { encDecl }, channel: { chEv })
            let fresh = ExportCapabilityDerivation.derive(evidence: answered, providerAssigned: providerAssigned())
            lock.lock(); cache = fresh; lock.unlock()
            let delivered = cachedSnapshot
            deliverQueue.async { deliverOnMain(delivered) }
        }
    }
}

// MARK: - ExportEncodePipeline.swift
// Picture/ExportEncodePipeline.swift
// ExportPipeline adapter: raw frames from a producer go to an in-process encoder/muxer backend; muxed bytes go to the runner sink.
// Uses: ExportPipeline, ExportEncoderConfig, ExportJob
// Engine: none

public enum ExportFrameError: Error, Equatable {
    case format(String)       // pixel format, depth or raster differs from the encoder config
    case layout(String)       // plane count, stride or plane length cannot hold the raster
    case pts(String)          // negative (a source with negative PTS is refused, not shifted), duplicate or going backwards
}

/// One raw planar 4:2:0 frame plus a receipt of what the feed says it is. The backend re-validates before any encode;
/// RGB-to-YUV conversion is NOT done here (the C backend / libswscale owns it, with explicit colour metadata).
/// 8-bit: 1 byte per sample; 10-bit: 2 bytes little-endian. Planes Y, U, V; chroma is (w+1)/2 x (h+1)/2.
public struct ExportRawFrame {
    public var planes: [Data]
    public var strides: [Int]
    public var width: Int, height: Int, bitDepth: Int
    public var pixelFormat: String
    /// Presentation time in the feed's time base. Frames arrive in presentation (PTS) order, strictly increasing; VFR is carried as given,
    /// never resampled. Reordered DTS / B-frame delay is the encoder's job, not the feed's.
    public var pts: Int64
    /// The producer's (A) rational duration of THIS frame in the feed time base (decoded frame/packet duration). nil = the source did not say. Never guessed here.
    public var duration: Int64?
    /// The producer's own delivery ordinal: 0-based, contiguous, one per DELIVERED frame. Order evidence, never a timestamp (a retry may reuse a presentation request, every delivered frame takes the next ordinal). The pipeline refuses a duplicate or skipped ordinal before any encode; required, so a producer that cannot name it cannot construct a frame.
    public var ordinal: Int64
    public init(planes: [Data], strides: [Int], width: Int, height: Int, bitDepth: Int, pixelFormat: String, pts: Int64, duration: Int64? = nil, ordinal: Int64) {
        self.ordinal = ordinal; self.planes = planes; self.strides = strides; self.width = width; self.height = height
        self.bitDepth = bitDepth; self.pixelFormat = pixelFormat; self.pts = pts; self.duration = duration
    }

    /// Checks the frame against the encoder config and the previous PTS. Throws before anything reaches the encoder.
    public func validate(against c: ExportEncoderConfig, lastPTS: Int64?) throws {
        guard width == c.width, height == c.height else { throw ExportFrameError.format("raster \(width)x\(height) vs \(c.width)x\(c.height)") }
        guard bitDepth == c.bitDepth, pixelFormat == c.pixelFormat else { throw ExportFrameError.format("\(pixelFormat)/\(bitDepth) vs \(c.pixelFormat)/\(c.bitDepth)") }
        guard planes.count == 3, strides.count == 3 else { throw ExportFrameError.layout("needs 3 planes and 3 strides") }
        let bps = bitDepth > 8 ? 2 : 1
        let rows = [height, (height + 1) / 2, (height + 1) / 2], cols = [width, (width + 1) / 2, (width + 1) / 2]
        for i in 0..<3 {
            guard strides[i] >= cols[i] * bps else { throw ExportFrameError.layout("stride \(i) \(strides[i]) < \(cols[i] * bps)") }
            let (need, ov) = strides[i].multipliedReportingOverflow(by: rows[i])
            guard !ov, planes[i].count >= need else { throw ExportFrameError.layout("plane \(i) holds \(planes[i].count) B, needs \(need)") }
        }
        guard pts >= 0 else { throw ExportFrameError.pts("negative \(pts)") }
        if let d = duration, d <= 0 { throw ExportFrameError.pts("duration \(d) must be > 0 or nil") }
        if let l = lastPTS, pts <= l { throw ExportFrameError.pts("\(pts) after \(l)") }
    }
}

public struct ExportTimeBase: Equatable { public var num: Int32; public var den: Int32; public init(num: Int32, den: Int32) { self.num = num; self.den = den } }

/// What the finished container must contain. The backend checks it against the real file.
public struct ExportCopyStream: Equatable {
    public var sourceIndex: Int               // index in ExportSource.streams
    public var stream: ExportSourceStream
}

public struct ExportMuxExpectation: Equatable {
    public var ext: String
    public var videoCodec: ExportCodec
    public var width: Int, height: Int
    public var durationSeconds: Double
    public var primaryVideoIndex: Int         // the one re-encoded stream
    /// Every other source stream (audio, other video, attached pictures, data, subtitles, attachments). Chapters and global metadata
    /// are always expected too. A stream the muxer cannot carry makes the backend refuse; nothing is dropped silently.
    public var copiedStreams: [ExportCopyStream]
}

public enum ExportBackendAvailability: Equatable {
    case available
    case unavailable(reason: String)
}

/// Frame source (producer A). Pushes frames in PRESENTATION (PTS) order, strictly increasing; `deliver` throws when the encoder stops.
/// `interrupt()` is the cancel point for the producer itself (decode, render, wait): it must make a blocked `frames` return or throw promptly.
/// The pipeline forwards its own interrupt() here, so one cancel reaches producer and encoder.
/// Identity of the source file as the planner/A recorded it (NOT read by the encoder from its own open). dev/ino/size/mtime must all be real values.
public struct ExportSourceIdentity: Equatable {
    public var dev: UInt64, ino: UInt64, size: Int64, mtimeNs: Int64
    /// The caller's already-open read descriptor for exactly this file (retained by A / the playing source). When set the encoder dups it and never re-resolves a path, and verify reads the source through it. The caller keeps it open until verify returned. Not part of equality.
    public var fd: Int32?
    public init(dev: UInt64, ino: UInt64, size: Int64, mtimeNs: Int64, fd: Int32? = nil) { self.dev = dev; self.ino = ino; self.size = size; self.mtimeNs = mtimeNs; self.fd = fd }
    public static func == (a: ExportSourceIdentity, b: ExportSourceIdentity) -> Bool { a.dev == b.dev && a.ino == b.ino && a.size == b.size && a.mtimeNs == b.mtimeNs }
    public var isComplete: Bool { ino != 0 && mtimeNs != 0 && size >= 0 }
}

public protocol ExportFrameFeed: AnyObject {
    var timeBase: ExportTimeBase { get }
    /// Source identity captured by the producer/planner when it opened the source. The encoder pins to it.
    var sourceIdentity: ExportSourceIdentity { get }
    /// Ground truth frame count the producer will deliver (decoded-to-EOF count from A). Never derived from duration x fps.
    var expectedFrameCount: Int64 { get }
    /// The producer run this feed delivers under. nil = the feed cannot name its run: construction refuses (no default, never guessed).
    var runContext: ExportProducerRunContext? { get }
    /// Terminal, idempotent release of the producer's resources. Called at most once by the pipeline on every terminal path after the runner took ownership; never called when construction refuses.
    /// true from a release() request until the producer has actually finished it (an asynchronous release may outlive the call). The pipeline reports closePending until this is false.
    var releasePending: Bool { get }
    func release()
    func interrupt()
    func frames(job: ExportJob, deliver: (ExportRawFrame) throws -> Void) throws
}

/// The libav binding: open encoder + muxer, copy audio/subtitle/chapters/attachments/metadata from the source, return muxed bytes.
/// The real implementation is the C bridge; tests use a double.
public protocol ExportEncodeBackend: AnyObject {
    /// Resolved before the UI enables Export. `.unavailable` disables the button and shows the reason.
    var availability: ExportBackendAvailability { get }
    /// Opens encoder and muxer. The muxer writes through the runner's seekable `sink` (write at position, seek within 0...extent). The backend refuses an incomplete identity or expectedFrames <= 0.
    func open(config: ExportEncoderConfig, timeBase: ExportTimeBase, sourcePath: String, identity: ExportSourceIdentity, expectedFrames: Int64, expect: ExportMuxExpectation, sink: ExportSink) throws
    func encode(_ frame: ExportRawFrame) throws
    /// Flushes the encoder, copies the remaining streams, writes the trailer. Throws the libav error text.
    /// Returns the real packet byte counts (encoded video, copied streams) counted at the packet layer before the muxer.
    func finish() throws -> ExportPacketReceipt
    /// Asks a running open/encode/finish/verify to stop. Safe from any thread, must not block.
    func interrupt()
    func close()
    /// Opens the finished file and checks streams, duration and index against `expect`.
    func verify(partialPath: String, expect: ExportMuxExpectation) throws
    /// Evidence of the last verify (see the extension default). Declared here so the existential dispatches to the real backend.
    var videoEndVerified: Bool? { get }
    var videoEndEvidence: String? { get }
    /// Identity of the encoder/muxer libraries this backend actually runs (read from the loaded libraries, never a constant). nil = the backend cannot tell (test doubles).
    var providerPin: ExportProviderPin? { get }
    /// true while close() was requested but a native call is still running (the handle is intentionally not freed yet). Default false; the real backend overrides it.
    var closePending: Bool { get }
    /// The encoder name the open actually resolved, recorded where it opened the encoder. NOT the plan's name: nil
    /// before the open, and nil for a backend that does not report one (in2-export-plan-encoder-01).
    var openedCodecName: String? { get }
}

/// Exact rational (no rounding). den > 0, reduced.
public struct ExportRational: Equatable, Hashable { public let num: Int64, den: Int64; public init(num: Int64, den: Int64) { self.num = num; self.den = den } }

/// One timeline read together with the provider pin of the SAME backend instance that did the read, and the common time base used. D never pairs a pin and a read from different sources.
public struct ExportTimelineReceipt: Equatable {
    public let providerPin: ExportProviderPin?
    public let path: String
    public let commonTbNum: Int, commonTbDen: Int
    public let streams: [ExportPacketTimeline]
    public init(providerPin: ExportProviderPin?, path: String, commonTbNum: Int, commonTbDen: Int, streams: [ExportPacketTimeline]) { self.providerPin = providerPin; self.path = path; self.commonTbNum = commonTbNum; self.commonTbDen = commonTbDen; self.streams = streams }
}
/// Stream inventory and length-framed payload digest of one stream, from the same demux pass as its packet timeline (evidence for E; E owns copy-proof policy).
public struct ExportSourceStreamReading: Equatable {
    public let index: Int, mediaType: Int, codecName: String, codecID: Int, codecTag: UInt32, extradataSize: Int, width: Int, height: Int, sampleRate: Int, channels: Int, disposition: Int
    public let packets: Int64, bytes: Int64, firstPTS: Int64?, lastPTS: Int64?
    public let payloadSHA256: String, extradataSHA256: String
    public init(index: Int, mediaType: Int, codecName: String, codecID: Int, codecTag: UInt32, extradataSize: Int, width: Int, height: Int, sampleRate: Int, channels: Int, disposition: Int, packets: Int64, bytes: Int64, firstPTS: Int64?, lastPTS: Int64?, payloadSHA256: String, extradataSHA256: String) {
        self.index = index; self.mediaType = mediaType; self.codecName = codecName; self.codecID = codecID; self.codecTag = codecTag; self.extradataSize = extradataSize; self.width = width; self.height = height; self.sampleRate = sampleRate; self.channels = channels; self.disposition = disposition
        self.packets = packets; self.bytes = bytes; self.firstPTS = firstPTS; self.lastPTS = lastPTS; self.payloadSHA256 = payloadSHA256; self.extradataSHA256 = extradataSHA256
    }
}
/// Metadata fingerprints of one file (chapters, global tags, per stream tags + disposition + codec identity; volatile muxer tags skipped). Same values gor_export_meta_digest gives.
public struct ExportMetaDigestReading: Equatable {
    public let nbStreams: Int, nbChapters: Int64
    public let chaptersSHA256: String, globalSHA256: String, streamSHA256: [String]
    public init(nbStreams: Int, nbChapters: Int64, chaptersSHA256: String, globalSHA256: String, streamSHA256: [String]) { self.nbStreams = nbStreams; self.nbChapters = nbChapters; self.chaptersSHA256 = chaptersSHA256; self.globalSHA256 = globalSHA256; self.streamSHA256 = streamSHA256 }
}
/// One digest read of ONE demux pass, from either a borrowed descriptor (`path` nil, `before`/`after` = fstat identity at the start and end, equal) or a path (the stage leaf: `path` set, identities nil).
/// Carries the provider pin of the SAME backend instance, the common time base, per stream inventory + payload digest, the packet timelines and the metadata fingerprints.
public struct ExportDigestReceipt: Equatable {
    public let providerPin: ExportProviderPin?
    public let path: String?
    public let before: ExportSourceIdentity?, after: ExportSourceIdentity?
    public let commonTbNum: Int, commonTbDen: Int
    public let streams: [ExportSourceStreamReading]
    public let timelines: [ExportPacketTimeline]
    public let meta: ExportMetaDigestReading
    public init(providerPin: ExportProviderPin?, path: String?, before: ExportSourceIdentity?, after: ExportSourceIdentity?, commonTbNum: Int, commonTbDen: Int, streams: [ExportSourceStreamReading], timelines: [ExportPacketTimeline], meta: ExportMetaDigestReading) {
        self.providerPin = providerPin; self.path = path; self.before = before; self.after = after; self.commonTbNum = commonTbNum; self.commonTbDen = commonTbDen; self.streams = streams; self.timelines = timelines; self.meta = meta
    }
}
public protocol ExportTimelineReading: AnyObject {
    func read(path: String, commonTimeBase: ExportTimeBase) throws -> ExportTimelineReceipt
}
/// Single-pass digest reads (separate protocol so existing ExportTimelineReading conformers are unaffected). Provider pin, inventory, payload digests, timelines and metadata fingerprints come from ONE reader instance.
public protocol ExportDigestReading: AnyObject {
    /// Reads through a BORROWED descriptor (the retained source fd): no path, no re-open, no change to the caller's file offset; the caller keeps the fd open until this returns. Throws when the descriptor's
    /// dev/ino/size/mtime differ from `expected` (the identity A/D hold) or change during the read.
    func readDigest(descriptor: Int32, expected: ExportSourceIdentity, commonTimeBase: ExportTimeBase) throws -> ExportDigestReceipt
    /// Same single pass over a path (the stage leaf, read-only).
    func readDigest(path: String, commonTimeBase: ExportTimeBase) throws -> ExportDigestReceipt
}

/// Packet timeline evidence of one stream (counters + SHA-256, bounded, no arrays). All times are in the stream's own time base unless the name says common.
/// Hashes are hex SHA-256 over 8-byte little-endian fields per packet (see gor_export.h): timeline = (pts, dts, flags), duration = (duration) as a separate hash. `inexactRescales` > 0 means some pts/dts/duration is NOT exactly representable in the common time base
/// (the common hash then holds nearest-rounded values and must not be used as an exactness claim). `lastDuration` is the demuxer's raw last-packet duration (0 = unknown), NOT proof of the exact final duration.
public struct ExportPacketTimeline: Equatable {
    public let index: Int, mediaType: Int
    /// The STREAM'S native time base (what startTime, firstDTS, lastDTS, lastDuration are in). NOT the common time base.
    public let tbNum: Int, tbDen: Int
    /// The common time base the "common" hashes and the inexact/overflow counters were computed in (as passed by the caller). Different from tbNum/tbDen unless the caller chose the stream's own base.
    public let commonTbNum: Int, commonTbDen: Int
    public let startTime: Int64, initialPadding: Int
    public let packets: Int64, noPTSPackets: Int64, noDTSPackets: Int64, keyframePackets: Int64, discardPackets: Int64, corruptPackets: Int64, zeroDurationPackets: Int64
    public let sideDataPackets: Int64, sideDataBytes: Int64, firstDTS: Int64?, lastDTS: Int64?, lastDuration: Int64, inexactRescales: Int64, overflowRescales: Int64, durationInexactRescales: Int64, durationOverflowRescales: Int64, dtsMonotonic: Bool
    public let timelineRawSHA256: String, timelineCommonSHA256: String, sideDataSHA256: String, durationRawSHA256: String, durationCommonSHA256: String
    /// `startTime` is a real value (not libav's "no start time" marker).
    public var startTimeKnown: Bool { startTime != Int64.min }
    /// Native start_time as an EXACT rational number of seconds (startTime * tbNum / tbDen, reduced); nil when unknown or when it does not fit Int64. Not rounded into any time base.
    public var startTimeSeconds: ExportRational? {
        guard startTimeKnown, tbDen > 0 else { return nil }
        let (n, o) = startTime.multipliedReportingOverflow(by: Int64(tbNum)); if o { return nil }
        var a = n.magnitude, b = UInt64(tbDen); while b != 0 { (a, b) = (b, a % b) }
        let g = Int64(max(a, 1)); return ExportRational(num: n / g, den: Int64(tbDen) / g)
    }
    /// The common-time-base hash may be compared for equality ONLY when this is true (every field exact, nothing overflowed), and only with matching source/output identity and stream mapping.
    public var commonHashIsExact: Bool { inexactRescales == 0 && overflowRescales == 0 }
    /// Same for the duration hash alone (demuxer-derived; a stream can have exact timestamps and an inexact or unknown duration).
    public var durationCommonHashIsExact: Bool { durationInexactRescales == 0 && durationOverflowRescales == 0 }
    public init(index: Int, mediaType: Int, tbNum: Int, tbDen: Int, commonTbNum: Int, commonTbDen: Int, startTime: Int64, initialPadding: Int, packets: Int64, noPTSPackets: Int64, noDTSPackets: Int64, keyframePackets: Int64, discardPackets: Int64,
                corruptPackets: Int64, zeroDurationPackets: Int64, sideDataPackets: Int64, sideDataBytes: Int64, firstDTS: Int64?, lastDTS: Int64?, lastDuration: Int64, inexactRescales: Int64, overflowRescales: Int64, durationInexactRescales: Int64, durationOverflowRescales: Int64, dtsMonotonic: Bool,
                timelineRawSHA256: String, timelineCommonSHA256: String, sideDataSHA256: String, durationRawSHA256: String, durationCommonSHA256: String) {
        self.index = index; self.mediaType = mediaType; self.tbNum = tbNum; self.tbDen = tbDen; self.commonTbNum = commonTbNum; self.commonTbDen = commonTbDen; self.startTime = startTime; self.initialPadding = initialPadding; self.packets = packets
        self.noPTSPackets = noPTSPackets; self.noDTSPackets = noDTSPackets; self.keyframePackets = keyframePackets; self.discardPackets = discardPackets; self.corruptPackets = corruptPackets
        self.zeroDurationPackets = zeroDurationPackets; self.sideDataPackets = sideDataPackets; self.sideDataBytes = sideDataBytes; self.firstDTS = firstDTS; self.lastDTS = lastDTS
        self.lastDuration = lastDuration; self.inexactRescales = inexactRescales; self.overflowRescales = overflowRescales; self.durationInexactRescales = durationInexactRescales; self.durationOverflowRescales = durationOverflowRescales; self.durationRawSHA256 = durationRawSHA256; self.durationCommonSHA256 = durationCommonSHA256; self.dtsMonotonic = dtsMonotonic
        self.timelineRawSHA256 = timelineRawSHA256; self.timelineCommonSHA256 = timelineCommonSHA256; self.sideDataSHA256 = sideDataSHA256
    }
}

/// Typed provider pin from the real linked libraries. Versions are libav's packed `(major << 16) | (minor << 8) | micro`. Linux/Darwin builds are NOT expected to share the same values or a hash of them.
public struct ExportProviderPin: Equatable, Hashable {
    public let libavcodecVersion: UInt32, libavformatVersion: UInt32, libavutilVersion: UInt32, libswscaleVersion: UInt32, libswresampleVersion: UInt32
    /// The header versions the bridge was compiled against; a mismatch with the runtime versions means the headers and libraries differ.
    public let headerAvcodecVersion: UInt32, headerAvformatVersion: UInt32, headerAvutilVersion: UInt32
    public let ffmpegVersion: String          // av_version_info()
    public let avcodecConfiguration: String, avformatConfiguration: String, license: String
    public let x264Build: Int                 // X264_BUILD of the linked x264 (names x264_encoder_open_<build>)
    public let x265Version: String, x265BuildInfo: String
    public init(libavcodecVersion: UInt32, libavformatVersion: UInt32, libavutilVersion: UInt32, libswscaleVersion: UInt32, libswresampleVersion: UInt32,
                headerAvcodecVersion: UInt32, headerAvformatVersion: UInt32, headerAvutilVersion: UInt32, ffmpegVersion: String,
                avcodecConfiguration: String, avformatConfiguration: String, license: String, x264Build: Int, x265Version: String, x265BuildInfo: String) {
        self.libavcodecVersion = libavcodecVersion; self.libavformatVersion = libavformatVersion; self.libavutilVersion = libavutilVersion; self.libswscaleVersion = libswscaleVersion; self.libswresampleVersion = libswresampleVersion
        self.headerAvcodecVersion = headerAvcodecVersion; self.headerAvformatVersion = headerAvformatVersion; self.headerAvutilVersion = headerAvutilVersion
        self.ffmpegVersion = ffmpegVersion; self.avcodecConfiguration = avcodecConfiguration; self.avformatConfiguration = avformatConfiguration; self.license = license
        self.x264Build = x264Build; self.x265Version = x265Version; self.x265BuildInfo = x265BuildInfo
    }
    public var headersMatchLibraries: Bool { headerAvcodecVersion == libavcodecVersion && headerAvformatVersion == libavformatVersion && headerAvutilVersion == libavutilVersion }
    /// The run's identity as one line: which ffmpeg, which x265 with the build info x265 prints about itself (that is where
    /// "noasm" and "10bit" show up), which x264, the licence, and the encoder set the avcodec configuration was built with.
    /// The receipt stores this and the run prints it; one format, so the two can never disagree.
    public var receiptLine: String {
        let has264 = avcodecConfiguration.contains("--enable-libx264"), has265 = avcodecConfiguration.contains("--enable-libx265")
        let set = has264 && has265 ? "x264+x265" : (has264 ? "x264" : (has265 ? "x265" : "none configured"))
        return "ffmpeg \(ffmpegVersion) | x265 \(x265Version) \(x265BuildInfo) | x264 build \(x264Build) | licence \(license) | encoders \(set)"
    }
}

extension ExportEncodeBackend {
    public var providerPin: ExportProviderPin? { nil }
    public var closePending: Bool { false }
    /// A backend that does not record the name it opened reports nil, which the attribution answers RED for: no open
    /// reported a name is not the same as an encoder that matched the plan.
    public var openedCodecName: String? { nil }
    public var availability: ExportBackendAvailability { .available }
    /// Evidence of the LAST verify() of this backend instance: nil = verify has not completed successfully (never ran, threw, or timed out); false = completed but no video-end proof; true = the output video end matched the producer end. Read only after verify returned.
    public var videoEndVerified: Bool? { nil }
    public var videoEndEvidence: String? { nil }
}

public enum ExportMuxPlanner {
    /// Primary video = the only `.video` stream. More than one video stream: the plan has no selected index yet, so refuse rather than guess
    /// (guessing would lose or mis-encode the unselected one).
    public static func expectation(job: ExportJob) throws -> ExportMuxExpectation {
        let st = job.source.streams
        let videos = st.indices.filter { st[$0].kind == .video }
        guard videos.count == 1 else {
            throw ExportPipelineError.backend("source has \(videos.count) video streams and the plan carries no selected primary index")
        }
        let p = videos[0]
        let copied = st.indices.filter { $0 != p }.map { ExportCopyStream(sourceIndex: $0, stream: st[$0]) }
        return ExportMuxExpectation(ext: job.mux.ext, videoCodec: job.profile.codec, width: job.raster.w, height: job.raster.h,
                                    durationSeconds: job.source.durationSeconds, primaryVideoIndex: p, copiedStreams: copied)
    }
}

/// One RGBA64LE frame: 4 channels x UInt16 little-endian, byte order R,G,B,A per pixel, full range, straight alpha (ignored), already encoded in the
/// target primaries/TRC (not verified). `stride` is in BYTES. The Data only has to stay valid until deliver() returns (C copies into its own frame).
/// What the producer says the RGBA64 RGB pixels are (A's verified statement; never auto-filled from the C config). RGB has no YUV matrix: the target YUV matrix/range
/// come from the C config and are checked in effective(for:), separately. Only the SDR BT.709 RGB tuple is qualified.
public struct ExportRGBA64ColorTuple: Equatable {
    public var primaries: String, transfer: String, range: String
    public var alpha: String       // "straight" (ignored by C) or other (refused)
    public var byteOrder: String   // "little" (RGBA64LE) or other (refused)
    public init(primaries: String, transfer: String, range: String, alpha: String, byteOrder: String) { self.primaries = primaries; self.transfer = transfer; self.range = range; self.alpha = alpha; self.byteOrder = byteOrder }
    public static let sdr709 = ExportRGBA64ColorTuple(primaries: "bt709", transfer: "bt709", range: "full", alpha: "straight", byteOrder: "little")
    /// The RGB tuple C can convert for this config (target YUV matrix 709 limited, tagged bt709), or nil when the config is outside the qualified route (HDR, 2020, 601, tagged otherwise; 10-bit only as SDR x265).
    public static func effective(for c: ExportEncoderConfig) -> ExportRGBA64ColorTuple? {
        guard c.transfer == .sdr, c.bitDepth == 8 || (c.bitDepth == 10 && c.codec == .x265), c.masterDisplay == nil, c.maxCLL == nil, c.maxFALL == nil, c.hdr10Opt == false else { return nil }
        guard c.colorPrimaries == nil || c.colorPrimaries == "bt709", c.colorMatrix == nil || c.colorMatrix == "bt709" else { return nil }
        return .sdr709
    }
}

public struct ExportRGBA64Frame {
    public var data: Data
    public var stride: Int
    public var width: Int, height: Int
    public var pts: Int64            // source PTS in the feed time base, unchanged
    public var duration: Int64?      // this frame's own source duration in the same time base (> 0, or nil)
    public var colorTuple: ExportRGBA64ColorTuple?   // producer's statement of the pixel colour; nil is refused
    public var ordinal: Int64        // the producer's own delivery ordinal (see ExportRawFrame.ordinal)
    public init(data: Data, stride: Int, width: Int, height: Int, pts: Int64, duration: Int64? = nil, colorTuple: ExportRGBA64ColorTuple? = nil, ordinal: Int64) {
        self.ordinal = ordinal; self.data = data; self.stride = stride; self.width = width; self.height = height; self.pts = pts; self.duration = duration; self.colorTuple = colorTuple
    }
    public func validate(against c: ExportEncoderConfig, lastPTS: Int64?) throws {
        guard width >= c.width, height >= c.height else { throw ExportFrameError.format("raster \(width)x\(height) is smaller than the encoder's \(c.width)x\(c.height) (the backend only downscales)") }
        guard let eff = ExportRGBA64ColorTuple.effective(for: c) else { throw ExportFrameError.format("colour config is outside the qualified RGBA64 route (SDR BT.709 only (8-bit x264, 10-bit x265))") }
        guard let t = colorTuple else { throw ExportFrameError.format("RGBA64 frame carries no colour tuple") }
        guard t == eff else { throw ExportFrameError.format("RGBA64 colour tuple \(t) differs from the encoder colour \(eff)") }
        guard stride >= width * 8 else { throw ExportFrameError.layout("stride \(stride) < \(width * 8)") }
        let (need, ov) = stride.multipliedReportingOverflow(by: height)
        guard !ov, data.count >= need else { throw ExportFrameError.layout("buffer holds \(data.count) B, needs \(need)") }
        guard pts >= 0 else { throw ExportFrameError.pts("negative \(pts)") }
        if let d = duration, d <= 0 { throw ExportFrameError.pts("duration \(d) must be > 0 or nil") }
        if let l = lastPTS, pts <= l { throw ExportFrameError.pts("\(pts) after \(l)") }
    }
}

/// Same contract as ExportFrameFeed (source identity, A's decoded-EOF count, own durations, interrupt) with RGBA64 frames.
public protocol ExportRGBA64FrameFeed: AnyObject {
    var timeBase: ExportTimeBase { get }
    var sourceIdentity: ExportSourceIdentity { get }
    var expectedFrameCount: Int64 { get }
    /// The producer run this feed delivers under. nil = the feed cannot name its run: construction refuses (no default, never guessed).
    var runContext: ExportProducerRunContext? { get }
    /// Terminal, idempotent release of the producer's resources. Called at most once by the pipeline on every terminal path after the runner took ownership; never called when construction refuses.
    /// true from a release() request until the producer has actually finished it (an asynchronous release may outlive the call). The pipeline reports closePending until this is false.
    var releasePending: Bool { get }
    func release()
    func interrupt()
    func frames(job: ExportJob, deliver: (ExportRGBA64Frame) throws -> Void) throws
}

/// A backend that converts RGBA64 itself. SDR BT.709 / BT.2020nc only; anything else is a typed refusal from the backend.
public protocol ExportRGBA64Backend: ExportEncodeBackend {
    func encodeRGBA64(_ data: Data, stride: Int, pts: Int64, duration: Int64?) throws
    /// A frame rendered at width x height (any raster >= the encoder's; the export route sends the encoder raster); the backend scales it to the encoder raster (downscale only).
    func encodeRGBA64(_ data: Data, stride: Int, width: Int, height: Int, pts: Int64, duration: Int64?) throws
}
public extension ExportRGBA64Backend {
    /// Backends that do not scale take the frame as it is (their own raster check applies).
    func encodeRGBA64(_ data: Data, stride: Int, width: Int, height: Int, pts: Int64, duration: Int64?) throws { try encodeRGBA64(data, stride: stride, pts: pts, duration: duration) }
}

extension ExportUnavailableBackend: ExportRGBA64Backend {
    public func encodeRGBA64(_ data: Data, stride: Int, pts: Int64, duration: Int64?) throws { throw ExportPipelineError.backend(Self.reason) }
}

/// The run's own identity as one line, for the receipt row: ffmpeg version, x265 version with the build info x265 prints
/// itself (that is where "noasm" shows up), x264 build, licence and the encoder set the provider was configured with. A
/// receipt that is stored and never printed is the same as no receipt.
public enum ExportReceiptLines {
    public static func provider() -> String? {
        #if canImport(gorencode)
        return ExportLibavBackend.linkedProviderPin?.receiptLine
        #else
        return nil
        #endif
    }
}

public final class ExportEncodePipeline: ExportPipeline {
    public var availability: ExportBackendAvailability { backend.availability }
    /// Forwards the real backend's deferred-close state: true while close() was requested but a native call is still running. The runner keeps admission and resources until it is false.
    private let backend: ExportEncodeBackend
    /// One pipeline, two pixel-format routes (YUV planar frames, or RGBA64 converted by the backend). Same open/complete/interrupt/verify behaviour for both.
    private enum Route { case yuv(ExportFrameFeed), rgba64(ExportRGBA64FrameFeed, ExportRGBA64Backend) }
    private let route: Route
    private let lock = NSLock(); private var interrupted = false; private var backendClosed = false
    private var terminalRequested = false; private var running = false
    /// Immutable contract read from the feed ONCE at construction: a mutable feed cannot change its declared count, time base, source or run after admission.
    private let declaredCount: Int64, declaredTimeBase: ExportTimeBase, declaredIdentity: ExportSourceIdentity, declaredRun: ExportProducerRunContext?
    /// The run context this pipeline was constructed for (the capture fence's). run() refuses a feed that does not name exactly this run, so a direct run does not rely on make()'s one-time comparison.
    private let boundRun: ExportProducerRunContext
    /// The backend's close() is called at most once from this pipeline, from run()'s own exit or from release(), whichever comes first (no double-close assumption about the backend).
    private func closeBackendOnce() { lock.lock(); let first = !backendClosed; backendClosed = true; lock.unlock(); if first { backend.close() } }
    private enum FeedRelease { case idle, claimed, called }
    private var feedRelease = FeedRelease.idle
    private var feed: (release: () -> Void, pending: () -> Bool) {
        switch route { case .yuv(let f): return ({ f.release() }, { f.releasePending }); case .rgba64(let f, _): return ({ f.release() }, { f.releasePending }) }
    }
    /// The feed's resources are released only when nothing borrows them: no run() delivery in flight and no backend native call still pending. Otherwise the request stays recorded and is completed from a
    /// later closePending poll (the runner polls it until false). Three separate states: requested (terminalRequested), claimed (one caller owns the call, under the lock), called (f.release() returned);
    /// "completed" additionally needs the producer's own releasePending to be false. The producer's release runs outside the lock. Never blocks the lock.
    private func settleFeedRelease() {
        let backendPending = backend.closePending   // read BEFORE taking pipeline.lock: the backend's own lock is never acquired while this one is held
        lock.lock()
        let go = terminalRequested && feedRelease == .idle && !running && !backendPending
        if go { feedRelease = .claimed }
        lock.unlock()
        if go { feed.release(); lock.lock(); feedRelease = .called; lock.unlock() }
    }
    /// Terminal release request: close the backend (native work; may stay pending), then release the feed once nothing borrows it. Non-blocking and idempotent.
    public func release() { lock.lock(); terminalRequested = true; lock.unlock(); closeBackendOnce(); settleFeedRelease() }
    /// True while the backend close is pending, or the feed release is requested but not completed (waiting for borrowers, claimed and running, or still pending in the producer). The runner keeps admission and resources until false. Polling completes a waiting feed release.
    public var closePending: Bool {
        settleFeedRelease()
        lock.lock(); let requested = terminalRequested; let st = feedRelease; lock.unlock()
        let feedBusy = requested && (st != .called || feed.pending())
        return backend.closePending || feedBusy
    }
    public init(backend: ExportEncodeBackend, feed: ExportFrameFeed, boundTo run: ExportProducerRunContext) {
        self.backend = backend; self.route = .yuv(feed); self.boundRun = run
        declaredCount = feed.expectedFrameCount; declaredTimeBase = feed.timeBase; declaredIdentity = feed.sourceIdentity; declaredRun = feed.runContext
    }
    public init(backend: ExportRGBA64Backend, rgba64Feed feed: ExportRGBA64FrameFeed, boundTo run: ExportProducerRunContext) {
        self.backend = backend; self.route = .rgba64(feed, backend); self.boundRun = run
        declaredCount = feed.expectedFrameCount; declaredTimeBase = feed.timeBase; declaredIdentity = feed.sourceIdentity; declaredRun = feed.runContext
    }
    public var feedRunContext: ExportProducerRunContext? { declaredRun }
    private var timeBase: ExportTimeBase { declaredTimeBase }
    private var identity: ExportSourceIdentity { declaredIdentity }
    private var expectedCount: Int64 { declaredCount }

    public func interrupt() {
        lock.lock(); interrupted = true; lock.unlock()
        switch route { case .yuv(let f): f.interrupt(); case .rgba64(let f, _): f.interrupt() }
        backend.interrupt()
    }
    private var isInterrupted: Bool { lock.lock(); defer { lock.unlock() }; return interrupted }

    public func run(job: ExportJob, sink: ExportSink) throws -> ExportPacketReceipt {
        let cfg: ExportEncoderConfig
        do { cfg = try ExportEncoderTranslator.translate(job.args) } catch { throw ExportPipelineError.backend("encoder settings: \(error)") }
        guard cfg.width == job.raster.w, cfg.height == job.raster.h else { throw ExportPipelineError.backend("encoder raster differs from the job raster") }
        if case .unavailable(let r) = backend.availability { throw ExportPipelineError.backend(r) }
        let expect: ExportMuxExpectation
        do { expect = try ExportMuxPlanner.expectation(job: job) } catch let e as ExportPipelineError { throw e }
        if isInterrupted { throw ExportPipelineError.stopped }   // interrupted before open: no backend work
        guard declaredCount > 0 else { throw ExportPipelineError.backend("the producer declared no positive frame count") }
        guard let run = declaredRun, run == boundRun else { throw ExportPipelineError.backend("the producer does not deliver under the run this pipeline is bound to") }
        lock.lock()
        if terminalRequested || backendClosed { lock.unlock(); throw ExportPipelineError.backend("this pipeline was already released; it cannot run") }
        if running { lock.unlock(); throw ExportPipelineError.backend("this pipeline is already running; a second run is refused") }
        running = true; lock.unlock()
        defer { lock.lock(); running = false; terminalRequested = true; lock.unlock(); closeBackendOnce(); settleFeedRelease() }
        var receipt: ExportPacketReceipt?
        ExportEncoderAttributionLog.reset()   // a new run starts with no attribution: the last run's open says nothing about this one
        do {
            try backend.open(config: cfg, timeBase: timeBase, sourcePath: job.source.path, identity: identity, expectedFrames: expectedCount, expect: expect, sink: sink)
            // Two readings, two fields (in2-export-plan-encoder-01): the plan's codec and the codec this open resolved.
            // Published for the row that prints it; a disagreement is RED with the field named and does NOT abort the
            // run: refusing mid-open would leave a partial file for a diagnostic the row already carries.
            ExportEncoderAttributionLog.publish(ExportEncoderAttribution(
                planCodec: job.profile.encoderName,
                openedCodec: backend.openedCodecName,
                receiptEncoders: ExportReceiptLines.provider().flatMap(ExportEncoderAttribution.encoderList(fromReceiptLine:))))
            var last: Int64?; var delivered: Int64 = 0
            switch route {
            case .yuv(let feed):
                try feed.frames(job: job) { f in
                    if isInterrupted { throw ExportPipelineError.stopped }
                    guard f.ordinal == delivered else { throw ExportPipelineError.backend("frame ordinal \(f.ordinal) is not the next contiguous \(delivered)") }
                    try f.validate(against: cfg, lastPTS: last)
                    try backend.encode(f); last = f.pts; delivered += 1
                }
            case .rgba64(let feed, let rb):
                // FIFO depth 1 (owner 2026-12-19 16:13): frame n's encode runs on the lane while the producer renders
                // frame n+1. The lane is drained before the backend is finished, so the mux sees frames in the same order.
                let lane = ExportEncodeLane(backend: rb)
                try feed.frames(job: job) { f in
                    if isInterrupted { throw ExportPipelineError.stopped }
                    guard f.ordinal == delivered else { throw ExportPipelineError.backend("frame ordinal \(f.ordinal) is not the next contiguous \(delivered)") }
                    try f.validate(against: cfg, lastPTS: last)
                    try lane.submit(f); last = f.pts; delivered += 1
                }
                try lane.finish()
            }
            if isInterrupted { throw ExportPipelineError.stopped }
            // The producer's own decoded-to-EOF count is the truth: fewer or more delivered frames than it declared is a typed failure before the encoder is finished (no padding, no fps arithmetic).
            guard delivered == expectedCount else { throw ExportPipelineError.backend("frame count: delivered \(delivered), producer expected \(expectedCount)") }
            receipt = try backend.finish()
        } catch ExportPipelineError.stopped { throw ExportPipelineError.stopped }
        catch let e as ExportPipelineError { throw e }
        catch let e as ExportFrameError { throw ExportPipelineError.backend("frame rejected: \(e)") }
        catch { throw ExportPipelineError.backend("\(error)") }
        guard let r = receipt else { throw ExportPipelineError.backend("encoder returned no packet receipt") }
        return r
    }

    /// Post-verify evidence (see the backend protocol). Valid only after verifyMux returned without throwing.
    public var videoEndVerified: Bool? { backend.videoEndVerified }
    public var videoEndEvidence: String? { backend.videoEndEvidence }

    public func verifyMux(partialPath: String, job: ExportJob) throws {
        try backend.verify(partialPath: partialPath, expect: try ExportMuxPlanner.expectation(job: job))
    }
}

/// The measured source-read throughput of the last preflight (bytes read / seconds). The verify and copy-precheck budgets are
/// derived from it; until one pass has run, the caller's floor stands. One number, written by the preflight, read by the
/// backend - never a per-run assumption about the disk.
public enum ExportReadSpeed {
    private static let lock = NSLock()
    private static var secondsPerMiBValue: Double = 0

    public static func secondsPerMiB() -> Double? {
        lock.lock(); defer { lock.unlock() }
        return secondsPerMiBValue > 0 ? secondsPerMiBValue : nil
    }

    public static func record(bytes: Int64, seconds: Double) {
        guard bytes > 0, seconds.isFinite, seconds > 0 else { return }
        let perMiB = seconds / (Double(bytes) / 1_048_576)
        guard perMiB.isFinite, perMiB > 0 else { return }
        lock.lock(); secondsPerMiBValue = perMiB; lock.unlock()
    }
}

/// Backend used until the FFmpeg 7.1 export provider (libx264/libx265 + muxers) is linked: every run refuses with a typed reason, nothing is written.
public final class ExportUnavailableBackend: ExportEncodeBackend {
    public static let reason = "in-process encoder not available: the linked FFmpeg provider has no libx264/libx265 or muxers"
    public init() {}
    public var availability: ExportBackendAvailability { .unavailable(reason: Self.reason) }
    public func open(config: ExportEncoderConfig, timeBase: ExportTimeBase, sourcePath: String, identity: ExportSourceIdentity, expectedFrames: Int64, expect: ExportMuxExpectation, sink: ExportSink) throws {
        throw ExportPipelineError.backend(Self.reason)
    }
    public func encode(_ frame: ExportRawFrame) throws { throw ExportPipelineError.backend(Self.reason) }
    public func finish() throws -> ExportPacketReceipt { throw ExportPipelineError.backend(Self.reason) }
    public func interrupt() {}
    public func close() {}
    public func verify(partialPath: String, expect: ExportMuxExpectation) throws { throw ExportPipelineError.backend(Self.reason) }
}

// MARK: - ExportPipeline.swift
// Picture/ExportPipeline.swift
// The producer-plus-encoder side of an export run: it pushes muxed file bytes to the runner and reports its own packet byte counts.
// Uses: none
// Engine: none

public enum ExportPipelineError: Error, Equatable {
    case stopped                 // the runner refused further bytes (cancel, overrun, finished)
    case backend(String)         // producer or encoder failed
}

/// Raw packet byte counts, counted by the encoder/packet layer on real packets before muxing. Never estimates, never tags muxed chunks.
public struct ExportPacketReceipt: Equatable {
    public let videoPacketBytes: Int64
    public let copiedPacketBytes: Int64
    public init(videoPacketBytes: Int64, copiedPacketBytes: Int64) { self.videoPacketBytes = videoPacketBytes; self.copiedPacketBytes = copiedPacketBytes }
}

/// The runner-owned, bounded, seekable output of one run (what an AVIO writer with seek support needs). The runner owns the descriptor; the pipeline never sees it.
/// Writes go at the current position. Seeks are absolute and may only land inside the bytes already written (0...extent): a seek past the end
/// would create a hole and is refused, which halts the run. `extent` is the high-water mark (max end offset ever written): overwriting
/// earlier bytes (mp4 moov/trailer rewrite) never grows it and is never counted as new bytes. The hard 2x cap applies to extent and to the real file size.
public protocol ExportSink: AnyObject {
    /// Writes `data` at the current position; position advances. Throws .stopped after cancel, overrun, a refused seek or a writer failure.
    func write(_ data: Data) throws
    /// Moves the write position to an absolute offset in 0...extent. Anything else throws .stopped and halts the run.
    func seek(to offset: Int64) throws
    /// Current write position.
    var position: Int64 { get }
    /// High-water mark of written bytes (the file's logical size).
    var extent: Int64 { get }
}

/// One contract, two counters. The pipeline (C) counts raw packets and returns them in the receipt. The runner (D) counts every muxed
/// byte that extends the file through `sink` and enforces the hard 2x total on that. Container overhead is derived: whole file - packet bytes. A chunk
/// from the muxer is never tagged video/copied/container: AVIO chunks mix headers and packets.
public protocol ExportPipeline: AnyObject {
    /// Push the file bytes through `sink` (it may be kept; it throws .stopped once the runner has stopped). Seeking back to rewrite a header/trailer is allowed.
    /// Returns when everything is pushed, with the packet receipt.
    func run(job: ExportJob, sink: ExportSink) throws -> ExportPacketReceipt
    /// Asks a running `run` or `verifyMux` to stop. Safe from any thread, must not block. The runner does not trust it: it waits a bounded grace.
    func interrupt()
    /// Container check of the finished .partial (streams, duration, index). Throws a reason when it is not a valid mux.
    func verifyMux(partialPath: String, job: ExportJob) throws
    /// Evidence from the LAST completed verifyMux only: true = the muxed video end was checked against the producer's own end and matched; false = checked and not provable;
    /// nil = no verify ran or the pipeline gives no evidence. The receipt of `run` exists before verifyMux, so this is the only place the proof can come from. Default nil.
    var videoEndVerified: Bool? { get }
    /// true while a close was requested but a native call is still running, so the handle is not freed yet. The runner keeps the scope and admission and reports backendHung. Default false.
    var closePending: Bool { get }
    /// Terminal release of the pipeline's backend/feed resources after the runner has taken the one-shot lifecycle:
    /// called once by the runner on EVERY terminal path. Must be idempotent; a second call is a no-op. A construction
    /// that refuses never calls it: borrowed inputs stay the caller's to close. Default no-op is only for pipelines
    /// holding no external resources; a pipeline owning a backend or feed overrides with its real terminal release.
    func release()
    /// The producer run the pipeline's feed is bound to, frozen at construction. The runner compares it against the
    /// capture fence's verified run context at admission: a feed bound to another run (or to none) is refused there,
    /// never trusted from the construction seam's one-shot comparison. Default nil (fakes without a feed).
    var feedRunContext: ExportProducerRunContext? { get }
}

public extension ExportPipeline { var videoEndVerified: Bool? { nil }; var closePending: Bool { false }; func release() {}; var feedRunContext: ExportProducerRunContext? { nil } }

// MARK: - ExportRunConstruction.swift
// Picture/ExportRunConstruction.swift
// Builds the one guarded export runner from a planned preflight result, or answers a typed unavailable; it starts nothing.
// Uses: ExportOpenGuard, ExportAsSeenPreflight, ExportJobRunner, ExportEncodePipeline, ExportSnapshotAdapter, ExportCaptureFence, ExportLibavBackend
// Engine: gorav

/// Why no runner was built. Every case means nothing was created, admitted or written. There is no default feed and no default backend.
public enum ExportRunUnavailable: Error, Equatable, CustomStringConvertible {
    case noPlan                              // the preflight gave no job, or no typed capture to bind it to
    case noEncodeBackend                     // no backend was supplied (the linked provider is not connected)
    case backendUnavailable(String)          // a backend exists and says it cannot run; its own reason
    case noFrameFeed                         // no producer: never a made-up feed
    case startFence(ExportRefusal)           // the playing source is not proven to be the planned file
    case feedRunMismatch                     // the feed names no run, or a different producer run than the capture the plan is bound to
    case feedSourceMismatch                  // the feed was opened on a different file than the one planned
    case recheck(ExportRefusal)              // disk, source or output names changed since the plan preview
    case captureNotBound(String)             // the capture does not prove the job: other path, raster or look, unverified producer run, or a receipt for another load
    case heldRoute(String)                   // container, copied-stream or colour/pixel format outside the qualified technical set (ExportOpenGuard)
    case muxPlan(String)                     // the job's stream layout has no mux expectation (for example more than one video stream)

    public var description: String {
        switch self {
        case .noPlan: return "no export plan to run"
        case .noEncodeBackend: return "no encoder backend is connected"
        case .backendUnavailable(let r): return "encoder backend unavailable: \(r)"
        case .noFrameFeed: return "no frame producer is connected"
        case .startFence(let r): return "start refused: \(r)"
        case .feedRunMismatch: return "the frame producer does not deliver under the run the capture is bound to"
        case .feedSourceMismatch: return "the frame producer was opened on a different source file than the plan"
        case .recheck(let r): return "start refused after recheck: \(r)"
        case .captureNotBound(let m): return "capture does not match the planned job: \(m)"
        case .heldRoute(let m): return "route is held: \(m)"
        case .muxPlan(let m): return "no mux plan for this source: \(m)"
        }
    }
}

public enum ExportRunConstruction {
    /// The smallest step between the plan-only preflight and the guarded ExportJobRunner. Order, each step refusing before the next:
    /// plan + capture present, backend present and available, feed present, start fence (playing identity == planned file), feed identity
    /// == planned file, recheckBeforeCommit (disk and output names, run here because the .partial does not exist yet), mux expectation, then the runner.
    /// The capture is bound to the job before anything else by ExportCaptureFence.verifyStored (not duplicated here), and the same fence is passed to the runner.
    /// It binds the capture to this job and path only: it does NOT prove the producer load had settled (the accepted identity is a reply-epoch binding), so construction is not run-bound.
    /// requireVideoEndProof, copyProof and copyProofInterrupt have no defaults: the caller decides, and a nil copyProof keeps the runner fail-closed for jobs with copied streams.
    /// The runner's commit-time `sourceUnchanged` compares the full file identity to the one proven here; it does NOT call
    /// recheckBeforeCommit, because at the commit point our own .partial exists and that recheck would refuse every run.
    /// YUV frame route.
    public static func make(result: ExportPreflightResult, adapter: ExportSnapshotAdapter, currentRunToken: @escaping () -> ExportProducerRunContext?, prepared: ExportPreparedRun? = nil, ownedCommit: ((() -> Void) -> ExportOwnedCommitRefusal?)? = nil, backend: ExportEncodeBackend?, feed: ExportFrameFeed?,
                            fileSystem: ExportFileSystem, admission: ExportAdmission,
                            requireVideoEndProof: Bool, copyProof: ((ExportPartialFile) -> String?)?, copyProofInterrupt: (() -> Void)?) -> Result<ExportJobRunner, ExportRunUnavailable> {
        build(result: result, adapter: adapter, currentRunToken: currentRunToken, prepared: prepared, ownedCommit: ownedCommit, backend: backend, feedIdentity: feed.map { f in { f.sourceIdentity } }, feedRunContext: feed.map { f in { f.runContext } }, makePipeline: { ExportEncodePipeline(backend: $0, feed: feed!, boundTo: $1) },
              fileSystem: fileSystem, admission: admission, requireVideoEndProof: requireVideoEndProof, copyProof: copyProof, copyProofInterrupt: copyProofInterrupt)
    }

    /// RGBA64 frame route (DRAFT, preparation: the measured path in which the backend converts RGBA64 itself; whether it is the product route is the architect's decision, and a second conversion is unmeasured).
    /// Same fences, order and refusals as the YUV route; only the pipeline differs. The backend must be an ExportRGBA64Backend.
    public static func makeRGBA64(result: ExportPreflightResult, adapter: ExportSnapshotAdapter, currentRunToken: @escaping () -> ExportProducerRunContext?, prepared: ExportPreparedRun? = nil, ownedCommit: ((() -> Void) -> ExportOwnedCommitRefusal?)? = nil, backend: ExportRGBA64Backend?, feed: ExportRGBA64FrameFeed?,
                                  fileSystem: ExportFileSystem, admission: ExportAdmission,
                                  requireVideoEndProof: Bool, copyProof: ((ExportPartialFile) -> String?)?, copyProofInterrupt: (() -> Void)?,
                                  onBytesWritten: ((Int64) -> Void)? = nil) -> Result<ExportJobRunner, ExportRunUnavailable> {
        build(result: result, adapter: adapter, currentRunToken: currentRunToken, prepared: prepared, ownedCommit: ownedCommit, backend: backend, feedIdentity: feed.map { f in { f.sourceIdentity } }, feedRunContext: feed.map { f in { f.runContext } },
              makePipeline: { _, run in ExportEncodePipeline(backend: backend!, rgba64Feed: feed!, boundTo: run) },
              fileSystem: fileSystem, admission: admission, requireVideoEndProof: requireVideoEndProof, copyProof: copyProof, copyProofInterrupt: copyProofInterrupt,
              onBytesWritten: onBytesWritten)
    }

    /// Ownership. Construction never closes what it borrowed: on ANY refusal the caller still owns the backend and the feed and closes them. On success the backend is handed to the runner,
    /// whose single run() closes it on every terminal path (through ExportPipeline.release, idempotent), including a refusal before the pipeline starts. A runner that is built and never run keeps it open: do not discard one.
    private static func build(result: ExportPreflightResult, adapter: ExportSnapshotAdapter, currentRunToken: @escaping () -> ExportProducerRunContext?, prepared: ExportPreparedRun? = nil, ownedCommit: ((() -> Void) -> ExportOwnedCommitRefusal?)? = nil, backend: ExportEncodeBackend?, feedIdentity: (() -> ExportSourceIdentity)?, feedRunContext: (() -> ExportProducerRunContext?)?,
                              makePipeline: (ExportEncodeBackend, ExportProducerRunContext) -> ExportPipeline, fileSystem: ExportFileSystem, admission: ExportAdmission,
                              requireVideoEndProof: Bool, copyProof: ((ExportPartialFile) -> String?)?, copyProofInterrupt: (() -> Void)?,
                              onBytesWritten: ((Int64) -> Void)? = nil) -> Result<ExportJobRunner, ExportRunUnavailable> {
        let r = construct(result: result, adapter: adapter, currentRunToken: currentRunToken, prepared: prepared, ownedCommit: ownedCommit, backend: backend, feedIdentity: feedIdentity, feedRunContext: feedRunContext, makePipeline: makePipeline, fileSystem: fileSystem, admission: admission,
                          requireVideoEndProof: requireVideoEndProof, copyProof: copyProof, copyProofInterrupt: copyProofInterrupt,
                          onBytesWritten: onBytesWritten)
        return r
    }

    private static func construct(result: ExportPreflightResult, adapter: ExportSnapshotAdapter, currentRunToken: @escaping () -> ExportProducerRunContext?, prepared: ExportPreparedRun? = nil, ownedCommit: ((() -> Void) -> ExportOwnedCommitRefusal?)? = nil, backend: ExportEncodeBackend?, feedIdentity: (() -> ExportSourceIdentity)?, feedRunContext: (() -> ExportProducerRunContext?)?,
                                  makePipeline: (ExportEncodeBackend, ExportProducerRunContext) -> ExportPipeline, fileSystem: ExportFileSystem, admission: ExportAdmission,
                                  requireVideoEndProof: Bool, copyProof: ((ExportPartialFile) -> String?)?, copyProofInterrupt: (() -> Void)?,
                                  onBytesWritten: ((Int64) -> Void)? = nil) -> Result<ExportJobRunner, ExportRunUnavailable> {
        guard let job = result.job, let capture = result.capture else { return .failure(.noPlan) }
        // The capture bond is the Photon fence's (single API); it is not copied here. The fence also re-reads the live capture before frames and at commit.
        let fence = ExportCaptureFence(capture: capture, liveCapture: {
            // same adaptive-script race as the preflight capture: retry, nil only if every attempt refuses
            for attempt in 0..<3 {
                if let c = try? adapter.lookSnapshot(for: job.source.path, deadlineSeconds: ExportAsSeenPreflight.captureDeadlineSeconds,
                                                     expectedEncodeRaster: PhotonEncodeRaster(width: job.raster.w, height: job.raster.h)) { return c }
                if attempt < 2 { Thread.sleep(forTimeInterval: 0.4) }
            }
            return nil },
                                      currentRunToken: currentRunToken, prepared: prepared, ownedCommit: ownedCommit)
        if let r = fence.verifyStored(job: job) { return .failure(.captureNotBound("\(r)")) }
        guard let backend = backend else { return .failure(.noEncodeBackend) }
        if case .unavailable(let reason) = backend.availability { return .failure(.backendUnavailable(reason)) }
        guard let feedIdentity = feedIdentity else { return .failure(.noFrameFeed) }
        if let r = ExportAsSeenPreflight.startFence(job: job, adapter: adapter, captureIdentity: result.capture?.sourceIdentity) { return .failure(.startFence(r)) }
        // The baseline is the file read now, and it must equal the playing identity read now and the planned bytes/mtime: two reads that differ cannot set a new baseline.
        // The playing identity is the backend's own open receipt when it has one, otherwise the identity the capture took at
        // Start build from an opened descriptor (the local-file/mpv path). Same comparison, same refusals.
        guard let planned = adapter.fileIdentity(job.source.path),
              let playing = adapter.playingSourceIdentity() ?? result.capture?.sourceIdentity,
              planned.device == playing.device, planned.inode == playing.inode, planned.bytes == playing.bytes, planned.mtimeNs == playing.mtimeNs,
              planned.bytes == job.source.bytes, planned.mtimeNs == job.source.mtimeNs else { return .failure(.startFence(.mediaChangedDuringCapture)) }
        let f = feedIdentity()
        guard f.isComplete, f.dev == planned.device, f.ino == planned.inode, f.size == job.source.bytes, f.mtimeNs == job.source.mtimeNs else {
            return .failure(.feedSourceMismatch)
        }
        // The feed must name the same producer run the capture is bound to (equality of the typed run context; one fence, one run). This is identity, not settlement or a lease.
        guard let feedRun = feedRunContext?(), feedRun == fence.runContext else { return .failure(.feedRunMismatch) }
        if let r = ExportAsSeenPreflight.recheckBeforeCommit(job: job, adapter: adapter) { return .failure(.recheck(r)) }
        // The planned copied-stream set comes from the immutable plan, as the runner requires. A nil copyProof is passed through unchanged:
        // the runner then refuses any job that copies streams (typed muxInvalid), it is never defaulted to a pass here.
        let copied: Int
        do { copied = try ExportMuxPlanner.expectation(job: job).copiedStreams.count }
        catch { return .failure(.muxPlan("\(error)")) }
        // The same single guard a backend's open() consumes; it runs before any pipeline, sink or native state exists.
        let cc = job.colour.mapping.codecContext
        do { try ExportOpenGuard.check(expect: ExportMuxPlanner.expectation(job: job), codec: job.profile.codec, pixelFormat: cc.pixelFormat, bitDepth: cc.bitDepth, colour: cc, hardware: job.profile.speed.isHardware) }
        catch { return .failure(.heldRoute("\(error)")) }
        let pipeline = makePipeline(backend, feedRun)
        let runner = ExportJobRunner(job: job, fileSystem: fileSystem, pipeline: pipeline, admission: admission,
                                     sourceUnchanged: { adapter.fileIdentity(job.source.path) == planned },
                                     captureFence: fence,
                                     requireVideoEndProof: requireVideoEndProof, copyProof: copyProof, plannedCopiedStreams: copied,
                                     copyProofInterrupt: copyProofInterrupt, onBytesWritten: onBytesWritten)
        return .success(runner)
    }
}

#if canImport(gorencode)
extension ExportRunConstruction {
    /// One libav backend per job, its colour tuple verbatim from the job's plan (no table, no default). Ownership: see the make() doc (the caller closes it on a refusal; a successful hand-off closes it in the runner).
    /// Only compiled when the provider target exists (GOR_EXPORT_PREFIX/GOR_EXPORT_LINK set); otherwise there is no backend to pass and make() answers .noEncodeBackend.
    public static func libavBackend(for job: ExportJob) -> ExportRGBA64Backend {
        ExportLibavBackend(colour: job.colour.mapping.codecContext)
    }
}
#endif

extension ExportRunConstruction {
    /// What the encoder printed (libav, x264, x265) since the last drain, from the C bridge's in-memory ring; empty without the provider.
    public static func drainEncoderLog() -> (text: String, dropped: Int64) {
        #if canImport(gorencode)
        return ExportLibavBackend.drainEncoderLog()
        #else
        return ("", 0)
        #endif
    }
    /// The C bridge's stage timers since the last drain: sws = the CPU RGBA->YUV conversion, mux = the container write,
    /// and the frames they cover. These are the run's own numbers, so "encode" stops being one opaque block.
    public static func drainStageCost() -> (swsMs: Double, muxMs: Double, frames: Int64)? {
        #if canImport(gorencode)
        return ExportLibavBackend.drainStageCost()
        #else
        return nil
        #endif
    }
}

/// The frame loop's last drained stage window, published for the row that used to drain the same C counters itself.
/// One writer (the frame loop's cost row), any number of readers: a reader never drains, so one window cannot be split
/// between two consumers. `nil` means no window has been published yet. Lives here, next to drainStageCost, so the frame
/// loop and the UI row both see it whether or not the provider module is compiled in.
public enum ExportStageCostSnapshot {
    public struct Window: Equatable {
        public var swsMs: Double, muxMs: Double, frames: Int64
        public init(swsMs: Double, muxMs: Double, frames: Int64) { self.swsMs = swsMs; self.muxMs = muxMs; self.frames = frames }
    }
    private static let lock = NSLock()
    private static var latest: Window?
    public static func publish(_ w: Window) { lock.lock(); latest = w; lock.unlock() }
    public static func last() -> Window? { lock.lock(); defer { lock.unlock() }; return latest }
}

/// Plan-stage encoder check: the encoder the profile will actually name must be findable in the linked provider by
/// that name, before the job starts. A missing encoder is a plan refusal; it must not surface as a first-frame failure
/// that leaves a 0 B partial on disk (owner run 2026-12-19: plan ok, then encoder not available at frame one).
public enum ExportEncoderPlanCheck {
    public static func missingEncoder(profile: ExportProfile, container: String) -> String? {
        let name = profile.encoderName
        #if canImport(gorencode)
        var err = [CChar](repeating: 0, count: 256)
        let rc: Int32 = gor_export_available(name, container, &err, 256)
        return rc == 0 ? nil : "\(name) in \(container): " + String(cString: err)
        #else
        return "\(name): the provider module is not compiled into this build"
        #endif
    }
}

/// Depth-1 handoff between the frame producer and the encoder (owner 2026-12-19 16:13: FIFO depth 1): the producer
/// blocks only while the lane already holds an unencoded frame, so frame n's encode overlaps frame n+1's render.
/// One consumer, submit order is encode order, the first encoder error wins and is rethrown on the producer's next
/// submit or at finish. The slot IS the depth: one frame in memory, never two.
public final class ExportEncodeLane: @unchecked Sendable {
    private let backend: ExportRGBA64Backend
    private let lane = DispatchQueue(label: "gor.export.encode-lane")
    private let slot = DispatchSemaphore(value: 1)
    private let state = NSLock()
    private var failure: Error?
    private var frames = 0
    private var ms = 0.0

    public init(backend: ExportRGBA64Backend) { self.backend = backend }

    /// Hands one frame to the lane. Blocks only while the previous frame is still encoding; a stored encoder error is
    /// rethrown here, so the producer stops at the frame after the failure instead of queueing behind it.
    public func submit(_ f: ExportRGBA64Frame) throws {
        slot.wait()
        state.lock(); let e = failure; state.unlock()
        if let e { slot.signal(); throw e }
        lane.async { [self] in
            let t = Date()
            do { try backend.encodeRGBA64(f.data, stride: f.stride, width: f.width, height: f.height, pts: f.pts, duration: f.duration) }
            catch { state.lock(); if failure == nil { failure = error }; state.unlock() }
            let took = Date().timeIntervalSince(t) * 1000
            state.lock(); ms += took; frames += 1; let done = (ms: ms, frames: frames); state.unlock()
            ExportEncodeLaneSnapshot.publish(ms: done.ms, frames: done.frames)
            slot.signal()
        }
    }

    /// Waits for the last encode, then rethrows its error. The slot is free only when nothing is in flight, so this is
    /// the drain: no frame can be encoded after it returns.
    public func finish() throws {
        slot.wait(); slot.signal()
        state.lock(); let e = failure; state.unlock()
        if let e { throw e }
    }
}

/// The lane's cumulative encode time, published for the frame loop's cost row: one writer (the lane), any number of
/// readers, monotonic, so a reader takes deltas without splitting a window.
public enum ExportEncodeLaneSnapshot {
    public struct Totals: Equatable {
        public var frames: Int, ms: Double
        public init(frames: Int, ms: Double) { self.frames = frames; self.ms = ms }
    }
    private static let lock = NSLock()
    private static var latest = Totals(frames: 0, ms: 0)
    public static func publish(ms: Double, frames: Int) { lock.lock(); latest = Totals(frames: frames, ms: ms); lock.unlock() }
    public static func last() -> Totals { lock.lock(); defer { lock.unlock() }; return latest }
}

extension ExportRunConstruction {
    /// (2) The panel's encoder state from the REAL job, never a constant (design ruling, relayed 2026-11-26):
    /// nil provider = .notConnected (the provider module is not compiled in); a provider refusal is
    /// .failed(reason); .ready only when the provider answers available AND the job itself passes the ONE
    /// existing admission gate: ExportOpenGuard.check with the job's real mux expectation and codec context
    /// (Matroska, no copied streams, exact codec format/depth, plan/config colour agreement, limited SDR
    /// BT.709). No route table is copied here. The Start-time construction recheck stays.
    public static func encoderState(for job: ExportJob, providerAvailability: () -> ExportBackendAvailability?) -> ExportEncoderState {
        guard let a = providerAvailability() else { return .notConnected }
        if case .unavailable(let r) = a { return .failed(r) }
        let cc = job.colour.mapping.codecContext
        let expect: ExportMuxExpectation
        do { expect = try ExportMuxPlanner.expectation(job: job) }
        catch { return .failed("mux plan: \(error)") }
        do { try ExportOpenGuard.check(expect: expect, codec: job.profile.codec, pixelFormat: cc.pixelFormat, bitDepth: cc.bitDepth, colour: cc, hardware: job.profile.speed.isHardware) }
        catch { return .failed("\(error)") }
        return .ready
    }
}

// MARK: - ExportLibavBackend.swift
// Picture/ExportLibavBackend.swift: merged with ExportCopyProof.swift (pure move)


// MARK: - ExportLibavBackend
// Picture/ExportLibavBackend.swift
// Real ExportEncodeBackend over the C bridge (gor_export_*): in-process libx264/libx265 + mp4/mkv mux against the FFmpeg 7.1 GPL export provider.
// Uses: ExportEncodeBackend, ExportSink, ExportEncoderConfig, gorencode
// Engine: gorav

#if canImport(gorencode)

// (FFmpeg 7.1 provider via the C bridge; Linux-built only so far, macOS/Darwin NOT_RUN.)

final class LibavTimelineReader: ExportTimelineReading, ExportDigestReading {
    private let backend: ExportLibavBackend
    init(backend: ExportLibavBackend) { self.backend = backend }
    func read(path: String, commonTimeBase: ExportTimeBase) throws -> ExportTimelineReceipt {
        let streams = try backend.packetTimeline(path: path, commonTimeBase: commonTimeBase)
        return ExportTimelineReceipt(providerPin: backend.providerPin, path: path, commonTbNum: Int(commonTimeBase.num), commonTbDen: Int(commonTimeBase.den), streams: streams)
    }
    func readDigest(descriptor: Int32, expected: ExportSourceIdentity, commonTimeBase: ExportTimeBase) throws -> ExportDigestReceipt {
        try backend.readDescriptor(descriptor, expected: expected, commonTimeBase: commonTimeBase)
    }
    func readDigest(path: String, commonTimeBase: ExportTimeBase) throws -> ExportDigestReceipt {
        try backend.readDigestPath(path, commonTimeBase: commonTimeBase)
    }
}

/// Carries the runner's seekable sink into the C AVIO callbacks. The first error a callback hits is kept so the pipeline can tell "runner stopped me" from "encoder broke".
final class ExportSinkBridge {
    let sink: ExportSink
    var sinkError: Error?
    init(_ s: ExportSink) { sink = s }
}

private let avErrorExit: Int32 = -1414092869   // AVERROR_EXIT

private func cWrite(_ ctx: UnsafeMutableRawPointer?, _ buf: UnsafePointer<UInt8>?, _ len: Int32) -> Int32 {
    guard let ctx = ctx, let buf = buf, len >= 0 else { return -1 }
    let b = Unmanaged<ExportSinkBridge>.fromOpaque(ctx).takeUnretainedValue()
    do { try b.sink.write(Data(bytes: buf, count: Int(len))); return 0 } catch { b.sinkError = error; return -1 }
}
private func cSeek(_ ctx: UnsafeMutableRawPointer?, _ off: Int64, _ whence: Int32) -> Int64 {
    guard let ctx = ctx else { return -1 }
    let b = Unmanaged<ExportSinkBridge>.fromOpaque(ctx).takeUnretainedValue()
    let base: Int64
    switch whence {
    case 0: base = 0
    case 1: base = b.sink.position
    case 2: base = b.sink.extent
    default: return -1
    }
    let (t, ov) = base.addingReportingOverflow(off)
    guard !ov else { b.sinkError = ExportPipelineError.stopped; return -1 }
    do { try b.sink.seek(to: t); return b.sink.position } catch { b.sinkError = error; return -1 }
}

extension ExportEncoderConfig { fileprivate func primaryIndexOK(_ i: Int) -> Bool { i >= 0 && i < 64 } }

public final class ExportLibavBackend: ExportRGBA64Backend {
    /// x265 decoded-picture-hash SEI (MD5): lets verify's decode catch a corrupted slice that the decoder would otherwise conceal. Off by default; changes the bitstream size slightly.
    public var x265DecodedPictureHash = false
    /// RESEARCH ONLY, default false, never a product default: bframes=0 (experiment for the mp4+VFR end-time loss). Changes quality/size; the caller must not set it silently.
    var researchNoBFrames = false
    public var verifySeconds: Double = 120
    static let maxDim = 16384
    /// Upper bound for the in-memory PTS list (8 B/frame). A longer film needs the streaming E channel, not this research verify.
    static let maxFrames: Int64 = 5_000_000
    /// Research fallback: a last frame without a producer duration gets the previous interval, flagged derived. Default off: finish then fails.
    var allowDerivedLastDuration = false
    /// Also require the feed's PTS set to equal the source video's packet PTS set (true for a real A feed that passes source PTS unchanged).
    public var checkSourceVideoPTS = true
    /// Diagnostic: false when verify refused because a copied stream outlasts the video in an mkv (video end unreadable). verify throws in that case; this flag is not a publish relaxation.
    /// The copy timeline evidence of the last verify, for `ExportCopyProof`: true only when verify ran to its last statement on a plan that copies streams and every copied-stream check passed
    /// (packet count, bytes, payload and extradata SHA-256 equal to the source; first timestamps unchanged relative to the source; no copied stream outlasting the video end; chapters, tags, dispositions equal).
    /// nil = verify has not run, threw, or the plan copies no stream. Per-run: reset at the start of every verify.
    public private(set) var copyTimelineVerified: Bool? = nil
    public private(set) var copyTimelineEvidence: String? = nil
    /// The partial path that verify actually read; the proof accepts only that same file.
    public private(set) var verifiedPartialPath: String? = nil
    public private(set) var videoEndVerified: Bool? = nil   // nil = verify has not run; true only after the end check below passed against the producer end
    /// How the end was read back: "packetDuration" (container stores the last video packet duration, e.g. mp4) or "containerDuration(no other stream outlasts video)" (mkv).
    public private(set) var videoEndEvidence: String? = nil
    private var lastEnd: Int64?; private var lastDerived = false
    private var durationList: [Int64?] = []
    private var ptsList: [Int64] = []
    private var feedTB = ExportTimeBase(num: 1, den: 1)
    private var handle: OpaquePointer?
    private var bridge: ExportSinkBridge?
    private var bridgeRef: Unmanaged<ExportSinkBridge>?
    private let flag = UnsafeMutablePointer<Int32>.allocate(capacity: 1)
    /// Lifecycle guard. The state lock only covers these few flags and is NEVER held across a native call, so interrupt() (lock-free atomic flag) and close() can never block behind an encode.
    /// One call at a time (open/encode/encodeRGBA64/finish/verify): a second concurrent call is refused ("busy"). close() while a call is in flight does NOT free the handle: it raises the cancel flag, marks
    /// the close as pending, and the in-flight call frees the handle when it returns. New calls after close was requested are refused. verify is still allowed after close (it needs no handle).
    private let stateLock = NSLock()
    private var busy = false, closeRequested = false, closeDone = false
    /// true while close() was requested but a native call is still running (the handle is intentionally not freed yet). The runner keeps ownership/admission until this is false.
    public var closePending: Bool { stateLock.lock(); defer { stateLock.unlock() }; return closeRequested && !closeDone }
    /// The encoder name THIS backend opened, recorded after the open succeeded (the name the C bridge resolved with
    /// avcodec_find_encoder_by_name). nil before the first open. The plan's own name is a different field.
    public private(set) var openedCodec: String? = nil
    public var openedCodecName: String? { openedCodec }
    private var cleaning = false
    /// TEST ONLY: runs between the cleanup claim and the native free (state: pending, no admission). Never set in product code.
    var testCleanupHook: (() -> Void)?
    private func enter(allowClosed: Bool = false, isOpen: Bool = false) throws {
        stateLock.lock(); defer { stateLock.unlock() }
        if busy { throw ExportPipelineError.backend("backend busy: another call is in flight") }
        if cleaning { throw ExportPipelineError.backend("backend closing: native cleanup in progress") }   // no new work (open, verify, timeline included) until the native free and bridge release are done
        if isOpen, closeDone { closeRequested = false; closeDone = false }   // only a fully cleaned backend may be opened again
        if closeRequested, !allowClosed { throw ExportPipelineError.backend("backend closed or closing") }
        busy = true
    }
    private func leave() {
        stateLock.lock(); busy = false; let go = closeRequested && !closeDone && !cleaning; stateLock.unlock()
        if go { reallyCloseOwned() }
    }
    /// Cleanup is CLAIMED under the state lock (handle and bridge are taken out atomically, `cleaning` blocks every new call), the native free runs outside the lock, and closeDone becomes true
    /// only after gor_export_close and the bridge release have both finished. closePending stays true for the whole interval.
    /// Normal (non-deinit) close path only: an explicit, balanced strong reference spans reallyClose. The bridge release inside it can drop the LAST outside owner (the bridge -> sink -> runner -> pipeline -> backend cycle),
    /// and self must outlive the final state publish. deinit never comes here (it would retain a deinitializing object): it uses releaseNativeInDeinit().
    private func reallyCloseOwned() {
        let owner = Unmanaged.passUnretained(self).retain(); defer { owner.release() }
        reallyClose()
    }
    /// deinit only: no other reference exists, so nothing is claimed under the lock and self is never retained. The bridge is an ordinary stored property that dies with the object after this body.
    private func releaseNativeInDeinit() {
        var h = handle; handle = nil; let ref = bridgeRef; bridgeRef = nil
        if h != nil { gor_export_close(&h) }
        ref?.release()
    }
    private func reallyClose() {
        stateLock.lock()
        if closeDone || cleaning || busy { stateLock.unlock(); return }
        cleaning = true; var h = handle; handle = nil; let ref = bridgeRef; bridgeRef = nil
        stateLock.unlock()
        testCleanupHook?()
        if h != nil { gor_export_close(&h) }
        ref?.release()
        // bridge -> sink -> runner -> pipeline -> backend was a retain cycle after a completed close. Move the strong bridge out under the lock, but run its LAST release outside it:
        // that release can run the runner/pipeline/backend deinit chain (ExportLibavBackend.deinit -> close() takes stateLock again) and the sink's deinit may re-enter this backend.
        // cleaning stays true and closeDone stays false until that release has finished, so closePending reads true and open/verify/timeline are refused for the whole release; only then is the state published.
        stateLock.lock(); var droppedBridge: ExportSinkBridge? = bridge; bridge = nil; stateLock.unlock()
        withExtendedLifetime(droppedBridge) {}      // keep the retained local alive past the unlock (the optimizer cannot shorten it into the lock), then drop it: last release here, outside stateLock
        droppedBridge = nil
        stateLock.lock(); closeDone = true; cleaning = false; stateLock.unlock()
    }
    private var cfg: ExportEncoderConfig?
    private var sourcePath = "", identity: ExportSourceIdentity?, expectedFrames: Int64 = 0
    private var finished = false
    /// The colour tuple comes ONLY from the job's plan (ExportJob.colour.mapping.codecContext, FFmpeg 7.1 AVCOL_* ints), verbatim. There is no table in this backend and no default.
    private let colour: CodecContextColorFields
    public init(colour: CodecContextColorFields) { self.colour = colour; flag.initialize(to: 0) }
    deinit { releaseNativeInDeinit(); flag.deallocate() }

    /// Read from the libraries linked into this process (gor_export_provider), every call; nothing is hard-coded.
    public var providerPin: ExportProviderPin? { Self.linkedProviderPin }
    public static var linkedProviderPin: ExportProviderPin? {
        var p = GorProvider()
        guard gor_export_provider(&p) == 0 else { return nil }
        func str<T>(_ t: inout T) -> String { withUnsafePointer(to: &t) { $0.withMemoryRebound(to: CChar.self, capacity: MemoryLayout<T>.size) { String(cString: $0) } } }
        return ExportProviderPin(libavcodecVersion: p.avcodec, libavformatVersion: p.avformat, libavutilVersion: p.avutil, libswscaleVersion: p.swscale, libswresampleVersion: p.swresample,
                                 headerAvcodecVersion: p.hdr_avcodec, headerAvformatVersion: p.hdr_avformat, headerAvutilVersion: p.hdr_avutil, ffmpegVersion: str(&p.ffmpeg_version),
                                 avcodecConfiguration: str(&p.avcodec_config), avformatConfiguration: str(&p.avformat_config), license: str(&p.avcodec_license),
                                 x264Build: Int(p.x264_build), x265Version: str(&p.x265_version), x265BuildInfo: str(&p.x265_build_info))
    }

    /// The source file's own presentation pts as a pts-only plan (W-gdb-199eb-22, architect option b): ONE logical read of
    /// gor_export_video_pts (gor_export.h:114) for exactly the file identity the job opened — stat-pinned (dev/ino/size/mtime,
    /// and through the caller's fd when it holds one) before AND after the read. A moved file, a C error or a packet without
    /// pts fails typed; a buffer the C call fills completely is treated as possibly truncated and doubled, bounded at 1<<22
    /// entries (~46 h at 24 fps). Nothing here estimates, reorders or invents a pts list. The same read's max_end legs the LAST
    /// frame's duration into the plan (the stream's own end evidence, its only real source); a read with no end evidence refuses
    /// typed here, before any encode, instead of failing the finished run at publish.
    public func sourcePtsPlan(path: String, identity: ExportSourceIdentity) throws -> ExportSourcePtsPlan {
        try enter(allowClosed: true); defer { leave() }
        func pin(_ what: String) throws {
            guard statIdentity(path) == identity, statIdentity(path, fd: identity.fd) == identity else {
                throw ExportPipelineError.backend("pts plan: the source file changed \(what) the read (dev/ino/size/mtime)")
            }
        }
        try pin("before")
        let ms = verifySeconds > 0 ? Int64(verifySeconds * 1000) : 0
        var err = [CChar](repeating: 0, count: 512)
        var capacity = 4096
        while true {
            var pts = [Int64](repeating: 0, count: capacity); var pn: Int32 = 0, tn: Int32 = 0, td: Int32 = 0; var end: Int64 = Int64.min
            var sp: Int64 = Int64.min
            // gor_export_video_pts_ex: ONE open for the sorted packet pts AND the first video stream's start_pts
            // (AV_NOPTS_VALUE = Int64.min when the stream sets none). An unset start_pts is a typed refusal below —
            // never a guessed filter (the plan would silently keep edit-list pre-roll packets the player never presents).
            let rc = gor_export_video_pts_ex(path, &pts, Int32(pts.count), &pn, &tn, &td, &end, &sp, flag, ms, &err, 512)
            // -12 = AVERROR(ENOMEM): "too many video packets", the buffer was full. Grow it and read again (owner run 2026-11-29: an mkv film hit the 4096 cap; the loop never grew because every rc < 0 threw first). 16M packets covers about 77 hours at 60 fps.
            if rc == -12 && capacity < 16_777_216 { capacity *= 4; continue }
            if rc < 0 { if rc == avErrorExit { throw ExportPipelineError.stopped }; throw ExportPipelineError.backend("source pts plan: \(String(cString: err)) (\(rc))") }
            if Int(pn) < capacity {
                // v2: start_pts from the SAME open filters edit-list pre-roll; a non-1 time base numerator refuses typed
                // (the renderer records pts only for time_base.num == 1 — every frame would refuse at present otherwise).
                guard sp != Int64.min else { throw ExportPipelineError.backend("source pts plan: the stream reports no start_pts (unsupported source: cannot filter pre-roll)") }
                // v3: max_end from the SAME open is the stream's own end evidence (highest packet pts+duration) and the LAST frame's only
                // real duration source. Without it the run would encode every frame and then fail at finish ("last frame has no producer
                // duration"), so no end evidence is a typed refusal HERE, before the encode: never a guessed final duration.
                guard end != Int64.min else { throw ExportPipelineError.backend("source pts plan: the video packets carry no duration, so the stream's own end is unknown and the last frame's duration cannot be proven (unsupported source)") }
                let plan: ExportSourcePtsPlan
                do { plan = try ExportSourcePtsPlan(sortedPts: Array(pts.prefix(Int(pn))), tbNum: Int(tn), tbDen: Int(td), startTicks: sp, sourceEndTicks: end) }
                catch { throw ExportPipelineError.backend("source pts plan: \(error)") }
                try pin("after")
                return plan
            }
            capacity *= 2
            guard capacity <= (1 << 22) else { throw ExportPipelineError.backend("source pts plan: the frame count exceeds the read bound") }
        }
    }

    /// Packet timeline evidence for a file (bounded streaming read, same cancel/deadline contract as verify). `commonTimeBase` is the time base the "common" hash is computed in;
    /// choose one in which both files' values are exact (inexactRescales tells). Not part of verify's gate; research evidence for the E comparison.
    public func packetTimeline(path: String, commonTimeBase: ExportTimeBase) throws -> [ExportPacketTimeline] {
        try enter(allowClosed: true); defer { leave() }
        var t = [GorPacketTimeline](repeating: GorPacketTimeline(), count: 64); var n: Int32 = 0; var err = [CChar](repeating: 0, count: 512)
        let ms = verifySeconds > 0 ? Int64(verifySeconds * 1000) : 0
        let rc = gor_export_packet_timeline(path, &t, 64, &n, Int32(commonTimeBase.num), Int32(commonTimeBase.den), flag, ms, &err, 512)
        if rc < 0 { if rc == avErrorExit { throw ExportPipelineError.stopped }; throw ExportPipelineError.backend("packet timeline: \(String(cString: err)) (\(rc))") }
        return Self.mapTimeline(t, Int(n), commonTimeBase)
    }
    private static func hex<T>(_ x: inout T) -> String { withUnsafeBytes(of: &x) { $0.prefix(32).map { String(format: "%02x", $0) }.joined() } }
    private static func mapTimeline(_ t: [GorPacketTimeline], _ n: Int, _ commonTimeBase: ExportTimeBase) -> [ExportPacketTimeline] {
        return (0..<n).map { i in var a = t[i].timeline_raw_sha256, b = t[i].timeline_common_sha256, c = t[i].sidedata_sha256, d = t[i].duration_raw_sha256, e = t[i].duration_common_sha256; let q = t[i]
            let firstDTSv: Int64? = q.first_dts == Int64.min ? nil : q.first_dts
            let lastDTSv: Int64? = q.last_dts == Int64.min ? nil : q.last_dts
            let monotonicV: Bool = q.dts_monotonic != 0
            let rawHex: String = hex(&a), commonHex: String = hex(&b), sideHex: String = hex(&c), durRawHex: String = hex(&d), durCommonHex: String = hex(&e)
            return ExportPacketTimeline(index: Int(q.index), mediaType: Int(q.type), tbNum: Int(q.tb_num), tbDen: Int(q.tb_den), commonTbNum: Int(commonTimeBase.num), commonTbDen: Int(commonTimeBase.den), startTime: q.start_time, initialPadding: Int(q.initial_padding),
                packets: q.packets, noPTSPackets: q.nopts_packets, noDTSPackets: q.nodts_packets, keyframePackets: q.keyframe_packets, discardPackets: q.discard_packets, corruptPackets: q.corrupt_packets,
                zeroDurationPackets: q.zero_duration_packets, sideDataPackets: q.side_data_packets, sideDataBytes: q.side_data_bytes,
                firstDTS: firstDTSv, lastDTS: lastDTSv, lastDuration: q.last_duration, inexactRescales: q.inexact_rescales, overflowRescales: q.overflow_rescales, durationInexactRescales: q.duration_inexact_rescales, durationOverflowRescales: q.duration_overflow_rescales,
                dtsMonotonic: monotonicV, timelineRawSHA256: rawHex, timelineCommonSHA256: commonHex, sideDataSHA256: sideHex, durationRawSHA256: durRawHex, durationCommonSHA256: durCommonHex) }
    }

    private func receipt(path: String?, before: ExportSourceIdentity?, after: ExportSourceIdentity?, inv: [GorFdStream], t: [GorPacketTimeline], meta m: GorMetaDigest, n: Int, _ commonTimeBase: ExportTimeBase) -> ExportDigestReceipt {
        let streams: [ExportSourceStreamReading] = (0..<n).map { i in var p = inv[i].payload_sha256, e = inv[i].extradata_sha256; let q = inv[i]
            let name = withUnsafePointer(to: q.codec_name) { $0.withMemoryRebound(to: CChar.self, capacity: 32) { String(cString: $0) } }
            let firstPTSv: Int64? = q.first_pts == Int64.min ? nil : q.first_pts
            let lastPTSv: Int64? = q.last_pts == Int64.min ? nil : q.last_pts
            let payloadHex: String = Self.hex(&p), extraHex: String = Self.hex(&e)
            return ExportSourceStreamReading(index: Int(q.index), mediaType: Int(q.type), codecName: name, codecID: Int(q.codec_id), codecTag: UInt32(truncatingIfNeeded: q.codec_tag), extradataSize: Int(q.extradata_size), width: Int(q.width), height: Int(q.height),
                sampleRate: Int(q.sample_rate), channels: Int(q.channels), disposition: Int(q.disposition), packets: q.packets, bytes: q.bytes,
                firstPTS: firstPTSv, lastPTS: lastPTSv, payloadSHA256: payloadHex, extradataSHA256: extraHex) }
        var mm = m, ch = mm.chapters_sha256, gl = mm.global_sha256
        let ss: [String] = (0..<min(Int(mm.nb_streams), 64)).map { k in withUnsafeBytes(of: &mm.stream_sha256) { Array($0[(k * 32)..<(k * 32 + 32)]) }.map { String(format: "%02x", $0) }.joined() }
        let meta = ExportMetaDigestReading(nbStreams: Int(mm.nb_streams), nbChapters: mm.nb_chapters, chaptersSHA256: Self.hex(&ch), globalSHA256: Self.hex(&gl), streamSHA256: ss)
        return ExportDigestReceipt(providerPin: providerPin, path: path, before: before, after: after, commonTbNum: Int(commonTimeBase.num), commonTbDen: Int(commonTimeBase.den), streams: streams, timelines: Self.mapTimeline(t, n, commonTimeBase), meta: meta)
    }

    /// Borrowed-descriptor reader (see ExportTimelineReading.readDigest(descriptor:)). Cancel = interrupt() of this backend, deadline = verifySeconds, same lifecycle guard as the path reader.
    /// The descriptor is never closed, dup'ed or seeked here; the C layer reads with pread() on its own cursor.
    public func readDescriptor(_ fd: Int32, expected: ExportSourceIdentity, commonTimeBase: ExportTimeBase) throws -> ExportDigestReceipt {
        try enter(allowClosed: true); defer { leave() }
        guard fd >= 0, commonTimeBase.num > 0, commonTimeBase.den > 0 else { throw ExportPipelineError.backend("descriptor reader: bad descriptor or common time base") }
        var inv = [GorFdStream](repeating: GorFdStream(), count: 64); var t = [GorPacketTimeline](repeating: GorPacketTimeline(), count: 64); var n: Int32 = 0; var meta = GorMetaDigest()
        var b = GorFdIdentity(), a = GorFdIdentity(); var err = [CChar](repeating: 0, count: 512)
        let ms = verifySeconds > 0 ? Int64(verifySeconds * 1000) : 0
        let rc = gor_export_read_fd(fd, &inv, &t, &meta, 64, &n, Int32(commonTimeBase.num), Int32(commonTimeBase.den), &b, &a, flag, ms, &err, 512)
        if rc < 0 { if rc == avErrorExit { throw ExportPipelineError.stopped }; throw ExportPipelineError.backend("descriptor read: \(String(cString: err)) (\(rc))") }
        let before = ExportSourceIdentity(dev: b.dev, ino: b.ino, size: b.size, mtimeNs: b.mtime_ns), after = ExportSourceIdentity(dev: a.dev, ino: a.ino, size: a.size, mtimeNs: a.mtime_ns)
        guard before == expected else { throw ExportPipelineError.backend("descriptor identity (dev/ino/size/mtime) differs from the identity the planner holds") }
        return receipt(path: nil, before: before, after: after, inv: inv, t: t, meta: meta, n: Int(n), commonTimeBase)
    }

    /// Same single pass over a path (stage leaf). Read-only; the path is the caller's, nothing is created or removed.
    public func readDigestPath(_ path: String, commonTimeBase: ExportTimeBase) throws -> ExportDigestReceipt {
        try enter(allowClosed: true); defer { leave() }
        guard commonTimeBase.num > 0, commonTimeBase.den > 0 else { throw ExportPipelineError.backend("digest reader: bad common time base") }
        var inv = [GorFdStream](repeating: GorFdStream(), count: 64); var t = [GorPacketTimeline](repeating: GorPacketTimeline(), count: 64); var n: Int32 = 0; var meta = GorMetaDigest(); var err = [CChar](repeating: 0, count: 512)
        let ms = verifySeconds > 0 ? Int64(verifySeconds * 1000) : 0
        let rc = gor_export_read_path(path, &inv, &t, &meta, 64, &n, Int32(commonTimeBase.num), Int32(commonTimeBase.den), flag, ms, &err, 512)
        if rc < 0 { if rc == avErrorExit { throw ExportPipelineError.stopped }; throw ExportPipelineError.backend("digest read: \(String(cString: err)) (\(rc))") }
        return receipt(path: path, before: nil, after: nil, inv: inv, t: t, meta: meta, n: Int(n), commonTimeBase)
    }

    /// One object bound to THIS backend instance: its read and its providerPin come from the same linked libraries and the same instance (D does not pair them from different closures).
    public func timelineReader() -> ExportTimelineReading { LibavTimelineReader(backend: self) }
    /// The same single-instance reader, as the digest protocol (borrowed-descriptor and stage-leaf single-pass reads).
    public func digestReader() -> ExportDigestReading { LibavTimelineReader(backend: self) }

    /// The provider this backend is measured against: FFmpeg 7.1 (libavcodec 61, libavformat 61, libavutil 59) GPL with libx264 build 165 (8-bit) and libx265 3.6 (10-bit). A different provider (for example the 8.0.1 lock,
    /// x265 4.x which crashes with FFmpeg 7.1, or a LGPL build) is typed unavailable until it is measured and added here explicitly. Pure function over the pin so it is testable without libav.
    /// Exact numeric major.minor tokens ("n7.1", "7.1.2", "3.6+1-abc" -> [7,1]/[3,6]); "7.10" or "3.60" parse as minor 10/60 and never match 7.1/3.6.
    static func parseMajorMinor(_ v: String, skipLeading: Character) -> [Int]? {
        var t = Substring(v); if t.first == skipLeading { t = t.dropFirst() }
        let parts = t.split(separator: ".", maxSplits: 2, omittingEmptySubsequences: false); guard parts.count >= 2 else { return nil }
        func num(_ x: Substring) -> Int? { let d = x.prefix(while: { $0.isASCII && $0.isNumber }); return d.isEmpty ? nil : Int(d) }
        guard let a = num(parts[0]), let b = num(parts[1]), parts[0].allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }
        return [a, b]
    }

    static func providerMismatch(_ p: ExportProviderPin) -> [String] {
        var why: [String] = []
        if p.libavcodecVersion >> 16 != 61 || p.libavformatVersion >> 16 != 61 || p.libavutilVersion >> 16 != 59 { why.append("FFmpeg libraries are not the measured 7.1 set (avcodec \(p.libavcodecVersion >> 16), avformat \(p.libavformatVersion >> 16), avutil \(p.libavutilVersion >> 16); want 61/61/59)") }
        if p.libavcodecVersion != p.headerAvcodecVersion || p.libavformatVersion != p.headerAvformatVersion || p.libavutilVersion != p.headerAvutilVersion { why.append("linked libraries differ from the headers the bridge was compiled against") }
        if p.libswscaleVersion >> 16 != 8 || p.libswresampleVersion >> 16 != 5 { why.append("swscale/swresample major \(p.libswscaleVersion >> 16)/\(p.libswresampleVersion >> 16) is not the measured 8/5") }
        if parseMajorMinor(p.ffmpegVersion, skipLeading: "n") ?? [] != [7, 1] { why.append("ffmpeg version \(p.ffmpegVersion) is not 7.1") }
        if !p.license.uppercased().hasPrefix("GPL") { why.append("license \(p.license) is not GPL") }
        let cfg = p.avcodecConfiguration
        if !cfg.contains("--enable-gpl") || !cfg.contains("--enable-libx264") || !cfg.contains("--enable-libx265") { why.append("avcodec configuration lacks --enable-gpl/--enable-libx264/--enable-libx265") }
        if p.x264Build != 165 { why.append("x264 build \(p.x264Build) is not the measured 165") }
        if parseMajorMinor(p.x265Version, skipLeading: "n") ?? [] != [3, 6] { why.append("x265 \(p.x265Version) is not the measured 3.6") }
        return why
    }

    public var availability: ExportBackendAvailability {
        guard let pin = providerPin else { return .unavailable(reason: "export provider identity could not be read") }
        let why = Self.providerMismatch(pin)
        if !why.isEmpty { return .unavailable(reason: "unsupported export provider: " + why.joined(separator: "; ")) }
        var err = [CChar](repeating: 0, count: 256)
        for (c, f) in [("libx264", "matroska"), ("libx265", "matroska")] {
            if gor_export_available(c, f, &err, 256) != 0 { return .unavailable(reason: "export provider: \(c)/\(f): " + String(cString: err)) }
        }
        return .available
    }

    /// Evidence for the encoder leg of the capability seam, read from the libraries linked into THIS process (never a constant). The artifact is the running executable unless a path is given.
    /// `declaration` is the file GORResources.renderStackDeclarationURL() names (release set, then sibling Resources); nil = no such file, which reads as a missing declaration. There is no second default path here.
    /// All I/O: call it off-main (LinkedEncoderCapabilitySource.refresh does).
    public static func encoderEvidence(declaration: URL?, artifactPath: String? = nil) -> ExportEncoderEvidence {
        let art = artifactPath ?? Bundle.main.executableURL?.path
        let id = art.flatMap { ExportArtifactIdentity.read(path: $0) }
        let pin = linkedProviderPin
        let declarationBytes: Data? = declaration.flatMap { try? Data(contentsOf: $0) }
        let mismatch: [String] = pin.map { providerMismatch($0) } ?? ["export provider identity could not be read"]
        let availability: (String, String) -> String? = { codec, container in
            var err = [CChar](repeating: 0, count: 256)
            let rc: Int32 = gor_export_available(codec, container, &err, 256)
            return rc == 0 ? nil : String(cString: err)
        }
        return ExportEncoderEvidence(declarationData: declarationBytes, pin: pin, providerMismatch: mismatch,
                                     availability: availability, artifactSHA256: id?.sha256, artifactSize: id?.size)
    }

    /// Test seam: replaces the plan's tuple handed to C, to exercise the C-side refusals (unspecified, unsupported, full range) through the real open path. nil in production.
    var colourOverrideForTests: CodecContextColorFields? = nil

    private static func params(_ c: ExportEncoderConfig, hash: Bool, noBFrames: Bool = false) -> String {
        var p: [String] = c.vbvMaxrateKbps > 0 && c.vbvBufsizeKbps > 0 ? ["vbv-maxrate=\(c.vbvMaxrateKbps)", "vbv-bufsize=\(c.vbvBufsizeKbps)"] : []   // the export plan states no vbv: CRF alone
        if noBFrames { p.append("bframes=0") }
        if c.codec == .x265 {
            if c.repeatHeaders { p.append("repeat-headers=1") }
            if c.hdr10Opt { p.append("hdr10-opt=1") }
            if let m = c.masterDisplay { p.append("master-display=\(m)") }
            if let l = c.maxCLL, let f = c.maxFALL { p.append("max-cll=\(l),\(f)") }
            if hash { p.append("hash=1") }
        }
        return p.joined(separator: ":")
    }

    public func open(config: ExportEncoderConfig, timeBase: ExportTimeBase, sourcePath: String, identity: ExportSourceIdentity, expectedFrames: Int64,
                     expect: ExportMuxExpectation, sink: ExportSink) throws {
        try enter(isOpen: true); defer { leave() }
        if case .unavailable(let r) = availability { throw ExportPipelineError.backend("export provider unavailable: \(r)") }
        guard handle == nil else { throw ExportPipelineError.backend("backend already open") }
        guard identity.isComplete else { throw ExportPipelineError.backend("source identity incomplete (dev/ino/size/mtime are required)") }
        guard expectedFrames > 0, expectedFrames <= Self.maxFrames else { throw ExportPipelineError.backend("expected frame count must come from the feed, be > 0 and <= \(Self.maxFrames)") }
        guard timeBase.num > 0, timeBase.den > 0 else { throw ExportPipelineError.backend("bad time base") }
        // ROUTE/PIXEL/COLOUR ADMISSION: the one shared guard (ExportOpenGuard, BUILD), before any state or native call. The backend keeps no policy table of its own.
        try ExportOpenGuard.check(expect: expect, codec: config.codec, pixelFormat: config.pixelFormat, bitDepth: config.bitDepth, colour: colour, hardware: config.hardware)
        let ext = expect.ext.lowercased()
        let container = ext == "mkv" ? "matroska" : ext == "mov" ? "mov" : "mp4"   // the guard admits mkv, mp4, m4v, mov
        if !expect.copiedStreams.isEmpty { try Self.preflightMixedEnd(container: container) }
        if !expect.copiedStreams.isEmpty {
            // Copy precheck (owner run 2026-12-01: a 6:29 AVI encode was refused only at the final verify, after the whole encode). Before any encoder or output exists,
            // gor_export_copy_precheck writes the copied streams into a temporary file of this container and holds them to verify's copied-stream rules: a stream
            // that would fail them refuses the run now, by name, in seconds, not after hours.
            var perr = [CChar](repeating: 0, count: 512)
            let pms = Self.readBudgetMs(floorSeconds: verifySeconds, bytes: max(0, gor_export_file_size(sourcePath)))
            let prc: Int32 = sourcePath.withCString { sp in container.withCString { ct in
                gor_export_copy_precheck(sp, identity.fd ?? -1, Int32(expect.primaryVideoIndex), ct, flag, pms, &perr, 512)
            } }
            if prc == avErrorExit { if gor_export_get_flag(flag) != 0 { throw ExportPipelineError.stopped }; throw ExportPipelineError.backend("copy precheck before encode: time budget \(pms / 1000) s used up; nothing was encoded") }
            if prc < 0 { throw ExportPipelineError.backend("copy precheck before encode: \(String(cString: perr)) (\(prc))") }
        }
        let cc = colourOverrideForTests ?? colour   // test seam applies to the tuple handed to C only (C-side allowlist tests); the guard above always sees the real plan colour
        guard let cprim = Int32(exactly: cc.colorPrimaries), let ctrc = Int32(exactly: cc.colorTransferCharacteristic), let cmat = Int32(exactly: cc.colorspace), let crange = Int32(exactly: cc.colorRange) else { throw ExportPipelineError.backend("plan colour value out of range") }
        guard config.width > 0, config.height > 0, config.width <= Self.maxDim, config.height <= Self.maxDim, config.crf >= 0, config.crf <= 51, config.primaryIndexOK(expect.primaryVideoIndex) else { throw ExportPipelineError.backend("encoder raster/crf/primary index out of bounds") }
        var s = GorExportSettings()
        // From here the bridge is retained; any failure releases it and resets the instance state (a refused open leaves nothing behind, a retry starts clean).
        let br = ExportSinkBridge(sink); let ref = Unmanaged.passRetained(br); var committed = false
        bridge = br; bridgeRef = ref
        defer { if !committed { ref.release(); bridge = nil; bridgeRef = nil; handle = nil; cfg = nil } }
        cfg = config; self.sourcePath = sourcePath; self.identity = identity; self.expectedFrames = expectedFrames
        feedTB = timeBase; ptsList = []; durationList = []
        s.allow_derived_last_duration = allowDerivedLastDuration ? 1 : 0
        s.bit_depth = Int32(config.bitDepth); s.width = Int32(config.width); s.height = Int32(config.height)
        s.tb_num = timeBase.num; s.tb_den = timeBase.den; s.crf = Int32(config.crf)
        s.hardware = config.hardware ? 1 : 0; s.hardware_q = Int32(config.hardwareQuality)
        s.color_primaries = cprim; s.color_trc = ctrc; s.colorspace = cmat; s.color_range = crange
        s.hvc1_tag = config.hvc1Tag ? 1 : 0
        if let fd = identity.fd { s.use_source_fd = 1; s.source_fd = fd }
        s.source_size = identity.size; s.source_mtime_ns = identity.mtimeNs; s.source_dev = identity.dev; s.source_ino = identity.ino
        s.allow_unpinned_source = 0
        s.primary_video_index = Int32(expect.primaryVideoIndex)
        s.expected_frames = expectedFrames
        s.cancel_flag = flag
        var io = GorExportIO(write: cWrite, seek: cSeek)
        // The fast path names its own encoder; the C bridge admits it by that name (it must, because it looks the encoder
        // up with avcodec_find_encoder_by_name).
        let codec = ExportEncoderAttribution.openedName(codecRawValue: config.codec.rawValue, hardware: config.hardware)
        let prm = Self.params(config, hash: x265DecodedPictureHash, noBFrames: researchNoBFrames)
        var err = [CChar](repeating: 0, count: 512)
        var h: OpaquePointer?
        let rc: Int32 = codec.withCString { cc in config.preset.withCString { pc in (config.tune ?? "").withCString { tc in (config.h264Profile ?? "").withCString { prc in
            prm.withCString { pr in sourcePath.withCString { sp in container.withCString { ct in
                s.codec = cc; s.preset = pc; s.tune = config.tune == nil ? nil : tc; s.profile = (config.h264Profile == nil || config.codec == .x265) ? nil : prc
                s.params = pr; s.source_path = sp; s.container = ct
                return gor_export_open(&s, &io, ref.toOpaque(), &h, &err, 512)
            } } } } } } }
        if rc < 0 { handle = nil; if h != nil { gor_export_close(&h) }; throw mapError(rc, String(cString: err)) }
        handle = h; committed = true
        // The open is the only place that knows which encoder was created: record it here, not from the plan.
        openedCodec = codec
    }

    private static let capLock = NSLock()
    nonisolated(unsafe) private static var capCache: [String: String?] = [:]
    /// Provider-capability preflight for a route with copied streams (mkv only: mp4/mov with copied streams never had an end route and stay refused later). Not a proof of any final file: the final verify still reads the
    /// tag of the written file. Cached per exact provider (versions + configuration + muxer + flags). A failed or missing capability is a typed end-unprovable refusal BEFORE the encode.
    static func preflightMixedEnd(container: String, cancel: UnsafeMutablePointer<Int32>? = nil, deadlineMs: Int64 = 10_000) throws {
        guard container == "matroska" else { return }
        let key = String(cString: gor_export_provider_key())
        capLock.lock(); let hit = capCache[key]; capLock.unlock()
        if let h = hit { if let why = h { throw ExportPipelineError.backend("end unprovable (preflight, cached): \(why)") }; return }
        var err = [CChar](repeating: 0, count: 512)
        let rc = gor_export_selftest_track_end(NSTemporaryDirectory(), cancel, deadlineMs, &err, 512)
        if rc == avErrorExit { throw ExportPipelineError.stopped }   // interrupted or deadline: nothing is cached
        let why: String? = rc < 0 ? "mixed matroska end custody is not available on this provider: \(String(cString: err)) (\(rc))" : nil
        capLock.lock(); capCache[key] = .some(why); capLock.unlock()   // published only after a complete success or a typed failure
        if let w = why { throw ExportPipelineError.backend("end unprovable (preflight): \(w)") }
    }

    /// The ONE exact comparison of the written video PTS list against the fed one (same ordinal = same exact rational; overflow refuses; no tolerance, offset, clamp or rounding).
    /// nil = equal. Fails closed on a non-positive time base, an empty sequence, a count difference or a non-strictly-increasing list (nil is never a proof of an empty or degenerate input). Pure function so its vectors run without libav.
    static func exactPTSMismatch(fed want: [Int64], fedTB: ExportTimeBase, got pts: [Int64], gotTB: ExportTimeBase) -> String? {
        guard fedTB.num > 0, fedTB.den > 0, gotTB.num > 0, gotTB.den > 0 else { return "non-positive time base fed \(fedTB.num)/\(fedTB.den) written \(gotTB.num)/\(gotTB.den)" }
        guard !want.isEmpty else { return "empty pts sequence is not a proof" }
        guard want.count == pts.count else { return "pts count \(pts.count) != fed \(want.count)" }
        for i in 1..<max(1, want.count) {
            guard want[i] > want[i - 1] else { return "fed pts not strictly increasing at #\(i)" }
            guard pts[i] > pts[i - 1] else { return "written pts not strictly increasing at #\(i)" }
        }
        let tn = gotTB.num, td = gotTB.den
        for i in 0..<want.count {
            // The muxer writes the fed pts rescaled to its own tick grid (av_packet_rescale_ts: nearest tick, halves away from zero). Matroska is 1/1000 s, so 24000/1001 and 30000/1001 times are not whole ticks.
            // The rule is that exact integer rescale: equal when the time is representable, otherwise the written tick must be the rounded one. Any other value (off by one tick, wrong order, wrong stream) is refused. Max error is half a tick.
            guard let w = roundedTicks(want[i], from: fedTB, to: (Int64(tn), Int64(td))), w == pts[i] else { return "output pts #\(i) \(pts[i]) (\(tn)/\(td)) != fed \(want[i]) (\(fedTB.num)/\(fedTB.den)) rescaled to the output tick grid" }
        }
        return nil
    }

    /// v (in `from` units) rescaled to `to` ticks, nearest tick, halves away from zero, exact integer arithmetic. nil on overflow or a non-positive base. Same rounding as libavutil av_rescale_q (AV_ROUND_NEAR_INF).
    static func roundedTicks(_ v: Int64, from: ExportTimeBase, to: (Int64, Int64)) -> Int64? {
        guard from.num > 0, from.den > 0, to.0 > 0, to.1 > 0 else { return nil }
        let (a, o1) = v.multipliedReportingOverflow(by: Int64(from.num)); let (n, o2) = a.multipliedReportingOverflow(by: to.1)
        let (d, o3) = Int64(from.den).multipliedReportingOverflow(by: to.0)
        guard !(o1 || o2 || o3), d > 0 else { return nil }
        var q = n / d; let r = n % d
        let (r2, o4) = r.magnitude <= UInt64(Int64.max) / 2 ? (Int64(r.magnitude) * 2, false) : (0, true)
        if o4 { return nil }
        if r2 >= d { q += n < 0 ? -1 : 1 }
        return q
    }

    /// Exact rational equality a*an/ad == b*bn/bd by Int64 cross multiplication; any overflow or non-positive denominator/numerator is NOT equal (no tolerance, no rounding).
    static func exactRationalEqual(_ a: Int64, _ an: Int64, _ ad: Int64, _ b: Int64, _ bn: Int64, _ bd: Int64) -> Bool {
        guard an > 0, ad > 0, bn > 0, bd > 0 else { return false }
        let (l1, o1) = a.multipliedReportingOverflow(by: an); let (l, o2) = l1.multipliedReportingOverflow(by: bd)
        let (r1, o3) = b.multipliedReportingOverflow(by: bn); let (r, o4) = r1.multipliedReportingOverflow(by: ad)
        return !(o1 || o2 || o3 || o4) && l == r
    }

    enum EndVerdict: Equatable { case proven(String), unknown, refused(String) }
    /// The ONE decision about the written video END. Exact integer/rational only (no Double, no tolerance).
    ///  - packetEnd known (mp4 last packet end, output tick): must equal the producer end exactly, else refused.
    ///  - no packetEnd (mkv): a copied stream whose last timestamp lies after the producer end (exact compare; overflow counts as later) makes the video end unreadable: refused. With any copied stream the container
    ///    duration is the max over all streams and proves nothing: unknown (never true). Video-only: the integer container duration (AV_TIME_BASE ticks, known flag) must equal the producer end AND the end must lie on
    ///    the written video stream's own tick grid (outTB); otherwise unprovable: refused.
    static func endVerdict(producerEnd le: Int64, feedTB: ExportTimeBase, packetEnd: Int64?, outTB: (Int64, Int64), containerDurationUs: Int64?, hasCopiedStreams: Bool, copiedLast: [(last: Int64, num: Int64, den: Int64)], trackEnd: (state: Int32, ns: Int64) = (0, 0), maxVideoPTS: Int64? = nil, lastPTS: Int64? = nil, lastDuration: Int64? = nil) -> EndVerdict {
        guard feedTB.num > 0, feedTB.den > 0, outTB.0 > 0, outTB.1 > 0 else { return .refused("end unprovable: non-positive time base") }
        let fn = Int64(feedTB.num), fd = Int64(feedTB.den)
        /// Container end on the container's own grid when the muxer rescales each packet: round(last pts) + round(last duration) ticks, exactly what it writes. nil without the inputs (then the old exact rule applies).
        var roundedEndTicks: Int64? = nil
        if packetEnd == nil, let lp = lastPTS, let ld = lastDuration, let a = roundedTicks(lp, from: feedTB, to: outTB), let b = roundedTicks(ld, from: feedTB, to: outTB) {
            let (sum, ov) = a.addingReportingOverflow(b); if !ov { roundedEndTicks = sum }
        }
        func ticksEqual(_ value: Int64, perSecondScale: Int64, ticks: Int64) -> Bool {   // value / scale seconds == ticks * outTB.0 / outTB.1 seconds, exact
            let (l, o1) = value.multipliedReportingOverflow(by: outTB.1); let (r1, o2) = ticks.multipliedReportingOverflow(by: outTB.0); let (r, o3) = r1.multipliedReportingOverflow(by: perSecondScale)
            return !(o1 || o2 || o3) && l == r
        }
        if let pe = packetEnd {
            return exactRationalEqual(pe, outTB.0, outTB.1, le, fn, fd) ? .proven("packetDuration")
                : .refused("presentation end \(pe) (\(outTB.0)/\(outTB.1)) != producer end \(le) (\(fn)/\(fd)) (exact rational, not representable or not equal)")
        }
        if hasCopiedStreams, trackEnd.state != 0 {
            // writer->file->demux custody of the PRIMARY written video track's own end (Matroska DURATION stream tag; never the container's, never a copied stream's). Not an independent decode.
            guard trackEnd.state == 1, trackEnd.ns >= 0 else { return .refused("end unprovable: the primary video track DURATION tag is malformed, non-canonical or ambiguous") }
            if let t = roundedEndTicks {
                guard ticksEqual(trackEnd.ns, perSecondScale: 1_000_000_000, ticks: t) else { return .refused("track end \(trackEnd.ns) ns != producer end \(le) (\(fn)/\(fd)) rescaled to the container grid (\(t) ticks of \(outTB.0)/\(outTB.1))") }
            } else {
                guard exactRationalEqual(trackEnd.ns, 1, 1_000_000_000, le, fn, fd) else { return .refused("track end \(trackEnd.ns) ns != producer end \(le) (\(fn)/\(fd)) (exact rational)") }
                let (g1, ov1) = le.multipliedReportingOverflow(by: fn); let (g2, ov2) = g1.multipliedReportingOverflow(by: outTB.1)
                let (dn, ov3) = fd.multipliedReportingOverflow(by: outTB.0)
                guard !(ov1 || ov2 || ov3), dn > 0, g2 % dn == 0 else { return .refused("producer end \(le) (\(fn)/\(fd)) is not on the written stream grid \(outTB.0)/\(outTB.1): end unprovable") }
            }
            guard let mp = maxVideoPTS else { return .refused("end unprovable: no written video pts to bound the track end") }
            // last written video pts (outTB ticks) must not lie after the proven end: mp*outTB.0/outTB.1 s <= ns/1e9 s
            let (l1, o1) = mp.multipliedReportingOverflow(by: outTB.0); let (l, o2) = l1.multipliedReportingOverflow(by: 1_000_000_000)
            let (r, o3) = trackEnd.ns.multipliedReportingOverflow(by: outTB.1)
            guard !(o1 || o2 || o3), l <= r else { return .refused("written video pts \(mp) lies after the track end \(trackEnd.ns) ns") }
            return .proven("trackDuration(matroska writer->file->demux custody)")
        }
        for c in copiedLast where c.num > 0 && c.den > 0 {
            // copied last pts (c.num/c.den) > producer end (fn/fd)  <=>  last*cn*fd > le*fn*cd ; overflow counts as later (refuse)
            let (a1, o1) = c.last.multipliedReportingOverflow(by: c.num); let (a, o2) = a1.multipliedReportingOverflow(by: fd)
            let (b1, o3) = le.multipliedReportingOverflow(by: fn); let (b, o4) = b1.multipliedReportingOverflow(by: c.den)
            if o1 || o2 || o3 || o4 || a > b { return .refused("video end unverifiable: a copied stream ends later (last pts \(c.last) in \(c.num)/\(c.den)) than the producer video end (\(le) in \(fn)/\(fd)) and this container stores no per-packet video duration (videoEndUnavailable)") }
        }
        if hasCopiedStreams { return .unknown }
        if let t = roundedEndTicks, let du = containerDurationUs {
            guard ticksEqual(du, perSecondScale: 1_000_000, ticks: t) else { return .refused("container duration \(du) us != producer end \(le) (\(fn)/\(fd)) rescaled to the container grid (\(t) ticks of \(outTB.0)/\(outTB.1))") }
            return .proven("containerDuration(video-only, rounded to the container grid)")
        }
        let (g1, ov1) = le.multipliedReportingOverflow(by: fn); let (g2, ov2) = g1.multipliedReportingOverflow(by: outTB.1)
        let (den, ov3) = fd.multipliedReportingOverflow(by: outTB.0)
        let onGrid = !(ov1 || ov2 || ov3) && den > 0 && g2 % den == 0   // le*fn/fd is a whole number of outTB ticks
        guard let du = containerDurationUs else { return .refused("container duration unknown: end unprovable") }
        guard onGrid else { return .refused("producer end \(le) (\(fn)/\(fd)) is not on the written stream grid \(outTB.0)/\(outTB.1): end unprovable") }
        guard exactRationalEqual(du, 1, 1_000_000, le, fn, fd) else { return .refused("container duration \(du) us != producer end \(le) (\(fn)/\(fd)) (exact rational)") }
        return .proven("containerDuration(video-only)")
    }

    private static func same<T>(_ a: T, _ b: T) -> Bool {
        var x = a, y = b
        return withUnsafeBytes(of: &x) { p in withUnsafeBytes(of: &y) { q in p.elementsEqual(q) } }
    }

    private func mapError(_ rc: Int32, _ text: String) -> Error {
        if bridge?.sinkError != nil { return ExportPipelineError.stopped }
        if rc == avErrorExit || gor_export_get_flag(flag) != 0 { return ExportPipelineError.stopped }   // cancel flag or a sink/AVIO stop
        return ExportPipelineError.backend(text.isEmpty ? "libav error \(rc)" : "libav: \(text) (\(rc))")
    }

    public func encode(_ f: ExportRawFrame) throws {
        try enter(); defer { leave() }
        guard let h = handle, let c = cfg else { throw ExportPipelineError.backend("encode before open") }
        try f.validate(against: c, lastPTS: ptsList.last)
        ptsList.append(f.pts); durationList.append(f.duration)
        gor_export_set_next_duration(h, f.duration ?? 0)
        var err = [CChar](repeating: 0, count: 512)
        let bps = c.bitDepth > 8 ? 2 : 1
        var strides: [Int32] = []
        for v in f.strides { guard let c32 = Int32(exactly: v), v > 0, v <= Self.maxDim * 4 else { throw ExportPipelineError.backend("stride \(v) out of bounds") }; strides.append(c32) }
        let rc: Int32 = f.planes[0].withUnsafeBytes { y in f.planes[1].withUnsafeBytes { u in f.planes[2].withUnsafeBytes { v in
            guard let yb = y.bindMemory(to: UInt8.self).baseAddress, let ub = u.bindMemory(to: UInt8.self).baseAddress, let vb = v.bindMemory(to: UInt8.self).baseAddress else { return -22 }
            _ = bps
            var planes: [UnsafePointer<UInt8>?] = [yb, ub, vb]
            return planes.withUnsafeMutableBufferPointer { pp in pp.baseAddress!.withMemoryRebound(to: UnsafePointer<UInt8>?.self, capacity: 3) { pq in
                gor_export_send(h, UnsafeRawPointer(pq).assumingMemoryBound(to: Optional<UnsafePointer<UInt8>>.self), &strides, f.pts, &err, 512) } }
        } } }
        if rc < 0 { throw mapError(rc, String(cString: err)) }
    }

    /// RGBA64LE straight from the renderer (SDR BT.709 / BT.2020nc only; PQ/HLG is refused by the C layer). `stride` in bytes. len is the real buffer length, revalidated in C.
    public func encodeRGBA64(_ data: Data, stride: Int, pts: Int64, duration: Int64?) throws { try sendRGBA64(data, stride: stride, size: nil, pts: pts, duration: duration) }
    /// A frame rendered at width x height (any raster >= the encoder's; the export route sends the encoder raster): C scales it to the encoder raster in the conversion pass (downscale only).
    public func encodeRGBA64(_ data: Data, stride: Int, width: Int, height: Int, pts: Int64, duration: Int64?) throws { try sendRGBA64(data, stride: stride, size: (width, height), pts: pts, duration: duration) }

    private func sendRGBA64(_ data: Data, stride: Int, size: (w: Int, h: Int)?, pts: Int64, duration: Int64?) throws {
        try enter(); defer { leave() }
        if let d = duration, d <= 0 { throw ExportPipelineError.backend("duration \(d) must be > 0 or nil") }
        guard let h = handle, let c = cfg else { throw ExportPipelineError.backend("encode before open") }
        let iw = size?.w ?? c.width, ih = size?.h ?? c.height
        guard let iw32 = Int32(exactly: iw), let ih32 = Int32(exactly: ih), iw >= c.width, ih >= c.height, iw <= Self.maxDim, ih <= Self.maxDim else {
            throw ExportPipelineError.backend("rgba64 input raster \(iw)x\(ih) cannot feed the \(c.width)x\(c.height) encoder (downscale only)")
        }
        guard let st32 = Int32(exactly: stride), stride >= iw * 8, stride <= Self.maxDim * 8 else { throw ExportPipelineError.backend("rgba64 stride \(stride) out of bounds") }
        guard pts >= 0, pts > (ptsList.last ?? -1) else { throw ExportPipelineError.backend("pts \(pts) not strictly increasing and >= 0") }
        ptsList.append(pts); durationList.append(duration)
        gor_export_set_next_duration(h, duration ?? 0)
        var err = [CChar](repeating: 0, count: 512)
        let rc: Int32 = data.withUnsafeBytes { b in
            guard let base = b.bindMemory(to: UInt8.self).baseAddress else { return -22 }
            return gor_export_send_rgba64_sized(h, base, b.count, st32, iw32, ih32, pts, &err, 512)
        }
        if rc < 0 { throw mapError(rc, String(cString: err)) }
    }

    public func encodeRGBA64(_ data: Data, stride: Int, pts: Int64) throws { try encodeRGBA64(data, stride: stride, pts: pts, duration: nil) }

    public func finish() throws -> ExportPacketReceipt {
        try enter(); defer { leave() }
        guard let h = handle else { throw ExportPipelineError.backend("finish before open") }
        var err = [CChar](repeating: 0, count: 512)
        let rc = gor_export_finish(h, &err, 512)
        if rc < 0 { throw mapError(rc, String(cString: err)) }
        var r = GorExportReceipt(); gor_export_receipt(h, &r)
        guard r.frames_sent == expectedFrames, r.frames_encoded == expectedFrames else { throw ExportPipelineError.backend("frame completeness: sent \(r.frames_sent) encoded \(r.frames_encoded) expected \(expectedFrames)") }
        lastEnd = r.last_duration_known != 0 ? r.last_end_pts : nil; lastDerived = r.last_duration_derived != 0
        finished = true
        return ExportPacketReceipt(videoPacketBytes: r.video_packet_bytes, copiedPacketBytes: r.copied_packet_bytes)
    }

    /// Never touches the handle: it only stores the atomic cancel flag that the C layer polls (open, send, finish, AVIO source reads, probe/digest),
    /// so it cannot race a close(). The flag outlives every call because it is freed only in deinit.
    public func interrupt() { gor_export_set_flag(flag) }

    public func close() {
        stateLock.lock(); closeRequested = true; let inFlight = busy; stateLock.unlock()
        if inFlight { gor_export_set_flag(flag); return }   // the in-flight call frees the handle when it returns
        reallyCloseOwned()
    }

    /// With a caller descriptor, verify reads and re-stats the source THROUGH it (borrowed fd, pread reader: no /dev/fd, no path); a path is only the fallback when no descriptor was given (legacy tests).
    private var sourceReadPath: String { sourcePath }
    private func statSource() -> ExportSourceIdentity? { statIdentity(sourcePath, fd: identity?.fd) }
    private func statIdentity(_ path: String, fd: Int32? = nil) -> ExportSourceIdentity? {
        var st = stat(); guard (fd.map { fstat($0, &st) } ?? stat(path, &st)) == 0 else { return nil }
        #if os(Linux)
        let ns = Int64(st.st_mtim.tv_sec) * 1_000_000_000 + Int64(st.st_mtim.tv_nsec)
        #else
        let ns = Int64(st.st_mtimespec.tv_sec) * 1_000_000_000 + Int64(st.st_mtimespec.tv_nsec)
        #endif
        return ExportSourceIdentity(dev: UInt64(st.st_dev), ino: UInt64(st.st_ino), size: Int64(st.st_size), mtimeNs: ns)
    }

    /// The time budget of one whole-file read (verify, copy precheck), in ms: the verifySeconds floor plus 1 s per MiB read. 0 = no deadline (cancel still stops it).
    /// Owner run 2026-12-01 14:27: a fixed 120 s budget covered the whole decode check of the output, so a 6:29 film (970 MB HEVC) ran out of time after a 47-minute
    /// encode and the run ended as "stopped"; a 40-minute film could never pass. The budget now grows with the bytes read; it only guards against a read that hangs.
    static func readBudgetMs(floorSeconds: Double, bytes: Int64) -> Int64 {
        guard floorSeconds > 0 else { return 0 }
        // Twice the time this volume MEASURABLY needed per MiB during the preflight's own source read, never less than the
        // old 1 s/MiB floor: the fixed assumption ended a legitimate verify as "time budget used up" after hours of encoding.
        let secondsPerMiB = max(1.0, 2 * (ExportReadSpeed.secondsPerMiB() ?? 1.0))
        let perMiB = Int64((secondsPerMiB * 1000).rounded())
        return Int64(floorSeconds * 1000) + (max(0, bytes) / 1_048_576) * perMiB
    }

    /// Research-lane verification of the finished .partial. It is evidence gathered by the encoder side, NOT the E canonical copy proof:
    /// the E r5b comparison adapter is not bound here and must be the success gate for copy equivalence when it lands. What this checks:
    /// source identity (dev/ino/size/mtime) before AND after the source reads; container probe; full decode with exact frame/packet count;
    /// ordered presentation PTS set equal to what the feed delivered (exact rational compare); chapter times+tags, global/stream tags and
    /// dispositions; copied streams' packet count/bytes/length-framed SHA-256/extradata.
    /// Not checked: A/V relations beyond equal stream timestamps (copied timestamps are kept unchanged by the C layer), decoder concealment of a corrupt x264 slice.
    public func verify(partialPath: String, expect: ExportMuxExpectation) throws {
        try enter(allowClosed: true); defer { leave() }
        guard let id = identity, let c = cfg else { throw ExportPipelineError.backend("verify before open") }
        copyTimelineVerified = nil; copyTimelineEvidence = nil; verifiedPartialPath = nil
        videoEndVerified = nil; videoEndEvidence = nil   // per-run: nothing carries over from an earlier verify; a throw below leaves it nil
        guard finished else { throw ExportPipelineError.backend("verify of a run that did not finish") }
        guard statSource() == id else { throw ExportPipelineError.backend("source changed before verify (dev/ino/size/mtime)") }
        let outBytes = max(0, gor_export_file_size(partialPath))
        let ms = Self.readBudgetMs(floorSeconds: verifySeconds, bytes: outBytes + max(0, id.size))   // each read gets the whole budget; it grows with the film
        var err = [CChar](repeating: 0, count: 512)
        var op = GorExportProbe(), sp = GorExportProbe()
        // AVERROR_EXIT is a stop only when the cancel flag is set; otherwise the read ran out of its time budget, and that is named, never reported as "stopped".
        func chk(_ rc: Int32, _ what: String) throws { if rc < 0 { if rc == avErrorExit { if gor_export_get_flag(flag) != 0 { throw ExportPipelineError.stopped }; throw ExportPipelineError.backend("\(what): time budget \(ms / 1000) s used up (\(outBytes) B output); the read was cut, the file was not judged") }; throw ExportPipelineError.backend("\(what): \(String(cString: err)) (\(rc))") } }
        try chk(gor_export_probe(partialPath, &op, flag, ms, &err, 512), "probe output")
        if id.fd == nil { try chk(gor_export_probe(sourceReadPath, &sp, flag, ms, &err, 512), "probe source") }
        let copied = expect.copiedStreams.count
        guard Int(op.nb_streams) == copied + 1 else { throw ExportPipelineError.backend("output has \(op.nb_streams) streams, expected \(copied + 1)") }
        guard Int(op.width) == c.width, Int(op.height) == c.height else { throw ExportPipelineError.backend("output raster \(op.width)x\(op.height)") }
        let vname = withUnsafePointer(to: &op.video_codec) { $0.withMemoryRebound(to: CChar.self, capacity: 32) { String(cString: $0) } }
        guard vname == (c.codec == .x265 ? "hevc" : "h264") else { throw ExportPipelineError.backend("output video codec \(vname)") }
        var od = [GorStreamDigest](repeating: GorStreamDigest(), count: 64), sd = od
        var on: Int32 = 0, sn: Int32 = 0
        try chk(gor_export_digest(partialPath, &od, 64, &on, flag, ms, 1, &err, 512), "decode output")
        var sm = GorMetaDigest()
        if let fd = id.fd {
            // ONE pass over the retained descriptor (pread on a private cursor): inventory, payload digests, timeline and metadata fingerprints of the very inode the run used.
            var inv = [GorFdStream](repeating: GorFdStream(), count: 64), tl = [GorPacketTimeline](repeating: GorPacketTimeline(), count: 64)
            var b = GorFdIdentity(), a = GorFdIdentity()
            try chk(gor_export_read_fd(fd, &inv, &tl, &sm, 64, &sn, 1, 1000, &b, &a, flag, ms, &err, 512), "read source")
            guard ExportSourceIdentity(dev: b.dev, ino: b.ino, size: b.size, mtimeNs: b.mtime_ns) == id else { throw ExportPipelineError.backend("source descriptor identity differs from the planned identity (dev/ino/size/mtime)") }
            for i in 0..<Int(sn) {
                sd[i].index = inv[i].index; sd[i].type = inv[i].type; sd[i].packets = inv[i].packets; sd[i].bytes = inv[i].bytes; sd[i].first_pts = inv[i].first_pts; sd[i].last_pts = inv[i].last_pts
                sd[i].payload_sha256 = inv[i].payload_sha256; sd[i].extradata_sha256 = inv[i].extradata_sha256; sd[i].tb_num = tl[i].tb_num; sd[i].tb_den = tl[i].tb_den
            }
        } else {
            try chk(gor_export_digest(sourceReadPath, &sd, 64, &sn, flag, ms, 0, &err, 512), "read source")
        }
        guard on == Int32(copied + 1) else { throw ExportPipelineError.backend("digest streams \(on)") }
        guard od[0].type == 0, od[0].frames_decoded == expectedFrames, od[0].packets == expectedFrames else { throw ExportPipelineError.backend("output video: decoded \(od[0].frames_decoded) frames / \(od[0].packets) packets, expected \(expectedFrames)") }
        // output stream order = video first, then the non-primary source streams in source order
        let srcIdx = (0..<Int(sn)).filter { $0 != expect.primaryVideoIndex }
        guard srcIdx.count == copied else { throw ExportPipelineError.backend("source has \(sn) streams, plan copies \(copied)") }
        for (k, si) in srcIdx.enumerated() {
            let o = od[k + 1], s = sd[si]
            guard o.type == s.type, o.packets == s.packets, o.bytes == s.bytes,
                  Self.same(o.payload_sha256, s.payload_sha256), Self.same(o.extradata_sha256, s.extradata_sha256)
            else { throw ExportPipelineError.backend("copied stream \(si) differs from the source (count/bytes/payload SHA-256/extradata)") }
        }
        // ordered presentation PTS: exactly the set the feed delivered
        guard let cnt = Int32(exactly: expectedFrames + 1) else { throw ExportPipelineError.backend("frame count out of range") }
        var pts = [Int64](repeating: 0, count: Int(cnt)); var pn: Int32 = 0, tn: Int32 = 0, td: Int32 = 0; var outEnd: Int64 = Int64.min
        try chk(gor_export_video_pts(partialPath, &pts, Int32(pts.count), &pn, &tn, &td, &outEnd, flag, ms, &err, 512), "read output pts")
        guard Int64(pn) == expectedFrames, tn > 0, td > 0 else { throw ExportPipelineError.backend("output pts count \(pn)") }
        let want = ptsList.sorted()
        guard Int64(want.count) == expectedFrames else { throw ExportPipelineError.backend("feed delivered \(want.count) pts, expected \(expectedFrames)") }
        if let bad = Self.exactPTSMismatch(fed: want, fedTB: feedTB, got: Array(pts.prefix(Int(pn))), gotTB: ExportTimeBase(num: tn, den: td)) {
            throw ExportPipelineError.backend(bad)
        }
        // presentation END: the last frame's duration comes from the producer (or is flagged derived); the file's end must equal it as an exact rational (no tolerance; Double is only used to decide the refuse-direction copied-stream check)
        var endChecked = false, endEvidence: String? = nil
        if let le = lastEnd, !lastDerived {
            var copiedLast: [(last: Int64, num: Int64, den: Int64)] = []
            for k in 0..<srcIdx.count {
                let entry = od[k + 1]
                let tbDen: Int64 = Int64(entry.tb_den)
                let tbNum: Int64 = Int64(entry.tb_num)
                let lastPts: Int64 = entry.last_pts
                if tbDen > 0 && tbNum > 0 && lastPts != Int64.min {
                    copiedLast.append((last: lastPts, num: tbNum, den: tbDen))
                }
            }
            let packetEndV: Int64? = outEnd != Int64.min ? outEnd : nil
            let outTBV: (Int64, Int64) = (Int64(tn), Int64(td))
            let containerUsV: Int64? = op.duration_known != 0 ? op.duration_us : nil
            let trackEndV: (state: Int32, ns: Int64) = (state: od[0].track_end_state, ns: od[0].track_end_ns)
            let maxVideoPTSV: Int64? = pn > 0 ? pts[Int(pn) - 1] : nil
            let lastPTSV: Int64? = want.last
            let lastDurationV: Int64? = lastPTSV.map { le - $0 }
            let hasCopiedV: Bool = !srcIdx.isEmpty
            let endResult: EndVerdict = Self.endVerdict(producerEnd: le, feedTB: feedTB, packetEnd: packetEndV, outTB: outTBV,
                                                      containerDurationUs: containerUsV, hasCopiedStreams: hasCopiedV, copiedLast: copiedLast,
                                                      trackEnd: trackEndV, maxVideoPTS: maxVideoPTSV, lastPTS: lastPTSV, lastDuration: lastDurationV)
            switch endResult {
            case .proven(let ev): endEvidence = ev
            case .unknown: endEvidence = nil
            case .refused(let why): throw ExportPipelineError.backend(why)
            }
            endChecked = endEvidence != nil
        }
        // A/V relation: copied streams keep their timestamps unchanged, and the video starts where the source video starts
        for (k, si) in srcIdx.enumerated() {
            let o = od[k + 1], s = sd[si]
            let (x1, g1) = o.first_pts.multipliedReportingOverflow(by: Int64(s.tb_num)); let (x, g2) = x1.multipliedReportingOverflow(by: Int64(o.tb_den))
            let (y1, g3) = s.first_pts.multipliedReportingOverflow(by: Int64(o.tb_num)); let (y, g4) = y1.multipliedReportingOverflow(by: Int64(s.tb_den))
            // The muxer writes each copied packet on the output stream's tick grid (av_packet_rescale_ts: nearest tick, halves away from zero), so a source time that is not on
            // that grid is written as the rounded tick, half a tick at most (owner run 2026-12-01: AVI audio 1/23964 into mp4 1/44100). Exact, or exactly that rounded tick.
            let rounded = Self.roundedTicks(s.first_pts, from: ExportTimeBase(num: s.tb_num, den: s.tb_den), to: (Int64(o.tb_num), Int64(o.tb_den)))
            guard o.first_pts == Int64.min || (!(g1 || g2 || g3 || g4) && x == y) || (s.first_pts != Int64.min && rounded == o.first_pts) else { throw ExportPipelineError.backend("copied stream \(si) first timestamp moved relative to the source") }
        }
        // chapters (times + tags), global tags, per stream tags/dispositions
        var om = GorMetaDigest()
        try chk(gor_export_meta_digest(partialPath, &om, flag, ms, &err, 512), "output metadata")
        if id.fd == nil { try chk(gor_export_meta_digest(sourceReadPath, &sm, flag, ms, &err, 512), "source metadata") }   // with a descriptor sm came from the same pass as the digest above
        guard om.nb_chapters == sm.nb_chapters, Self.same(om.chapters_sha256, sm.chapters_sha256) else { throw ExportPipelineError.backend("chapters differ from the source (times/titles)") }
        guard Self.same(om.global_sha256, sm.global_sha256) else { throw ExportPipelineError.backend("global metadata differs from the source") }
        let order = [Int(expect.primaryVideoIndex)] + srcIdx
        for (k, si) in order.enumerated() {
            let a = withUnsafeBytes(of: &om.stream_sha256) { Array($0[(k * 32)..<(k * 32 + 32)]) }
            let b = withUnsafeBytes(of: &sm.stream_sha256) { Array($0[(si * 32)..<(si * 32 + 32)]) }
            guard a == b else { throw ExportPipelineError.backend("stream \(si) metadata/disposition differs from the source") }
        }
        // the same source was read: identity unchanged after every read
        guard statSource() == id else { throw ExportPipelineError.backend("source changed during verify (dev/ino/size/mtime)") }
        // LAST statement: every check above passed. Only now may the flag become true, and only if the end check actually produced end evidence (video-only container or per-packet duration).
        videoEndEvidence = endEvidence; videoEndVerified = endChecked ? true : nil   // unprovable end stays nil (unknown); false is reserved for a verified mismatch, which throws before this line
        if copied > 0 {   // every copied-stream check above passed (any failure threw before this line)
            copyTimelineEvidence = "\(copied) copied stream(s): packets/bytes/payload/extradata equal to the source, first timestamps unchanged, none outlasts the video end, chapters/tags/dispositions equal"
            verifiedPartialPath = partialPath; copyTimelineVerified = true
        }
    }
}

extension ExportLibavBackend: ExportCopyTimelineEvidence {}

extension ExportLibavBackend {
    /// The C bridge's in-memory libav/x264/x265 log ring, drained (what the encoder printed since the last drain). dropped = bytes the ring overwrote.
    static func drainEncoderLog() -> (text: String, dropped: Int64) {
        var buf = [CChar](repeating: 0, count: 65537)
        var dropped: Int64 = 0
        let n = gor_export_log_drain(&buf, Int32(buf.count), &dropped)
        return (n > 0 ? String(cString: buf) : "", dropped)
    }
    /// Drained stage cost of the bridge: sws (CPU colour conversion) and mux (container write) in ms, with the frames they
    /// cover. nil when nothing ran since the last drain.
    static func drainStageCost() -> (swsMs: Double, muxMs: Double, frames: Int64)? {
        var sws = 0.0, mux = 0.0, frames: Int64 = 0
        guard gor_export_stage_cost(&sws, &mux, &frames) == 0, frames > 0 else { return nil }
        return (sws, mux, frames)
    }
}

#endif

// MARK: - ExportCopyProof
// Picture/ExportCopyProof.swift
// The product copy timeline proof for ExportStartInputs.copyProof / copyProofInterrupt. The proof of a copied stream's timeline is the backend's own verify (it reads the written partial and the source: packet count, bytes,
// payload and extradata SHA-256, first timestamp unchanged relative to the source, no copied stream outlasting the video end, chapters/tags/dispositions). This file binds that evidence to the runner's proof hook:
// the runner asks after verify, on the same partial. The proof does no I/O of its own, so nothing here blocks or needs an interrupt of its own.
// Uses: ExportPartialFile. Engine: none

/// What a backend must expose for the copy proof. Set only as the last statement of a successful verify of a plan that copies streams; reset at the start of every verify.
public protocol ExportCopyTimelineEvidence: AnyObject {
    var copyTimelineVerified: Bool? { get }
    var copyTimelineEvidence: String? { get }
    var verifiedPartialPath: String? { get }
}

public enum ExportCopyProof {
    /// (proof, interrupt) for the runner. proof returns nil when proven, otherwise the reason (the runner prefixes "copy timeline not proven: ").
    public static func make(evidence: ExportCopyTimelineEvidence) -> (proof: (ExportPartialFile) -> String?, interrupt: () -> Void) {
        ({ file in
            guard evidence.copyTimelineVerified == true, evidence.copyTimelineEvidence != nil else { return "the backend's verify recorded no copy timeline evidence for this run" }
            guard let verified = evidence.verifiedPartialPath, verified == file.path else { return "the verified file is not this partial" }
            guard file.pathNamesHandle() else { return "the partial path no longer names the open file" }
            return nil
        }, { })
    }
}

// MARK: - PhotonExportProducer.swift
// Sources/gor/Picture/PhotonExportProducer.swift
// The queue-owned RGBA64 producer: the ExportRGBA64FrameFeed conformer that delivers post-look readback frames for
// one export run. It implements the producer side of the prepare-to-run transition and consumes the OWNER BARRIER's
// verified binding directly: ExportPreparedRun{capture: C(E0), run: R(E1)} from ExportRunLeaseBox, returned by the
// seam's confirm leg. There is exactly ONE binding type and one formation site (the box); this file constructs none.
// On ANY prepare failure the producer calls source.cancel(): the adapter's attempt-scoped abandon (box.abandon(epoch:))
// then drops only this attempt's pending/prepared run, so a failed prepare leaves no usable prepared run behind and
// never kills a newer unrelated one. A later E2 or a load/run/pin change invalidates R (box events; the fence/commit
// compare against the box's boundRunContext via the run token).
//
// Applied producer corrections (architect): pts_us of a request is a presentation command, NOT timestamp proof —
// frame times are the original rational timing recovered by the seam from the OWNING frame source, converted exactly
// or refused; the renderer session sequence is frame IDENTITY, never the export ordinal; frames are acquired by
// EXACT identity/revision (no latest-surface substitution); runId + exportEpoch + accepted identity ride the lease
// through release; frames() is SINGLE-RUN (one admission ever — the deliver callback may encode and throw, so
// exactly-once across retries cannot be derived from a local counter; a retry is a new producer under a new binding).
// prepare() and frames() are both single-shot; terminal flags (release/interrupt) are checked at the atomic claim.
//
// The invalidation-vs-deliver gap is stated honestly: the producer re-reads the owner's live run token
// (source.currentRunContext()) right before each delivery as a WITNESS, but no check-then-call is atomic against an
// event arriving in between — a cancelled in-flight delivery may complete at the encoder, while PUBLICATION stays
// fenced (the runner compares the fence token against the box's boundRunContext at commit). "No stale frame can go
// out" is therefore a commit-fence property, not a producer-loop property.
//
// Engine: none (state machine, exact rational arithmetic, lease accounting). The pixel source is a protocol seam:
// the real binding is ExportLeasePixelSource (owner barrier) over the renderer/scripts source (native gate, Mac run
// NOT_RUN); the Linux tests drive fakes. Nothing here fabricates a frame, a receipt, or an epoch.

/// Producer-side events that invalidate the binding (wired by BUILD's controller observer).
public enum PhotonExportProducerEvent: Equatable, Sendable { case reset, restart, load, unload }

public enum PhotonExportProducerError: Error, Equatable {
    /// Construction inputs cannot name the run: unverified producer run, missing accepted identity, or no source identity.
    case captureCannotNameRun
    /// prepare()/frames() outside their state, a second admission of either (both single-shot), or a call after
    /// release()/interrupt() (the terminal flags are checked at the atomic claim).
    case wrongState(String)
    /// The minted epoch is not strictly newer than the capture-start epoch (or not > 0 pre-export). Witness only:
    /// the box's epoch floor is the authority.
    case epochNotStrictlyNewer(requested: Int64, captureEpoch: Int64)
    /// The epoch exceeds the JSON wire's safe-integer bound (2^53 - 1): the wire could not carry it exactly.
    case epochExceedsSafeInteger(Int64)
    /// The verified binding's run epoch differs from the requested one.
    case readyEpochMismatch(requested: Int64, confirmed: Int64)
    /// Source/file/look/identity changed — or the live envelope epoch advanced past the confirmed one — during preparation.
    case captureChangedDuringPrepare(String)
    /// A reset/restart/load/unload landed, or the owner's live run token no longer is the bound run.
    case runInvalidated(String)
    /// No frame exists for the exact requested plan ordinal/pts (no latest-surface substitute was taken).
    case frameMissing(ordinal: Int, ptsNum: Int64, ptsDen: Int64)
    /// The receipt's legs do not match the requested identity, the bound run, or its sha256 does not match the payload.
    case receiptBindingMismatch(String)
    /// The original rational timing is not exactly representable in the feed time base (never rounded).
    case timingNotRepresentable(String)
    /// The readback contract refused this frame (overlay unresolved/excluded, alpha unproven, ...).
    case readbackRefused(PhotonExportReadbackContract.Refusal)
}

/// The pixel-source seam. The real implementation is ExportLeasePixelSource (the owner-barrier adapter) over the
/// renderer/scripts source: the epoch legs run as ONE owner-queue transaction against ExportRunLeaseBox, the confirm
/// leg returns the box's VERIFIED ExportPreparedRun for this attempt, the capture leg is the preflight's own adapter
/// path (the real typed snapshot envelope epoch, never a box-stamped value), the frame legs are the renderer's
/// identity-addressed lease API. Every leg returns real values or throws/nil — never a default. All calls except
/// currentRunContext() may block on IPC; the producer never holds its state lock across any of them, and it counts
/// every blocking call as an outstanding borrow so releasePending never lies while one is in flight.
public protocol PhotonExportPixelSource: AnyObject {
    /// Reset-request leg: mint ONE strictly-newer export epoch for this run (delegated to the owner barrier).
    func requestExportEpoch(runId: String) throws -> Int64
    /// Ready-confirm leg: waits for the barrier, then returns the box's VERIFIED prepared run for exactly this
    /// attempt and epoch. Throws (cancelled/timeout/mismatch) when no verified binding forms.
    func confirmExportReady(runId: String, exportEpoch: Int64) throws -> ExportPreparedRun
    /// A fresh capture through the same path the preflight used, for the prepare-time change check. Carries the real
    /// typed snapshot envelope epoch; an unreadable epoch after our reset is a refusal, never a stamped value.
    func currentCapture() throws -> ExportLookCapture
    /// The ordered frame plan under the verified binding (presentation order, pts-only: the real surface identity is
    /// minted by the renderer at present and bound through the present receipt — option b; count = the source's own
    /// presentation pts list ground truth).
    func framePlan(under binding: ExportPreparedRun) throws -> [ExportPtsPlanEntry]
    /// Acquire the lease for EXACTLY this plan entry at this ordinal under this binding. May block (GPU completion); a
    /// blocked acquire is already counted as outstanding by the producer. nil = no such frame: refused, never substituted.
    func acquirePlannedFrame(_ entry: ExportPtsPlanEntry, at ordinal: Int, under binding: ExportPreparedRun) throws -> PhotonExportLeasedFrame?
    /// The renderer leg: acquire the lease for EXACTLY this identity/revision under this binding. Owned by the inner
    /// source (the renderer readback adapter); the lease adapter calls it with the identity the present receipt bound.
    func acquireFrame(_ identity: PhotonExportFrameIdentity, under binding: ExportPreparedRun) throws -> PhotonExportLeasedFrame?
    /// Close-once return of a leased frame. Called by the producer on success and on EVERY failure path after
    /// acquisition; this is the Metal staging lease's real return hook, not ARC.
    func releaseLease(_ lease: PhotonExportLeasedFrame)
    /// Cancel a pending confirm and abandon THIS attempt (adapter: box.abandon(epoch:) scoped), waking anything
    /// blocked on it. Called from the producer's interrupt(), release() and every prepare failure path.
    func cancel()
    /// Terminal non-blocking teardown request, forwarded from the feed's release().
    func noteFeedReleased()
    /// The source's own outstanding native borrows (GPU completion, staging): aggregated into the feed's releasePending.
    var releasePending: Bool { get }
    /// The owner's LIVE run token (the box's boundRunContext): a non-blocking queue-owned read, re-checked before
    /// every delivery as the producer's per-frame admission witness (the commit fence is the settlement guard).
    func currentRunContext() -> ExportProducerRunContext?
}

extension PhotonExportReadbackContract {
    /// The explicit adapter onto the export domain's colour tuple: the qualified contract's legs, mapped — not a
    /// second contract definition (the legs have exactly one source of truth, the gate in GorAVCore).
    public var exportColorTuple: ExportRGBA64ColorTuple {
        ExportRGBA64ColorTuple(primaries: primaries, transfer: transfer, range: range, alpha: alpha, byteOrder: byteOrder)
    }
}

public final class PhotonExportProducer: ExportRGBA64FrameFeed {
    public enum State: Equatable {
        case idle
        case preparing(requestedEpoch: Int64)
        case bound(ExportPreparedRun)
        case invalidated(reason: String)
    }

    /// The JSON wire's exact-integer bound: epochs above it could not round-trip and are refused before they mint.
    private static let wireSafeIntegerMax: Int64 = 9_007_199_254_740_991

    /// State is guarded by this lock, which is never held across a seam call or a deliver() callback (same rule as
    /// the runner's commit lock: no lock across adapter/liveCapture calls).
    private let lock = NSLock()
    private let preflight: ExportLookCapture
    private let acceptedIdentity: ExportAcceptedIdentity
    private let identity: ExportSourceIdentity
    private let contract: PhotonExportReadbackContract
    private let feedTimeBase: ExportTimeBase
    private let source: PhotonExportPixelSource
    private var state: State = .idle
    private var plan: [ExportPtsPlanEntry] = []
    private var interruptedFlag = false
    private var releasedFlag = false
    /// Every OWNED blocking source call in flight (request/confirm/currentCapture/framePlan/acquire): counted BEFORE
    /// the call so releasePending never reports complete while the source is borrowed.
    private var outstandingSourceCalls = 0
    /// The single prepare claim: set under the lock BEFORE any seam call, so a concurrent prepare can never mint a
    /// second epoch. Once claimed, the attempt is consumed even when the request itself throws.
    private var prepareClaimed = false
    /// Invalidation serial: bumped by noteProducerEvent/release/interrupt. prepare() re-checks it after EVERY
    /// blocking seam return, so an event landing during any call kills the attempt before the binding publishes.
    private var serial: UInt64 = 0
    /// Single-run admission: frames() may be entered at most once, ever.
    private var framesClaimed = false

    public var runId: String { preflight.loadReceipt.runId }
    /// The preflight capture as the binding's capture leg (E0): what the verified ExportPreparedRun.capture must equal.
    private var preflightContext: ExportProducerRunContext {
        ExportProducerRunContext(identity: acceptedIdentity, runId: runId,
                                 exportEpoch: preflight.exportEpoch, lookPinSha256: preflight.look.pinSha256)
    }

    public init(preflight: ExportLookCapture, contract: PhotonExportReadbackContract,
                timeBase: ExportTimeBase, source: PhotonExportPixelSource) throws {
        guard preflight.producerRunVerified, let acc = preflight.acceptedIdentity else {
            throw PhotonExportProducerError.captureCannotNameRun
        }
        guard let src = preflight.sourceIdentity else { throw PhotonExportProducerError.captureCannotNameRun }
        let id = ExportSourceIdentity(dev: src.device, ino: src.inode, size: src.bytes, mtimeNs: src.mtimeNs)
        guard id.isComplete else { throw PhotonExportProducerError.captureCannotNameRun }
        guard timeBase.num > 0, timeBase.den > 0 else {
            throw PhotonExportProducerError.timingNotRepresentable("feed time base \(timeBase.num)/\(timeBase.den)")
        }
        self.preflight = preflight; self.acceptedIdentity = acc; self.identity = id
        self.contract = contract; self.feedTimeBase = timeBase; self.source = source
    }

    // MARK: prepare-to-run

    /// The prepare-to-run transition: claim the single attempt atomically (refusing after release/interrupt),
    /// request ONE strictly-newer epoch, consume the barrier's VERIFIED ExportPreparedRun for exactly it, re-check
    /// the capture AND the live envelope epoch, then freeze the plan. The invalidation serial is re-checked after
    /// every blocking seam return; ANY failure calls source.cancel() (attempt-scoped abandon) and invalidates.
    @discardableResult
    public func prepare() throws -> ExportPreparedRun {
        lock.lock()
        guard !prepareClaimed, case .idle = state, !releasedFlag, !interruptedFlag else {
            let st = state; let rel = releasedFlag; let int = interruptedFlag; lock.unlock()
            throw PhotonExportProducerError.wrongState("prepare from \(st)\(rel ? " released" : "")\(int ? " interrupted" : "")")
        }
        prepareClaimed = true
        let startSerial = serial
        lock.unlock()
        do {
            let requested = try borrowed { try source.requestExportEpoch(runId: runId) }
            try checkSerial(startSerial)
            // Reset epochs are > 0 and strictly increasing (controller contract, witnessed here; the box's floor is
            // the authority): with a capture-start epoch the minted one must be strictly newer; pre-export (nil) any
            // positive epoch qualifies, 0 never does.
            let floor = preflight.exportEpoch ?? 0
            guard requested > floor else {
                throw PhotonExportProducerError.epochNotStrictlyNewer(requested: requested, captureEpoch: floor)
            }
            guard requested <= Self.wireSafeIntegerMax else {
                throw PhotonExportProducerError.epochExceedsSafeInteger(requested)
            }
            lock.lock(); if case .idle = state { state = .preparing(requestedEpoch: requested) }; lock.unlock()
            // The single binding truth: the barrier's verified ExportPreparedRun for this attempt.
            let binding = try borrowed { try source.confirmExportReady(runId: runId, exportEpoch: requested) }
            try checkSerial(startSerial)
            guard binding.run.exportEpoch == requested else {
                throw PhotonExportProducerError.readyEpochMismatch(requested: requested, confirmed: binding.run.exportEpoch ?? 0)
            }
            guard let e = binding.run.exportEpoch, e <= Self.wireSafeIntegerMax else {
                throw PhotonExportProducerError.epochExceedsSafeInteger(binding.run.exportEpoch ?? -1)
            }
            // Full shared binding validation: the capture leg must be exactly the preflight's context (C(E0)).
            guard binding.capture == preflightContext, binding.run.identity == acceptedIdentity,
                  binding.run.runId == runId, binding.run.lookPinSha256 == preflight.look.pinSha256 else {
                throw PhotonExportProducerError.captureChangedDuringPrepare("run binding capture leg")
            }
            let now = try borrowed { try source.currentCapture() }
            try checkSerial(startSerial)
            try Self.assertCaptureUnchanged(preflight, now)
            // After confirm(E1) the scripts' REAL envelope epoch must be exactly E1: a silent E2 — or an envelope
            // that cannot carry the epoch (nil) — invalidates. Never stamped from the box.
            guard now.exportEpoch == requested else {
                throw PhotonExportProducerError.captureChangedDuringPrepare("export epoch advanced during prepare")
            }
            let p = try borrowed { try source.framePlan(under: binding) }
            try checkSerial(startSerial)
            lock.lock()
            guard serial == startSerial, case .preparing = state else {
                let st = state; lock.unlock()
                if case .invalidated(let r) = st { throw PhotonExportProducerError.runInvalidated(r) }
                throw PhotonExportProducerError.runInvalidated("invalidated during prepare (\(st))")
            }
            self.plan = p; state = .bound(binding)
            lock.unlock()
            return binding
        } catch {
            // BUILD's note: every prepare failure path cancels — the adapter abandons ONLY this attempt's epoch.
            source.cancel()
            lock.lock()
            if case .invalidated = state {} else { state = .invalidated(reason: "prepare failed: \(error)") }
            lock.unlock()
            throw error
        }
    }

    /// One owned blocking source call: counted before, uncounted after, so a borrowed source blocks teardown.
    private func borrowed<T>(_ call: () throws -> T) rethrows -> T {
        lock.lock(); outstandingSourceCalls += 1; lock.unlock()
        defer { lock.lock(); outstandingSourceCalls -= 1; lock.unlock() }
        return try call()
    }

    /// The serial guard after every blocking seam return: an invalidation/release/interrupt during the call is
    /// terminal for the attempt. The current state is never overwritten afterwards.
    private func checkSerial(_ start: UInt64) throws {
        lock.lock(); defer { lock.unlock() }
        guard serial == start else {
            if case .invalidated(let r) = state { throw PhotonExportProducerError.runInvalidated(r) }
            throw PhotonExportProducerError.runInvalidated("invalidated during a blocking call")
        }
    }

    /// The prepare-time change check: source file, look pin, raster, accepted identity and run id must be the
    /// preflight's. Within-run load_gen moves are deliberately NOT staleness (same rule as the run context).
    private static func assertCaptureUnchanged(_ a: ExportLookCapture, _ b: ExportLookCapture) throws {
        guard b.producerRunVerified, b.acceptedIdentity != nil else {
            throw PhotonExportProducerError.captureChangedDuringPrepare("producer run no longer verified")
        }
        guard b.mediaPath == a.mediaPath else { throw PhotonExportProducerError.captureChangedDuringPrepare("media path") }
        guard b.look.pinSha256 == a.look.pinSha256 else { throw PhotonExportProducerError.captureChangedDuringPrepare("look pin") }
        guard b.raster == a.raster else { throw PhotonExportProducerError.captureChangedDuringPrepare("raster") }
        guard b.acceptedIdentity == a.acceptedIdentity else { throw PhotonExportProducerError.captureChangedDuringPrepare("accepted identity") }
        guard b.sourceIdentity == a.sourceIdentity else { throw PhotonExportProducerError.captureChangedDuringPrepare("source file identity") }
        guard b.loadReceipt.runId == a.loadReceipt.runId else { throw PhotonExportProducerError.captureChangedDuringPrepare("scripts run id") }
    }

    /// The controller's invalidation events: any reset/restart/load/unload kills the attempt or the binding.
    public func noteProducerEvent(_ event: PhotonExportProducerEvent) {
        lock.lock(); serial &+= 1; state = .invalidated(reason: "producer event: \(event)"); lock.unlock()
    }

    public var currentState: State { lock.lock(); defer { lock.unlock() }; return state }

    // MARK: ExportRGBA64FrameFeed

    public var timeBase: ExportTimeBase { feedTimeBase }
    public var sourceIdentity: ExportSourceIdentity { identity }
    /// The frame plan's count once bound; 0 before (the pipeline refuses a non-positive count, and the intended
    /// order is prepare() first, then pipeline construction freezes the bound contract).
    public var expectedFrameCount: Int64 { lock.lock(); defer { lock.unlock() }; return Int64(plan.count) }
    /// nil until the binding forms — and nil again after release/interrupt/invalidation: the feed cannot name its
    /// run in either case (pipeline construction refuses a nil run context).
    public var runContext: ExportProducerRunContext? {
        lock.lock(); defer { lock.unlock() }
        guard case .bound(let b) = state, !releasedFlag, !interruptedFlag else { return nil }
        return b.run
    }

    /// Terminal, idempotent, non-blocking release REQUEST: cancels the attempt and forwards teardown to the source
    /// so real work (staging buffers, GPU borrows) starts now; completion is reported through releasePending, never
    /// assumed. After release the producer names no run.
    public func release() {
        lock.lock()
        guard !releasedFlag else { lock.unlock(); return }
        releasedFlag = true; serial &+= 1
        if case .invalidated = state {} else { state = .invalidated(reason: "released") }
        lock.unlock()
        source.cancel()
        source.noteFeedReleased()
    }
    /// Outstanding owned source calls (including a BLOCKED acquire or prepare leg) plus the source's own borrows.
    public var releasePending: Bool {
        lock.lock(); let n = outstandingSourceCalls; lock.unlock()
        return n > 0 || source.releasePending
    }
    public func interrupt() {
        lock.lock()
        interruptedFlag = true; serial &+= 1
        if case .invalidated = state {} else { state = .invalidated(reason: "interrupted") }
        lock.unlock()
        source.cancel()   // wake a pending confirm immediately; the blocked prepare/frames path then refuses
    }
    private var isInterrupted: Bool { lock.lock(); defer { lock.unlock() }; return interruptedFlag }
    private var isReleased: Bool { lock.lock(); defer { lock.unlock() }; return releasedFlag }

    /// SINGLE-RUN admission: entered at most once, ever. The deliver callback may encode and throw, so exactly-once
    /// cannot be claimed across retries; within this one run each frame is delivered at most once, ordinals
    /// contiguous from 0, assigned at delivery. A retry is a new producer under a new binding.
    public func frames(job: ExportJob, deliver: (ExportRGBA64Frame) throws -> Void) throws {
        if isInterrupted { throw ExportPipelineError.stopped }
        lock.lock()
        guard !framesClaimed else { lock.unlock(); throw PhotonExportProducerError.wrongState("frames is single-run: already admitted") }
        framesClaimed = true
        let st = state; let pl = plan; lock.unlock()
        guard case .bound(let binding) = st else {
            if case .invalidated(let r) = st { throw PhotonExportProducerError.runInvalidated(r) }
            throw PhotonExportProducerError.wrongState("frames without a formed binding (\(st))")
        }
        guard !isReleased else { throw PhotonExportProducerError.wrongState("frames after release") }
        var delivered: Int64 = 0
        for (ordinal, entry) in pl.enumerated() {
            if isInterrupted { throw ExportPipelineError.stopped }
            if isReleased { throw PhotonExportProducerError.wrongState("released during frames") }
            // Count the acquisition attempt BEFORE the (possibly blocking) seam call: a blocked acquire is already
            // outstanding, so releasePending never lies while a borrow is in flight.
            var lease: PhotonExportLeasedFrame? = nil
            do {
                lease = try borrowed { try source.acquirePlannedFrame(entry, at: ordinal, under: binding) }
            } catch {
                throw error
            }
            guard let acquired = lease else {
                throw PhotonExportProducerError.frameMissing(ordinal: ordinal, ptsNum: entry.ptsNum, ptsDen: entry.ptsDen)
            }
            // The HELD lease is an outstanding borrow for as long as the encoder borrows the payload: counted now,
            // uncounted only after the close-once return below. releasePending stays true through the delivery.
            lock.lock(); outstandingSourceCalls += 1; lock.unlock()
            // The lease is returned through the source's close-once hook on EVERY path below.
            defer {
                source.releaseLease(acquired)
                lock.lock(); outstandingSourceCalls -= 1; lock.unlock()
            }
            try validate(acquired, for: entry, under: binding, raster: job.raster)
            // Re-check after the blocking acquire and before delivery: a release, interrupt or invalidation landing
            // meanwhile kills the run before this frame goes out.
            if isReleased { throw PhotonExportProducerError.wrongState("released during acquire") }
            if isInterrupted { throw ExportPipelineError.stopped }
            if case .invalidated(let r) = currentState { throw PhotonExportProducerError.runInvalidated(r) }
            // Per-frame admission witness: the owner's LIVE run token must still be the bound run. NOT atomic against
            // an event after this read — publication stays fenced at commit; see the file header.
            guard source.currentRunContext() == binding.run else {
                throw PhotonExportProducerError.runInvalidated("the owner's live run token moved")
            }
            let pts = try Self.ticks(num: entry.ptsNum, den: entry.ptsDen, tb: feedTimeBase, what: "pts")
            var dur: Int64? = nil
            if let dn = entry.durationNum, let dd = entry.durationDen {
                dur = try Self.ticks(num: dn, den: dd, tb: feedTimeBase, what: "duration")
            }
            // The export ordinal is the count of deliveries so far in THIS run: assigned at delivery. Single-run
            // admission is what makes this honest; no cross-retry claim is made.
            let frame = ExportRGBA64Frame(data: acquired.payload, stride: acquired.receipt.stride,
                                          width: acquired.receipt.width, height: acquired.receipt.height,
                                          pts: pts, duration: dur, colorTuple: contract.exportColorTuple, ordinal: delivered)
            try deliver(frame)
            delivered += 1
        }
    }

    /// Receipt binding: the lease must be exactly the frame the present receipt bound for this plan entry (the lease
    /// source enforced that identity binding; the plan is pts-only, option b), of the bound run, with an intact payload
    /// of at least the padded span, the planned raster, and the per-frame evidence the contract demands. Everything
    /// else is a typed refusal.
    private func validate(_ lease: PhotonExportLeasedFrame, for entry: ExportPtsPlanEntry,
                          under binding: ExportPreparedRun, raster: (w: Int, h: Int)) throws {
        let r = lease.receipt
        guard r.runID == binding.run.runId, r.exportEpoch == binding.run.exportEpoch else {
            throw PhotonExportProducerError.receiptBindingMismatch("receipt run legs differ from the binding")
        }
        // COLOUR's narrow provenance comparison (Picture/ExportReceiptConsumption.swift): the receipt's typed
        // provenance legs against this plan entry's RECORDED original rational PTS - exact leg equality, never
        // re-derived across timebases. nil means this narrow comparison passed, not that other legs qualified.
        if let refusal = ExportReceiptConsumption.provenanceMatchesPlan(receipt: r, plan: entry) {
            throw PhotonExportProducerError.receiptBindingMismatch("receipt provenance does not bind to the plan (\(refusal))")
        }
        guard r.width == raster.w, r.height == raster.h else {
            throw PhotonExportProducerError.receiptBindingMismatch("readback raster \(r.width)x\(r.height) vs planned \(raster.w)x\(raster.h)")
        }
        guard let span = contract.payloadSpan(width: r.width, height: r.height, stride: r.stride),
              lease.payload.count >= span else {
            throw PhotonExportProducerError.receiptBindingMismatch("payload \(lease.payload.count) B is short of the padded span for \(r.width)x\(r.height)@\(r.stride)")
        }
        var h = SHA256Core(); h.update(lease.payload)
        guard h.finishHex() == r.sha256 else {
            throw PhotonExportProducerError.receiptBindingMismatch("payload sha256 differs from the receipt")
        }
        guard r.contract == contract else {
            throw PhotonExportProducerError.receiptBindingMismatch("readback contract differs from the qualified one")
        }
        if let x = contract.admits(compositedOverlay: r.compositedOverlay) { throw PhotonExportProducerError.readbackRefused(x) }
        if let x = contract.admits(alpha: r.alphaEvidence) { throw PhotonExportProducerError.readbackRefused(x) }
    }

    /// Exact rational seconds -> feed-time-base ticks: ticks = num/den * tb.den/tb.num, cross-reduced by gcd,
    /// overflow-checked, refusing any remainder. A time that does not land on the grid is never rounded onto it.
    static func ticks(num: Int64, den: Int64, tb: ExportTimeBase, what: String) throws -> Int64 {
        guard den > 0 else { throw PhotonExportProducerError.timingNotRepresentable("\(what): denominator \(den)") }
        func gcd(_ a: Int64, _ b: Int64) -> Int64 { var x = a == .min ? a : abs(a), y = b == .min ? b : abs(b); while y != 0 { (x, y) = (y, x % y) }; return x == 0 ? 1 : x }
        let g1 = gcd(num, den); let n1 = num / g1, d1 = den / g1
        let tbd = Int64(tb.den), tbn = Int64(tb.num)
        let g2 = gcd(tbd, d1); let tbd2 = tbd / g2, d2 = d1 / g2
        let g3 = gcd(n1, tbn); let n2 = n1 / g3, tbn2 = tbn / g3
        let (num2, o1) = n2.multipliedReportingOverflow(by: tbd2)
        let (den2, o2) = d2.multipliedReportingOverflow(by: tbn2)
        guard !o1, !o2, den2 > 0, num2 % den2 == 0 else {
            throw PhotonExportProducerError.timingNotRepresentable("\(what): \(num)/\(den) s is not exact in \(tb.num)/\(tb.den)")
        }
        return num2 / den2
    }
}
