import Foundation

/// 1ns-262 PROP-volume-max: the volume ceiling as a typed reading, and a
/// volume above it reported as clamped. mpv reports `volume` and
/// `volume-max`, the ceiling the volume is measured against. The observation
/// surface carries volume at ObservationSurface.swift:42 and no maximum
/// beside it; EmbeddedVolumeState.swift carries session volume and mute as a
/// value type and no ceiling at all. So a shell can read the volume and
/// cannot tell whether what it read is the ceiling, under it, or past it.
/// This file adds the reading only: pure functions and values, no player
/// coupling, no observation registration, no shell code; EmbeddedVolumeState
/// is not changed. The two mistakes refused here: turning an absent ceiling
/// into a ceiling of zero (which would clamp every volume to silence), and
/// silently accepting a volume above the ceiling instead of reporting that
/// it is clamped.

/// The accepted ceiling, or the property's absence. Absence is not a ceiling
/// of zero.
public enum VolumeCeiling: Equatable, Sendable {
    /// The player did not report a ceiling.
    case unavailable
    /// The accepted ceiling, finite and strictly positive.
    case ceiling(Double)
}

/// A typed case per distinguishable failure of the reported string, never a
/// silent default, in the style of the module's other refusals. Carried
/// strings are as passed, not the trimmed copy.
public enum VolumeCeilingRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The reported string was empty or whitespace-only.
    case empty
    /// The string did not parse as a Double.
    case notANumber(reported: String)
    /// The string parsed but is not finite (nan, inf, -inf).
    case notFinite(reported: String)
    /// The string parsed to zero or below: a ceiling of zero would clamp
    /// every volume to silence, so it is refused rather than accepted.
    case nonPositive(reported: String)

    public var description: String {
        switch self {
        case .empty:
            return "volume-max: empty value"
        case .notANumber(let reported):
            return "volume-max: not a number: \(reported)"
        case .notFinite(let reported):
            return "volume-max: non-finite value: \(reported)"
        case .nonPositive(let reported):
            return "volume-max: non-positive ceiling: \(reported)"
        }
    }
}

/// How a volume stands against the ceiling.
public enum VolumeAgainstCeiling: Equatable, Sendable {
    /// The volume is at or under the ceiling.
    case within(Double)
    /// The volume is above the ceiling and would be clamped; carries the
    /// ceiling, the value the player would actually use.
    case clamped(to: Double)
    /// No ceiling was reported; the volume is carried and the absence is the
    /// answer, not a silent clamp and not a pass.
    case ceilingUnavailable(Double)
}

/// Reads the reported `volume-max` ceiling. Absent is `.unavailable`, never a
/// ceiling of zero. The checks run in this order: trim and empty, then parse,
/// then finite, then positive (Double("nan") parses, so a sign check first
/// would misreport nan). A refused value is carried as the string passed.
public func volumeCeiling(reported: String?) -> Result<VolumeCeiling, VolumeCeilingRefusal> {
    guard let raw = reported else {
        return .success(.unavailable)
    }
    let trimmed = raw.trimmingCharacters(in: .whitespaces)
    if trimmed.isEmpty { return .failure(.empty) }
    guard let parsed = Double(trimmed) else { return .failure(.notANumber(reported: raw)) }
    guard parsed.isFinite else { return .failure(.notFinite(reported: raw)) }
    guard parsed > 0 else { return .failure(.nonPositive(reported: raw)) }
    return .success(.ceiling(parsed))
}

/// Reports a volume against the ceiling. An absent ceiling is its own answer,
/// not a silent clamp and not a pass. A volume above the ceiling is reported
/// as clamped to the ceiling, the value the player would actually use; a
/// volume at or under it is within.
public func volumeAgainstCeiling(volume: Double, ceiling: VolumeCeiling) -> VolumeAgainstCeiling {
    switch ceiling {
    case .unavailable:
        return .ceilingUnavailable(volume)
    case .ceiling(let maximum):
        if volume <= maximum {
            return .within(volume)
        }
        return .clamped(to: maximum)
    }
}
