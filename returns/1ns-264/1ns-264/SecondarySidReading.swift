import Foundation

/// 1ns-264 PROP-secondary-sid: the secondary subtitle track id as a typed
/// reading, with mpv's `no` as its own case. mpv reports `secondary-sid`, the
/// second subtitle track drawn over the first. The observation surface names
/// the current track as sid (ObservationSurface.swift:44) and, with this
/// card, the second track as secondarySid (:45); this file adds the reading
/// of the published value. Absence is a case, never an error, and a wrong
/// shape is never coerced - the same rule the last three cards ran on,
/// applied to a property whose absent form has three distinguishable
/// meanings: unpublished, no secondary track, and not a track id at all.
/// Registration of the new property at the session publication point is out
/// of scope and is not claimed.

/// The accepted reading.
public enum SecondarySidReading: Equatable, Sendable {
    /// The property was never published.
    case unavailable
    /// mpv's `no`: the file has no secondary track. A fact, not an absence
    /// and not a track id of zero.
    case noSecondary
    /// The secondary track id, strictly positive.
    case track(Int64)
}

/// A typed case per distinguishable failure, in the style of the module's
/// other refusals. Carried strings are as passed; a carried Int64 carries
/// its own decimal form.
public enum SecondarySidRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// A string that is not `no` and not a positive integer: not a track id
    /// at all. An empty or whitespace-only string lands here, not in
    /// `.unavailable`.
    case notATrack(reported: String)
    /// An integer, parsed or carried, of zero or below: refused, not
    /// accepted as track 0 and not clamped.
    case zeroOrNegativeTrack(reported: String)
    /// The id arrives as an integer or a string; a double, a bool or a
    /// string dictionary is the wrong shape, and coercing 2.0 into a track
    /// id would invent a shape the publisher did not send.
    case wrongShape(ObservationValue)

    public var description: String {
        switch self {
        case .notATrack(let reported):
            return "secondary-sid: not a track: \(reported)"
        case .zeroOrNegativeTrack(let reported):
            return "secondary-sid: zero or negative track: \(reported)"
        case .wrongShape(let value):
            return "secondary-sid: wrong shape: \(value)"
        }
    }
}

/// Reads the published `secondary-sid` value. `.none` is `.unavailable`. A
/// string is trimmed, then the exact string `no` is `.noSecondary`; a string
/// that parses as an integer follows the integer rule; anything else,
/// including empty, is `.notATrack` carrying the string as passed. An
/// integer above zero is `.track(n)`; zero or below is
/// `.zeroOrNegativeTrack`, an Int64 carrying its own decimal form. `.double`,
/// `.bool` and `.stringDict` are `.wrongShape(value)`, never coerced.
public func secondarySidReading(_ value: ObservationValue) -> Result<SecondarySidReading, SecondarySidRefusal> {
    switch value {
    case .none:
        return .success(.unavailable)
    case .int(let n):
        if n > 0 {
            return .success(.track(n))
        }
        return .failure(.zeroOrNegativeTrack(reported: String(n)))
    case .string(let raw):
        let trimmed = raw.trimmingCharacters(in: .whitespaces)
        if trimmed == "no" {
            return .success(.noSecondary)
        }
        if let parsed = Int64(trimmed) {
            if parsed > 0 {
                return .success(.track(parsed))
            }
            return .failure(.zeroOrNegativeTrack(reported: raw))
        }
        return .failure(.notATrack(reported: raw))
    case .double, .bool, .stringDict:
        return .failure(.wrongShape(value))
    }
}
