import Foundation

/// 1ns-260 PROP-speed: the playback rate as a typed reading. mpv reports the
/// rate as `speed`, a double where 1.0 is normal speed. The observation
/// surface (ObservationSurface.swift:24, twenty properties from time-pos :25
/// to sid :44) does not carry it, so a shell cannot read the rate the product
/// is playing at. This file adds the reading only: pure function and values,
/// no player coupling, no observation registration, no shell code. The
/// temptation refused here is the zero: an absent or unparsable rate must
/// never become 0.0, because that reports a player that is not moving.

/// The accepted rate, or the property's absence. Absence is not a rate of
/// zero.
public enum SpeedReading: Equatable, Sendable {
    /// The player did not report a rate.
    case unavailable
    /// The accepted rate, finite and strictly positive.
    case value(Double)
}

/// A typed case per distinguishable failure of the reported string, never a
/// silent clamp, in the style of the module's other refusals. Each failure
/// carries the string as it was passed, not the trimmed copy.
public enum SpeedRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The reported string was empty or whitespace-only.
    case empty
    /// The string did not parse as a Double.
    case notANumber(reported: String)
    /// The string parsed but is not finite (nan, inf, -inf).
    case notFinite(reported: String)
    /// The string parsed to zero or below: refused, never clamped, because a
    /// silent clamp hides a caller that asked for something the player
    /// cannot do.
    case nonPositive(reported: String)

    public var description: String {
        switch self {
        case .empty:
            return "speed: empty value"
        case .notANumber(let reported):
            return "speed: not a number: \(reported)"
        case .notFinite(let reported):
            return "speed: non-finite value: \(reported)"
        case .nonPositive(let reported):
            return "speed: non-positive rate: \(reported)"
        }
    }
}

/// Reads the reported playback rate. Absent is `.unavailable`, never 0.0.
/// The checks run in this order: trim and empty, then parse, then finite,
/// then positive (Double("nan") parses, so a sign check first would
/// misreport nan). A refused value is carried as the string passed, never
/// clamped.
public func playbackSpeedReading(reported: String?) -> Result<SpeedReading, SpeedRefusal> {
    guard let raw = reported else {
        return .success(.unavailable)
    }
    let trimmed = raw.trimmingCharacters(in: .whitespaces)
    if trimmed.isEmpty { return .failure(.empty) }
    guard let parsed = Double(trimmed) else { return .failure(.notANumber(reported: raw)) }
    guard parsed.isFinite else { return .failure(.notFinite(reported: raw)) }
    guard parsed > 0 else { return .failure(.nonPositive(reported: raw)) }
    return .success(.value(parsed))
}
