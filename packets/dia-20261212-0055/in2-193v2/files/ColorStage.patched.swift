import Foundation

// R9 (arch-195b): unconnected color policy only, not a pixel stage.
// The softwareFallback flag requests a path; it proves no implementation.
// This does not reproduce the shipped DV auto/PQ profile or bt.1886 target.
// Color stage policy. Given a decoded source signal and a
// display target, produce a typed ToneMapPlan: which curve, which peaks,
// saturation, gamut mode, and whether the software fallback path is required.
// Pixel mapping itself is presenter/GPU work; DV RPU parsing already lives in
// GorAVDolbyVision - this stage consumes its verdict, it does not reparse.

public enum SourceTRC: String, Equatable, Sendable {
    case bt709, bt2020PQ, hlg, dolbyVision, unknown
    public var isHDR: Bool { self == .bt2020PQ || self == .hlg || self == .dolbyVision }
}

public enum ToneMapCurve: String, Equatable, Sendable, CaseIterable {
    case none, clip, mobius, hable, reinhard
}

public enum GamutMode: String, Equatable, Sendable {
    case perceptual, relativeColorimetric
}

/// Why a configured saturation percentage could not become the module's factor.
public enum SaturationSelectionRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case notANumber(String)
    /// The percentage is a number, but the factor it implies falls outside the
    /// band the ABI validates (`0...2`). Refused, never clamped: a clamp hands
    /// the presenter a factor nobody asked for and reports it as the user's.
    case outOfBand(Double)
    public var description: String {
        switch self {
        case .notANumber(let t):
            return "saturation value '\(t)' is not a number"
        case .outOfBand(let p):
            return "saturation \(p)% implies a factor outside 0...2"
        }
    }
}

/// The configured saturation, converted **once** into the band this module's
/// uniforms carry.
///
/// mpv speaks percent (`-100` desaturated, `0` unchanged, `+100` doubled); the
/// module speaks a factor `0...2` validated at `FrameUniformABI.swift:59` and
/// again by `DisplayTarget`'s own guard. The conversion happens here so no
/// caller re-derives it, and both edges are inside the band: `-100` is exactly
/// `0.0` and `+100` exactly `2.0`. One step past either edge is refused by value.
public enum SaturationSelection {
    public static func select(configuredPercent value: String?) -> Result<Double?, SaturationSelectionRefusal> {
        guard let raw = value else { return .success(nil) }
        let token = raw.trimmingCharacters(in: .whitespaces)
        if token.isEmpty { return .success(nil) }
        guard let percent = Double(token), percent.isFinite else {
            return .failure(.notANumber(token))
        }
        let factor = 1.0 + percent / 100.0
        guard factor >= 0.0, factor <= 2.0 else { return .failure(.outOfBand(percent)) }
        return .success(factor)
    }
}

/// Why a configured gamut value could not become a `GamutMode`.
public enum GamutSelectionRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// `auto` is the player's own negotiation, not a mode this module can name:
    /// answering it with `perceptual` would report a choice nobody made.
    case auto
    case unknownToken(String)
    public var description: String {
        switch self {
        case .auto:
            return "gamut auto is the player's own negotiation, not a mode this module can name"
        case .unknownToken(let t):
            return "unknown gamut token '\(t)': expected perceptual, relative or relativeColorimetric"
        }
    }
}

public extension GamutMode {
    /// The gamut mode a configured value names, as `DisplayTarget.gamut` takes it.
    ///
    /// An absent or empty value is `nil`: the caller keeps the field's own default
    /// (`perceptual`), and the module does not claim to have been told anything.
    /// Two spellings are accepted for the second mode because two sources produce
    /// them - `relative` from the profile, `relativeColorimetric` from this module -
    /// and refusing either would make one caller guess at the other's vocabulary.
    /// `auto` is refused **by name**, not folded into the default, because "the
    /// player negotiated it" and "nobody told me" are different facts.
    ///
    /// **Spelling trap, paid for once on in2-191:** in an optional position `.none`
    /// is `Optional.none`. `GamutMode` has no `none` case so the trap cannot bite
    /// here, but a future `none` case on this enum would make `gamut: .none` mean
    /// "keep the default" - write the case in full if that day comes.
    static func select(configured value: String?) -> Result<GamutMode?, GamutSelectionRefusal> {
        guard let raw = value else { return .success(nil) }
        let token = raw.trimmingCharacters(in: .whitespaces)
        if token.isEmpty { return .success(nil) }
        if token == "auto" { return .failure(.auto) }
        switch token {
        case "perceptual": return .success(.perceptual)
        case "relative", "relativeColorimetric": return .success(.relativeColorimetric)
        default: return .failure(.unknownToken(token))
        }
    }
}

/// Why a configured `tone-mapping=` value could not become a curve.
///
/// The refusal is typed and it names the token, because the caller is a config
/// reader: "unknown" alone sends it back to a file it has already read.
public enum ToneMapSelectionRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case unknownToken(String)
    public var description: String {
        switch self {
        case .unknownToken(let t): return "unknown tone-mapping token '\(t)': expected one of auto, none, clip, mobius, hable, reinhard"
        }
    }
}

public extension ToneMapCurve {
    /// The curve a configured `tone-mapping=` value names, as `curveOverride`
    /// takes it: `nil` means **policy-selected**, not "no curve".
    ///
    /// `auto` and an absent value are the same answer - the stage's own policy
    /// decides - so both read as `nil`. `none` is a curve (no tone mapping), and
    /// it is a different answer from `nil`: conflating them is how a configured
    /// `none` silently becomes "let the policy pick mobius".
    ///
    /// The tokens are mpv's own and they are lower case; `Mobius` is refused
    /// rather than folded, because a config that says `Mobius` is a config the
    /// player would not honour either.
    static func select(configured value: String?) -> Result<ToneMapCurve?, ToneMapSelectionRefusal> {
        guard let raw = value else { return .success(nil) }
        let token = raw.trimmingCharacters(in: .whitespaces)
        if token.isEmpty || token == "auto" { return .success(nil) }
        guard let curve = ToneMapCurve(rawValue: token) else {
            return .failure(.unknownToken(token))
        }
        return .success(curve)
    }
}

public struct SourceSignal: Equatable, Sendable {
    public let trc: SourceTRC
    /// Mastering peak luminance in nits when signalled (HDR10 static metadata);
    /// nil means unsignalled - the stage uses the per-TRC default.
    public let sourcePeakNits: Double?
    public init(trc: SourceTRC, sourcePeakNits: Double? = nil) {
        self.trc = trc
        self.sourcePeakNits = sourcePeakNits.flatMap { $0.isFinite && $0 > 0 ? $0 : nil }
    }
}

public struct DisplayTarget: Equatable, Sendable {
    public let targetTRC: SourceTRC
    /// Display peak in nits; EDR headroom is targetPeak/100 for SDR targets.
    public let peakNits: Double
    /// 0...2, 1 = unchanged.
    public let saturation: Double
    public let gamut: GamutMode
    /// Explicit curve override; nil = policy-selected.
    public let curveOverride: ToneMapCurve?
    public init?(targetTRC: SourceTRC, peakNits: Double, saturation: Double = 1.0,
                 gamut: GamutMode = .perceptual, curveOverride: ToneMapCurve? = nil) {
        guard peakNits.isFinite, peakNits > 0,
              saturation.isFinite, (0...2).contains(saturation) else { return nil }
        self.targetTRC = targetTRC; self.peakNits = peakNits
        self.saturation = saturation; self.gamut = gamut
        self.curveOverride = curveOverride
    }
    /// Reference SDR display.
    public static let sdr100 = DisplayTarget(targetTRC: .bt709, peakNits: 100)!
}

public struct ToneMapPlan: Equatable, Sendable {
    public let curve: ToneMapCurve
    public let sourcePeakNits: Double
    public let targetPeakNits: Double
    public let saturation: Double
    public let gamut: GamutMode
    /// True when the plan requires the software tone-map path (no hardware
    /// tone mapper for this pairing, e.g. off-Mac, or DV without HW support).
    public let softwareFallback: Bool
    /// Machine-checkable decision record, one entry per policy rule applied.
    public let receipts: [String]
}

public enum ColorStage {
    /// Default peak per TRC when the source does not signal one.
    public static func defaultPeak(_ trc: SourceTRC) -> Double {
        switch trc {
        case .bt709, .unknown: return 100
        case .hlg: return 1000
        case .bt2020PQ: return 1000
        case .dolbyVision: return 1000
        }
    }

    public static func plan(source: SourceSignal, target: DisplayTarget,
                            hardwareToneMapper: Bool) -> ToneMapPlan {
        var receipts: [String] = []
        let srcPeak = source.sourcePeakNits ?? defaultPeak(source.trc)
        if source.sourcePeakNits == nil { receipts.append("src-peak-default:\(source.trc.rawValue):\(Int(srcPeak))") }

        var curve: ToneMapCurve
        if let o = target.curveOverride {
            curve = o
            receipts.append("curve-override:\(o.rawValue)")
        } else if !source.trc.isHDR && !target.targetTRC.isHDR {
            curve = .none
            receipts.append("sdr-to-sdr:no-tone-map")
        } else if source.trc.isHDR && !target.targetTRC.isHDR {
            curve = .mobius
            receipts.append("hdr-to-sdr:mobius-default")
        } else if !source.trc.isHDR && target.targetTRC.isHDR {
            curve = .none
            receipts.append("sdr-to-hdr:passthrough-no-inverse-tone-map")
        } else {
            curve = srcPeak > target.peakNits ? .mobius : .none
            receipts.append("hdr-to-hdr:\(curve == .none ? "peak-fits" : "mobius-down-map")")
        }

        var software = false
        if curve != .none && !hardwareToneMapper {
            software = true
            receipts.append("no-hw-tone-mapper:software-fallback")
        }
        if source.trc == .dolbyVision && !hardwareToneMapper {
            software = true
            receipts.append("dv-without-hw:software-fallback")
        }

        return ToneMapPlan(curve: curve, sourcePeakNits: srcPeak,
                           targetPeakNits: target.peakNits,
                           saturation: target.saturation, gamut: target.gamut,
                           softwareFallback: software, receipts: receipts)
    }
}
