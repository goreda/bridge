import Foundation
import GorAVPlaybackCore

// 1ns-280 (idle-active names the state it reports) tests. Counting runner.
// Eleven top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum IdleRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 true is idle
        let s1 = ObservationStore()
        s1.publish(.idleActive, .bool(true))
        check(readIdle(from: s1, property: .idleActive) == .success(.idle), "S1 true reads as idle")
        // S2 false is loaded: a value, not an absence
        let s2 = ObservationStore()
        s2.publish(.idleActive, .bool(false))
        check(readIdle(from: s2, property: .idleActive) == .success(.loaded), "S2 false reads as loaded")
        // S3 an unpublished flag is unavailable
        let s3 = ObservationStore()
        check(readIdle(from: s3, property: .idleActive) == .failure(.unavailable(property: .idleActive)),
              "S3 absent is unavailable")
        // S4 the two states are different answers
        check(IdleState.idle != .loaded, "S4 idle differs from loaded")
        // S5 a string is the wrong shape
        let s5 = ObservationStore()
        s5.publish(.idleActive, .string("yes"))
        check(readIdle(from: s5, property: .idleActive) == .failure(.wrongShape(property: .idleActive)),
              "S5 string refused")
        // S6 an int is the wrong shape, not truthy
        let s6 = ObservationStore()
        s6.publish(.idleActive, .int(1))
        check(readIdle(from: s6, property: .idleActive) == .failure(.wrongShape(property: .idleActive)),
              "S6 int refused rather than treated as true")
        // S7 a double is the wrong shape
        let s7 = ObservationStore()
        s7.publish(.idleActive, .double(1))
        check(readIdle(from: s7, property: .idleActive) == .failure(.wrongShape(property: .idleActive)),
              "S7 double refused")
        // S8 a dictionary is the wrong shape
        let s8 = ObservationStore()
        s8.publish(.idleActive, .stringDict([:]))
        check(readIdle(from: s8, property: .idleActive) == .failure(.wrongShape(property: .idleActive)),
              "S8 stringDict refused")
        // S9 the loaded case does not claim the file is playing
        let d9 = IdleState.loaded.description
        check(d9.contains("loaded") && !d9.contains("playing"), "S9 loaded does not claim playing")
        // S10 the unavailable description says it differs from a loaded file
        let d10 = IdleRefusal.unavailable(property: .idleActive).description
        check(d10.contains("idle-active") && d10.contains("not the same as a loaded file"),
              "S10 unavailable differs from loaded")
        // S11 a repeated false stays loaded: the value is not dropped when unchanged
        let s11 = ObservationStore()
        s11.publish(.idleActive, .bool(false))
        s11.publish(.idleActive, .bool(false))
        check(readIdle(from: s11, property: .idleActive) == .success(.loaded),
              "S11 a dedup skip keeps the loaded reading")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { IdleRunner.main() } }
