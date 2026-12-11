// G4 (arch-195l, dispatch L6) follow-up: absence is a fact about the store, not a value.
//
// `ObservationStore.read` returns `.none` for a property that was never published and for a
// property published as `.none`; a caller that needs "the store never had this" cannot tell
// the two apart from a value that means "it has no value". This wrapper records the publish
// itself, which is the only place the distinction exists. Pure Swift, Linux-tested.

import Foundation

/// What a store knows about a property: nothing, or a value that may itself be `.none`.
public enum ObservationReadState: Equatable, Sendable {
    /// The store never received a value for this property.
    case absent
    /// The store holds this value, which may be `.none`.
    case present(ObservationValue)
}

/// An `ObservationStore` that remembers which properties were ever published.
///
/// The distinction is recorded **at publish time**: publishing `.none` is a publish, so a
/// property published as `.none` is `.present(.none)` and never `.absent`. Nothing is inferred
/// from a value, because the value cannot carry the difference.
public final class TrackedObservationStore {

    private let store: ObservationStore
    private var everPublished: Set<ObservationProperty> = []

    public init(store: ObservationStore) {
        self.store = store
    }

    /// Forward a publish and record that this property has now been published.
    ///
    /// The return value is the underlying store's own: whether the value changed. A dedup
    /// skip is still a publish for the purpose of absence - the property has a value.
    @discardableResult
    public func publish(_ property: ObservationProperty, _ value: ObservationValue) -> Bool {
        everPublished.insert(property)
        return store.publish(property, value)
    }

    /// Absent, or the value the store holds.
    public func readState(_ property: ObservationProperty) -> ObservationReadState {
        guard everPublished.contains(property) else { return .absent }
        return .present(store.read(property))
    }

    /// The value, with the store's own meaning of `.none`. Unchanged by this wrapper.
    public func read(_ property: ObservationProperty) -> ObservationValue {
        store.read(property)
    }

    /// How many distinct properties this wrapper has seen published.
    public var publishedPropertyCount: Int {
        everPublished.count
    }
}
