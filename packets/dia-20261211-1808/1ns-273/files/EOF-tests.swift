import Foundation
import GorAVPlaybackCore

// 1ns-273 (PROP-eof-reached) tests. Counting runner. Twelve top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=12.

enum EOFRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 no terminal yet is unavailable, not "not reached"
        check(readEndOfStream(endReason: nil, failureCode: nil) == .success(.unavailable), "S1 absent is unavailable")
        // S2 the pre-finalization sentinel is unavailable too
        check(readEndOfStream(endReason: "none", failureCode: nil) == .success(.unavailable), "S2 none is unavailable")
        // S3 the one terminal that IS an end of stream
        check(readEndOfStream(endReason: "endOfStream", failureCode: nil) == .success(.reached), "S3 endOfStream is reached")
        // S4 a source end is a stop, not an end of stream, and the reason is carried
        check(readEndOfStream(endReason: "sourceEnded", failureCode: nil)
                == .success(.notReached(EndOfStreamFacts(reason: "sourceEnded", failureCode: nil))),
              "S4 sourceEnded carries its reason")
        // S5 a cancel is a stop and is never reported as eof
        check(readEndOfStream(endReason: "cancelled", failureCode: nil)
                == .success(.notReached(EndOfStreamFacts(reason: "cancelled", failureCode: nil))),
              "S5 cancelled carries its reason")
        // S6 a failure carries the code
        check(readEndOfStream(endReason: "failed", failureCode: -1234)
                == .success(.notReached(EndOfStreamFacts(reason: "failed", failureCode: -1234))),
              "S6 failed carries its code")
        // S7 a failure without a code is refused rather than reported bare
        check(readEndOfStream(endReason: "failed", failureCode: nil) == .failure(.failureWithoutCode),
              "S7 failure without code refused")
        // S8 an unknown reason is refused, carrying the string
        check(readEndOfStream(endReason: "windowClosed", failureCode: nil) == .failure(.unknownReason(reported: "windowClosed")),
              "S8 unknown reason refused")
        // S9 reached is not notReached
        check(EndOfStreamReading.reached != .notReached(EndOfStreamFacts(reason: "cancelled", failureCode: nil)),
              "S9 reached is not notReached")
        // S10 unavailable is not reached
        check(EndOfStreamReading.unavailable != .reached, "S10 unavailable is not reached")
        // S11 the code is carried exactly, sign included
        check(readEndOfStream(endReason: "failed", failureCode: -22)
                == .success(.notReached(EndOfStreamFacts(reason: "failed", failureCode: -22))),
              "S11 code carried with its sign")
        // S12 the refusal names the value it refused
        let d = EndOfStreamRefusal.unknownReason(reported: "windowClosed").description
        check(d.contains("windowClosed"), "S12 refusal names the value")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { EOFRunner.main() } }
