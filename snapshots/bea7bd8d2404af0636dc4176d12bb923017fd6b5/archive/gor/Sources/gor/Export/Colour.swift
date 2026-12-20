// Export/Colour.swift
// Export station (199eh, 199ek). Pure move by concept from: ExportProfile.swift, ExportColour.swift, PosixExportFileSystem.swift, ColorPlan.swift, ColourVocabulary.swift, PhotonLookCapture.swift, PhotonLookEnvelope.swift, PhotonLookSnapshot.swift, RendererHandoffBinding.swift.
// Bodies unchanged; one // MARK: - per origin file. Only `import` lines were hoisted and deduplicated.

import Foundation
import GorAVCore

// MARK: - ExportProfile.swift
// Platform/ExportProfile.swift
// Shared export option values (codec, quality, resolution, profile) with validated decoding and a stable schema.
// Uses: none
// Engine: none

public enum ExportCodec: String, Codable, CaseIterable {
    case x265, x264
}

public enum ExportResolution: String, Codable, CaseIterable {
    case source, p480, p720, p1080, p1440, p2160

    /// Bounding box the output must fit inside (nil for source).
    public var box: (w: Int, h: Int)? {
        switch self {
        case .source: return nil
        case .p480: return (854, 480)
        case .p720: return (1280, 720)
        case .p1080: return (1920, 1080)
        case .p1440: return (2560, 1440)
        case .p2160: return (3840, 2160)
        }
    }
    public var nameTag: String? {
        switch self {
        case .source: return nil
        case .p480: return "480p"
        case .p720: return "720p"
        case .p1080: return "1080p"
        case .p1440: return "1440p"
        case .p2160: return "2160p"
        }
    }
}

/// Schema: {"kind":"gor"} or {"kind":"crf","crf":N} with N in allowedCRF. Anything else fails to decode.
public enum ExportQuality: Codable, Equatable {
    case gor
    case crf(Int)
    /// 0 is lossless in x264 and x265 (no rate control: the encoder spends bits until the picture is exact), so it is a
    /// first-class choice, not an out-of-range value. Everything between 0 and 12 is still refused.
    public static let allowedCRF: [Int] = [0, 12, 14, 16, 18, 20, 22]
    public static let maxCRF = 22
    public var isValid: Bool {
        if case .crf(let c) = self { return ExportQuality.allowedCRF.contains(c) }
        return true
    }

    private enum Key: String, CodingKey { case kind, crf }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Key.self)
        switch try c.decode(String.self, forKey: .kind) {
        case "gor":
            guard !c.contains(.crf) else { throw Self.bad(decoder, "gor quality takes no crf") }
            self = .gor
        case "crf":
            let v = try c.decode(Int.self, forKey: .crf)
            guard Self.allowedCRF.contains(v) else { throw Self.bad(decoder, "crf \(v) not allowed") }
            self = .crf(v)
        default:
            throw Self.bad(decoder, "unknown quality kind")
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Key.self)
        switch self {
        case .gor:
            try c.encode("gor", forKey: .kind)
        case .crf(let v):
            guard Self.allowedCRF.contains(v) else {
                throw EncodingError.invalidValue(v, .init(codingPath: encoder.codingPath, debugDescription: "crf \(v) not allowed"))
            }
            try c.encode("crf", forKey: .kind)
            try c.encode(v, forKey: .crf)
        }
    }

    private static func bad(_ d: Decoder, _ m: String) -> DecodingError {
        .dataCorrupted(.init(codingPath: d.codingPath, debugDescription: m))
    }
}

/// Schema: {"codec":"x265|x264","quality":{...},"resolution":"source|p480|p720|p1080|p1440|p2160"}. All keys required.
public struct ExportProfile: Codable, Equatable {
    public var codec: ExportCodec
    public var quality: ExportQuality
    public var resolution: ExportResolution
    /// Encoder search effort. A profile stored before the fast path existed has no value here and decodes as `.archive`,
    /// which is the preset this build has always used, so nothing about an older profile changes.
    public var speed: ExportSpeed = .archive
    public init(codec: ExportCodec = .x265, quality: ExportQuality = .crf(18), resolution: ExportResolution = .source, speed: ExportSpeed = .archive) {   // 199el item 2: default quality is CRF 18 until a calibration runner exists
        self.codec = codec; self.quality = quality; self.resolution = resolution; self.speed = speed
    }
    private enum Key: String, CodingKey { case codec, quality, resolution, speed }
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Key.self)
        codec = try c.decode(ExportCodec.self, forKey: .codec)
        quality = try c.decode(ExportQuality.self, forKey: .quality)
        resolution = try c.decode(ExportResolution.self, forKey: .resolution)
        speed = try c.decodeIfPresent(ExportSpeed.self, forKey: .speed) ?? .archive
    }
}

extension ExportProfile {
    /// The encoder this profile actually names on the command line, which is also the name the provider looks up:
    /// hevc_videotoolbox on the hardware row, libx265/libx264 otherwise. `.x265` on the hardware row is the internal
    /// mapping that carries the pixel format and the mux rules, never the encoder's name.
    public var encoderName: String { speed.isHardware ? "hevc_videotoolbox" : "lib" + codec.rawValue }
}

/// Encoder search effort (owner order 2026-12-19 03:42: a fast path on the existing presets; on that path file size does
/// not matter, wall time is the only measure, and the menu item applies its own encoder settings).
///
/// One owner: the row is chosen in the menu, stored under `ExportSettings.speedKey`, and consumed in exactly one place,
/// `ExportEncoderArgs.build`. Nothing else in the pipeline branches on it, so the panel, the progress model, the mux plan
/// and the verify pass all follow the same route whatever row is picked.
public enum ExportSpeed: String, Codable, CaseIterable, Equatable {
    case archive       // slow + tune grain: the preset every export has used so far
    case medium
    case fast
    case preview       // veryfast + tune grain: for looking at a cut, not for keeping
    case videotoolbox  // hardware HEVC: the fast path, wall time is the measure, size is not a goal

    /// True when this row encodes with the hardware encoder instead of libx265. The argument builder, the config
    /// translator, ExportOpenGuard and the C bridge all read this one flag; nothing else knows about the encoder.
    public var isHardware: Bool { self == .videotoolbox }

    /// The hardware quality knob (hevc_videotoolbox q:v, 1...100, higher is better). A preview figure: high enough that
    /// the picture holds up, low enough that the encoder is never the wait.
    public static let hardwareQuality = 65

    /// The libav preset name. Unused for `.videotoolbox`: a hardware encoder has no preset option.
    public var preset: String {
        switch self {
        case .archive, .videotoolbox: return "slow"
        case .medium: return "medium"
        case .fast: return "fast"
        case .preview: return "veryfast"
        }
    }
}

// MARK: - ExportColour.swift
// Picture/ExportColour.swift: merged with ExportExpectedLegsConsumer.swift (pure move)


// MARK: - ExportColour
// Picture/ExportColour.swift
// Uses: ExportSource, PhotonLookSnapshot, RendererHandoffBinding, ColorPlan, EncodeModel (TransferKind, MasterDisplay, PhotonLook, RenderIdentity)
// Engine: none
// Merged (199ee, pure concatenation, bodies unchanged) from: ExportColorWiring.swift, ExportColourEvidence.swift. 199el item 2 removed ExportRenderReceiptEvidence.swift (the E0 receipt route's plan-time derive: no producer ever fired it).

// MARK: - ExportColorWiring.swift
// Picture/ExportColorWiring.swift
// Consumer wiring for ColorPlan: derives the probed signal metadata from ExportSource and the render handoff from the validated PhotonLookSnapshot plus the render stage's runtime statement, binds them, and plans the colour policy.
// Uses: ExportSource, PhotonLookSnapshot, RendererHandoffBinding, ColorPlan, EncodeModel (TransferKind, MasterDisplay, PhotonLook, RenderIdentity)
// Engine: none

/// The render stage's runtime statement at export time. PhotonLookSnapshot carries the frozen
/// look; it does NOT carry how the frames were actually rendered, so the render stage states
/// these at the call site. The wiring never invents them.
public struct RenderStatement: Equatable {
    public var renderPath: RenderPath
    /// Explicit transfer intent of the render. Nil = the render stage makes no statement.
    public var transferIntent: TransferKind?
    public var framesBakedAsSeen: Bool
    public var colorPreservationValidated: Bool
    public var pixelsModifiedByLook: Bool
    public var gamutRemappedByLook: Bool

    public init(renderPath: RenderPath, transferIntent: TransferKind?, framesBakedAsSeen: Bool,
                colorPreservationValidated: Bool, pixelsModifiedByLook: Bool, gamutRemappedByLook: Bool = false) {
        self.renderPath = renderPath; self.transferIntent = transferIntent
        self.framesBakedAsSeen = framesBakedAsSeen
        self.colorPreservationValidated = colorPreservationValidated
        self.pixelsModifiedByLook = pixelsModifiedByLook
        self.gamutRemappedByLook = gamutRemappedByLook
    }
}

public enum ExportColorWiring {
    /// Vocabulary adapters between the Picture probe types and BUILD's EncodeModel types.
    /// Mechanical 1:1 mappings; nothing is inferred and nothing is defaulted here.
    public static func transfer(_ t: ExportTransfer) -> TransferKind {
        switch t { case .sdr: return .sdr; case .pq: return .pq; case .hlg: return .hlg }
    }
    public static func masterDisplay(_ md: ExportMasterDisplay) -> MasterDisplay {
        MasterDisplay(gx: md.gx, gy: md.gy, bx: md.bx, by: md.by, rx: md.rx, ry: md.ry,
                      wpx: md.wpx, wpy: md.wpy, lumaMax: md.lumaMax, lumaMin: md.lumaMin)
    }
    public static func look(_ s: PhotonLookSnapshot) throws -> PhotonLook {
        try PhotonLook(scripts: s.scripts, properties: s.properties,
                       renderIdentity: RenderIdentity(mpvBuild: s.renderIdentity.mpvBuild,
                                                      providerLockSHA256: s.renderIdentity.providerLockSHA256,
                                                      scriptHashes: s.renderIdentity.scriptHashes))
    }

    /// Every transfer name mpv can hold in `target-trc`. A name outside this set is refused: an intent we cannot read is not
    /// the same thing as no intent, and dropping it silently would relabel the export.
    public static let mpvTransferNames: Set<String> = ["bt.709", "bt709", "bt.1886", "srgb", "linear",
                                                       "gamma1.8", "gamma2.0", "gamma2.2", "gamma2.4", "gamma2.6", "gamma2.8",
                                                       "smpte2084", "pq", "arib-std-b67", "hlg", "bt.2020"]
    /// The names this render path carries today, and every one of them passes unchanged: srgb, linear, the gamma family, bt.2020,
    /// pq and hlg plan exactly as they did before this check existed. Their statement still says BT.709 display-referred, which is
    /// a known wrong label owned by the map card (primaries + transfer), not a new one introduced here. Narrow this set only
    /// together with that card: a name taken out of it is refused with .renderIntentNotMapped instead of passing.
    public static let carriedTodayTransferNames: Set<String> = mpvTransferNames

    public static func renderIntentRefusal(_ text: String) -> ColorRefusal? {
        let t = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if t.isEmpty || t == "auto" { return nil }                       // mpv's unset value: the render makes no statement
        guard mpvTransferNames.contains(t) else { return .renderIntentNotInTable(intent: text) }
        guard carriedTodayTransferNames.contains(t) else { return .renderIntentNotMapped(intent: text) }
        return nil
    }

    /// The probe metadata the current ExportSource vocabulary can actually state.
    /// KNOWN GAPS (refused downstream, never papered over):
    /// - ExportSource carries no primaries/matrix/range fields: they stay nil and the planner
    ///   refuses unknownSignalField unless a proven contract is supplied by the caller.
    /// - ExportSource.transfer is non-optional and defaults to SDR: an unreadable transfer is
    ///   indistinguishable from a real SDR probe. `transferIsProbed` is the caller's proof that
    ///   the value was actually read; false maps to nil (typed unknown), never to the default.
    /// - measuredMaxCLL/MaxFALL carry no measurement identity or coverage: they cannot become
    ///   MeasuredLightStatistics (that would fabricate an identity) and are not carried.
    /// Probe from the decoded read (mpv video-dec-params under the load-generation fence), never
    /// from ExportSource's bare fields: its transfer is a non-optional .sdr default and it has no
    /// primaries/matrix/range at all (G1/G2). An unread or unrecognised field is a typed unknown.
    public static func probe(from s: ExportSource, decoded: ExportDecodedSignal?,
                             contract: ProvenSignalContract? = nil) -> ProbedSignalMetadata {
        ProbedSignalMetadata(
            primaries: decoded?.primaries.flatMap(ExportColourEvidence.primaries),
            transfer: decoded?.sourceTag != nil ? { if case .kind(let k) = ExportColourEvidence.transferVerdict(sourceTag: decoded?.sourceTag, mpvTRC: decoded?.transfer) { return k }; return nil }() : decoded?.transfer.flatMap(ExportColourEvidence.transferKind),
            matrix: decoded?.matrix.flatMap(ExportColourEvidence.matrix),
            range: decoded?.range.flatMap(ExportColourEvidence.range),
            frameBitDepth: s.frameBitDepth,
            provenContract: contract,
            masteringDisplay: s.masterDisplay.map(masterDisplay),
            lightStatistics: nil,
            dynamicMetadata: DynamicMetadata(dolbyVision: nil, hdr10Plus: s.hasHDR10Plus))
    }

    /// The full consumer path: probe + render statement -> bound handoff -> colour plan.
    /// Refuses with the planner's typed refusals; nothing is caught or softened here.
    /// `measured` is the only accepted source of output light statistics (whole-output
    /// measurement with identity); ExportSource's fields never feed it (see probe gaps).
    public static func planColor(source: ExportSource, snapshot: PhotonLookSnapshot,
                                 render: RenderStatement, codec: Codec,
                                 decoded: ExportDecodedSignal?,
                                 contract: ProvenSignalContract? = nil,
                                 measured: MeasuredLightStatistics? = nil) throws -> ColorPlan {
        // The look's transfer intent is validated before anything is planned: a name mpv cannot hold refuses here, so a render
        // that stated an intent we cannot read never reaches the plan as if it had stated nothing. A name mpv holds but this path
        // no longer carries refuses with its own sentence. Carried names pass unchanged (see carriedTodayTransferNames).
        if let refusal = ExportColorWiring.renderIntentRefusal(snapshot.properties["target-trc"] ?? "") { throw refusal }
        // The encoder never sees the source's YUV: it gets mpv's rendered RGB frames, and mpv has already converted the source
        // (tagged, untagged "auto" or BT.601) into its BT.709 SDR target; the C layer writes only BT.709/BT.709/BT.709 limited.
        // On the display-referred SDR path that tuple is a property of the render, not a guess about the source. A caller's
        // contract still wins; BT.2020 or a PQ/HLG source tag never takes this branch, so HDR still refuses as before.
        let sdrRender = render.renderPath == .displayReferredSDR && render.transferIntent == .sdr
            && decoded.flatMap { $0.primaries }.flatMap(ExportColourEvidence.primaries) != .bt2020
            && !["smpte2084", "arib-std-b67"].contains(decoded?.sourceTag ?? "")
        let renderContract = contract ?? (sdrRender ? ProvenSignalContract(name: "display-referred SDR render (mpv RGB frames, BT.709 target)",
                                                                          primaries: .bt709, transfer: .sdr, matrix: .bt709, range: .limited) : nil)
        let probed = sdrRender ? decoded.map { ExportDecodedSignal(primaries: nil, transfer: $0.transfer, matrix: nil, range: nil, sourceTag: $0.sourceTag) } : decoded
        let p = probe(from: source, decoded: probed, contract: renderContract)
        let state = RenderHandoffState(
            look: try look(snapshot), sourceEpoch: "\(source.path)@\(source.mtimeNs)",
            renderPath: render.renderPath, transferIntent: render.transferIntent,
            framesBakedAsSeen: render.framesBakedAsSeen,
            colorPreservationValidated: render.colorPreservationValidated,
            pixelsModifiedByLook: render.pixelsModifiedByLook,
            gamutRemappedByLook: render.gamutRemappedByLook)
        let bound = try RendererHandoffBinding.bind(probe: p, render: state)
        return try ColorPlan.plan(
            codec: codec, frames: bound.frames, evidence: bound.evidence,
            contract: RenderContract(framesAlreadyToneMapped: true,
                                     encoderToneMappingRequested: false,
                                     requestedOutputSignal: nil),
            measured: measured)
    }
}

// MARK: - ExportColourEvidence.swift
// Picture/ExportColourEvidence.swift
// Probe evidence the adapter supplies for the colour plan, captured under the same
// load-generation fence as the look snapshot. The render-side fields (render path, frames-baked,
// look-pixel, gamut, validation) were removed by 199el item 2: no producer in this app ever
// supplied them. The render statement's producer is the export renderer (ExportMpvRenderProducer).
// Uses: ExportSnapshotAdapter
// Engine: none

public struct ExportDecodedSignal: Equatable {
    /// mpv video-dec-params colour fields as read for THIS load generation; nil = not read. Raw
    /// strings: mapping to the typed vocabulary happens in one place and an unrecognised value is
    /// a typed unknown, never a nearest match.
    public var primaries: String?
    public var transfer: String?
    public var matrix: String?
    public var range: String?
    /// ffprobe color_transfer of the source stream, verbatim. This tag decides the transfer; mpv's trc only has to agree.
    public var sourceTag: String?
    public init(primaries: String? = nil, transfer: String? = nil, matrix: String? = nil, range: String? = nil, sourceTag: String? = nil) {
        self.primaries = primaries; self.transfer = transfer; self.matrix = matrix; self.range = range; self.sourceTag = sourceTag
    }
}

extension ExportDecodedSignal {
    /// The four mpv property names of the decoded source colour probe, in a stable order so a
    /// batch query maps request_id -> key with no table drift.
    public static let videoDecParamsKeys = ["video-dec-params/primaries", "video-dec-params/trc",
                                            "video-dec-params/colormatrix", "video-dec-params/colorlevels"]

    /// Parses one mpv IPC batch reply (one JSON object per line, request_id = base + key index)
    /// into a keyed dict. Unsuccessful replies, unknown request ids, null and non-string or empty
    /// data are skipped: whatever is not positively read stays absent, never invented. A repeated
    /// reply for the same key with the SAME value is harmless; a repeated reply with a DIFFERENT
    /// value is a conflict: the key is dropped and stays dropped (never last-wins).
    public static func parseVideoDecParamsBatch(_ lines: [String], requestIDBase: Int) -> [String: String] {
        var values: [String: String] = [:]
        var conflicts: Set<String> = []
        for line in lines {
            guard let data = line.data(using: .utf8),
                  let reply = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  reply["error"] as? String == "success",
                  let id = reply["request_id"] as? Int,
                  (requestIDBase..<(requestIDBase + videoDecParamsKeys.count)).contains(id),
                  let v = reply["data"] as? String, !v.isEmpty else { continue }
            let key = videoDecParamsKeys[id - requestIDBase]
            if let existing = values[key], existing != v {
                values.removeValue(forKey: key); conflicts.insert(key)
                continue
            }
            if !conflicts.contains(key) { values[key] = v }
        }
        return values
    }

    /// True when at least one field was positively read. An all-nil signal is no probe result at
    /// all and must be reported as unavailable, not carried as an empty tuple.
    public var hasAnyField: Bool { primaries != nil || transfer != nil || matrix != nil || range != nil }

    /// Builds the signal from a parsed batch reply keyed by mpv property name. Missing keys stay
    /// nil (typed unknown); the raw strings are kept verbatim and mapped in one place only.
    public init(videoDecParams values: [String: String]) {
        self.init(primaries: values["video-dec-params/primaries"],
                  transfer: values["video-dec-params/trc"],
                  matrix: values["video-dec-params/colormatrix"],
                  range: values["video-dec-params/colorlevels"])
    }
}

/// The accepted-load envelope epoch a probe was taken under: the player's session and opening
/// counters of the accepted identity. Two epochs compare by equality; an unknown epoch is never
/// a match. (Mirrors the accepted identity's session/opening; the path is guarded separately.)
public struct ExportLoadEpoch: Equatable {
    public var session: String
    public var opening: UInt64
    public init(session: String, opening: UInt64) { self.session = session; self.opening = opening }
}

/// The owner-queue accepted-load state the colour probe fences on, carried as plain values so the
/// probe decision stays in the tested pure layer without the Player types. Mirrors
/// ExportOwnerSnapshot (Player/ExportWireObserver.swift): session, opening, path, the accepted
/// receipt's run id, and the connection epoch the owner bumps on every file-loaded, purge and
/// reconnect.
public struct ExportProbeFence: Equatable {
    public var session: String, opening: UInt64, path: String, connectionEpoch: UInt64, receiptRunId: String?
    public init(session: String, opening: UInt64, path: String, connectionEpoch: UInt64, receiptRunId: String?) {
        self.session = session; self.opening = opening; self.path = path
        self.connectionEpoch = connectionEpoch; self.receiptRunId = receiptRunId
    }
}

public struct ExportColourEvidence: Equatable {
    /// The decoded source signal read under the load-generation fence; nil = no probe this generation.
    public var decodedSignal: ExportDecodedSignal?
    /// The accepted-load epoch the evidence was captured under; nil = unknown, and unknown never matches.
    public var loadEpoch: ExportLoadEpoch?

    public init(decodedSignal: ExportDecodedSignal? = nil, loadEpoch: ExportLoadEpoch? = nil) {
        self.decodedSignal = decodedSignal
        self.loadEpoch = loadEpoch
    }

    /// Epoch binding for the live-evidence fence: this evidence counts only when its epoch exists
    /// and equals the look capture's accepted identity. Unknown on either side refuses; a box
    /// epoch is never stamped and never matched by default.
    public func epochBound(toSession session: String?, opening: UInt64?) -> Bool {
        guard let loadEpoch, let session, let opening else { return false }
        return loadEpoch.session == session && loadEpoch.opening == opening
    }

    /// mpv video-dec-params string -> typed transfer. Anything unrecognised is a typed unknown.
    public static func transferKind(_ s: String) -> TransferKind? {
        switch s {
        case "bt.709", "bt709": return .sdr
        case "smpte2084", "pq": return .pq
        case "arib-std-b67", "hlg": return .hlg
        default: return nil
        }
    }
    /// The transfer rule (one decision table, shared with BUILD2's qualify): the source tag (ffprobe color_transfer) decides.
    /// bt709 is accepted; mpv's trc (video-dec-params/trc) must be absent or bt.1886. mpv names its transfers in mp_csp_trc_names
    /// (video/csputils.c): there is bt.1886 and no bt.709, and avcol_trc_to_mp_csp_trc folds bt709, smpte170m, smpte240m and
    /// bt2020-10 into bt.1886, so bt.1886 alone proves nothing and never decides. Every other tag, HDR included, is refused with
    /// the tag shown; a missing, unknown or unspecified tag is refused.
    public enum TransferVerdict: Equatable { case kind(TransferKind), refused(String) }
    public static func transferVerdict(sourceTag: String?, mpvTRC: String?) -> TransferVerdict {
        let tag = sourceTag ?? ""
        // 199el item 2: a known HDR tag gets the one plain refusal line.
        if ["smpte2084", "pq", "arib-std-b67", "hlg", "bt2020-10", "bt2020-12", "bt2020"].contains(tag) { return .refused("HDR export is not built yet") }
        let untagged = tag.isEmpty || tag == "unknown" || tag == "unspecified"   // untagged SDR: mpv and every player read it as bt.1886; HDR (smpte2084, arib-std-b67) is always tagged and stays refused
        guard tag == "bt709" || (untagged && (mpvTRC == nil || mpvTRC == "" || mpvTRC == "bt.1886")) else {
            return .refused("source transfer refused: ffprobe color_transfer is \(tag.isEmpty ? "absent" : "\"" + tag + "\""), only \"bt709\" is accepted")
        }
        guard let m = mpvTRC, !m.isEmpty else { return .kind(.sdr) }
        return m == "bt.1886" ? .kind(.sdr) : .refused("source transfer refused: ffprobe color_transfer is \"bt709\" but mpv reads gamma \"\(m)\", not bt.1886")
    }
    public static func primaries(_ s: String) -> ColorPrimaries? {
        switch s {
        case "bt.709", "bt709": return .bt709
        case "bt.2020", "bt2020": return .bt2020
        default: return nil
        }
    }
    public static func matrix(_ s: String) -> ColorMatrix? {
        switch s {
        case "bt.709", "bt709": return .bt709
        case "bt.2020nc", "bt.2020-ncl", "bt2020nc": return .bt2020nc
        default: return nil
        }
    }
    public static func range(_ s: String) -> VideoSignalRange? {
        switch s {
        case "limited", "tv", "mpeg": return .limited
        case "full", "pc", "jpeg": return .full
        default: return nil
        }
    }
}

extension ExportColourEvidence {
    /// Owner-snapshot probe decision: the decoded read counts only when one and the same accepted
    /// load spans the whole batch - both snapshots present and equal on session, opening, path,
    /// connection epoch and a non-nil receipt run id - the probed path is the requested one, and
    /// the parsed tuple has at least one positively read field. A load, a reconnect or a same-path
    /// reopen during the query drops the read, as does a missing or mismatched receipt run id:
    /// (nil, nil), never a stale value. The epoch is the BEFORE snapshot's session/opening, bound
    /// only on equality. The App conformer calls exactly this; there is no second decision path.
    /// Scope: equality is a host identity fence - the owner state observed no change during the
    /// call. It is not a globally atomic mpv transaction, not proof that every mpv event was
    /// drained or that no transition is pending, and never producer-settlement or opened-file
    /// proof; the existing gates keep refusing Start.
    public static func ownerSnapshotProbeDecision(signal: ExportDecodedSignal, before: ExportProbeFence?, after: ExportProbeFence?, requestedPath: String) -> (signal: ExportDecodedSignal?, epoch: ExportLoadEpoch?) {
        guard let before, let after, before == after, before.path == requestedPath,
              before.receiptRunId != nil, signal.hasAnyField else { return (nil, nil) }
        return (signal, ExportLoadEpoch(session: before.session, opening: before.opening))
    }
}

/// The epoch legs of one same-job renderer receipt, carried as plain values so the binding
/// decision stays in the tested pure layer without the Player types. Every leg is required:
/// a receipt that cannot name its run, its accepted load, the look it applied, the raster it
/// rendered at and the renderer epoch it reports is not evidence input at all.
public struct ExportRendererEpochLegs: Equatable {
    /// The producer run the receipt belongs to (the job leg): the scripts' run id.
    public var runId: String
    /// The accepted load the render ran under (the load leg): session, opening and path.
    public var session: String
    public var opening: UInt64
    public var path: String
    /// The connection epoch the render stream lived on (the reconnect leg): a reconnect is a
    /// different renderer stream even when the path is unchanged.
    public var connectionEpoch: UInt64
    /// The look the renderer states it applied (the look pin leg).
    public var lookPinSha256: String
    /// The raster the frames were rendered at, [width, height] (the raster leg).
    public var raster: [Int]
    /// The renderer's per-run epoch the receipt reports (the renderer epoch leg).
    public var rendererEpoch: Int64
    public init(runId: String, session: String, opening: UInt64, path: String,
                connectionEpoch: UInt64, lookPinSha256: String, raster: [Int], rendererEpoch: Int64) {
        self.runId = runId; self.session = session; self.opening = opening; self.path = path
        self.connectionEpoch = connectionEpoch; self.lookPinSha256 = lookPinSha256
        self.raster = raster; self.rendererEpoch = rendererEpoch
    }
}

extension ExportColourEvidence {
    /// Accepted-load / renderer epoch binding for renderer-sourced evidence. The epoch the
    /// evidence may carry is the ACCEPTED LOAD's session/opening, and only when the receipt is
    /// one and the same job end to end: the receipt's run id equals the run context's and is
    /// well-formed, and the owner's accepted receipt names the same run (job leg); the
    /// receipt's session/opening/path equal the run context's accepted identity and the owner
    /// still reports that same load (load leg); the receipt's connection epoch is the owner's
    /// current one (reconnect leg); the receipt's look pin is well-formed and equals the run
    /// context's captured look pin (look pin leg); the receipt's raster is the raster the job
    /// committed to (raster leg); and the renderer epoch is a valid positive safe integer equal
    /// to the run context's export epoch, so any reset or advance invalidates the receipt by
    /// plain inequality (renderer epoch leg). Any nil or mismatch yields nil: typed unknown,
    /// never a stamped epoch, so the preflight keeps listing the evidence missing and refusing
    /// Start. This vouches ONLY the epoch: it stamps no render-path, frames-baked or validation
    /// field of the evidence, and it is a host identity fence, never producer-settlement or
    /// opened-file proof; the existing gates keep refusing Start.
    public static func rendererBoundEpoch(run: ExportProducerRunContext, owner: ExportProbeFence,
                                          receipt: ExportRendererEpochLegs,
                                          jobRaster: (w: Int, h: Int)) -> ExportLoadEpoch? {
        guard ExportRunValidation.validRunId(run.runId), receipt.runId == run.runId,
              let receiptRunId = owner.receiptRunId, receiptRunId == run.runId,
              receipt.session == run.identity.session, receipt.opening == run.identity.opening,
              receipt.path == run.identity.path,
              owner.session == run.identity.session, owner.opening == run.identity.opening,
              owner.path == run.identity.path,
              receipt.connectionEpoch == owner.connectionEpoch,
              ExportRunValidation.validPin(receipt.lookPinSha256),
              receipt.lookPinSha256 == run.lookPinSha256,
              receipt.raster == [jobRaster.w, jobRaster.h],
              jobRaster.w > 0, jobRaster.h > 0,
              ExportRunValidation.validEpoch(receipt.rendererEpoch),
              let exportEpoch = run.exportEpoch, exportEpoch == receipt.rendererEpoch
        else { return nil }
        return ExportLoadEpoch(session: run.identity.session, opening: run.identity.opening)
    }
}

/// The expected render state a probe must observe: a NEXT-MINT RESERVATION captured by the
/// renderer owner as ONE immutable value inside the freeze transaction (the same critical
/// section as the freeze) and bound to the probe request. It is the compare-and-consume
/// condition for the next mint, not a pre-minted snapshot being returned: the reserved
/// revision does not exist yet and is never presented as if it did. The expected minted
/// revision is exactly photonSnapshotRevision + 1 (checkedAdd; a counter overflow refuses,
/// never wraps). The consumer equates this expectation with the receipt's own actually-used
/// legs by exact equality - no >= anywhere; a mint between freeze and probe is observed as a
/// different value, never silently matched. The expected value is never copied from a receipt.
///
/// Two revision axes are carried separately and are never copied or converted into each other
/// (they may happen to hold equal integers; that is not semantic equality):
/// - the PHOTON SNAPSHOT MINT revision: the PhotonPresenterProducer snapshot counter at freeze
///   time, carried inside snapshotLegs (token + photon epoch + photon snapshot revision);
/// - the SURFACE revision: one leg of the source frame identity (session, generation,
///   sequence, surface revision), carried inside frameIdentity.
public struct ExportExpectedRenderLegs: Equatable {
    /// The renderer snapshot expectation: producer token, photon epoch and the photon snapshot
    /// mint revision observed at freeze time (the reservation base for the next mint).
    public var snapshotLegs: PhotonExportPhotonSnapshotLegs
    /// The source frame identity axis: session, generation, sequence and the surface revision
    /// the render used.
    public var frameIdentity: PhotonExportFrameIdentity
    /// The existing legs: run id, accepted load, connection epoch, look pin, raster and the
    /// renderer epoch at freeze time.
    public var legs: ExportRendererEpochLegs
    public init(snapshotLegs: PhotonExportPhotonSnapshotLegs,
                frameIdentity: PhotonExportFrameIdentity,
                legs: ExportRendererEpochLegs) {
        self.snapshotLegs = snapshotLegs; self.frameIdentity = frameIdentity; self.legs = legs
    }
    /// The photon snapshot mint revision axis, named explicitly so no consumer mistakes it for
    /// the surface revision.
    public var photonSnapshotRevision: UInt64 { snapshotLegs.revision }
    /// The surface revision axis, named explicitly so no consumer mistakes it for the photon
    /// snapshot mint revision.
    public var surfaceRevision: UInt64 { frameIdentity.surfaceRevision }
    /// The minted photon snapshot revision the consumer must observe from the next mint:
    /// exactly photonSnapshotRevision + 1. nil on counter overflow - a refusal, never a
    /// wrapped value.
    public var expectedMintedSnapshotRevision: UInt64? {
        let r = snapshotLegs.revision.addingReportingOverflow(1)
        return r.overflow ? nil : r.partialValue
    }
}

/// The fence verdict for carrying the frozen expectation into a probe observation. The
/// distinction is typed and never relabeled: a stale expectation stays stale.
public enum ExportExpectedLegsFence: Equatable {
    /// The owner still reports exactly the accepted load, connection and run the legs were
    /// frozen under: the expected value may ride the probe request, and the accepted-load
    /// epoch it vouches rides with it.
    case current(expected: ExportExpectedRenderLegs, epoch: ExportLoadEpoch)
    /// The owner moved between freeze and probe: a load, a reconnect or a run change. Typed
    /// stale, never relabeled as current; the probe must not run against the old expectation.
    case stale
    /// The fence itself cannot be read: typed unknown, fail-closed like today.
    case unknown
}

extension ExportColourEvidence {
    /// Carries the frozen expected legs into the probe observation under the same
    /// accepted-load/connection fence as the colour probe: .current only when the owner's
    /// snapshot names the same session, opening and path, the same connection epoch, and an
    /// accepted receipt of the same run; .stale when any of those moved between freeze and
    /// probe; .unknown when the fence cannot be read. The expected value is transported
    /// unchanged in both directions of the comparison: this function never edits, fills or
    /// re-derives a leg, and it performs no equality against any receipt - the consumer
    /// equates the freeze-captured expectation with the receipt's own reported legs. This is
    /// a host identity fence, never producer-settlement or opened-file proof.
    public static func carryExpectedLegs(_ expected: ExportExpectedRenderLegs,
                                         owner: ExportProbeFence?) -> ExportExpectedLegsFence {
        guard let owner else { return .unknown }
        let legs = expected.legs
        guard owner.session == legs.session, owner.opening == legs.opening,
              owner.path == legs.path, owner.connectionEpoch == legs.connectionEpoch,
              let receiptRunId = owner.receiptRunId, receiptRunId == legs.runId
        else { return .stale }
        return .current(expected: expected,
                        epoch: ExportLoadEpoch(session: legs.session, opening: legs.opening))
    }
}

// MARK: - ExportExpectedLegsConsumer
/// Consumer side of the next-mint reservation (ExportExpectedRenderLegs): the freeze-captured expectation is equated with the receipt's OWN reported legs by exact equality,
/// never >=, never copied from the receipt. Two revision axes are checked separately and never converted into each other: the Photon snapshot MINT revision
/// (expected = photonSnapshotRevision + 1, overflow refuses) and the SURFACE revision inside the source frame identity (and its provenance witness).
/// One expectation is consumable once: any second check of the same reservation is .replay. This is a renderer-state equality witness only: it is no seal/settlement proof,
/// does not make the epoch label anything but caller-claimed, and promotes nothing.
public final class ExportExpectedLegsConsumer {
    public enum Refusal: Equatable {
        case replay, overflow, snapshotUnknown
        case snapshotTokenOrEpochMismatch, photonSnapshotRevisionMismatch
        case frameIdentityMismatch, surfaceRevisionWitnessMismatch
        case runMismatch, rendererEpochMismatch
    }
    private struct Key: Hashable { let token: UUID; let epoch: UInt64; let revision: UInt64; let seq: UInt64; let run: String }
    private var consumed = Set<Key>()
    private let lock = NSLock()
    public init() {}

    public func consume(_ expected: ExportExpectedRenderLegs, receipt r: PhotonExportReadbackReceipt) -> Refusal? {
        let s = expected.snapshotLegs
        let k = Key(token: s.token, epoch: s.epoch, revision: s.revision, seq: expected.frameIdentity.sequence, run: expected.legs.runId)
        lock.lock(); let fresh = consumed.insert(k).inserted; lock.unlock()
        guard fresh else { return .replay }
        guard let minted = expected.expectedMintedSnapshotRevision else { return .overflow }
        guard let used = r.render.photonSnapshotLegs else { return .snapshotUnknown }
        guard used.token == s.token, used.epoch == s.epoch else { return .snapshotTokenOrEpochMismatch }
        guard used.revision == minted else { return .photonSnapshotRevisionMismatch }
        let id = expected.frameIdentity
        guard r.sessionID == id.sessionID, r.sessionGeneration == id.sessionGeneration, r.sequence == id.sequence, r.surfaceRevision == id.surfaceRevision
        else { return .frameIdentityMismatch }
        guard r.provenance.surfaceRevisionWitness == id.surfaceRevision else { return .surfaceRevisionWitnessMismatch }
        guard r.runID == expected.legs.runId else { return .runMismatch }
        guard let e = r.exportEpoch, e == expected.legs.rendererEpoch else { return .rendererEpochMismatch }
        return nil
    }
}

// MARK: - PosixExportFileSystem.swift
// Picture/PosixExportFileSystem.swift
// The real ExportFileSystem: exclusive create (O_EXCL|O_NOFOLLOW), pwrite at an offset, fstat size/identity on the retained descriptor, fsync, and a no-replace publish
// (link then unlink the partial; link never replaces). Needs nothing from the tree except the ExportFileSystem protocol it implements.
// Uses: ExportFileSystem, ExportPartialFile, ExportFileError
// Engine: none

public final class PosixExportPartialFile: ExportPartialFile {
    public let path: String
    private var fd: Int32
    private var closedSize: Int64?
    private var closedIdentity: (device: UInt64, inode: UInt64)?
    private var cleanup: String?
    private let lock = NSLock()

    init(path: String, fd: Int32) { self.path = path; self.fd = fd }

    private func fstatLocked() -> stat? {
        guard fd >= 0 else { return nil }
        var st = stat()
        return fstat(fd, &st) == 0 ? st : nil
    }

    public func write(_ bytes: Data, at offset: Int64) throws {
        lock.lock(); defer { lock.unlock() }
        guard fd >= 0 else { throw ExportFileError.failed("write on closed handle") }
        var written = 0
        try bytes.withUnsafeBytes { (raw: UnsafeRawBufferPointer) in
            while written < bytes.count {
                let n = pwrite(fd, raw.baseAddress! + written, bytes.count - written, off_t(offset + Int64(written)))
                if n < 0 {
                    if errno == EINTR { continue }
                    throw ExportFileError.shortWrite(written: written, detail: "pwrite errno \(errno)")
                }
                if n == 0 { throw ExportFileError.shortWrite(written: written, detail: "pwrite wrote 0 bytes") }
                written += n
            }
        }
    }

    public func size() -> Int64? {
        lock.lock(); defer { lock.unlock() }
        if let st = fstatLocked() { return Int64(st.st_size) }
        return closedSize
    }

    public func identity() -> (device: UInt64, inode: UInt64)? {
        lock.lock(); defer { lock.unlock() }
        if let st = fstatLocked() { return (UInt64(bitPattern: Int64(st.st_dev)), UInt64(st.st_ino)) }
        return closedIdentity
    }

    public func sync() throws {
        lock.lock(); defer { lock.unlock() }
        guard fd >= 0 else { throw ExportFileError.failed("sync on closed handle") }
        #if canImport(Darwin)
        if fcntl(fd, F_FULLFSYNC) == 0 { return }
        #endif
        if fsync(fd) != 0 { throw ExportFileError.failed("fsync errno \(errno)") }
    }

    public func pathNamesHandle() -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard let h = fstatLocked() else { return false }
        var p = stat()
        guard lstat(path, &p) == 0, (p.st_mode & S_IFMT) != S_IFLNK else { return false }
        return p.st_dev == h.st_dev && p.st_ino == h.st_ino
    }

    public var descriptor: Int32? { lock.lock(); defer { lock.unlock() }; return fd >= 0 ? fd : nil }
    public var cleanupNote: String? { lock.lock(); defer { lock.unlock() }; return cleanup }

    public func close() {
        lock.lock(); defer { lock.unlock() }
        guard fd >= 0 else { return }
        if let st = fstatLocked() { closedSize = Int64(st.st_size); closedIdentity = (UInt64(bitPattern: Int64(st.st_dev)), UInt64(st.st_ino)) }
        _ = closeFD(fd)
        fd = -1
    }

    fileprivate func noteCleanup(_ s: String) { lock.lock(); cleanup = s; lock.unlock() }
}

@inline(__always) private func closeFD(_ fd: Int32) -> Int32 { close(fd) }

public final class PosixExportFileSystem: ExportFileSystem {
    public init() {}

    public func exists(_ path: String) -> Bool {
        var st = stat()
        return lstat(path, &st) == 0
    }

    public func createExclusive(_ path: String) throws -> ExportPartialFile {
        let fd = open(path, O_RDWR | O_CREAT | O_EXCL | O_NOFOLLOW | O_CLOEXEC, 0o644)
        if fd < 0 {
            if errno == EEXIST { throw ExportFileError.exists(path) }
            throw ExportFileError.failed("open \(path) errno \(errno)")
        }
        return PosixExportPartialFile(path: path, fd: fd)
    }

    public func publish(_ file: ExportPartialFile, to: String) throws {
        guard let f = file as? PosixExportPartialFile else { throw ExportFileError.failed("publish: not a posix partial") }
        guard f.pathNamesHandle() else { throw ExportFileError.partialReplaced(f.path) }
        if exists(to) { throw ExportFileError.exists(to) }
        if link(f.path, to) != 0 {
            if errno == EEXIST { throw ExportFileError.exists(to) }
            throw ExportFileError.failed("link \(f.path) -> \(to) errno \(errno)")
        }
        // The final name now exists (our inode): from here on a failure is .afterPublish, never a clean failure.
        if unlink(f.path) != 0 { throw ExportFileError.afterPublish("published, partial unlink errno \(errno)") }
        let dir = (to as NSString).deletingLastPathComponent
        let dfd = open(dir.isEmpty ? "." : dir, O_RDONLY | O_CLOEXEC)
        if dfd >= 0 {
            let r = fsync(dfd); _ = close(dfd)
            if r != 0 { throw ExportFileError.afterPublish("published, directory fsync errno \(errno)") }
        }
    }
}

// MARK: - ColorPlan.swift

// MARK: - Signal vocabulary
// Codec, TransferKind and MasterDisplay are BUILD's contract (EncodeModel.swift) and are
// consumed, never redefined. This file adds only the vocabulary BUILD lacks: primaries,
// matrix, range, and the exact libav/x265 signal values.

public extension TransferKind {
    /// FFmpeg 7.1 `libavutil/pixfmt.h` (`AVColorTransferCharacteristic`).
    var libavTransferValue: Int {
        switch self {
        case .sdr: return 1   // AVCOL_TRC_BT709
        case .pq:  return 16  // AVCOL_TRC_SMPTE2084
        case .hlg: return 18  // AVCOL_TRC_ARIB_STD_B67
        }
    }
    /// x265 `--transfer` names (x265 readthedocs cli.rst).
    var x265TransferValue: String {
        switch self {
        case .sdr: return "bt709"
        case .pq:  return "smpte2084"
        case .hlg: return "arib-std-b67"
        }
    }
    var isHighDynamicRange: Bool { self != .sdr }
    var displayName: String {
        switch self {
        case .sdr: return "SDR (BT.709)"
        case .pq:  return "HDR10 (PQ)"
        case .hlg: return "HLG"
        }
    }
}

/// Color primaries. `libavValue` matches `AVColorPrimaries` in FFmpeg 7.1 `libavutil/pixfmt.h`.
public enum ColorPrimaries: String, Codable, Equatable {
    case bt709
    case bt2020

    public var libavValue: Int {
        switch self {
        case .bt709:  return 1  // AVCOL_PRI_BT709
        case .bt2020: return 9  // AVCOL_PRI_BT2020
        }
    }
    public var x265Value: String { rawValue }
}

/// YUV conversion matrix. `libavValue` matches `AVColorSpace` in FFmpeg 7.1 `libavutil/pixfmt.h`.
public enum ColorMatrix: String, Codable, Equatable {
    case bt709
    case bt2020nc

    public var libavValue: Int {
        switch self {
        case .bt709:    return 1  // AVCOL_SPC_BT709
        case .bt2020nc: return 9  // AVCOL_SPC_BT2020_NCL
        }
    }
    public var x265Value: String { rawValue }
}

/// Luma/chroma quantization range. `libavValue` matches `AVColorRange` in FFmpeg 7.1 `libavutil/pixfmt.h`.
public enum VideoSignalRange: String, Codable, Equatable {
    case limited
    case full

    public var libavValue: Int {
        switch self {
        case .limited: return 1  // AVCOL_RANGE_MPEG
        case .full:    return 2  // AVCOL_RANGE_JPEG
        }
    }
    public var x265Value: String { rawValue }
}

/// A fully resolved signal: the exact primaries, transfer, matrix and range the encoder must write.
/// The encoder signals these values; it never converts between them (conversion belongs to the render stage).
public struct ColorSignal: Equatable, Codable {
    public var primaries: ColorPrimaries
    public var transfer: TransferKind
    public var matrix: ColorMatrix
    public var range: VideoSignalRange

    public init(primaries: ColorPrimaries, transfer: TransferKind, matrix: ColorMatrix, range: VideoSignalRange) {
        self.primaries = primaries; self.transfer = transfer; self.matrix = matrix; self.range = range
    }

    public var isHighDynamicRange: Bool { transfer.isHighDynamicRange }

    /// Canonical combinations from the x265 `--video-signal-type-preset` table (cli.rst):
    /// BT709_YCC for SDR, BT2100_PQ_YCC and BT2100_HLG_YCC for HDR.
    public var isCanonicalCombination: Bool {
        switch transfer {
        case .sdr: return primaries == .bt709 && matrix == .bt709
        case .pq, .hlg: return primaries == .bt2020 && matrix == .bt2020nc
        }
    }

    public var x265Description: String {
        "\(primaries.x265Value)/\(transfer.x265TransferValue)/\(matrix.x265Value)/\(range.x265Value)"
    }
}

extension Codec {
    /// Pixel format and bit depth this color policy plans for (x264: 8-bit SDR only; x265: Main10 4:2:0).
    var colorPlanPixelFormat: String { self == .x265 ? "yuv420p10le" : "yuv420p" }
    var colorPlanBitDepth: Int { self == .x265 ? 10 : 8 }
}

/// A proven source/vendor signal contract: the ONLY allowed source of defaults when the probe
/// could not read primaries, transfer, matrix or range: no general documented defaults
/// exist for an as-seen export; missing fields are typed unknown and refuse.
public struct ProvenSignalContract: Equatable, Codable {
    /// Names the provenance (the vendor contract the values come from).
    public var name: String
    public var primaries: ColorPrimaries
    public var transfer: TransferKind
    public var matrix: ColorMatrix
    public var range: VideoSignalRange

    public init(name: String, primaries: ColorPrimaries, transfer: TransferKind, matrix: ColorMatrix, range: VideoSignalRange) {
        self.name = name; self.primaries = primaries; self.transfer = transfer
        self.matrix = matrix; self.range = range
    }

    /// Apple ProRes vendor metadata contract: BT.709 limited-range SDR signal.
    public static let appleProResBT709 = ProvenSignalContract(
        name: "Apple ProRes vendor metadata contract (BT.709 limited)",
        primaries: .bt709, transfer: .sdr, matrix: .bt709, range: .limited)
}

// MARK: - Static metadata evidence
// MasterDisplay itself is BUILD's type (EncodeModel.swift): SMPTE ST 2086 chromaticity in
// 0.00002 units, luminance in 0.0001 cd/m2 (x265 --master-display, cli.rst; serialized by
// libx265 handle_mdcv from AVMasteringDisplayMetadata rationals).

/// Which output a light measurement covered. A sample is not whole-film MaxCLL.
public enum MeasurementCoverage: String, Codable, Equatable {
    /// Every baked output frame was measured: a real MaxCLL/MaxFALL of the export.
    case wholeBakedOutput
    /// A sampled measurement: never written as whole-film MaxCLL/MaxFALL.
    case sample
}

/// MaxCLL/MaxFALL measured on the baked output frames (CEA 861.3; x265 `--max-cll`, cli.rst;
/// `AVContentLightMetadata` in FFmpeg 7.1 `libavutil/frame.h` side data).
/// A control setting (target peak, encoder default) is not a measurement and is never accepted here.
/// The measurement needs an identity (what measured it) and whole-output coverage, not free ints.
public struct MeasuredLightStatistics: Equatable, Codable {
    public static let maxRepresentable = 65535

    public var maxCLL: Int
    public var maxFALL: Int
    public var coverage: MeasurementCoverage
    /// Measurement identity: the tool/version/hash that measured the baked output
    /// (e.g. "export-qualification-harness@<sha>"). Empty means unidentified and is refused.
    public var measuredBy: String

    public init(maxCLL: Int, maxFALL: Int, coverage: MeasurementCoverage, measuredBy: String) {
        self.maxCLL = maxCLL; self.maxFALL = maxFALL; self.coverage = coverage; self.measuredBy = measuredBy
    }

    /// 0 means "not indicated" in CEA 861.3, so a writable measurement is positive,
    /// in range, and never has an average above the peak.
    public var isWritable: Bool {
        maxCLL > 0 && maxFALL > 0 && maxFALL <= maxCLL &&
        maxCLL <= MeasuredLightStatistics.maxRepresentable && maxFALL <= MeasuredLightStatistics.maxRepresentable
    }

    public var x265Value: String { "\(maxCLL),\(maxFALL)" }
}

/// Dolby Vision signaling identity, from the DOVI configuration record
/// (`AVDOVIDecoderConfigurationRecord.dv_profile` and `dv_bl_signal_compatibility_id`,
/// FFmpeg 7.1 `libavutil/dovi_meta.h`; the record layout references
/// dolby-vision-bitstreams-within-the-iso-base-media-file-format v2.1.2).
public struct DolbyVisionSignal: Equatable, Codable {
    public var profile: Int
    public var baseLayerCompatibility: Int
    /// True when profile/compatibility come from the source's actual DOVI configuration record,
    /// not guessed, defaulted or user-entered. Only source-verified profile/compat
    /// combinations may be mapped.
    public var sourceVerified: Bool
    /// Profile 7 only: true when the decoder actually decoded a compatible base layer, proving
    /// the base-layer standard the compatibility id claims.
    public var decodedBaseLayerVerified: Bool

    public init(profile: Int, baseLayerCompatibility: Int, sourceVerified: Bool, decodedBaseLayerVerified: Bool = false) {
        self.profile = profile; self.baseLayerCompatibility = baseLayerCompatibility
        self.sourceVerified = sourceVerified; self.decodedBaseLayerVerified = decodedBaseLayerVerified
    }
}

/// Dynamic metadata present on the source stream. Processing invalidates it, so the plan
/// records an explicit invalidation for each kind; nothing is silently carried or silently dropped.
public struct DynamicMetadata: Equatable, Codable {
    public var dolbyVision: DolbyVisionSignal?
    public var hdr10Plus: Bool

    public init(dolbyVision: DolbyVisionSignal? = nil, hdr10Plus: Bool = false) {
        self.dolbyVision = dolbyVision; self.hdr10Plus = hdr10Plus
    }
    public static let none = DynamicMetadata()
}

// MARK: - Frame description, render proof and render contract

/// The actual color description of the frames the render stage hands to the encoder.
/// Optional fields are what the probe could not establish. Missing primaries/transfer/matrix/range
/// are filled ONLY by a proven source/vendor contract; otherwise the plan refuses with typed unknown.
public struct FrameColorDescription: Equatable {
    public var primaries: ColorPrimaries?
    public var transfer: TransferKind?
    public var matrix: ColorMatrix?
    public var range: VideoSignalRange?
    /// Bits per component the frame path actually carries (16-bit container of 10-bit data counts as its real depth).
    public var bitDepth: Int
    /// The proven source/vendor contract allowed to supply missing signal fields. Nil = none proven.
    public var provenContract: ProvenSignalContract?
    /// Mastering display volume carried by the source. Asserted as the output's master only under
    /// a validated color-preserving conversion contract; otherwise provenance only.
    public var sourceMasteringDisplay: MasterDisplay?
    /// Source-carried light statistics. Informational only: Photon changes peaks, so they
    /// describe the unprocessed stream, never the export.
    public var sourceLightStatistics: MeasuredLightStatistics?
    public var dynamicMetadata: DynamicMetadata
    /// True when any look processing touched pixels (grain, gamma, target peak, filters).
    public var pixelsModifiedByLook: Bool
    /// True when the look remapped primaries (gamut mapping). Invalidates the source mastering display.
    public var gamutRemappedByLook: Bool

    public init(primaries: ColorPrimaries?, transfer: TransferKind?, matrix: ColorMatrix?, range: VideoSignalRange?,
                bitDepth: Int, provenContract: ProvenSignalContract? = nil,
                sourceMasteringDisplay: MasterDisplay? = nil,
                sourceLightStatistics: MeasuredLightStatistics? = nil,
                dynamicMetadata: DynamicMetadata = .none,
                pixelsModifiedByLook: Bool = true, gamutRemappedByLook: Bool = false) {
        self.primaries = primaries; self.transfer = transfer; self.matrix = matrix; self.range = range
        self.bitDepth = bitDepth
        self.provenContract = provenContract
        self.sourceMasteringDisplay = sourceMasteringDisplay
        self.sourceLightStatistics = sourceLightStatistics
        self.dynamicMetadata = dynamicMetadata
        self.pixelsModifiedByLook = pixelsModifiedByLook
        self.gamutRemappedByLook = gamutRemappedByLook
    }
}

/// The render path class. A display-referred SDR path cannot produce HDR frames: HDR export from
/// it is refused: SDR is never relabelled PQ; HDR export stays disabled
/// until a valid HDR render transform exists.
public enum RenderPath: String, Codable, Equatable {
    case sceneReferredHDR
    case displayReferredSDR
}

/// Render proof for an as-seen export: the baked frames must be tied to
/// a validated look snapshot (BUILD's `PhotonLook`, which carries the `RenderIdentity` transform
/// identity) and a source epoch, with an explicit transfer intent. No proof, no plan.
public struct RenderEvidence: Equatable {
    /// The render-state snapshot the frames were baked from. Re-validated at plan time.
    public var look: PhotonLook
    /// Source epoch the frames come from: ties the plan to the probed source (path+mtime class token).
    public var sourceEpoch: String
    public var renderPath: RenderPath
    /// Explicit transfer intent of the render. Nil = unknown intent.
    public var transferIntent: TransferKind?
    /// The frames carry the look exactly as seen (gamma / target peak baked by the render stage).
    public var framesBakedAsSeen: Bool
    /// A validated conversion contract holds: the transform preserves primaries/gamut, so a
    /// retained mastering display still describes the output. False = not validated.
    public var colorPreservationValidated: Bool

    public init(look: PhotonLook, sourceEpoch: String, renderPath: RenderPath,
                transferIntent: TransferKind?, framesBakedAsSeen: Bool, colorPreservationValidated: Bool) {
        self.look = look; self.sourceEpoch = sourceEpoch; self.renderPath = renderPath
        self.transferIntent = transferIntent; self.framesBakedAsSeen = framesBakedAsSeen
        self.colorPreservationValidated = colorPreservationValidated
    }
}

/// The render-to-encoder transfer preservation contract.
/// The render stage owns the look: tone mapping, gamma and target peak are baked into the frames
/// before encoding. The encoder only signals; it never tone maps. Any request for encode-side
/// tone mapping is refused, and a double application (baked AND encode-side) is the duplicate
/// tone mapping this contract exists to forbid.
public struct RenderContract: Equatable {
    /// The render stage applied a tone map while baking.
    public var framesAlreadyToneMapped: Bool
    /// A caller asked the encoder to tone map. Always refused: the export is the render state.
    public var encoderToneMappingRequested: Bool
    /// An explicit output signal request. nil means preserve the frame signal exactly.
    /// A different value is a relabel or a conversion request; both are refused.
    public var requestedOutputSignal: ColorSignal?

    public init(framesAlreadyToneMapped: Bool, encoderToneMappingRequested: Bool, requestedOutputSignal: ColorSignal? = nil) {
        self.framesAlreadyToneMapped = framesAlreadyToneMapped
        self.encoderToneMappingRequested = encoderToneMappingRequested
        self.requestedOutputSignal = requestedOutputSignal
    }
}

// MARK: - Refusals

/// Typed refusals. Planning never traps and never papers over a contradiction: anything that
/// would mislabel the output refuses with a reason the UI can show.
public enum ColorRefusal: Error, Equatable, CustomStringConvertible {
    case invalidFrameDescription(String)
    case missingRenderProof(String)
    case framesNotBakedAsSeen
    case renderTransferMismatch(intent: String, frame: String)
    case hdrRenderTransformMissing
    case unknownTransfer
    case unknownHDRTransfer
    case unknownSignalField(String)
    case hdrRequiresTenBitFramePath(bits: Int)
    case x264CannotCarryHDR
    case toneMappingAtEncode(duplicate: Bool)
    case hlgRelabelledAsHDR10
    case signalConversionAtEncode(frame: String, requested: String)
    case dolbyVisionSignalUnverified
    case dolbyVisionBaseLayerUnsupported(profile: Int, compatibility: Int)
    case dolbyVisionBaseLayerMismatch(base: String, frameTransfer: String)
    case invalidMeasuredLightStatistics(String)
    case renderIntentNotInTable(intent: String)     // mpv cannot hold this name at all
    case renderIntentNotMapped(intent: String)      // mpv holds it, but it is no longer carried by this render path

    public var description: String {
        switch self {
        case .invalidFrameDescription(let why):
            return "invalid frame color description: \(why)"
        case .missingRenderProof(let why):
            return "render proof is missing: \(why)"
        case .framesNotBakedAsSeen:
            return "frames are not baked as seen: incomplete render evidence can never pass an as-seen export"
        case .renderTransferMismatch(let intent, let frame):
            return "render transfer intent \(intent) contradicts the frame transfer \(frame): the plan refuses instead of relabeling"
        case .hdrRenderTransformMissing:
            return "the render path is display-referred SDR: HDR export is disabled until a valid HDR render transform exists (SDR is never relabelled PQ/HLG)"
        case .unknownTransfer:
            return "the frame transfer is unknown and no render intent or proven contract supplies it: not guessed, not defaulted"
        case .unknownHDRTransfer:
            return "the frame transfer is unknown on HDR evidence: HDR is never guessed and SDR is never a default escape, the probe must establish PQ or HLG"
        case .unknownSignalField(let field):
            return "frame \(field) is unknown and no proven source/vendor contract supplies it: typed unknown, planning refuses"
        case .hdrRequiresTenBitFramePath(let bits):
            return "HDR export needs a frame path of >= 10 bits, have \(bits)"
        case .x264CannotCarryHDR:
            return "x264 is 8-bit SDR-only and cannot carry HDR"
        case .toneMappingAtEncode(let duplicate):
            return duplicate
                ? "duplicate tone mapping refused: the render stage already tone mapped and the encoder must never tone map"
                : "tone mapping at encode refused: the encoder signals, the render stage owns the look"
        case .hlgRelabelledAsHDR10:
            return "HLG cannot be relabelled as HDR10: flagging HLG frames as PQ/HDR10 would mislabel the output"
        case .signalConversionAtEncode(let frame, let requested):
            return "requested output signal \(requested) differs from the frame signal \(frame): conversion belongs to the render stage, not to signaling"
        case .dolbyVisionSignalUnverified:
            return "Dolby Vision profile/compatibility are not source-verified: refused instead of mapping a guessed base layer"
        case .dolbyVisionBaseLayerUnsupported(let profile, let compatibility):
            return "Dolby Vision profile \(profile) compatibility \(compatibility) has no supported base-layer mapping"
        case .dolbyVisionBaseLayerMismatch(let base, let frameTransfer):
            return "Dolby Vision base layer resolves to \(base) but the frames are \(frameTransfer)"
        case .invalidMeasuredLightStatistics(let why):
            return "measured output light statistics are broken, not merely missing: \(why)"
        case .renderIntentNotInTable(let intent):
            return "render intent '\(intent)' is not in the planner's table"
        case .renderIntentNotMapped(let intent):
            return "render intent '\(intent)' is recognised but the planner cannot map it yet"
        }
    }
}

// MARK: - Dispositions and mapping

/// What the plan decided about each piece of source metadata, with the reason. Every retained
/// item names why it stays meaningful after Photon; every dropped item is an explicit invalidation.
public enum MetadataDisposition: Equatable {
    case retainMasteringDisplay(reason: String)
    case omitMasteringDisplay(reason: String)
    case writeMeasuredLight(MeasuredLightStatistics)
    case retainSourceLight(MeasuredLightStatistics, reason: String)
    case omitLightStatistics(reason: String)
    case invalidateDolbyVisionRPU(reason: String)
    case invalidateHDR10Plus(reason: String)
}

/// One ordered key=value parameter (AVOption dictionary entry or x265 param).
public struct ParameterPair: Equatable {
    public var key: String
    public var value: String
    public init(_ key: String, _ value: String) { self.key = key; self.value = value }
}

/// Frame side-data operations for the in-process host, stated against FFmpeg 7.1
/// `libavutil/frame.h` side-data types and consumed by libx265 `handle_side_data`
/// (init-time, from `avctx->decoded_side_data`) and the per-frame DOVI path.
public enum SideDataPlan: Equatable {
    /// Attach `AV_FRAME_DATA_MASTERING_DISPLAY_METADATA` (`AVMasteringDisplayMetadata`,
    /// primaries/white point rationals {1,50000} in R,G,B order per
    /// `mastering_display_metadata.h`, luminance rationals {1,10000},
    /// has_primaries = has_luminance = 1) to `avctx->decoded_side_data`.
    case attachMasteringDisplay(MasterDisplay)
    /// Attach `AV_FRAME_DATA_CONTENT_LIGHT_LEVEL` (`AVContentLightMetadata` MaxCLL/MaxFALL)
    /// to `avctx->decoded_side_data`.
    case attachContentLightLevel(MeasuredLightStatistics)
    /// Never forward the stream DOVI configuration record to the encoder, so the libx265
    /// `dolbyvision` automatic path stays off.
    case dropDolbyVisionConfigurationRecord
    /// Never attach `AV_FRAME_DATA_DOVI_METADATA` or `AV_FRAME_DATA_DOVI_RPU_BUFFER` to frames.
    case dropDolbyVisionRPUFrames
    /// Never attach `AV_FRAME_DATA_DYNAMIC_HDR_PLUS` (HDR10+) to frames.
    case dropDynamicHDRPlusFrames
}

/// Exact `AVCodecContext` color assignments for the in-process host. libx265 maps these
/// fields straight into the x265 VUI (colorPrimaries, transferCharacteristics, matrixCoeffs,
/// bEnableVideoFullRangeFlag) in `libx265_encode_init`; for HLG, FFmpeg also sets
/// `preferredTransferCharacteristics` on X265_BUILD >= 159.
public struct CodecContextColorFields: Equatable {
    public var colorPrimaries: Int
    public var colorTransferCharacteristic: Int
    public var colorspace: Int
    public var colorRange: Int
    public var pixelFormat: String
    public var bitDepth: Int
}

/// The full in-process mapping the encoder host applies: codec-context fields, AVOption-level
/// switches, the x265-params dictionary remainder, frame side data, and the planner/CLI-shaped
/// VUI pairs (same values, param form) for lanes that still speak x265-params strings.
public struct EncoderColorMapping: Equatable {
    public var codecContext: CodecContextColorFields
    /// AVOption-level switches on the libx265 wrapper itself (doc/encoders.texi libx265 section).
    public var avOptions: [ParameterPair]
    /// Entries for the `x265-params` AVOption dictionary (`AV_OPT_TYPE_DICT`, libx265.c).
    public var x265Params: [ParameterPair]
    /// VUI signal in x265-params string form for the planner/CLI lanes: colorprim, transfer,
    /// colormatrix, range. Same values as `codecContext`, rendered once so no second table drifts.
    public var vuiParameterPairs: [ParameterPair]
    public var sideData: [SideDataPlan]
}

// MARK: - ColorPlan

/// The color plan for one export: the resolved output signal, the exact encoder mapping and the
/// disposition of every piece of source metadata. Construction goes only through `plan`, which
/// refuses contradictions instead of writing them.
public struct ColorPlan: Equatable {
    public var signal: ColorSignal
    public var codec: Codec
    public var mapping: EncoderColorMapping
    public var dispositions: [MetadataDisposition]
    /// Limitations and decisions the UI must show (contract-supplied defaults, invalidations, omissions).
    public var notes: [String]

    /// True when the frame description carries HDR signal evidence (dynamic metadata, BT.2020
    /// primaries or a source mastering display): an unknown transfer then refuses as
    /// `unknownHDRTransfer`, never as an SDR default escape.
    static func hasHDRSignalEvidence(_ frames: FrameColorDescription) -> Bool {
        frames.dynamicMetadata.dolbyVision != nil || frames.dynamicMetadata.hdr10Plus
            || frames.primaries == .bt2020 || frames.sourceMasteringDisplay != nil
    }

    /// Resolve the output signal from the actual frame description, the render evidence and the
    /// proven contract. Nothing is guessed: the probe value wins, then the explicit render intent,
    /// then the proven source/vendor contract; otherwise a typed-unknown refusal.
    static func resolveSignal(frames: FrameColorDescription, evidence: RenderEvidence, notes: inout [String]) throws -> ColorSignal {
        let transfer: TransferKind
        if let t = frames.transfer {
            if let intent = evidence.transferIntent, intent != t {
                throw ColorRefusal.renderTransferMismatch(intent: intent.displayName, frame: t.displayName)
            }
            transfer = t
        } else if let intent = evidence.transferIntent {
            transfer = intent
            notes.append("frame transfer unreadable: using the render stage's explicit transfer intent (\(intent.displayName))")
        } else if let c = frames.provenContract {
            transfer = c.transfer
            notes.append("frame transfer unreadable: proven contract '\(c.name)' supplies \(c.transfer.displayName)")
        } else if hasHDRSignalEvidence(frames) {
            throw ColorRefusal.unknownHDRTransfer
        } else {
            throw ColorRefusal.unknownTransfer
        }

        let primaries: ColorPrimaries
        if let p = frames.primaries {
            primaries = p
        } else if let c = frames.provenContract {
            primaries = c.primaries
            notes.append("frame primaries unreadable: proven contract '\(c.name)' supplies \(c.primaries.x265Value)")
        } else {
            throw ColorRefusal.unknownSignalField("primaries")
        }

        let matrix: ColorMatrix
        if let m = frames.matrix {
            matrix = m
        } else if let c = frames.provenContract {
            matrix = c.matrix
            notes.append("frame matrix unreadable: proven contract '\(c.name)' supplies \(c.matrix.x265Value)")
        } else {
            throw ColorRefusal.unknownSignalField("matrix")
        }

        let range: VideoSignalRange
        if let r = frames.range {
            range = r
        } else if let c = frames.provenContract {
            range = c.range
            notes.append("frame range unreadable: proven contract '\(c.name)' supplies \(c.range.x265Value)")
        } else {
            throw ColorRefusal.unknownSignalField("range")
        }

        let signal = ColorSignal(primaries: primaries, transfer: transfer, matrix: matrix, range: range)
        if !signal.isCanonicalCombination {
            notes.append("non-canonical combination \(signal.x265Description): preserved as probed, not forced to a canonical preset")
        }
        return signal
    }

    /// Dolby Vision base-layer mapping: only source-verified profile/compat combinations.
    /// x265 documents encodable profiles 5, 8.1, 8.2 and 8.4
    /// (cli.rst `--dolby-vision-profile`); profile 5 has no standards-based base layer
    /// (proprietary reshaping). Profile 7 maps only when a decoded compatible base layer is
    /// verified; profile 7 accepts only compatibility 1 (HDR10 base layer, the normal verified
    /// scope) - 7.2/7.4 are never invented from the compatibility field alone.
    /// Compatibility ids: 1 = HDR10, 2 = SDR, 4 = HLG. Everything else refuses.
    static func dolbyVisionBase(_ dv: DolbyVisionSignal) throws -> TransferKind {
        guard dv.sourceVerified else { throw ColorRefusal.dolbyVisionSignalUnverified }
        let profileSupported = dv.profile == 8
            || (dv.profile == 7 && dv.decodedBaseLayerVerified && dv.baseLayerCompatibility == 1)
        guard profileSupported else {
            throw ColorRefusal.dolbyVisionBaseLayerUnsupported(profile: dv.profile, compatibility: dv.baseLayerCompatibility)
        }
        switch dv.baseLayerCompatibility {
        case 1: return .pq
        case 2: return .sdr
        case 4: return .hlg
        default:
            throw ColorRefusal.dolbyVisionBaseLayerUnsupported(profile: dv.profile, compatibility: dv.baseLayerCompatibility)
        }
    }

    /// Plan the color policy for one export.
    /// - codec: BUILD's `Codec` (x264 = 8-bit SDR, x265 = Main10); no local codec type exists.
    /// - frames: the actual color description of the rendered frames.
    /// - evidence: render proof (validated look snapshot, source epoch, render path, transfer intent).
    /// - contract: the render-to-encoder transfer preservation contract (encoder tone mapping always refused).
    /// - measured: MaxCLL/MaxFALL measured on the baked output frames with identity and coverage;
    ///   the only accepted source for light statistics. Nil omits them with a note; broken refuses.
    public static func plan(codec: Codec, frames: FrameColorDescription, evidence: RenderEvidence,
                            contract: RenderContract, measured: MeasuredLightStatistics?) throws -> ColorPlan {
        guard (1...32).contains(frames.bitDepth) else {
            throw ColorRefusal.invalidFrameDescription("bit depth \(frames.bitDepth) is not in 1...32")
        }
        try evidence.look.validate()   // BUILD contract: a look that was valid once is not trusted blindly
        guard !evidence.sourceEpoch.isEmpty else {
            throw ColorRefusal.missingRenderProof("source epoch is empty")
        }
        guard evidence.framesBakedAsSeen else {
            throw ColorRefusal.framesNotBakedAsSeen
        }
        if contract.encoderToneMappingRequested {
            throw ColorRefusal.toneMappingAtEncode(duplicate: contract.framesAlreadyToneMapped)
        }

        var notes: [String] = []
        let signal = try resolveSignal(frames: frames, evidence: evidence, notes: &notes)

        if signal.isHighDynamicRange && evidence.renderPath == .displayReferredSDR {
            throw ColorRefusal.hdrRenderTransformMissing
        }
        if signal.isHighDynamicRange && frames.bitDepth < 10 {
            throw ColorRefusal.hdrRequiresTenBitFramePath(bits: frames.bitDepth)
        }
        if signal.isHighDynamicRange && codec == .x264 {
            throw ColorRefusal.x264CannotCarryHDR
        }
        if let requested = contract.requestedOutputSignal, requested != signal {
            if signal.transfer == .hlg && requested.transfer == .pq {
                throw ColorRefusal.hlgRelabelledAsHDR10
            }
            throw ColorRefusal.signalConversionAtEncode(frame: signal.x265Description, requested: requested.x265Description)
        }

        var dispositions: [MetadataDisposition] = []
        var sideData: [SideDataPlan] = []
        var avOptions: [ParameterPair] = []

        // Dolby Vision: processing invalidates the RPU. The output is the base layer with its
        // own transfer; unsupported mappings refuse instead of mislabeling.
        if let dv = frames.dynamicMetadata.dolbyVision {
            let base = try dolbyVisionBase(dv)
            guard base == signal.transfer else {
                throw ColorRefusal.dolbyVisionBaseLayerMismatch(base: base.displayName, frameTransfer: signal.transfer.displayName)
            }
            let why = frames.pixelsModifiedByLook
                ? "the RPU describes the unprocessed stream and is invalid after the baked look"
                : "the export path does not re-emit Dolby Vision"
            dispositions.append(.invalidateDolbyVisionRPU(reason: "\(why): output keeps the source transfer (\(signal.transfer.displayName)) without Dolby Vision"))
            sideData.append(.dropDolbyVisionConfigurationRecord)
            sideData.append(.dropDolbyVisionRPUFrames)
            avOptions.append(ParameterPair("dolbyvision", "0"))
        }
        if frames.dynamicMetadata.hdr10Plus {
            let why = signal.transfer == .pq
                ? "HDR10+ dynamic metadata describes the unprocessed stream"
                : "HDR10+ is defined for PQ streams; the flag on a \(signal.transfer.displayName) source is contradictory"
            dispositions.append(.invalidateHDR10Plus(reason: "\(why): dropped explicitly, never re-emitted"))
            sideData.append(.dropDynamicHDRPlusFrames)
        }

        // Mastering display: asserted as the output's master only under a validated
        // color-preserving conversion contract with the gamut unremapped.
        // Otherwise it survives as provenance only. Never invented from a control setting,
        // never repaired when implausible.
        if let md = frames.sourceMasteringDisplay {
            if !signal.isHighDynamicRange {
                dispositions.append(.omitMasteringDisplay(reason: "the mastering display SEI applies to HDR content (cli.rst --master-display); not written for SDR"))
            } else if frames.gamutRemappedByLook {
                dispositions.append(.omitMasteringDisplay(reason: "the look remapped gamut, so the source mastering display no longer describes the output; kept as provenance only, not written"))
            } else if !evidence.colorPreservationValidated {
                dispositions.append(.omitMasteringDisplay(reason: "no validated color-preserving conversion contract: the source mastering display is kept as provenance only, not asserted as the output's master"))
            } else if md.isPlausible {
                dispositions.append(.retainMasteringDisplay(reason: "gamut unchanged by the look and the conversion contract is validated: the source mastering display still describes the output"))
                sideData.append(.attachMasteringDisplay(md))
            } else {
                dispositions.append(.omitMasteringDisplay(reason: "source mastering display is implausible; omitted, not repaired"))
            }
        } else if signal.isHighDynamicRange {
            dispositions.append(.omitMasteringDisplay(reason: "mastering display unknown in source: not written; a control setting is not a measurement"))
        }

        // Light statistics: only a whole-output measurement of the baked frames is written.
        // Source values are invalid after processing; unmodified passthrough may retain them.
        // Sample coverage is not whole-film MaxCLL/MaxFALL and is never written.
        if let m = measured {
            guard m.isWritable else {
                throw ColorRefusal.invalidMeasuredLightStatistics("MaxCLL \(m.maxCLL), MaxFALL \(m.maxFALL) (need 0 < FALL <= CLL <= \(MeasuredLightStatistics.maxRepresentable))")
            }
            guard !m.measuredBy.isEmpty else {
                throw ColorRefusal.invalidMeasuredLightStatistics("measurement identity (measuredBy) is empty")
            }
            if !signal.isHighDynamicRange {
                dispositions.append(.omitLightStatistics(reason: "the content light level SEI applies to HDR content (cli.rst --max-cll); not written for SDR"))
            } else if m.coverage == .sample {
                dispositions.append(.omitLightStatistics(reason: "the measurement covered a sample, not the whole baked output: a sample is not whole-film MaxCLL/MaxFALL, not written"))
            } else {
                dispositions.append(.writeMeasuredLight(m))
                sideData.append(.attachContentLightLevel(m))
            }
        } else if !frames.pixelsModifiedByLook, let s = frames.sourceLightStatistics,
                  s.isWritable, s.coverage == .wholeBakedOutput, !s.measuredBy.isEmpty,
                  signal.isHighDynamicRange {
            dispositions.append(.retainSourceLight(s, reason: "pixels unmodified and the source measurement covered the whole output: source values still describe the export"))
            sideData.append(.attachContentLightLevel(s))
        } else if signal.isHighDynamicRange {
            dispositions.append(.omitLightStatistics(reason: "MaxCLL/MaxFALL not measured on the baked output: not written (a control setting is not a measurement)"))
        }

        let cc = CodecContextColorFields(
            colorPrimaries: signal.primaries.libavValue,
            colorTransferCharacteristic: signal.transfer.libavTransferValue,
            colorspace: signal.matrix.libavValue,
            colorRange: signal.range.libavValue,
            pixelFormat: codec.colorPlanPixelFormat,
            bitDepth: codec.colorPlanBitDepth)
        let vui = [
            ParameterPair("colorprim", signal.primaries.x265Value),
            ParameterPair("transfer", signal.transfer.x265TransferValue),
            ParameterPair("colormatrix", signal.matrix.x265Value),
            ParameterPair("range", signal.range.x265Value),
        ]
        var x265Params: [ParameterPair] = []
        if codec == .x265 {
            x265Params.append(ParameterPair("repeat-headers", "1"))
            if signal.transfer == .pq && signal.primaries == .bt2020 && signal.matrix == .bt2020nc {
                // cli.rst --hdr10-opt: HDR10 characteristics only, the qualified 10-bit 4:2:0
                // BT.2020 + SMPTE ST 2084 case (x265 here is exactly Main10 4:2:0). Any other
                // PQ combination (non-canonical primaries/matrix preserved by the plan) omits it.
                x265Params.append(ParameterPair("hdr10-opt", "1"))
            }
        }
        if signal.transfer == .hlg {
            notes.append("HLG keeps its own transfer: no HDR10 semantics (no hdr10-opt) are added")
        }
        if signal.isHighDynamicRange {
            notes.append("the planner never forces a peak: no 10000-nit clamp and no control-setting substitution, only measured output values are written; renderer fidelity itself is unverified here")
        }
        notes.append("the encoder signals the frozen render colorspace exactly and applies no tone mapping: the render stage owns the look; conversion is an explicit color-managed render step, never an encoder relabel")

        let mapping = EncoderColorMapping(codecContext: cc, avOptions: avOptions, x265Params: x265Params,
                                          vuiParameterPairs: vui, sideData: sideData)
        return ColorPlan(signal: signal, codec: codec, mapping: mapping, dispositions: dispositions, notes: notes)
    }
}

// MARK: - ColourVocabulary.swift

public enum Codec: String, Codable, CaseIterable {
    case x265, x264
}

public enum TransferKind: String, Codable { case sdr, pq, hlg }

public struct MasterDisplay: Codable, Equatable {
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

/// Identity of what renders the look; a different render stack must not resume or be mistaken for the same look.
public struct RenderIdentity: Codable, Equatable {
    public let mpvBuild: String
    public let providerLockSHA256: String
    public let scriptHashes: [String: String]     // script name -> content hash, one per script in the look
    public init(mpvBuild: String, providerLockSHA256: String, scriptHashes: [String: String]) {
        self.mpvBuild = mpvBuild; self.providerLockSHA256 = providerLockSHA256; self.scriptHashes = scriptHashes
    }
}

/// Snapshot of the render state "as seen" (F1), in the encoder-facing vocabulary. Display state is never baked.
/// Every construction path (init, JSON decode) runs the same validation; fields are not publicly mutable.
public struct PhotonLook: Codable, Equatable {
    public static let schemaVersion = 1
    /// All F1 properties must be present in a snapshot (empty-string value = unset). A partial snapshot is refused.
    /// Canonical 10-key set: identical to PhotonLookSnapshot.requiredProperties (W-1).
    public static let requiredProperties: Set<String> = ["glsl-shaders", "glsl-shader-opts", "gamma", "target-peak",
                                                        "video-crop", "video-rotate", "video-aspect-override", "deinterlace",
                                                        "target-trc", "target-contrast"]
    public static let neverBaked: [String] = ["backlight", "ambient", "dimming", "zoom", "pan", "panscan", "osd", "hud", "stereo", "vr"]

    public private(set) var schemaVersion: Int
    public private(set) var scripts: [String: [String: String]]   // photon, photon_grain, ... -> user controls
    public private(set) var properties: [String: String]          // F1 properties by mpv name
    public private(set) var renderIdentity: RenderIdentity

    public init(scripts: [String: [String: String]], properties: [String: String], renderIdentity: RenderIdentity) throws {
        self.schemaVersion = PhotonLook.schemaVersion
        self.scripts = scripts; self.properties = properties; self.renderIdentity = renderIdentity
        try validate()
    }

    private enum CodingKeys: String, CodingKey { case schemaVersion, scripts, properties, renderIdentity }

    public init(from decoder: Decoder) throws {
        let c: KeyedDecodingContainer<CodingKeys>
        do { c = try decoder.container(keyedBy: CodingKeys.self) } catch { throw ExportRefusal.incompleteLook("not an object") }
        func need<T: Decodable>(_ k: CodingKeys, _ t: T.Type) throws -> T {
            guard c.contains(k), let v = try? c.decode(t, forKey: k) else { throw ExportRefusal.incompleteLook("missing or malformed '\(k.stringValue)'") }
            return v
        }
        schemaVersion = try need(.schemaVersion, Int.self)
        scripts = try need(.scripts, [String: [String: String]].self)
        properties = try need(.properties, [String: String].self)
        renderIdentity = try need(.renderIdentity, RenderIdentity.self)
        try validate()
    }

    /// Re-run at plan time: a look that was valid once is not trusted blindly.
    public func validate() throws {
        guard schemaVersion == PhotonLook.schemaVersion else { throw ExportRefusal.incompleteLook("schema version \(schemaVersion) is not \(PhotonLook.schemaVersion)") }
        let missing = PhotonLook.requiredProperties.subtracting(properties.keys)
        guard missing.isEmpty else { throw ExportRefusal.incompleteLook("missing properties \(missing.sorted())") }
        for k in properties.keys where !PhotonLook.requiredProperties.contains(k) {
            throw ExportRefusal.invalidLook("property '\(k)' is not part of the render state")
        }
        let all = Array(scripts.keys) + scripts.values.flatMap { $0.keys }
        for k in all {
            let l = k.lowercased()
            if PhotonLook.neverBaked.contains(where: { l.contains($0) }) { throw ExportRefusal.invalidLook("'\(k)' is display state and is never baked") }
        }
        let id = renderIdentity
        guard !id.mpvBuild.isEmpty, !id.providerLockSHA256.isEmpty else { throw ExportRefusal.incompleteLook("render identity is empty") }
        for name in scripts.keys {
            guard let h = id.scriptHashes[name], !h.isEmpty else { throw ExportRefusal.incompleteLook("no content hash for script '\(name)'") }
        }
        for name in id.scriptHashes.keys where scripts[name] == nil { throw ExportRefusal.incompleteLook("hash for unknown script '\(name)'") }
    }

    public static func decode(json: Data) throws -> PhotonLook {
        do { return try JSONDecoder().decode(PhotonLook.self, from: json) }
        catch let e as ExportRefusal { throw e }
        catch { throw ExportRefusal.incompleteLook("not the expected JSON shape") }
    }
}

// MARK: - PhotonLookCapture.swift

/// The host's one atomic view of the accepted source (owner: PLAYBACK). pending or a missing field means no accepted identity: refuse.
public struct HostSourceSnapshot: Equatable {
    public let pending: Bool
    public let session: String?, path: String?
    public let opening: UInt64?
    public init(pending: Bool, session: String?, opening: UInt64?, path: String?) { self.pending = pending; self.session = session; self.opening = opening; self.path = path }
    var request: ((String) -> PhotonLookEnvelope.HostRequest)? {
        guard !pending, let s = session, !s.isEmpty, let o = opening, o > 0, let p = path, !p.isEmpty else { return nil }
        return { PhotonLookEnvelope.HostRequest(captureToken: $0, loadToken: "\(s)#\(o)", path: p, session: s, opening: o) }
    }
}

public struct PhotonLookCaptureResult: Equatable {
    public let envelope: PhotonLookEnvelope
    public let source: HostSourceSnapshot
}

/// One capture at a time. `send` writes one IPC line to mpv (false = not delivered); `deliver` is called for every client-message the player
/// sees. Only the reply carrying the pending token is accepted; replies to an older, timed-out or cancelled request are dropped and counted.
/// The wait is bounded by min(deadline, 8 s). Success needs: an accepted source before the send, a reply that echoes the request (capture token, load token, path, session, opening), the identical source snapshot after the reply, and the epoch the caller expects.
/// `send` is a write, not a delivery: false is a typed refusal, true only means requested and awaiting the reply. The scripts' own generation counters are never compared with host counters.
/// The capture carries the v12m/v12c additions: an optional expected encode raster (request args a7/a8, echoed as raster.expected_encode_raster)
/// and the load receipt chain. Ownership (pending) is held through decode and the receipt commit: a second capture is refused while the first
/// still validates, so the chained baseline can never be advanced by a newer capture and then overwritten by the older one still in flight.
public final class PhotonLookCapture {
    public static let hostDeadlineSeconds = 8.0
    public static let requestMessage = "photon-look-snapshot", resultMessage = "photon-look-snapshot-result"

    private final class Pending { let token: String; let done = DispatchSemaphore(value: 0); var reply: String?; var cancelled = false
        init(_ t: String) { token = t } }
    private let send: (String) -> Bool
    private let source: () -> HostSourceSnapshot
    private let makeToken: () -> String
    private let lock = NSLock()
    private var pending: Pending?
    public private(set) var droppedReplies = 0
    /// The last accepted load receipt; the next capture's reply is bound against it ((run_id, load_gen) within-run monotonicity,
    /// photon.lua v12c contract). Within-run consistency only: never a restart or freshness proof.
    public private(set) var lastAcceptedLoadReceipt: PhotonLoadReceipt?
    /// The run id of the LIVE current producer, bound by the integration from its current load receipt / host generation.
    /// nil = explicit unknown: receipts still parse and chain within a run, but the capture claims no run verification and
    /// admission must not upgrade on it. When set, a reply from any other run (including a replayed older id) is a typed refusal.
    public var expectedRunId: String? {
        get { lock.lock(); defer { lock.unlock() }; return expectedRunIdStorage }
        set { lock.lock(); expectedRunIdStorage = newValue; lock.unlock() }
    }
    private var expectedRunIdStorage: String?
    private var latchedIdentity: HostSourceSnapshot?

    /// Consumer latch, fenced by the caller: the consumer, having ACCEPTED a load identity, latches the producer's LIVE
    /// load receipt observed under exactly that identity. The fence is enforced here, not trusted to the caller:
    ///  - the presented identity must equal the host's CURRENT accepted source snapshot (read from the real source(),
    ///    not from the caller), so a late observer callback carrying a receipt from an older accepted identity is
    ///    refused even though the receipt itself is well-formed;
    ///  - under one latched identity the producer run is fixed: a receipt from a different run under the SAME accepted
    ///    identity is refused (a new run is a new load, and a new load is a new identity). A different run may only be
    ///    latched together with a newly accepted identity — so a replayed id (A→B→A) cannot mint a latch.
    /// After a latch the baseline floor is the live load at accept time; a same-run latch only ADVANCES the floor
    /// (an older or unknown latched gen never lowers it; a known floor never latches unknown — unknown stays unknown,
    /// and a floor advance is never a live-generation claim). Also re-binds the expected run; an in-flight capture
    /// then fails its commit-time run re-check. The fence binds identity and receipt to the same connection/run;
    /// it is not an identity proof by itself.
    public func latchProducerReceipt(_ receipt: PhotonLoadReceipt, forAcceptedIdentity id: HostSourceSnapshot) throws {
        let current = source()   // no lock held while calling out
        guard !current.pending, let s = current.session, !s.isEmpty, let o = current.opening, o > 0, let p = current.path, !p.isEmpty else {
            throw ExportRefusal.incompleteLook("no accepted source identity in the player; the receipt latch is refused")
        }
        guard id == current else {
            throw ExportRefusal.incompleteLook("the receipt was observed under an older accepted identity (late observer); the latch is refused")
        }
        lock.lock()
        if latchedIdentity == id, let b = lastAcceptedLoadReceipt, b.runId != receipt.runId {
            lock.unlock()
            throw ExportRefusal.incompleteLook("the producer run changed under the same accepted load identity; the latch is refused")
        }
        expectedRunIdStorage = receipt.runId
        if let b = lastAcceptedLoadReceipt, b.runId == receipt.runId {
            switch (b.loadGen, receipt.loadGen) {
            case (.known(let c), .known(let n)) where n > c: lastAcceptedLoadReceipt = receipt
            case (.unknown, .known): lastAcceptedLoadReceipt = receipt
            default: break
            }
        } else {
            lastAcceptedLoadReceipt = receipt
        }
        latchedIdentity = id
        lock.unlock()
    }

    public init(send: @escaping (String) -> Bool, source: @escaping () -> HostSourceSnapshot, makeToken: @escaping () -> String = { "look-" + UUID().uuidString }) {
        self.send = send; self.source = source; self.makeToken = makeToken
    }

    /// The exact IPC line for a request (JSON-encoded, so no token can break out of the string). With an expected encode
    /// raster the line carries a7/a8 as canonical positive decimal strings; without it the line is byte-identical to the
    /// pre-v12m form. nil = the request is not expressible on the wire (invalid raster), a typed refusal, never a silent drop.
    /// The wire text itself is Engine-owned (PhotonLookCaptureWire); this method keeps the envelope mapping and the
    /// raster validity decision, and the emitted bytes are unchanged.
    public static func requestLine(request q: PhotonLookEnvelope.HostRequest) -> String? {
        if let r = q.expectedEncodeRaster { guard r.isWireValid else { return nil } }
        return PhotonLookCaptureWire.requestLine(message: requestMessage, captureToken: q.captureToken, loadToken: q.loadToken,
                                                 path: q.path, session: q.session, opening: q.opening,
                                                 raster: q.expectedEncodeRaster.map { (width: $0.width, height: $0.height) })
    }

    /// The IPC line that tells photon where the render-stack declaration really is (the host's GORResources.renderStackDeclarationURL path),
    /// sent just before the capture request on the same pipe so it is applied first. nil = the path is not an absolute render-stack-v1.json path.
    public static func providerDeclarationLine(path: String) -> String? {
        guard path.hasPrefix("/"), path.hasSuffix("/render-stack-v1.json"), !path.contains(".."), path.utf8.count < 4096 else { return nil }
        let d = (try? JSONSerialization.data(withJSONObject: ["command": ["script-message-to", "photon", "photon-provider-declaration", path]], options: [.sortedKeys])) ?? Data()
        return String(decoding: d, as: UTF8.self)
    }

    public func capture(deadlineSeconds: Double, expected: PhotonExpectedEpoch = .any, expectedPath: String? = nil, expectedRaster: PhotonEncodeRaster? = nil, providerDeclarationPath: String? = nil) throws -> PhotonLookCaptureResult {
        guard deadlineSeconds > 0, deadlineSeconds.isFinite else { throw ExportRefusal.incompleteLook("no time to capture the look") }
        let s0 = source()
        guard let make = s0.request else { throw ExportRefusal.incompleteLook("no accepted source identity in the player yet (load pending or path uncertain)") }
        if let ep = expectedPath, ep != s0.path { throw ExportRefusal.incompleteLook("the playing source is not the one being exported") }
        let token = makeToken()
        var req = make(token)
        if let r = expectedRaster {
            req = PhotonLookEnvelope.HostRequest(captureToken: req.captureToken, loadToken: req.loadToken, path: req.path, session: req.session, opening: req.opening, expectedEncodeRaster: r)
        }
        let p = Pending(token)
        lock.lock()
        if pending != nil { lock.unlock(); throw ExportRefusal.incompleteLook("another look capture is running") }
        pending = p; lock.unlock()
        // Ownership is held until the capture is fully validated and its receipt committed (or the attempt has failed):
        // the defer is the single release point, so no second capture can interleave between this one's wait and commit.
        defer { lock.lock(); if pending === p { pending = nil }; lock.unlock() }
        guard let line = Self.requestLine(request: req) else { throw ExportRefusal.invalidRaster }
        if let declaration = providerDeclarationPath, let declarationLine = Self.providerDeclarationLine(path: declaration) { _ = send(declarationLine) }   // best effort; the capture reply names the declaration it could not read
        guard send(line) else { throw ExportRefusal.incompleteLook("the capture request could not be sent to the player") }   // no lock held while calling out
        let limit = min(deadlineSeconds, Self.hostDeadlineSeconds)
        let timedOut = p.done.wait(timeout: .now() + limit) == .timedOut
        lock.lock(); let reply = p.reply, cancelled = p.cancelled; lock.unlock()
        if cancelled { throw ExportRefusal.incompleteLook("look capture cancelled") }
        guard !timedOut, let json = reply else { throw ExportRefusal.incompleteLook("look capture deadline exceeded (\(Int(limit)) s)") }   // after the defer clears, a late reply finds no pending token
        lock.lock(); let baseline = lastAcceptedLoadReceipt, runId = expectedRunIdStorage; lock.unlock()
        let env = try PhotonLookEnvelope.decode(json: json, expected: expected, request: req, currentLoadReceipt: baseline, expectedRunId: runId)
        guard source() == s0 else { throw ExportRefusal.incompleteLook("the player source changed while the look was captured") }
        // Commit, under the lock, with both bindings re-checked: a cancel landing after the wait, or the integration
        // changing the expected run (a producer restart can leave s0 identical) between the baseline read and here,
        // must not let this attempt commit its receipt or return success.
        lock.lock()
        let commitCancelled = p.cancelled, commitRunId = expectedRunIdStorage
        if !commitCancelled, commitRunId == runId { lastAcceptedLoadReceipt = env.loadReceipt }   // only a validated, still-current capture chains its receipt
        lock.unlock()
        if commitCancelled { throw ExportRefusal.incompleteLook("look capture cancelled") }
        guard commitRunId == runId else { throw ExportRefusal.incompleteLook("the live producer run changed while the capture was validated; the receipt is not committed") }
        return PhotonLookCaptureResult(envelope: env, source: s0)
    }

    /// Wakes a waiting capture with a typed cancellation. Safe from any thread.
    public func cancel() {
        lock.lock(); let p = pending; p?.cancelled = true; lock.unlock()
        p?.done.signal()
    }

    /// `args` of an mpv client-message event. Anything that is not exactly [result, token, json] with the pending token is ignored.
    public func deliver(args: [String]) {
        guard args.count == 3, args[0] == Self.resultMessage else { return }
        lock.lock()
        if let p = pending, p.token == args[1], p.reply == nil, !p.cancelled { p.reply = args[2]; lock.unlock(); p.done.signal(); return }
        droppedReplies += 1; lock.unlock()
    }
}

// MARK: - PhotonLookEnvelope.swift

/// What the host expects of the export epoch at capture time. Interactive plan capture accepts whatever epoch the scripts report
/// (nil before the first export) but never a half-set pair; a replay capture pins the exact epoch and ordinal.
public enum PhotonExpectedEpoch: Equatable { case any, notStarted, exactly(epoch: Int, ordinal: Int) }

/// A positive raster dimension pair, integer pixels. The host's expected encode raster travels as request args a7/a8
/// (canonical positive decimal, at most 9 digits, both or neither: photon.lua v12m handler); the scripts echo it as numbers.
public struct PhotonEncodeRaster: Equatable {
    public let width: Int, height: Int
    public init(width: Int, height: Int) { self.width = width; self.height = height }
    /// The wire form limits: canonical positive decimal, 1...999999999 (a7/a8 are refused by the scripts otherwise).
    public var isWireValid: Bool { width >= 1 && height >= 1 && width <= 999_999_999 && height <= 999_999_999 }
}

/// The scripts' raster tuple (photon.lua v12m, "no field is derived from another and no equality is asserted there"):
/// the host's own expectation echoed back, the renderer's observed raster with its named source, and the grain producer
/// tuple exactly as last received. The host asserts no cross-field equality either: the grain output_h is the picture area
/// inside a letterboxed window (photon-common.lua:502-507), so output_h != observed/expected height is legitimate.
public struct PhotonLookRaster: Equatable {
    public let expectedEncode: PhotonEncodeRaster?          // null when the request carried no a7/a8
    public let observedRender: ObservedRender               // always present when the block is
    public let grain: Grain?                                // null unless the grain producer is enabled
    public struct ObservedRender: Equatable {
        public let width: Int, height: Int, source: String  // source is a named-source contract: "mpv-video-target-params"
        public init(width: Int, height: Int, source: String) { self.width = width; self.height = height; self.source = source }
    }
    public struct Grain: Equatable {
        public let sourceH: Double?, outputH: Double?, effectiveH: Double?   // positive and finite when non-null (effective_h can be fractional)
        /// Producer counters; null until the first producer message. Schema check is finite-only: this is NOT a freshness proof
        /// (the scripts assert no positivity here either), never read it as one.
        public let serial: Double?, docGen: Double?
        public init(sourceH: Double?, outputH: Double?, effectiveH: Double?, serial: Double?, docGen: Double?) {
            self.sourceH = sourceH; self.outputH = outputH; self.effectiveH = effectiveH; self.serial = serial; self.docGen = docGen
        }
    }
    public init(expectedEncode: PhotonEncodeRaster?, observedRender: ObservedRender, grain: Grain?) {
        self.expectedEncode = expectedEncode; self.observedRender = observedRender; self.grain = grain
    }
}

/// The v12c load receipt: process-local monotonic load generation + run identity + the sanitized display path of the
/// current generation. The (run_id, load_gen) binding is WITHIN-RUN monotonicity only: a backward step or the latched
/// "unknown" inside one run is refused, never silent. A run-id CHANGE is not proof of a process restart — a well-formed
/// replayed id (A→B→A) passes this check. Only `producerRunVerified` (an expected run id bound from the live current
/// producer receipt / host generation at decode time) ties the receipt to the actual run. load_path is display only,
/// never identity proof (photon.lua v12c contract on GR.load_boundary).
public struct PhotonLoadReceipt: Equatable {
    public enum LoadGen: Equatable { case known(Int64), unknown }
    public let runId: String
    public let loadGen: LoadGen
    public let loadPath: String
    public init(runId: String, loadGen: LoadGen, loadPath: String) { self.runId = runId; self.loadGen = loadGen; self.loadPath = loadPath }
}

/// A validated capture. `look` passed PhotonLookSnapshot validation; every script map carries the same load generation as the envelope.
/// `raster` and `loadReceipt` are the v12m/v12c blocks; both are required of schema /6.
/// `producerRunVerified` is true only when the decoder was given an expected run id from the live producer and the receipt
/// matched it. It verifies RUN IDENTITY ONLY: it says nothing about the known/current load generation — a verified receipt
/// can still carry an old within-run load_gen, and nothing downstream may promote this flag into a load freshness claim.
/// When false the receipt is explicit-unknown for admission purposes: first parse/schema shape only, never "proven load freshness".
public struct PhotonLookEnvelope: Equatable {
    public static let schema = "photon-look-snapshot/6"
    public static let requiredScripts = ["photon", "photon-grain", "photon-sharp", "photon-chrome", "photon-negativ"]
    public let epoch: Int?
    public let ordinal: Int?
    /// Raw wire evidence of the export protocol as this capture carried it. Nothing is derived from the numeric range: ordinal 0 may be the first real request (the request numbering is
    /// reported zero-based), so 0 is never labelled "none yet" and >= 1 is never labelled "accepted". `epoch`/`ordinal` stay the raw values (nil stays nil, never 0). The protocol
    /// states below are SEPARATE and the envelope proves none of them beyond presence: epoch reported, a last-request ordinal reported, every script ACKed that ordinal, chain seal verified.
    /// The last two are `.unknown` here; only a per-frame request/ACK/seal consumer plus a re-query can set them (not built, never inferred from a capture completing).
    public enum ProofState: Equatable { case unknown }
    public struct ExportEvidence: Equatable {
        public let epoch: Int?, ordinal: Int?
        public var epochReported: Bool { epoch != nil }
        public var ordinalReported: Bool { ordinal != nil }
        public let allScriptsAcked: ProofState = .unknown
        public let chainSealVerified: ProofState = .unknown
    }
    public var exportEvidence: ExportEvidence { ExportEvidence(epoch: epoch, ordinal: ordinal) }
    public let sourceGeneration: Int
    public let adaptiveInitial: [String: Double]      // only values the scripts actually reported
    public let raster: PhotonLookRaster
    public let loadReceipt: PhotonLoadReceipt
    public let producerRunVerified: Bool
    public let look: PhotonLookSnapshot

    /// What the host put in the request. The reply must echo every field unchanged; the scripts never interpret them.
    /// expectedEncodeRaster is the optional a7/a8 pair; it is echoed as raster.expected_encode_raster, not as a header field.
    public struct HostRequest: Equatable {
        public let captureToken: String, loadToken: String, path: String, session: String, opening: UInt64
        public let expectedEncodeRaster: PhotonEncodeRaster?
        public init(captureToken: String, loadToken: String, path: String, session: String, opening: UInt64, expectedEncodeRaster: PhotonEncodeRaster? = nil) {
            self.captureToken = captureToken; self.loadToken = loadToken; self.path = path; self.session = session; self.opening = opening
            self.expectedEncodeRaster = expectedEncodeRaster
        }
    }

    /// The scripts' DOC.sanitize of a path: control bytes removed, URL userinfo/query/fragment cut, trailing separators cut, basename, 120 bytes, "-" if empty.
    static func scriptSanitized(_ raw: String) -> [UInt8] {
        var b = Array(raw.utf8).filter { $0 >= 32 && $0 != 127 }
        let sep = Array("://".utf8)
        if let r = b.firstRange(of: sep) {
            let scheme = b[..<r.lowerBound]
            if let f = scheme.first, (f | 32) >= 97, (f | 32) <= 122, scheme.allSatisfy({ ($0 | 32) >= 97 && ($0 | 32) <= 122 || ($0 >= 48 && $0 <= 57) || $0 == 43 || $0 == 46 || $0 == 45 }) {
                let rest = b[r.upperBound...]
                if let end = rest.firstIndex(where: { $0 == 47 || $0 == 64 }), b[end] == 64 { b.removeSubrange(r.upperBound...end) }
            }
            if let q = b.firstIndex(where: { $0 == 63 || $0 == 35 }) { b.removeSubrange(q...) }
        }
        while let l = b.last, l == 47 || l == 92 { b.removeLast() }
        if let i = b.lastIndex(where: { $0 == 47 || $0 == 92 }) { b = Array(b[(i + 1)...]) }
        if b.count > 120 { b = Array(b[..<120]) }
        return b.isEmpty ? [45] : b
    }

    private struct Header: Decodable {
        let schema: String?, status: String?, epoch: Int?, ordinal: Int?, source_generation: Int?
        let missing: [String]?, refusals: [String]?
        let adaptive_initial: [String: Double?]?
        let capture_token: String?, host_load_token: String?, host_source_path: String?, host_load_session: String?, host_load_opening: String?
        let source_identity: SourceIdentity?
        let raster: RasterDTO?
        let load_receipt: LoadReceiptDTO?
        struct SourceIdentity: Decodable { let path: String?; let generation: Int? }
        struct RasterDTO: Decodable {
            let expected_encode_raster: WH?
            let observed_render_raster: Observed?
            let grain: GrainDTO?
            struct WH: Decodable { let width: Double?; let height: Double? }
            struct Observed: Decodable { let width: Double?; let height: Double?; let source: String? }
            struct GrainDTO: Decodable { let source_h: Double?; let output_h: Double?; let effective_h: Double?; let serial: Double?; let doc_gen: Double? }
        }
        struct LoadReceiptDTO: Decodable { let run_id: String?; let load_gen: String?; let load_path: String? }
    }
    private struct Body: Decodable { let look: PhotonLookSnapshot }

    private static func positiveInt(_ v: Double?) -> Int? {
        guard let v = v, v.isFinite, v > 0, v <= 999_999_999, v == v.rounded() else { return nil }
        return Int(v)
    }

    /// Decoded raster block, or a typed refusal. Runs only on the status-ok path: the scripts emit `raster` null only
    /// together with a refusal, so an ok reply without the block is not a /6 peer.
    private static func decodeRaster(_ dto: Header.RasterDTO?, request: HostRequest?) throws -> PhotonLookRaster {
        guard let dto = dto else { throw ExportRefusal.incompleteLook("ok snapshot has no raster block (the running scripts are not v12m)") }
        guard let ow = positiveInt(dto.observed_render_raster?.width), let oh = positiveInt(dto.observed_render_raster?.height) else {
            throw ExportRefusal.incompleteLook("observed render raster unavailable or invalid in an ok snapshot")
        }
        guard let os = dto.observed_render_raster?.source, os == "mpv-video-target-params" else {
            throw ExportRefusal.incompleteLook("observed render raster source is not mpv-video-target-params")
        }
        var expected: PhotonEncodeRaster?
        if let ew = dto.expected_encode_raster {
            guard let w = positiveInt(ew.width), let h = positiveInt(ew.height) else {
                throw ExportRefusal.incompleteLook("expected encode raster echo is malformed")
            }
            expected = PhotonEncodeRaster(width: w, height: h)
        }
        if let q = request {
            switch (q.expectedEncodeRaster, expected) {
            case (let sent?, let echoed?) where sent == echoed: break
            case (nil, nil): break
            case (_?, _?): throw ExportRefusal.incompleteLook("reply does not echo the expected encode raster")
            case (_?, nil): throw ExportRefusal.incompleteLook("reply does not echo the expected encode raster")
            case (nil, _?): throw ExportRefusal.incompleteLook("reply carries an expected encode raster the request did not send")
            }
        }
        var grain: PhotonLookRaster.Grain?
        if let g = dto.grain {
            func positiveOrNil(_ v: Double?, _ name: String) throws -> Double? {
                guard let v = v else { return nil }
                guard v.isFinite, v > 0 else { throw ExportRefusal.incompleteLook("grain raster \(name) is not a positive finite number") }
                return v
            }
            func finiteOrNil(_ v: Double?, _ name: String) throws -> Double? {
                guard let v = v else { return nil }
                guard v.isFinite else { throw ExportRefusal.incompleteLook("grain raster \(name) is not finite") }
                return v
            }
            grain = PhotonLookRaster.Grain(sourceH: try positiveOrNil(g.source_h, "source_h"), outputH: try positiveOrNil(g.output_h, "output_h"),
                                           effectiveH: try positiveOrNil(g.effective_h, "effective_h"),
                                           serial: try finiteOrNil(g.serial, "serial"), docGen: try finiteOrNil(g.doc_gen, "doc_gen"))
        }
        return PhotonLookRaster(expectedEncode: expected, observedRender: .init(width: ow, height: oh, source: os), grain: grain)
    }

    /// Decoded load receipt, or a typed refusal. The receipt is emitted unconditionally by v12m, so it is required.
    private static func decodeLoadReceipt(_ dto: Header.LoadReceiptDTO?) throws -> PhotonLoadReceipt {
        guard let dto = dto else { throw ExportRefusal.incompleteLook("snapshot has no load receipt (the running scripts are not v12c or newer)") }
        guard let runId = dto.run_id, runId.range(of: "^[0-9a-f]+-[0-9a-f]+-[0-9a-f]+$", options: .regularExpression) != nil else {
            throw ExportRefusal.incompleteLook("load receipt run id is malformed")
        }
        guard let genText = dto.load_gen else { throw ExportRefusal.incompleteLook("load receipt carries no load_gen") }
        let gen: PhotonLoadReceipt.LoadGen
        if genText == "unknown" { gen = .unknown }
        else if genText.range(of: "^(0|[1-9][0-9]*)$", options: .regularExpression) != nil, let v = Int64(genText) { gen = .known(v) }
        else { throw ExportRefusal.incompleteLook("load receipt load_gen is not a canonical decimal or \"unknown\"") }
        guard let path = dto.load_path else { throw ExportRefusal.incompleteLook("load receipt carries no load_path") }
        return PhotonLoadReceipt(runId: runId, loadGen: gen, loadPath: path)
    }

    /// The (run_id, load_gen) current binding: same run must never step backward or latch unknown. A run-id change is a
    /// chain rebase, NOT a verified restart: only expectedRunId (bound from the live producer) proves the current run.
    private static func bindLoadReceipt(_ new: PhotonLoadReceipt, current: PhotonLoadReceipt?) throws {
        guard let current = current, new.runId == current.runId else { return }   // no baseline, or a rebase (unverified without expectedRunId)
        if case .unknown = new.loadGen { throw ExportRefusal.incompleteLook("load generation latched unknown within the same run") }
        if case .known(let n) = new.loadGen, case .known(let c) = current.loadGen, n < c {
            throw ExportRefusal.incompleteLook("load generation stepped backward within the same run (\(n) < \(c))")
        }
    }

    public static func decode(json: String, expected: PhotonExpectedEpoch = .any, request: HostRequest? = nil,
                              currentLoadReceipt: PhotonLoadReceipt? = nil, expectedRunId: String? = nil) throws -> PhotonLookEnvelope {
        let data = Data(json.utf8)
        let h: Header
        do { h = try JSONDecoder().decode(Header.self, from: data) } catch { throw ExportRefusal.incompleteLook("snapshot reply is not the expected JSON envelope") }
        guard h.schema == schema else { throw ExportRefusal.incompleteLook("snapshot schema \(h.schema ?? "none") is not supported: this host requires \(schema) and there is no fallback for an unsupported script version") }
        guard let missing = h.missing, let refusals = h.refusals else { throw ExportRefusal.incompleteLook("snapshot envelope has no refusals/missing lists") }
        guard h.status == "ok" else {
            let why = (refusals + missing.map { "missing \($0)" }).prefix(4).joined(separator: "; ")
            throw ExportRefusal.incompleteLook("the scripts refused the capture" + (why.isEmpty ? "" : ": " + why))
        }
        guard refusals.isEmpty, missing.isEmpty else { throw ExportRefusal.incompleteLook("status ok but refusals or missing properties are listed") }
        guard let gen = h.source_generation, gen >= 0 else { throw ExportRefusal.incompleteLook("snapshot has no source generation") }
        // The scripts emit ordinal null whenever their frozen ordinal is negative (photon.lua: `(epoch ~= nil and frz.ordinal >= 0) and frz.ordinal or nil`), so
        // (epoch set, ordinal null) is a LEGITIMATE state: the epoch is active and no request ordinal is reported. The only mixed state is an ordinal WITHOUT an epoch.
        guard h.epoch != nil || h.ordinal == nil else { throw ExportRefusal.incompleteLook("an ordinal is reported without an export epoch (mixed epoch state)") }
        if let e = h.epoch, e <= 0 { throw ExportRefusal.incompleteLook("epoch \(e) out of range") }
        if let o = h.ordinal, o < 0 { throw ExportRefusal.incompleteLook("ordinal \(o) out of range") }
        switch expected {
        case .any: break
        case .notStarted: guard h.epoch == nil else { throw ExportRefusal.incompleteLook("an export epoch is already active in the scripts") }
        case .exactly(let e, let o): guard h.epoch == e, h.ordinal == o else { throw ExportRefusal.incompleteLook("capture is from epoch \(h.epoch.map(String.init) ?? "none")/\(h.ordinal.map(String.init) ?? "none"), expected \(e)/\(o)") }
        }
        if let q = request {
            guard h.capture_token == q.captureToken else { throw ExportRefusal.incompleteLook("reply does not echo this request's capture token") }
            guard h.host_load_token == q.loadToken else { throw ExportRefusal.incompleteLook("reply does not echo the host load token") }
            guard h.host_source_path == q.path else { throw ExportRefusal.incompleteLook("reply does not echo the host source path") }
            guard h.host_load_session == q.session else { throw ExportRefusal.incompleteLook("reply does not echo the host load session") }
            guard h.host_load_opening == String(q.opening) else { throw ExportRefusal.incompleteLook("reply does not echo the host load opening") }
            guard let sp = h.source_identity?.path, Array(sp.utf8) == scriptSanitized(q.path) else { throw ExportRefusal.incompleteLook("the scripts report another source than the host's") }
        }
        let raster = try decodeRaster(h.raster, request: request)
        let loadReceipt = try decodeLoadReceipt(h.load_receipt)
        if let expectedRunId = expectedRunId, loadReceipt.runId != expectedRunId {
            throw ExportRefusal.incompleteLook("load receipt is from another run than the live producer's (replay A-B-A is not a new baseline)")
        }
        try bindLoadReceipt(loadReceipt, current: currentLoadReceipt)
        let body: Body
        do { body = try JSONDecoder().decode(Body.self, from: data) }
        catch let e as ExportRefusal { throw e }
        catch { throw ExportRefusal.incompleteLook("snapshot look is not the expected shape") }
        let look = body.look
        for name in requiredScripts {
            guard let map = look.scripts[name] else { throw ExportRefusal.incompleteLook("no control map for script '\(name)'") }
            guard map["_script"] == name else { throw ExportRefusal.incompleteLook("control map identity mismatch for '\(name)'") }
            guard let g = map["_load_gen"].flatMap({ Int($0) }), g == gen else { throw ExportRefusal.incompleteLook("controls of '\(name)' belong to another file load (stale or mixed generation)") }
            if name != "photon" { guard let r = map["_rev"].flatMap({ Double($0) }), r >= 1 else { throw ExportRefusal.incompleteLook("no producer revision in controls of '\(name)'") } }
        }
        for name in look.scripts.keys where !requiredScripts.contains(name) { throw ExportRefusal.incompleteLook("unexpected script '\(name)' in the capture") }
        let adaptive = (h.adaptive_initial ?? [:]).compactMapValues { $0 }
        return PhotonLookEnvelope(epoch: h.epoch, ordinal: h.ordinal, sourceGeneration: gen, adaptiveInitial: adaptive, raster: raster,
                                  loadReceipt: loadReceipt, producerRunVerified: expectedRunId != nil, look: look)
    }
}

// MARK: - PhotonLookSnapshot.swift

/// Identity of what renders the look; a different render stack must not resume or be mistaken for the same look.
public struct PhotonRenderIdentity: Codable, Equatable {
    public let mpvBuild: String
    public let providerLockSHA256: String
    public let scriptHashes: [String: String]     // script name -> content hash, one per script in the look
    public init(mpvBuild: String, providerLockSHA256: String, scriptHashes: [String: String]) {
        self.mpvBuild = mpvBuild; self.providerLockSHA256 = providerLockSHA256; self.scriptHashes = scriptHashes
    }
}

/// Snapshot of the render state "as seen" (F1). Display state is never baked.
/// Every construction path (init, JSON decode) runs the same validation; fields are not publicly mutable.
public struct PhotonLookSnapshot: Codable, Equatable {
    public static let schemaVersion = 1
    /// All F1 properties must be present in a snapshot (empty-string value = unset). A partial snapshot is refused.
    public static let requiredProperties: Set<String> = ["glsl-shaders", "glsl-shader-opts", "gamma", "target-peak",
                                                        "video-crop", "video-rotate", "video-aspect-override", "deinterlace",
                                                        "target-trc", "target-contrast"]
    public static let neverBaked: [String] = ["backlight", "ambient", "dimming", "zoom", "pan", "panscan", "osd", "hud", "stereo", "vr"]

    public private(set) var schemaVersion: Int
    public private(set) var scripts: [String: [String: String]]   // photon, photon_grain, ... -> user controls
    public private(set) var properties: [String: String]          // F1 properties by mpv name
    public private(set) var renderIdentity: PhotonRenderIdentity

    public init(scripts: [String: [String: String]], properties: [String: String], renderIdentity: PhotonRenderIdentity) throws {
        self.schemaVersion = PhotonLookSnapshot.schemaVersion
        self.scripts = scripts; self.properties = properties; self.renderIdentity = renderIdentity
        try validate()
    }

    private enum CodingKeys: String, CodingKey { case schemaVersion, scripts, properties, renderIdentity }

    public init(from decoder: Decoder) throws {
        let c: KeyedDecodingContainer<CodingKeys>
        do { c = try decoder.container(keyedBy: CodingKeys.self) } catch { throw ExportRefusal.incompleteLook("not an object") }
        func need<T: Decodable>(_ k: CodingKeys, _ t: T.Type) throws -> T {
            guard c.contains(k), let v = try? c.decode(t, forKey: k) else { throw ExportRefusal.incompleteLook("missing or malformed '\(k.stringValue)'") }
            return v
        }
        schemaVersion = try need(.schemaVersion, Int.self)
        scripts = try need(.scripts, [String: [String: String]].self)
        properties = try need(.properties, [String: String].self)
        renderIdentity = try need(.renderIdentity, PhotonRenderIdentity.self)
        try validate()
    }

    /// Re-run at plan time: a look that was valid once is not trusted blindly.
    public func validate() throws {
        guard schemaVersion == PhotonLookSnapshot.schemaVersion else { throw ExportRefusal.incompleteLook("schema version \(schemaVersion) is not \(PhotonLookSnapshot.schemaVersion)") }
        for k in properties.keys where !PhotonLookSnapshot.requiredProperties.contains(k) {
            throw ExportRefusal.invalidLook("property '\(k)' is not part of the render state")
        }
        let missing = PhotonLookSnapshot.requiredProperties.subtracting(properties.keys)
        guard missing.isEmpty else { throw ExportRefusal.incompleteLook("missing properties \(missing.sorted())") }
        let all = Array(scripts.keys) + scripts.values.flatMap { $0.keys }
        for k in all {
            let l = k.lowercased()
            if PhotonLookSnapshot.neverBaked.contains(where: { l.contains($0) }) { throw ExportRefusal.invalidLook("'\(k)' is display state and is never baked") }
        }
        for v in properties.values + scripts.values.flatMap({ $0.values }) where PhotonValueText.looksLikeNativeDump(v) {
            throw ExportRefusal.invalidLook("value is a native object dump, not a serialized value")
        }
        let id = renderIdentity
        guard !id.mpvBuild.isEmpty, !id.providerLockSHA256.isEmpty else { throw ExportRefusal.incompleteLook("render identity is empty") }
        guard PhotonValueText.isSHA256Hex(id.providerLockSHA256) else { throw ExportRefusal.incompleteLook("provider lock is not a SHA-256") }
        for name in scripts.keys {
            guard let h = id.scriptHashes[name], !h.isEmpty else { throw ExportRefusal.incompleteLook("no content hash for script '\(name)'") }
            guard PhotonValueText.isSHA256Hex(h) else { throw ExportRefusal.incompleteLook("hash for script '\(name)' is not a SHA-256") }
        }
        for name in id.scriptHashes.keys where scripts[name] == nil { throw ExportRefusal.incompleteLook("hash for unknown script '\(name)'") }
    }

    public static func decode(json: Data) throws -> PhotonLookSnapshot {
        do { return try JSONDecoder().decode(PhotonLookSnapshot.self, from: json) }
        catch let e as ExportRefusal { throw e }
        catch { throw ExportRefusal.incompleteLook("not the expected JSON shape") }
    }
}

/// Native value from the player, before it becomes a property string.
public enum PhotonValue: Equatable, Codable {
    case unset, text(String), number(Double), bool(Bool), list([PhotonValue])

    private enum Key: String, CodingKey { case unset, text, number, bool, list }

    /// Lossless typed form: exactly one tag per value. Text "" and unset differ; text "1" and number 1 differ; lists nest.
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: Key.self)
        guard c.allKeys.count == 1, let k = c.allKeys.first else { throw ExportRefusal.invalidLook("typed value needs exactly one tag") }
        switch k {
        case .unset: self = .unset
        case .text: self = .text(try c.decode(String.self, forKey: .text))
        case .number:
            let d = try c.decode(Double.self, forKey: .number)
            guard d.isFinite else { throw ExportRefusal.invalidLook("number is not finite") }
            self = .number(d)
        case .bool: self = .bool(try c.decode(Bool.self, forKey: .bool))
        case .list: self = .list(try c.decode([PhotonValue].self, forKey: .list))
        }
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: Key.self)
        switch self {
        case .unset: try c.encode(true, forKey: .unset)
        case .text(let t): try c.encode(t, forKey: .text)
        case .number(let d):
            guard d.isFinite else { throw ExportRefusal.invalidLook("number is not finite") }
            try c.encode(d, forKey: .number)
        case .bool(let b): try c.encode(b, forKey: .bool)
        case .list(let l): try c.encode(l, forKey: .list)
        }
    }
}

/// Producer/host-side contract: native values travel as typed JSON (lossless), and only values with one defined mpv string form
/// become a property string. A list has no string form without a per-key rule, so it is refused here, never comma-joined.
public enum PhotonValueText {
    public static func encodeJSON(_ v: PhotonValue) throws -> String {
        try refuseDumps(v)
        let e = JSONEncoder(); e.outputFormatting = [.sortedKeys]
        return String(decoding: try e.encode(v), as: UTF8.self)
    }

    public static func decodeJSON(_ s: String) throws -> PhotonValue {
        let v: PhotonValue
        do { v = try JSONDecoder().decode(PhotonValue.self, from: Data(s.utf8)) }
        catch let e as ExportRefusal { throw e }
        catch { throw ExportRefusal.incompleteLook("typed value is not valid JSON") }
        try refuseDumps(v)
        return v
    }

    /// mpv option string for scalars: unset and "" -> "", text as is, number plain, bool yes/no. Lists are refused.
    public static func mpvString(_ v: PhotonValue) throws -> String {
        try refuseDumps(v)
        switch v {
        case .unset: return ""
        case .text(let s): return s
        case .number(let d):
            guard d.isFinite else { throw ExportRefusal.invalidLook("number is not finite") }
            return d == d.rounded() && abs(d) < 1e15 ? String(Int64(d)) : String(d)
        case .bool(let b): return b ? "yes" : "no"
        case .list: throw ExportRefusal.invalidLook("a list has no defined mpv string form without a per-key rule")
        }
    }

    private static func refuseDumps(_ v: PhotonValue) throws {
        switch v {
        case .text(let s): if looksLikeNativeDump(s) { throw ExportRefusal.invalidLook("native object dump") }
        case .list(let l): for x in l { try refuseDumps(x) }
        default: break
        }
    }

    /// Lua tostring(table) and friends ("table: 0x...", "function: 0x...", "userdata: 0x...").
    public static func looksLikeNativeDump(_ s: String) -> Bool {
        for p in ["table: 0x", "function: 0x", "userdata: 0x", "thread: 0x"] where s.contains(p) { return true }
        return false
    }

    /// A real SHA-256: 64 lowercase hex characters. A short or djb2-shaped hash is not accepted.
    public static func isSHA256Hex(_ s: String) -> Bool {
        s.utf8.count == 64 && s.utf8.allSatisfy { ($0 >= 48 && $0 <= 57) || ($0 >= 97 && $0 <= 102) }
    }
}

// MARK: - RendererHandoffBinding.swift

/// The signal metadata the probe could actually read from the source. Every field is optional
/// except the frame path bit depth: an unread field stays nil and is resolved by the planner
/// (probe wins, then render intent, then a proven contract), never defaulted. This is the
/// handoff shape the binding consumes; ExportSource cannot serve here because its transfer
/// field defaults to SDR and cannot represent "unknown".
public struct ProbedSignalMetadata: Equatable {
    public var primaries: ColorPrimaries?
    public var transfer: TransferKind?
    public var matrix: ColorMatrix?
    public var range: VideoSignalRange?
    /// Bits per component the frame path actually carries (16-bit container of 10-bit data counts as its real depth).
    public var frameBitDepth: Int
    public var provenContract: ProvenSignalContract?
    public var masteringDisplay: MasterDisplay?
    public var lightStatistics: MeasuredLightStatistics?
    public var dynamicMetadata: DynamicMetadata

    public init(primaries: ColorPrimaries? = nil, transfer: TransferKind? = nil,
                matrix: ColorMatrix? = nil, range: VideoSignalRange? = nil,
                frameBitDepth: Int, provenContract: ProvenSignalContract? = nil,
                masteringDisplay: MasterDisplay? = nil, lightStatistics: MeasuredLightStatistics? = nil,
                dynamicMetadata: DynamicMetadata = .none) {
        self.primaries = primaries; self.transfer = transfer; self.matrix = matrix; self.range = range
        self.frameBitDepth = frameBitDepth
        self.provenContract = provenContract
        self.masteringDisplay = masteringDisplay
        self.lightStatistics = lightStatistics
        self.dynamicMetadata = dynamicMetadata
    }
}

/// The render stage's actual handoff statement: which render path baked the frames, with what
/// explicit transfer intent, from which validated look snapshot and source epoch, and what the
/// look did to the pixels. The renderer reports these; the binding never invents them.
public struct RenderHandoffState: Equatable {
    public var look: PhotonLook
    public var sourceEpoch: String
    public var renderPath: RenderPath
    /// Explicit transfer intent of the render. Nil = the render stage makes no statement.
    public var transferIntent: TransferKind?
    public var framesBakedAsSeen: Bool
    public var colorPreservationValidated: Bool
    /// True when any look processing touched pixels (grain, gamma, target peak, filters).
    public var pixelsModifiedByLook: Bool
    /// True when the look remapped primaries (gamut mapping).
    public var gamutRemappedByLook: Bool

    public init(look: PhotonLook, sourceEpoch: String, renderPath: RenderPath,
                transferIntent: TransferKind?, framesBakedAsSeen: Bool,
                colorPreservationValidated: Bool, pixelsModifiedByLook: Bool,
                gamutRemappedByLook: Bool = false) {
        self.look = look; self.sourceEpoch = sourceEpoch; self.renderPath = renderPath
        self.transferIntent = transferIntent; self.framesBakedAsSeen = framesBakedAsSeen
        self.colorPreservationValidated = colorPreservationValidated
        self.pixelsModifiedByLook = pixelsModifiedByLook
        self.gamutRemappedByLook = gamutRemappedByLook
    }
}

/// The bound pair ColorPlan.plan consumes: the frame description assembled from the probe and
/// the render proof assembled from the handoff, cross-checked so a contradiction between the
/// probed metadata and the render values refuses here, at the handoff boundary, with the same
/// typed refusals the planner uses (no parallel error vocabulary).
public struct BoundRendererHandoff: Equatable {
    public var frames: FrameColorDescription
    public var evidence: RenderEvidence
}

public enum RendererHandoffBinding {
    /// Bind probed metadata to the render handoff. Refusal order follows the planner's:
    /// render proof first, then transfer contradiction, then HDR path/depth gates.
    /// "Unknown HDR" has no native escape: on HDR signal evidence an unresolved transfer
    /// refuses as unknownHDRTransfer, and an HDR signal on the display-referred SDR path
    /// refuses as hdrRenderTransformMissing — HDR is never guessed and SDR is never relabelled.
    public static func bind(probe: ProbedSignalMetadata, render: RenderHandoffState) throws -> BoundRendererHandoff {
        guard render.framesBakedAsSeen else { throw ColorRefusal.framesNotBakedAsSeen }
        guard !render.sourceEpoch.isEmpty else { throw ColorRefusal.missingRenderProof("source epoch is empty") }

        let hdrEvidence = probe.dynamicMetadata.dolbyVision != nil || probe.dynamicMetadata.hdr10Plus
            || probe.primaries == .bt2020 || probe.masteringDisplay != nil
        let resolvedTransfer: TransferKind?
        if let probed = probe.transfer {
            if let intent = render.transferIntent, intent != probed {
                throw ColorRefusal.renderTransferMismatch(intent: intent.displayName, frame: probed.displayName)
            }
            resolvedTransfer = probed
        } else if let intent = render.transferIntent {
            resolvedTransfer = intent
        } else if hdrEvidence {
            throw ColorRefusal.unknownHDRTransfer
        } else {
            resolvedTransfer = nil
        }

        if let t = resolvedTransfer, t.isHighDynamicRange {
            guard render.renderPath == .sceneReferredHDR else { throw ColorRefusal.hdrRenderTransformMissing }
            guard probe.frameBitDepth >= 10 else { throw ColorRefusal.hdrRequiresTenBitFramePath(bits: probe.frameBitDepth) }
        }

        let frames = FrameColorDescription(
            primaries: probe.primaries, transfer: probe.transfer, matrix: probe.matrix, range: probe.range,
            bitDepth: probe.frameBitDepth,
            provenContract: probe.provenContract,
            sourceMasteringDisplay: probe.masteringDisplay,
            sourceLightStatistics: probe.lightStatistics,
            dynamicMetadata: probe.dynamicMetadata,
            pixelsModifiedByLook: render.pixelsModifiedByLook,
            gamutRemappedByLook: render.gamutRemappedByLook)
        let evidence = RenderEvidence(
            look: render.look, sourceEpoch: render.sourceEpoch, renderPath: render.renderPath,
            transferIntent: render.transferIntent, framesBakedAsSeen: render.framesBakedAsSeen,
            colorPreservationValidated: render.colorPreservationValidated)
        return BoundRendererHandoff(frames: frames, evidence: evidence)
    }
}
