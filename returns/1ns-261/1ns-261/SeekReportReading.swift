import Foundation

/// 1ns-261 PROP-seeking: the seek flag as a typed state that carries the
/// origin it returns to. mpv reports `seeking`, true while a seek is in
/// flight. The product already keeps more than the flag:
/// PlayerControlPlane.swift:38-40 holds seekOrigin, "the state a seek began
/// from (.playing or .paused); nil when not seeking", preserved so a resolved
/// seek returns to its TRUE origin. Nothing observes the property, and nothing
/// turns the flag plus that origin into a reading a shell can hold. This file
/// adds the reading only: pure function and values, no player coupling, no
/// observation registration, no shell code. It agrees with seekOrigin and does
/// not replace it; PlayerControlPlane is not edited. The two mistakes refused
/// here: defaulting a missing origin to playing, and reporting an origin
/// while the player is idle.

/// Where a resolved seek returns.
public enum SeekReturnState: String, Equatable, Sendable {
    case playing
    case paused
}

/// The seek state as a reading. Absence of the property is not the same fact
/// as "not seeking", and an idle player carries no origin.
public enum SeekReport: Equatable, Sendable {
    /// The player did not report the property.
    case unavailable
    /// Not seeking; no origin is carried.
    case idle
    /// A seek is in flight, carrying the state it returns to.
    case seeking(returnTo: SeekReturnState)
}

/// A typed case per distinguishable failure, never a silent default, in the
/// style of the module's other refusals. Carried strings are as passed, not
/// the trimmed copy.
public enum SeekReportRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The reported string was empty or whitespace-only.
    case empty
    /// The reported string is not an accepted bool spelling.
    case notABool(reported: String)
    /// A seek is in flight but no origin was given; never defaulted to
    /// playing, because a seek that returns to the wrong state is a playback
    /// defect the user sees.
    case returnStateMissing
    /// An origin was reported while the player is idle: a contradiction.
    case returnStateOnIdle(reported: String)
    /// The origin is not one of the two raw values; never mapped to the
    /// nearest state.
    case returnStateUnrecognised(reported: String)

    public var description: String {
        switch self {
        case .empty:
            return "seeking: empty value"
        case .notABool(let reported):
            return "seeking: not a bool: \(reported)"
        case .returnStateMissing:
            return "seeking: return state missing"
        case .returnStateOnIdle(let reported):
            return "seeking: return state on idle: \(reported)"
        case .returnStateUnrecognised(let reported):
            return "seeking: unrecognised return state: \(reported)"
        }
    }
}

/// Reads the reported `seeking` flag plus the origin a seek returns to. The
/// checks run in this order: absent, then empty, then the bool spelling
/// (case-insensitive yes/true/1 and no/false/0; anything else refused carrying
/// the string as passed), then the origin rules: an origin while idle is a
/// contradiction, a missing origin while seeking is refused and never
/// defaulted to playing, and an unrecognised origin is refused, never mapped
/// to the nearest state.
public func seekReport(reported: String?, returnTo: String?) -> Result<SeekReport, SeekReportRefusal> {
    guard let raw = reported else {
        return .success(.unavailable)
    }
    let trimmed = raw.trimmingCharacters(in: .whitespaces)
    if trimmed.isEmpty { return .failure(.empty) }
    let isSeeking: Bool
    switch trimmed.lowercased() {
    case "yes", "true", "1": isSeeking = true
    case "no", "false", "0": isSeeking = false
    default: return .failure(.notABool(reported: raw))
    }
    if !isSeeking {
        if let origin = returnTo {
            return .failure(.returnStateOnIdle(reported: origin))
        }
        return .success(.idle)
    }
    guard let origin = returnTo else {
        return .failure(.returnStateMissing)
    }
    switch origin.trimmingCharacters(in: .whitespaces).lowercased() {
    case "playing": return .success(.seeking(returnTo: .playing))
    case "paused": return .success(.seeking(returnTo: .paused))
    default: return .failure(.returnStateUnrecognised(reported: origin))
    }
}
