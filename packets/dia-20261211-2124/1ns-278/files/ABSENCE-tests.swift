import Foundation
import GorAVPlaybackCore

// 1ns-278 (absence is a fact about the store, not a value) tests. Counting runner.
// Eleven top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum AbsenceRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 a property that was never published is absent
        let s1 = TrackedObservationStore(store: ObservationStore())
        check(s1.readState(.duration) == .absent, "S1 never-published is absent")
        // S2 a published value is present with that value
        let s2 = TrackedObservationStore(store: ObservationStore())
        s2.publish(.timePos, .double(3.5))
        check(s2.readState(.timePos) == .present(.double(3.5)), "S2 published value is present")
        // S3 publishing .none is a publish, so it is present and not absent
        let s3 = TrackedObservationStore(store: ObservationStore())
        s3.publish(.duration, .none)
        check(s3.readState(.duration) == .present(.none), "S3 published .none is present, not absent")
        // S4 the value reading keeps the store's own meaning of .none
        let s4 = TrackedObservationStore(store: ObservationStore())
        check(s4.read(.duration) == .none, "S4 absent reads as .none, as before")
        // S5 a first publish changes the value and a repeat does not
        let s5 = TrackedObservationStore(store: ObservationStore())
        let first = s5.publish(.pause, .bool(true))
        let second = s5.publish(.pause, .bool(true))
        check(first && !second, "S5 first publish changes, repeat is a dedup skip")
        // S6 a dedup skip still leaves the property present
        check(s5.readState(.pause) == .present(.bool(true)), "S6 dedup skip leaves the property present")
        // S7 presence is per property, not global
        check(s5.readState(.volume) == .absent, "S7 another property stays absent")
        // S8 publishing .none twice keeps present(.none) and the second is a skip
        let s8 = TrackedObservationStore(store: ObservationStore())
        s8.publish(.duration, .none)
        let again = s8.publish(.duration, .none)
        check(!again && s8.readState(.duration) == .present(.none), "S8 repeated .none stays present(.none)")
        // S9 absence is not a value
        check(ObservationReadState.absent != .present(.none), "S9 absent differs from present(.none)")
        // S10 a re-publish reports the newest value
        let s10 = TrackedObservationStore(store: ObservationStore())
        s10.publish(.containerFps, .double(24))
        s10.publish(.containerFps, .double(60))
        check(s10.readState(.containerFps) == .present(.double(60)), "S10 newest value wins")
        // S11 the wrapper counts the distinct properties it has seen published
        let s11 = TrackedObservationStore(store: ObservationStore())
        s11.publish(.volume, .double(80))
        s11.publish(.volume, .double(80))
        s11.publish(.mute, .bool(false))
        check(s11.publishedPropertyCount == 2, "S11 two distinct properties published")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { AbsenceRunner.main() } }
