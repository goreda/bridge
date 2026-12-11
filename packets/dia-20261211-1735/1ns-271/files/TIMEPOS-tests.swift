import Foundation
import GorAVPlaybackCore

// 1ns-271 (PROP-time-pos) tests. Counting runner. Twelve top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=12.

enum TIMEPOSRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        var t = PlayheadTracker()
        // S1 before the first frame the position is absent, not zero
        check(readTimePos(tracker: &t, clockNow: 100, durationSeconds: nil, expectedGeneration: 0)
                == .success(TimePosReading(generation: 0, value: .none)),
              "S1 absent before first frame")
        // S2 the first frame binds the anchor and the read reports it
        _ = t.firstFrame(anchor: 10, clockNow: 100, generation: 0)
        check(readTimePos(tracker: &t, clockNow: 100, durationSeconds: nil, expectedGeneration: 0)
                == .success(TimePosReading(generation: 0, value: .double(10))),
              "S2 anchor value at the anchor clock")
        // S3 five seconds later the position has advanced
        check(readTimePos(tracker: &t, clockNow: 105, durationSeconds: nil, expectedGeneration: 0)
                == .success(TimePosReading(generation: 0, value: .double(15))),
              "S3 advanced by elapsed play time")
        // S4 pause freezes the position
        t.pause(clockNow: 105)
        check(readTimePos(tracker: &t, clockNow: 110, durationSeconds: nil, expectedGeneration: 0)
                == .success(TimePosReading(generation: 0, value: .double(15))),
              "S4 pause freezes the position")
        // S5 resume continues from the frozen value
        t.resume(clockNow: 110)
        check(readTimePos(tracker: &t, clockNow: 112, durationSeconds: nil, expectedGeneration: 0)
                == .success(TimePosReading(generation: 0, value: .double(17))),
              "S5 resume continues")
        // S6 a committed seek bumps the generation and clears the anchor
        t.seekCommitted(anchor: nil, clockNow: 112, wasPaused: false)
        check(t.generation == 1
              && readTimePos(tracker: &t, clockNow: 112, durationSeconds: nil, expectedGeneration: 1)
                    == .success(TimePosReading(generation: 1, value: .none)),
              "S6 seek bumps generation and reads absent")
        // S7 a read for the previous generation is refused, and the refusal does not touch the tracker
        let before = t.generation
        let stale = readTimePos(tracker: &t, clockNow: 112, durationSeconds: nil, expectedGeneration: 0)
        check(stale == .failure(.staleGeneration(reported: 0, current: 1)) && t.generation == before,
              "S7 stale generation refused, tracker untouched")
        // S8 an absent position is not a zero position
        check(TimePosReading(generation: 1, value: .none) != TimePosReading(generation: 1, value: .double(0)),
              "S8 none is not zero")
        // S9 the duration cap wins
        var c = PlayheadTracker()
        _ = c.firstFrame(anchor: 10, clockNow: 0, generation: 0)
        check(readTimePos(tracker: &c, clockNow: 1000, durationSeconds: 20, expectedGeneration: 0)
                == .success(TimePosReading(generation: 0, value: .double(20))),
              "S9 duration cap")
        // S10 a backwards clock never lowers the value
        var m = PlayheadTracker()
        _ = m.firstFrame(anchor: 5, clockNow: 100, generation: 0)
        _ = readTimePos(tracker: &m, clockNow: 110, durationSeconds: nil, expectedGeneration: 0)
        check(readTimePos(tracker: &m, clockNow: 105, durationSeconds: nil, expectedGeneration: 0)
                == .success(TimePosReading(generation: 0, value: .double(15))),
              "S10 monotonic against a backwards clock")
        // S11 the reading carries the generation it was taken at
        var g = PlayheadTracker()
        _ = g.firstFrame(anchor: 5, clockNow: 0, generation: 0)
        g.seekCommitted(anchor: 7, clockNow: 0, wasPaused: false)
        _ = g.firstFrame(anchor: 7, clockNow: 0, generation: 1)
        check(readTimePos(tracker: &g, clockNow: 2, durationSeconds: nil, expectedGeneration: 1)
                == .success(TimePosReading(generation: 1, value: .double(9))),
              "S11 generation carried in the reading")
        // S12 the refusal names both generations
        let d = TimePosRefusal.staleGeneration(reported: 4, current: 9).description
        check(d.contains("4") && d.contains("9"), "S12 refusal names both generations")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { TIMEPOSRunner.main() } }
