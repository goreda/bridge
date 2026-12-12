// G4 (arch-195l, dispatch L6) follow-up: `hwdec-current` is a fact, not an absence.
//
// mpv reports the active hardware decoder in `hwdec-current`, and the token `no` there means
// hardware decoding is OFF - a decision the player made, not a missing answer. Reading `no` as
// `.unavailable` would tell a caller "ask again later" about a question that has been answered,
// and reading it as a decoder named `no` would invent a decoder. Pure Swift, Linux-tested.

import Foundation

/// What `hwdec-current` says: decoding is off, or this decoder is doing it.
public enum HardwareDecodeState: Equatable, Sendable {
    /// Hardware decoding is off. mpv's `no`. A fact, not an absence.
    case off
    /// This decoder name is active.
    case decoder(String)
}

/// Why a hardware-decode reading refused.
///
/// This reading needs one thing from a value - whether it is a string - so its refusal names
/// that and nothing more. It does not carry a shape vocabulary of its own: a second vocabulary
/// beside the surface's would be a place for the two to disagree.
public enum HardwareDecodeRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The property has no value yet: no video stream has been opened.
    case unavailable(property: ObservationProperty)
    /// The value is not a string at all.
    case wrongShape(property: ObservationProperty)
    /// A string, but an empty one: neither `no` nor a decoder name.
    case emptyName(property: ObservationProperty)

    public var description: String {
        switch self {
        case .unavailable(let property):
            return "\(property.rawValue) has no value yet: no video stream is open, which is not the same as hardware decoding being off"
        case .wrongShape(let property):
            return "\(property.rawValue) is not a string"
        case .emptyName(let property):
            return "\(property.rawValue) is an empty string, which is neither off nor a decoder name"
        }
    }
}

/// Read `hwdec-current`.
///
/// The off token is exactly `no`, lower case: mpv's own token. Any other non-empty string is a
/// decoder name and is carried as one, including `No`, which is why the comparison is exact
/// rather than case-insensitive - a decoder that reports itself as `No` is a decoder, not off.
public func readHardwareDecode(from store: ObservationStore,
                               property: ObservationProperty) -> Result<HardwareDecodeState, HardwareDecodeRefusal> {
    let value = store.read(property)
    guard case .string(let name) = value else {
        if case .none = value {
            return .failure(.unavailable(property: property))
        }
        return .failure(.wrongShape(property: property))
    }
    if name == "no" { return .success(.off) }
    if name.isEmpty { return .failure(.emptyName(property: property)) }
    return .success(.decoder(name))
}
