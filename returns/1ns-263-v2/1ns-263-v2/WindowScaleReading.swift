import Foundation

/// 1ns-263 v2 PROP-current-window-scale: the window scale as a typed reading,
/// with the module's own frame beside it, and the pair carrying the scale as
/// a reading so absence is representable. mpv reports `current-window-scale`,
/// the factor the window is scaled by relative to the video's own size. The
/// module owns the window vocabulary already - WindowFrame at
/// WindowModePlan.swift:10 with its initialiser at :15, WindowMode at :28,
/// and the mode refusals at :33-47 - and nothing in the export carries a
/// scale. This file adds the reading only: pure functions and values, no
/// AppKit, no player coupling, no observation registration, no shell code.
/// It orders the existing WindowFrame and adds no second frame type;
/// WindowModePlan.swift is not changed. v2 answers REQUEST G1269: v1's
/// paired success carried a non-optional Double, so the pair could not
/// represent the same absence the standalone reading carries; the pair's
/// scale is now a WindowScaleReading, and an absent scale is
/// .unavailable beside the unchanged frame, never a substituted 1.0.

/// The accepted scale, or the property's absence. Absence is not a scale of
/// zero, and not an invented 1.0.
public enum WindowScaleReading: Equatable, Sendable {
    /// The player did not report a scale.
    case unavailable
    /// The accepted scale, finite and strictly positive.
    case scale(Double)
}

/// A typed case per distinguishable failure of the reported string, never a
/// silent default, in the style of the module's other refusals. Carried
/// strings are as passed, not the trimmed copy.
public enum WindowScaleRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The reported string was empty or whitespace-only.
    case empty
    /// The string did not parse as a Double.
    case notANumber(reported: String)
    /// The string parsed but is not finite (nan, inf, -inf).
    case notFinite(reported: String)
    /// The string parsed to zero or below: a scale of zero would describe a
    /// window with no size at all, so it is refused rather than accepted.
    case nonPositive(reported: String)

    public var description: String {
        switch self {
        case .empty:
            return "current-window-scale: empty value"
        case .notANumber(let reported):
            return "current-window-scale: not a number: \(reported)"
        case .notFinite(let reported):
            return "current-window-scale: non-finite value: \(reported)"
        case .nonPositive(let reported):
            return "current-window-scale: non-positive scale: \(reported)"
        }
    }
}

/// A scale read together with the frame it applies to. The scale is carried
/// as a reading, so an absent scale is .unavailable beside the unchanged
/// frame rather than an invented number; the frame is the module's own
/// WindowFrame, never silently dropped or replaced.
public struct ScaledWindowFrame: Equatable, Sendable {
    public let scale: WindowScaleReading
    public let frame: WindowFrame
    public init(scale: WindowScaleReading, frame: WindowFrame) {
        self.scale = scale
        self.frame = frame
    }
}

/// Reads the reported `current-window-scale`. Absent is `.unavailable`,
/// never a scale of zero. The checks run in this order: trim and empty, then
/// parse, then finite, then positive (Double("nan") parses, so a sign check
/// first would misreport nan). A refused value is carried as the string
/// passed.
public func windowScale(reported: String?) -> Result<WindowScaleReading, WindowScaleRefusal> {
    guard let raw = reported else {
        return .success(.unavailable)
    }
    let trimmed = raw.trimmingCharacters(in: .whitespaces)
    if trimmed.isEmpty { return .failure(.empty) }
    guard let parsed = Double(trimmed) else { return .failure(.notANumber(reported: raw)) }
    guard parsed.isFinite else { return .failure(.notFinite(reported: raw)) }
    guard parsed > 0 else { return .failure(.nonPositive(reported: raw)) }
    return .success(.scale(parsed))
}

/// Reads the scale exactly as windowScale(reported:) does and pairs it with
/// the module's own WindowFrame. An absent scale succeeds as
/// ScaledWindowFrame(scale: .unavailable, frame: frame): the frame unchanged,
/// the absence represented, never a substituted 1.0. A measured scale pairs
/// as .scale(x) beside the unchanged frame. A refused scale returns the
/// refusal and no pair; the frame is never silently replaced.
public func scaledWindowFrame(scale: String?, frame: WindowFrame) -> Result<ScaledWindowFrame, WindowScaleRefusal> {
    switch windowScale(reported: scale) {
    case .success(let reading):
        return .success(ScaledWindowFrame(scale: reading, frame: frame))
    case .failure(let refusal):
        return .failure(refusal)
    }
}
