import Foundation
import GorAVPlaybackCore

// in2-198 (PROP-frame-drop-count, PROP-mistimed-frame-count, PROP-vo-delayed-frame-count).
// Twelve checks executed, no loop, ALL_CHECKS_PASS n=12.
// Compiled with -parse-as-library, so the body lives in a runner and the file ends with @main.

enum DropsRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let session = UUID(uuidString: "00000000-0000-0000-0000-000000000198")!

        // S1 an absent value is named, not read as zero.
        check(parseDropCounter(nil, field: "f") == .failure(.empty(field: "f")), "S1.absentIsEmpty")

        // S2 a blank value is absent too.
        check(parseDropCounter("   ", field: "f") == .failure(.empty(field: "f")), "S2.blankIsEmpty")

        // S3 a measured zero survives as zero.
        check(parseDropCounter("0", field: "f") == .success(0), "S3.zeroIsMeasured")

        // S4 surrounding whitespace is trimmed before the digits are read.
        check(parseDropCounter("  42\n", field: "f") == .success(42), "S4.trimmed")

        // S5 a negative counter is named with the value it carried.
        check(parseDropCounter("-1", field: "f") == .failure(.negative(field: "f", reported: "-1")), "S5.negativeRefused")

        // S6 a non-numeric counter is named, not silently defaulted.
        check(parseDropCounter("12x", field: "f") == .failure(.notANumber(field: "f", reported: "12x")), "S6.notANumber")

        // S7 the three rows come back as one reading.
        check(readDropCounters(frameDrops: "7", mistimed: "2", voDelayed: "0")
                == .success(DecoderDropCounters(decoderDropped: 7, mistimed: 2, voDelayed: 0)), "S7.threeRows")

        // S8 the first refusal wins and names its own field.
        check(readDropCounters(frameDrops: "7", mistimed: "", voDelayed: "0")
                == .failure(.empty(field: "decoder-mistimed-frame-count")), "S8.firstRefusalNamed")

        // S9 a counter that goes backwards is refused with both numbers.
        check(advancing(DecoderDropCounters(decoderDropped: 7, mistimed: 2, voDelayed: 0),
                        to: DecoderDropCounters(decoderDropped: 6, mistimed: 2, voDelayed: 0))
                == .failure(.regressed(field: "decoder-frame-drop-count", previous: 7, current: 6)), "S9.regressionNamed")

        // S10 an unchanged counter is not a regression.
        check(advancing(DecoderDropCounters(decoderDropped: 7, mistimed: 2, voDelayed: 0),
                        to: DecoderDropCounters(decoderDropped: 7, mistimed: 2, voDelayed: 0))
                == .success(DecoderDropCounters(decoderDropped: 7, mistimed: 2, voDelayed: 0)), "S10.equalIsFine")

        // S11 a report from another session is refused by name.
        let first = try! report(DecoderDropCounters(decoderDropped: 1, mistimed: 0, voDelayed: 0),
                                after: nil, at: 1.0, session: session).get()
        check(report(DecoderDropCounters(decoderDropped: 2, mistimed: 0, voDelayed: 0),
                     after: first, at: 2.0, session: UUID()) == .failure(.differentSession), "S11.sessionNamed")

        // S12 a report that does not advance the clock is refused, and a real advance is accepted with its counters.
        let advanced = report(DecoderDropCounters(decoderDropped: 3, mistimed: 1, voDelayed: 0),
                              after: first, at: 2.0, session: session)
        check(report(DecoderDropCounters(decoderDropped: 3, mistimed: 1, voDelayed: 0),
                     after: first, at: 1.0, session: session) == .failure(.nonIncreasingTime)
              && advanced == .success(DecoderDropReport(sessionID: session, monotonicSeconds: 2.0,
                                                        counters: DecoderDropCounters(decoderDropped: 3, mistimed: 1, voDelayed: 0))),
              "S12.timeAdvances")

        print("ALL_CHECKS_PASS n=\(passed)")
        exit(failed == 0 ? 0 : 1)
    }
}

@main
struct Main {
    static func main() { DropsRunner.main() }
}
