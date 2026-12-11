import Foundation

/// 1ns-259 LAUNCH-sub-scale: the launch `--sub-scale=` value as a typed
/// reading. The module owns the scale semantic already
/// (SubtitleTypography.defaultScale / minScale / maxScale, adjustedScale for
/// in-session changes, renderedFontSize for the arithmetic); this file adds
/// only the reading of the launch string, so a shell that receives
/// `--sub-scale=1.5` can turn it into an accepted scale or act on a typed
/// refusal. No second scale vocabulary: adjustedScale keeps its Double?
/// contract and its callers, and no new scale type is introduced. Pure
/// function and values: no session state, no controller call, no renderer
/// call.

/// A typed case per distinguishable failure of the launch value, never a
/// silent clamp (same shape as SubtitleTypography.FontSizeRefusal and
/// SubtitleController.LaunchVisibilityRefusal).
public enum LaunchSubScaleRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The flag was present with an empty or whitespace-only value.
    case emptyValue
    /// The value did not parse as a Double; carries the string as passed.
    case notANumber(String)
    /// The value parsed but is not finite (e.g. "nan", "inf").
    case nonFinite
    /// The value parsed and is finite but outside minScale...maxScale;
    /// carries the parsed value, never clamped.
    case outOfRange(Double)

    public var description: String {
        switch self {
        case .emptyValue:
            return "sub-scale: empty value"
        case .notANumber(let raw):
            return "sub-scale: not a number: \(raw)"
        case .nonFinite:
            return "sub-scale: non-finite value"
        case .outOfRange(let value):
            return "sub-scale: out of range: \(value)"
        }
    }
}

/// The accepted launch scale, with where it came from: the flag absent means
/// the module's own default, and the reading says so rather than pretending
/// the user asked for it.
public struct LaunchSubScaleReading: Equatable, Sendable {
    public enum Source: Equatable, Sendable {
        case flagAbsent
        case configured
    }
    /// The accepted scale, inside minScale...maxScale.
    public let scale: Double
    /// Whether the value came from the flag or from the module default.
    public let source: Source
    public init(scale: Double, source: Source) {
        self.scale = scale
        self.source = source
    }
}

/// Reads the `--sub-scale=` launch value. The flag absent returns the
/// module's default as `.flagAbsent`. A present value is trimmed, then
/// parsed; the checks run in this order, which is part of the contract:
/// empty, then not-a-number, then non-finite, then range (Double("nan")
/// parses, so a range check first would misreport nan as out-of-range). The
/// bounds are inclusive and a refused value is carried, never clamped.
public func launchSubScale(configured value: String?) -> Result<LaunchSubScaleReading, LaunchSubScaleRefusal> {
    guard let raw = value else {
        return .success(LaunchSubScaleReading(scale: SubtitleTypography.defaultScale, source: .flagAbsent))
    }
    let trimmed = raw.trimmingCharacters(in: .whitespaces)
    if trimmed.isEmpty { return .failure(.emptyValue) }
    guard let parsed = Double(trimmed) else { return .failure(.notANumber(raw)) }
    guard parsed.isFinite else { return .failure(.nonFinite) }
    guard parsed >= SubtitleTypography.minScale, parsed <= SubtitleTypography.maxScale else {
        return .failure(.outOfRange(parsed))
    }
    return .success(LaunchSubScaleReading(scale: parsed, source: .configured))
}
