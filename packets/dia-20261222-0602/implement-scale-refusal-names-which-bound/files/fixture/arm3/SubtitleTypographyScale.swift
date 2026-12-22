import Foundation

/// Row GORAV-SUBTITLE-TYPOGRAPHY (native80): the ONE user-facing subtitle scale
/// semantic for the embedded cue presenter, with the refusal named. mpv sub-scale
/// parity (1.0 = 100%). A scale the module cannot accept answers a `ScaleRefusal`
/// that says which bound refused it, instead of a bare `nil` that reads the same
/// for a non-finite input, a target below the minimum and a target above the maximum.
public enum SubtitleTypography {
    /// mpv parity: 1.0 is the default scale.
    public static let defaultScale = 1.0
    /// Accepted range. Anything outside (or non-finite) is a typed refusal,
    /// never a silent clamp.
    public static let minScale = 0.1
    public static let maxScale = 10.0

    /// Why an adjustment was refused. Four facts, four cases.
    public enum ScaleRefusal: Equatable, Sendable {
        /// The caller's current value or its delta was not a finite number.
        case nonFiniteInput
        /// The accumulated target overflowed to a non-finite number.
        case nonFiniteTarget
        /// The target is below `minScale`; carries the target it saw.
        case belowMinimum(Double)
        /// The target is above `maxScale`; carries the target it saw.
        case aboveMaximum(Double)
    }

    /// The answer of an adjustment: the accepted scale, or the refusal that names why not.
    public enum ScaleOutcome: Equatable, Sendable {
        case scale(Double)
        case refused(ScaleRefusal)
    }

    /// The accepted target for an add/reset adjustment, or the refusal that names why not.
    /// reset always answers the default; add accumulates on the caller's session-only
    /// current value (same rule as embedded delay state).
    public static func adjustedScaleOutcome(current: Double, delta: Double, reset: Bool) -> ScaleOutcome {
        guard current.isFinite, delta.isFinite else { return .refused(.nonFiniteInput) }
        let raw = reset ? defaultScale : current + delta
        let target = min(max(raw, minScale), maxScale)
        guard target.isFinite else { return .refused(.nonFiniteTarget) }
        guard target >= minScale else { return .refused(.belowMinimum(target)) }
        guard target <= maxScale else { return .refused(.aboveMaximum(target)) }
        return .scale(target)
    }

    /// The shipped read, unchanged for its callers: the accepted target, nil for a refusal.
    public static func adjustedScale(current: Double, delta: Double, reset: Bool) -> Double? {
        if case .scale(let value) = adjustedScaleOutcome(current: current, delta: delta, reset: reset) { return value }
        return nil
    }
}
