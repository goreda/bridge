import Foundation

/// Source-space crop, independent of playback seek or decoder state. Strictly
/// validated once; the renderer snapshots it into each admitted frame lease.
public struct SourceCrop: Equatable, Sendable {
    public let x: Double, y: Double, width: Double, height: Double
    public init?(x: Double, y: Double, width: Double, height: Double) {
        guard [x,y,width,height].allSatisfy(\.isFinite), x >= 0, y >= 0,
              width > 0, height > 0, x+width <= 1, y+height <= 1 else {return nil}
        self.x=x;self.y=y;self.width=width;self.height=height
    }
    public static let full = SourceCrop(x:0,y:0,width:1,height:1)!
    public func apply(to u: inout FrameUniforms) {
        u.cropX=Float(x);u.cropY=Float(y);u.cropW=Float(width);u.cropH=Float(height)
    }
}
public enum SourceCropOutcome: Equatable, Sendable {
    case applied, refusedInvalid, refusedNotOpen, refusedSealed, refusedStaleSession
}

/// Screen-space output geometry shared by native stage and presenter.
/// UV crop does not change pan units. Unset means aspect-fit, never stretch.
public enum StageGeometry {
    public static func quad(uniforms u: FrameUniforms, drawableWidth: Int, drawableHeight: Int) -> [Float]? {
        guard FrameUniformABI.valid(u), drawableWidth > 0, drawableHeight > 0,
              let transform = HostTransform(panX: Double(u.panX), panY: Double(u.panY),
                                            log2Zoom: Double(u.log2Zoom)),
              let fit = FrameUniformABI.FitID(rawValue: u.fitModeID) else { return nil }
        let w = Double(u.frameWidth) * Double(u.cropW)
        let h = Double(u.frameHeight) * Double(u.cropH)
        let dw = Double(drawableWidth), dh = Double(drawableHeight)
        let scale: Double
        switch fit {
        case .unset, .fit: scale = min(dw / w, dh / h)
        case .fill: scale = max(dw / w, dh / h)
        case .stretch: scale = 1
        }
        let sx = fit == .stretch ? 1 : w * scale / dw
        let sy = fit == .stretch ? 1 : h * scale / dh
        var q = hostTransformQuad(scaleX: sx, scaleY: sy, transform)
        let x = u.cropX, y = u.cropY, r = x + u.cropW, b = y + u.cropH
        q[2] = x; q[3] = y; q[6] = x; q[7] = b
        q[10] = r; q[11] = y; q[14] = r; q[15] = b
        return q.allSatisfy(\.isFinite) ? q : nil
    }
}

/// These flags describe intent, not an implemented color transform.
public enum StageColorRefusal: Error, Equatable, Sendable {
    case invalidPayload
    case p12PixelMappingUnavailable
    case gamutConversionUnavailable
    case softwareToneMapperUnavailable
}
public enum StageColorAdmission {
    /// An off/identity plan must preserve extended values, including HDR.
    /// Bit 1 requests relative-colorimetric gamut conversion, not a no-op.
    /// Bit 0 requests an actual software mapper, not a Metal fallback.
    public static func identity(_ u: FrameUniforms) -> Result<Void, StageColorRefusal> {
        guard FrameUniformABI.valid(u) else { return .failure(.invalidPayload) }
        if u.flags & 1 != 0 { return .failure(.softwareToneMapperUnavailable) }
        if u.flags & 2 != 0 { return .failure(.gamutConversionUnavailable) }
        guard u.toneCurveID == 0, u.saturation == 1 else { return .failure(.p12PixelMappingUnavailable) }
        return .success(())
    }
}

/// P12 source policy, not a pixel implementation. Source: shipped mpv.conf
/// 975da1d4, SHA256 b7f7e571f43c67cbda1439ee2c5bd713825a9011b1c67b3901ac6cd587d397cd.
/// No transition/knee or target peak is invented from a profile name.
public enum P12Profile: Equatable, Sendable {
    case sdr, hdr, dolbyVision
    /// The key's own presence, not a name: [sdr-fix] carries no tone-mapping
    /// line at all, so sdr answers the empty string and the seam reads it as
    /// `.empty` (nothing configured) rather than as a value to interpret.
    public var toneMapping: String { switch self { case .sdr: return ""; case .hdr: return "mobius"; case .dolbyVision: return "auto" } }
    public var targetTransfer: String? { switch self { case .sdr: return nil; case .hdr: return "bt.1886"; case .dolbyVision: return "pq" } }
    public var saturationAdjustment: Int? { self == .hdr ? -10 : nil }
    public var gamutMapping: String? { self == .hdr ? "perceptual" : nil }
    /// DV ICC is expressly excluded by P12 until verified.
    public var requiresICC: Bool { self == .hdr }
}

// MARK: - HDR configuration seam (in2-191, in2-192, in2-193)
//
// The shipped mpv.conf carries three keys for HDR: `tone-mapping`,
// `gamut-mapping-mode` and `saturation`. P12Profile above transcribes their
// values as literals, and until now nothing in this module read them as
// configuration: a string was carried and never consulted, so a value the
// module has no answer for could not be refused either. The three seams below
// are the one place a configured value becomes a typed decision. Each one
// refuses what it cannot honour: none invents a default, none falls back
// silently to `none` or `mobius`, and the saturation band refuses instead of
// clamping. Two failures stay apart on purpose: a key that is absent is
// `.empty`, a key that is present with a value this module does not know is
// `.unknownValue`, and neither is ever read as the other.

public struct ToneMappingSelection: Equatable, Sendable {
    public let curve: ToneMapCurve
    public let wireID: UInt32
    public init(curve: ToneMapCurve, wireID: UInt32) { self.curve = curve; self.wireID = wireID }
}

public enum ToneMappingRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// No configured value, or a blank one: the key is absent. The caller
    /// leaves the plan's curveOverride nil and the policy picks, which is what
    /// the module does today. This is not the same as a value it cannot read.
    case empty
    /// `auto` is the product's own policy value (P12Profile:73 for dolbyVision),
    /// not a typo: it is a value the module knows and hands to the policy.
    case policyDecides(reported: String)
    /// The key is present and its value is not one this module knows. mpv has
    /// tone-map modes with no curve here (bt.2390, spline, st2094-40, ...);
    /// each is carried as passed and none falls back silently.
    case unknownValue(reported: String)
    public var description: String {
        switch self {
        case .empty: return "tone-mapping: no configured value"
        case .policyDecides(let reported): return "tone-mapping: \(reported) is decided by the color policy"
        case .unknownValue(let reported): return "tone-mapping: unknown value \(reported)"
        }
    }
}

/// The configured tone-mapping value as the module's own curve. The match is
/// `ToneMapCurve(rawValue:)`, case-sensitive, and the wire ID comes from
/// FrameUniforms.curveID rather than being re-derived here.
public func selectToneCurve(configured: String?) -> Result<ToneMappingSelection, ToneMappingRefusal> {
    guard let raw = configured?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
        return .failure(.empty)
    }
    if raw == "auto" { return .failure(.policyDecides(reported: raw)) }
    guard let curve = ToneMapCurve(rawValue: raw) else { return .failure(.unknownValue(reported: raw)) }
    return .success(ToneMappingSelection(curve: curve, wireID: FrameUniforms.curveID(curve)))
}

public struct GamutSelection: Equatable, Sendable {
    public let mode: GamutMode
    public let wireID: UInt32
    public init(mode: GamutMode, wireID: UInt32) { self.mode = mode; self.wireID = wireID }
}

public enum GamutRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// No configured value, or a blank one: the caller keeps the plan default
    /// (`perceptual`). Absent is not unknown.
    case empty
    case policyDecides(reported: String)
    case unknownValue(reported: String)
    public var description: String {
        switch self {
        case .empty: return "gamut-mapping-mode: no configured value"
        case .policyDecides(let reported): return "gamut-mapping-mode: \(reported) is decided by the color policy"
        case .unknownValue(let reported): return "gamut-mapping-mode: unknown value \(reported)"
        }
    }
}

/// The configured gamut mode as the module's own GamutMode. Two spellings are
/// accepted for the second mode: `relative` (the profile's spelling) and
/// `relativeColorimetric` (the module's raw value). Case-sensitive; the wire ID
/// comes from FrameUniforms.gamutID.
public func selectGamutMode(configured: String?) -> Result<GamutSelection, GamutRefusal> {
    guard let raw = configured?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
        return .failure(.empty)
    }
    if raw == "auto" { return .failure(.policyDecides(reported: raw)) }
    let mode: GamutMode?
    switch raw {
    case "perceptual": mode = .perceptual
    case "relative", "relativeColorimetric": mode = .relativeColorimetric
    default: mode = nil
    }
    guard let m = mode else { return .failure(.unknownValue(reported: raw)) }
    return .success(GamutSelection(mode: m, wireID: FrameUniforms.gamutID(m)))
}

public struct SaturationSelection: Equatable, Sendable {
    public let configuredPercent: Double
    public let factor: Double
    public init(configuredPercent: Double, factor: Double) {
        self.configuredPercent = configuredPercent; self.factor = factor
    }
}

public enum SaturationRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// No configured value, or a blank one: the caller keeps the plan default of 1.
    case empty
    case notANumber(reported: String)
    /// Outside the uniform's own 0...2 band. Refused, never clamped.
    case outOfBand(reported: String)
    public var description: String {
        switch self {
        case .empty: return "saturation: no configured value"
        case .notANumber(let reported): return "saturation: \(reported) is not a number"
        case .outOfBand(let reported): return "saturation: \(reported) percent is outside the -100...+100 band"
        }
    }
}

/// The configured mpv percentage as the uniform's factor: 1.0 + percent/100,
/// inside the 0...2 band FrameUniformABI.valid enforces, 1 meaning unchanged.
/// -100 and +100 are the edges and are accepted; -101 and +101 are refused.
public func selectSaturation(configured: String?) -> Result<SaturationSelection, SaturationRefusal> {
    guard let raw = configured?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
        return .failure(.empty)
    }
    guard let percent = Double(raw), percent.isFinite else { return .failure(.notANumber(reported: raw)) }
    let factor = 1.0 + percent / 100.0
    guard factor.isFinite, (0.0...2.0).contains(factor) else { return .failure(.outOfBand(reported: raw)) }
    return .success(SaturationSelection(configuredPercent: percent, factor: factor))
}

extension P12Profile {
    /// The profile's own name, spelled as the receipt strings carry it.
    public var name: String { switch self { case .sdr: return "sdr"; case .hdr: return "hdr"; case .dolbyVision: return "dolbyVision" } }
    /// Derived from the profile's own peak-compute selection instead of the
    /// literal `false` this type used to answer, so the switch and the seam
    /// cannot disagree. All three shipped rows carry `no`, so every profile
    /// still answers false.
    public var computeDynamicPeak: Bool { PeakComputeSelection.forProfile(self).compute == .measured }
    // The three configured values above, read through the seams. Measured
    // against the shipped mpv.conf (sha256 b7f7e571...): hdr reads as
    // mobius (id 2) / perceptual (id 0) / -10 -> 0.9, dolbyVision as auto ->
    // .policyDecides, and sdr as the absent key -> .empty, because [sdr-fix]
    // carries no tone-mapping line at all.
    public var toneMappingSelection: Result<ToneMappingSelection, ToneMappingRefusal> {
        selectToneCurve(configured: toneMapping)
    }
    public var gamutSelection: Result<GamutSelection, GamutRefusal> {
        selectGamutMode(configured: gamutMapping)
    }
    public var saturationSelection: Result<SaturationSelection, SaturationRefusal> {
        selectSaturation(configured: saturationAdjustment.map(String.init))
    }
}

// MARK: - Surface intent (CONF-global-target-colorspace-hint)

/// One decision from three booleans: the configured hint, the decoder's report
/// and the screen's EDR support. `SurfaceIntent` mirrors the presenter's
/// `HDRNegotiatedIntent` (GorAVMetalPresenter/core/HDRSurfaceState.swift:22-25)
/// and is declared here because that module does not build on Linux, so a test
/// of this decision could not run beside it. Nothing here imports the Metal
/// module, and HDRSurfaceState.swift is not edited.
public enum SurfaceIntent: String, Equatable, Sendable, CaseIterable {
    case nativeSDR
    case nativeHDR
    case tonemappedHDRtoSDR
}

/// The reasons this decision can produce. `noExtendedDynamicRangeHeadroom`
/// mirrors `PresenterHDRFallbackReason` (HDRSurfaceState.swift:83).
/// `hintDisabled` has no presenter counterpart yet: the presenter's
/// `PresenterHDRSurfaceKind.toneMapped` carries a policy, not a reason
/// (:95-98, :172-173), so the presenter enum gains this case when the call
/// site lands. The reason is named here first so the decision cannot answer
/// "tone-mapped" without saying why.
public enum SurfaceIntentReason: String, Equatable, Sendable {
    case hintDisabled
    case noExtendedDynamicRangeHeadroom
}

public struct SurfaceIntentDecision: Equatable, Sendable {
    public let intent: SurfaceIntent
    /// Non-nil exactly when `intent` is `.tonemappedHDRtoSDR`.
    public let reason: SurfaceIntentReason?

    public init(intent: SurfaceIntent, reason: SurfaceIntentReason?) {
        self.intent = intent
        self.reason = reason
    }
}

/// With `target-colorspace-hint=no` (mpv.conf:16) no combination of inputs may
/// answer `.nativeHDR`: the owner turned the negotiated-HDR surface off in the
/// profile, so an HDR stream is tone-mapped whatever the screen reports. With
/// the hint on, an HDR stream on a screen with no EDR headroom is the only
/// other tone-map, and it names that reason.
public func decideSurfaceIntent(hintEnabled: Bool,
                                decoderIsHDR: Bool,
                                screenSupportsEDR: Bool) -> SurfaceIntentDecision {
    guard hintEnabled else {
        return decoderIsHDR
            ? SurfaceIntentDecision(intent: .tonemappedHDRtoSDR, reason: .hintDisabled)
            : SurfaceIntentDecision(intent: .nativeSDR, reason: nil)
    }
    guard decoderIsHDR else {
        return SurfaceIntentDecision(intent: .nativeSDR, reason: nil)
    }
    return screenSupportsEDR
        ? SurfaceIntentDecision(intent: .nativeHDR, reason: nil)
        : SurfaceIntentDecision(intent: .tonemappedHDRtoSDR, reason: .noExtendedDynamicRangeHeadroom)
}

// MARK: - Peak compute (CONF-hdr-fix / CONF-dolby-vision / CONF-sdr-fix hdr-compute-peak)

/// `no` means the peaks are carried: the signalled source peak when the stream
/// signals one, the per-TRC default otherwise, and the display peak the target
/// was built with. `yes` means measured, which is a presenter/GPU path this
/// module does not have, so it is answered with a refusal rather than with the
/// carried numbers under a measured label.
public enum PeakCompute: Equatable, Sendable {
    case carried, measured
}

public struct PeakComputeSelection: Equatable, Sendable {
    public let compute: PeakCompute
    public let receipt: String

    public init(compute: PeakCompute, receipt: String) {
        self.compute = compute
        self.receipt = receipt
    }

    /// The shipped reading of the three rows - mpv.conf:106 [sdr-fix],
    /// :149 [hdr-fix] and :195 [dolby-vision] all carry `no` - so every profile
    /// selects `carried`. This is the shipped-value answer, not a claim that a
    /// configuration file was read at runtime; `selectPeakCompute(_:)` is the
    /// seam that reads a configured string.
    public static func forProfile(_ profile: P12Profile) -> PeakComputeSelection {
        PeakComputeSelection(compute: .carried, receipt: "compute-peak:\(profile.name):carried")
    }
}

public enum PeakComputeRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case empty
    case unknownValue(reported: String)
    case measurementNotAvailable

    public var description: String {
        switch self {
        case .empty:
            return "hdr-compute-peak: no value configured"
        case .unknownValue(let reported):
            return "hdr-compute-peak: unknown value \"\(reported)\" (the profile rows carry no or yes)"
        case .measurementNotAvailable:
            return "hdr-compute-peak=yes: measured peaks are a presenter path this module does not have"
        }
    }
}

/// Case-sensitive on purpose: the profile rows carry `no` and `yes` only, so
/// `true`, `1`, `on` and `NO` are unknown spellings, not aliases, and an unknown
/// spelling is refused with the value as it was passed, before the trim.
public func selectPeakCompute(configured: String?) -> Result<PeakComputeSelection, PeakComputeRefusal> {
    guard let configured else { return .failure(.empty) }
    let trimmed = configured.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else { return .failure(.empty) }
    switch trimmed {
    case "no":
        return .success(PeakComputeSelection(compute: .carried, receipt: "compute-peak:no:carried"))
    case "yes":
        return .success(PeakComputeSelection(compute: .measured, receipt: "compute-peak:yes:measured"))
    default:
        return .failure(.unknownValue(reported: configured))
    }
}

public struct PeakPair: Equatable, Sendable {
    public let sourcePeakNits: Double
    public let targetPeakNits: Double

    public init(sourcePeakNits: Double, targetPeakNits: Double) {
        self.sourcePeakNits = sourcePeakNits
        self.targetPeakNits = targetPeakNits
    }
}

/// `.carried` returns the plan's own numbers unchanged, so a carried decision
/// can never move a peak. `.measured` is refused by name: this module has no
/// measurement path, and handing back the carried numbers here would report a
/// measurement that never happened.
public func peaksForEncoder(_ plan: ToneMapPlan,
                            selection: PeakComputeSelection) -> Result<PeakPair, PeakComputeRefusal> {
    switch selection.compute {
    case .carried:
        return .success(PeakPair(sourcePeakNits: plan.sourcePeakNits,
                                 targetPeakNits: plan.targetPeakNits))
    case .measured:
        return .failure(.measurementNotAvailable)
    }
}
