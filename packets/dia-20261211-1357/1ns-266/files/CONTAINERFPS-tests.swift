import Foundation
import GorAVPlaybackCore

// 1ns-266 (PROP-container-fps) tests. Counting runner. Thirteen top-level
// check statements, no loop, so the run must print ALL_CHECKS_PASS n=13.

enum CONTAINERFPSRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 an unpublished value is unavailable, and never a rate of zero
        check(containerFpsReading(.none) == .success(.unavailable), "S1 .none is unavailable")

        // S2 a double rate reads as itself
        check(containerFpsReading(.double(23.976)) == .success(.rate(23.976)), "S2 double rate reads")

        // S3 an integer rate reads as the same rate
        check(containerFpsReading(.int(24)) == .success(.rate(24)), "S3 int rate reads")

        // S4 a string rate parses
        check(containerFpsReading(.string("25")) == .success(.rate(25)), "S4 string rate reads")

        // S5 surrounding whitespace is trimmed before the parse
        check(containerFpsReading(.string(" 29.97 ")) == .success(.rate(29.97)), "S5 padded rate reads")

        // S6 a zero rate is refused, not reported as "no frames"
        check(containerFpsReading(.double(0)) == .failure(.nonPositive(reported: "0.0")), "S6 zero double refused")

        // S7 a negative rate is refused, not clamped
        check(containerFpsReading(.int(-1)) == .failure(.nonPositive(reported: "-1")), "S7 negative int refused")

        // S8 a zero string is refused carrying the string as passed
        check(containerFpsReading(.string("0")) == .failure(.nonPositive(reported: "0")), "S8 zero string refused")

        // S9 an empty string is empty, not unavailable
        check(containerFpsReading(.string("")) == .failure(.empty), "S9 empty refused as empty")

        // S10 a non-finite rate is its own refusal
        check(containerFpsReading(.string("nan")) == .failure(.notFinite(reported: "nan")), "S10 nan refused as notFinite")

        // S11 an unparsable string carries the string as passed
        check(containerFpsReading(.string("big")) == .failure(.notANumber(reported: "big")), "S11 big refused as notANumber")

        // S12 a bool is the wrong shape, never read as 1 or 0
        check(containerFpsReading(.bool(true)) == .failure(.wrongShape(.bool(true))), "S12 bool refused as wrongShape")

        // S13 a string dictionary is the wrong shape too
        check(containerFpsReading(.stringDict([:])) == .failure(.wrongShape(.stringDict([:]))), "S13 dict refused as wrongShape")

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
    static func main() { CONTAINERFPSRunner.main() }
}
