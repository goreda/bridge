import Foundation

/// 1ns-269 (registry-retained): the lifetime registry's five counts as a typed
/// reading. The registry is process-wide and always exists, so this reading has
/// NO absence case: a fresh registry is `.success` with five zeros, which is
/// what a healthy process looks like, and is never reported as unavailable.
public struct RegistryRetainedCounts: Equatable, Sendable {
    public var active: Int
    public var pending: Int
    public var faults: Int
    public var tombstones: Int
    public var retainedObjects: Int

    public init(active: Int, pending: Int, faults: Int, tombstones: Int, retainedObjects: Int) {
        self.active = active
        self.pending = pending
        self.faults = faults
        self.tombstones = tombstones
        self.retainedObjects = retainedObjects
    }
}

/// The only refusal: a count below zero cannot come from a registry. It names
/// the first offending field in declaration order, so the refusal is
/// deterministic when several counts are wrong at once.
public enum RegistryRetainedRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case negativeCount(field: String, count: Int)

    public var description: String {
        switch self {
        case .negativeCount(let field, let count):
            return "\(field): negative count: \(count)"
        }
    }
}

/// Tuple reader: carries the five counts exactly - `faults` and `tombstones`
/// are never summed, and `retainedObjects` is never folded into `active`.
public func registryRetainedCounts(
    _ state: (active: Int, pending: Int, faults: Int, tombstones: Int, retainedObjects: Int)
) -> Result<RegistryRetainedCounts, RegistryRetainedRefusal> {
    if state.active < 0 {
        return .failure(.negativeCount(field: "active", count: state.active))
    }
    if state.pending < 0 {
        return .failure(.negativeCount(field: "pending", count: state.pending))
    }
    if state.faults < 0 {
        return .failure(.negativeCount(field: "faults", count: state.faults))
    }
    if state.tombstones < 0 {
        return .failure(.negativeCount(field: "tombstones", count: state.tombstones))
    }
    if state.retainedObjects < 0 {
        return .failure(.negativeCount(field: "retainedObjects", count: state.retainedObjects))
    }
    return .success(RegistryRetainedCounts(
        active: state.active,
        pending: state.pending,
        faults: state.faults,
        tombstones: state.tombstones,
        retainedObjects: state.retainedObjects
    ))
}

/// Registry reader: the registry's own `state` passed through the tuple reader.
/// One path, so the two entry points cannot disagree.
public func registryRetainedCounts(
    of registry: PlaybackRegistry
) -> Result<RegistryRetainedCounts, RegistryRetainedRefusal> {
    registryRetainedCounts(registry.state)
}
