import Foundation
import GorAVPlaybackCore

// 1ns-272 (PROP-pause) tests. Counting runner. Eleven top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=11.

enum PAUSERunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        let pausedFacts = PauseFacts(isPaused: true, pauseCount: 1, pausedWallSeconds: 2.5)
        let playingFacts = PauseFacts(isPaused: false, pauseCount: 1, pausedWallSeconds: 2.5)
        // S1 before a pump exists the state is unavailable, not "playing"
        check(readPause(facts: nil) == .success(.unavailable), "S1 absent is unavailable")
        // S2 a paused pump reports paused with its facts
        check(readPause(facts: pausedFacts) == .success(.paused(pausedFacts)), "S2 paused")
        // S3 a playing pump reports playing
        check(readPause(facts: playingFacts) == .success(.playing(playingFacts)), "S3 playing")
        // S4 paused with a zero pause count contradicts itself
        check(readPause(facts: PauseFacts(isPaused: true, pauseCount: 0, pausedWallSeconds: 0))
                == .failure(.countContradictsState), "S4 contradiction refused")
        // S5 a negative count is refused, carrying the value
        check(readPause(facts: PauseFacts(isPaused: false, pauseCount: -1, pausedWallSeconds: 0))
                == .failure(.negativeCount(reported: -1)), "S5 negative count refused")
        // S6 a non-finite wall time is refused. The payload is NOT compared by
        // equality: NaN is not equal to itself, so a synthesized == on the case
        // would make this check impossible to pass and would push the product
        // into squashing NaN to pass it. Assert the case, then the payload.
        var nonFiniteRefused = false
        if case .failure(.nonFiniteWall(let reported)) = readPause(facts: PauseFacts(isPaused: false, pauseCount: 1, pausedWallSeconds: .nan)) {
            nonFiniteRefused = reported.isNaN
        }
        check(nonFiniteRefused, "S6 non-finite wall refused, payload checked with isNaN")
        // S7 a negative wall time is refused
        check(readPause(facts: PauseFacts(isPaused: false, pauseCount: 1, pausedWallSeconds: -0.5))
                == .failure(.negativeWall(reported: -0.5)), "S7 negative wall refused")
        // S8 the paused path carries the facts unchanged, wall time included
        check(readPause(facts: PauseFacts(isPaused: true, pauseCount: 3, pausedWallSeconds: 7.25))
                == .success(.paused(PauseFacts(isPaused: true, pauseCount: 3, pausedWallSeconds: 7.25))),
              "S8 paused facts unchanged")
        // S9 the playing path carries the facts unchanged
        check(readPause(facts: PauseFacts(isPaused: false, pauseCount: 3, pausedWallSeconds: 7.25))
                == .success(.playing(PauseFacts(isPaused: false, pauseCount: 3, pausedWallSeconds: 7.25))),
              "S9 playing facts unchanged")
        // S10 unavailable is not playing
        check(PauseReading.unavailable != PauseReading.playing(playingFacts), "S10 unavailable is not playing")
        // S11 the refusal names the field
        let d = PauseRefusal.negativeCount(reported: -1).description
        check(d.lowercased().contains("count"), "S11 refusal names the field")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { PAUSERunner.main() } }
