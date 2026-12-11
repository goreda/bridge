import Foundation
import GorAVPlaybackCore

// 1ns-269 (registry-retained) tests. Counting runner. Twelve top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=12.

enum REGISTRYRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 a live registry with no registrations reads five zeros - and reads
        // success, never an absence: the registry is process-wide and always exists
        let fresh = PlaybackRegistry(testSeedNextID: 1)
        check(registryRetainedCounts(of: fresh) == .success(RegistryRetainedCounts(active: 0, pending: 0, faults: 0, tombstones: 0, retainedObjects: 0)),
              "S1 fresh registry is five zeros")

        // S2 the tuple reader carries five numbers exactly
        check(registryRetainedCounts((active: 3, pending: 1, faults: 0, tombstones: 2, retainedObjects: 4))
              == .success(RegistryRetainedCounts(active: 3, pending: 1, faults: 0, tombstones: 2, retainedObjects: 4)),
              "S2 five counts carried exactly")

        // S3 retainedObjects is carried, which is the field debugCounts() does not have
        check(registryRetainedCounts((active: 0, pending: 0, faults: 0, tombstones: 0, retainedObjects: 7))
              == .success(RegistryRetainedCounts(active: 0, pending: 0, faults: 0, tombstones: 0, retainedObjects: 7)),
              "S3 retainedObjects carried")

        // S4 a negative active count is refused naming the field
        check(registryRetainedCounts((active: -1, pending: 0, faults: 0, tombstones: 0, retainedObjects: 0))
              == .failure(.negativeCount(field: "active", count: -1)),
              "S4 negative active refused")

        // S5 a negative retainedObjects is refused naming its own field
        check(registryRetainedCounts((active: 0, pending: 0, faults: 0, tombstones: 0, retainedObjects: -2))
              == .failure(.negativeCount(field: "retainedObjects", count: -2)),
              "S5 negative retainedObjects refused")

        // S6 with several negatives the first field in declaration order is the one named
        check(registryRetainedCounts((active: -1, pending: -1, faults: -1, tombstones: -1, retainedObjects: -1))
              == .failure(.negativeCount(field: "active", count: -1)),
              "S6 declaration order decides")

        // S7 the two entry points agree: the registry reader is the tuple reader over state
        check(registryRetainedCounts(of: fresh) == registryRetainedCounts(fresh.state),
              "S7 registry reader matches the tuple reader")

        // S8 a large count is carried without overflow or clamping
        check(registryRetainedCounts((active: Int.max, pending: 0, faults: 0, tombstones: 0, retainedObjects: Int.max))
              == .success(RegistryRetainedCounts(active: Int.max, pending: 0, faults: 0, tombstones: 0, retainedObjects: Int.max)),
              "S8 large counts carried")

        // S9 faults and tombstones are kept apart, never summed
        check(registryRetainedCounts((active: 0, pending: 0, faults: 1, tombstones: 2, retainedObjects: 0))
              == .success(RegistryRetainedCounts(active: 0, pending: 0, faults: 1, tombstones: 2, retainedObjects: 0)),
              "S9 faults and tombstones apart")

        // S10 a clean registry with retained objects is a normal state, not a fault
        check(registryRetainedCounts((active: 5, pending: 0, faults: 0, tombstones: 0, retainedObjects: 5))
              == .success(RegistryRetainedCounts(active: 5, pending: 0, faults: 0, tombstones: 0, retainedObjects: 5)),
              "S10 clean with retention is normal")

        // S11 the reading is Equatable: two identical states give equal readings
        check(registryRetainedCounts((active: 1, pending: 2, faults: 3, tombstones: 4, retainedObjects: 5))
              == registryRetainedCounts((active: 1, pending: 2, faults: 3, tombstones: 4, retainedObjects: 5)),
              "S11 equal states give equal readings")

        // S12 the refusal's own description names the field and the count
        let text = RegistryRetainedRefusal.negativeCount(field: "tombstones", count: -9).description
        check(text.contains("tombstones") && text.contains("-9"), "S12 description names field and count")

        if passed + failed == 0 {
            print("ALL_CHECKS_PASS n=0")
            exit(1)
        }
        if failed == 0 {
            print("ALL_CHECKS_PASS n=\(passed)")
            exit(0)
        }
        print("FAILURES=\(failed)")
        exit(1)
    }
}

@main
struct Main {
    static func main() { REGISTRYRunner.main() }
}
