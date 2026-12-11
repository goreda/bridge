// G4 (arch-195l, dispatch L6) follow-up: the observation surface value's own shape.
// `ObservationValue` has exactly six cases, and a numeric property carries a number.
// A reader that invents a seventh case, or turns a string into a number because the
// string happens to parse, hides a producer bug instead of naming it. Pure Swift,
// Linux-tested.

import Foundation

/// The six shapes `ObservationValue` actually has, in declaration order.
///
/// A seventh case added to `ObservationValue` breaks the `switch` in `kind` at
/// compile time, which is the point: a value shape the reader cannot name must not
/// be silently unreadable.
public enum ObservationValueKind: String, CaseIterable, Sendable {
    case none
    case double
    case int
    case bool
    case string
    case stringDict
}

public extension ObservationValue {
    /// The shape of this value, exhaustively: no `default`, so a new case in the
    /// enum is a compile error here rather than an unreadable value at runtime.
    var kind: ObservationValueKind {
        switch self {
        case .none: return .none
        case .double: return .double
        case .int: return .int
        case .bool: return .bool
        case .string: return .string
        case .stringDict: return .stringDict
        }
    }
}

/// Why a numeric reading refused. The property is part of a refusal's identity, so two
/// refusals for two properties are not the same refusal.
public enum ObservationValueRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// The property has no value right now - mpv's "unavailable".
    case unavailable(property: ObservationProperty)
    /// The value is not the shape this reading accepts. Never coerced.
    case wrongKind(property: ObservationProperty, expected: ObservationValueKind, actual: ObservationValueKind)
    /// An integer a Double cannot hold exactly; refusing beats a silent rounding.
    case inexactInteger(property: ObservationProperty, value: Int64)

    public var description: String {
        switch self {
        case .unavailable(let property):
            return "\(property.rawValue) is unavailable"
        case .wrongKind(let property, let expected, let actual):
            return "\(property.rawValue) is \(actual.rawValue), not \(expected.rawValue)"
        case .inexactInteger(let property, let value):
            return "\(property.rawValue) is the integer \(value), which a Double cannot hold exactly"
        }
    }
}

/// Read a numeric property.
///
/// `.double` and `.int` are both numbers, so both are accepted, an integer only when a
/// Double holds it exactly. A `.string` is refused even when it would parse: the product
/// carries a number in this slot, so a string there is a producer bug worth naming rather
/// than a value worth coercing.
public func readNumber(from store: ObservationStore,
                       property: ObservationProperty) -> Result<Double, ObservationValueRefusal> {
    let value = store.read(property)
    switch value {
    case .none:
        return .failure(.unavailable(property: property))
    case .double(let number):
        return .success(number)
    case .int(let number):
        let converted = Double(number)
        guard let back = Int64(exactly: converted), back == number else {
            return .failure(.inexactInteger(property: property, value: number))
        }
        return .success(converted)
    case .bool, .string, .stringDict:
        return .failure(.wrongKind(property: property, expected: .double, actual: value.kind))
    }
}
