// G4 (arch-195l, dispatch L6) follow-up: `idle-active` names the state it reports.
//
// The flag says whether the player is idle - nothing loaded. Its false side therefore means
// "something is loaded", which is a fact, not an absence, and NOT the same claim as "playing":
// a paused file is loaded and not playing. A case named `playing` here would assert something
// the flag never said. Pure Swift, Linux-tested.

import Foundation

/// What `idle-active` says: the player is idle, or something is loaded.
public enum IdleState: Equatable, Sendable, CustomStringConvertible {
    /// Nothing is loaded. mpv's `true`.
    case idle
    /// Something is loaded. mpv's `false`. A value, not an absence - and not a claim that it is playing.
    case loaded

    public var description: String {
        switch self {
        case .idle:
            return "idle: nothing is loaded"
        case .loaded:
            return "loaded: a file is open, which is not the same as idle"
        }
    }
}

/// Why an idle reading refused.
public enum IdleRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The flag has no value yet: nothing has published it.
    case unavailable(property: ObservationProperty)
    /// The value is not a bool.
    case wrongShape(property: ObservationProperty)

    public var description: String {
        switch self {
        case .unavailable(let property):
            return "\(property.rawValue) has no value yet, which is not the same as a loaded file"
        case .wrongShape(let property):
            return "\(property.rawValue) is not a bool"
        }
    }
}

/// Read `idle-active`.
///
/// `true` is idle, `false` is loaded, and an unpublished flag is unavailable - three different
/// answers, and the middle one is a value that must not be folded into either neighbour.
public func readIdle(from store: ObservationStore,
                     property: ObservationProperty) -> Result<IdleState, IdleRefusal> {
    let value = store.read(property)
    guard case .bool(let flag) = value else {
        if case .none = value {
            return .failure(.unavailable(property: property))
        }
        return .failure(.wrongShape(property: property))
    }
    return .success(flag ? .idle : .loaded)
}
