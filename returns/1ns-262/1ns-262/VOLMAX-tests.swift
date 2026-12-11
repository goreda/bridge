import Foundation
import GorAVPlaybackCore

// 1ns-262 (PROP-volume-max) tests. Counting runner. Eleven top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=11.

enum VOLMAXRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 the absent ceiling is .unavailable, never a zero ceiling
        check(volumeCeiling(reported: nil) == .success(.unavailable), "S1 absent ceiling is unavailable")

        // S2 a plain ceiling reads as its value
        check(volumeCeiling(reported: "100") == .success(.ceiling(100.0)), "S2 100 reads as ceiling 100")

        // S3 surrounding whitespace is trimmed before the parse
        check(volumeCeiling(reported: " 130 ") == .success(.ceiling(130.0)), "S3 padded 130 reads as ceiling 130")

        // S4 a zero ceiling is refused carrying the value
        check(volumeCeiling(reported: "0") == .failure(.nonPositive(reported: "0")), "S4 zero ceiling refused")

        // S5 a negative ceiling is refused, not clamped
        check(volumeCeiling(reported: "-5") == .failure(.nonPositive(reported: "-5")), "S5 negative ceiling refused")

        // S6 a non-finite ceiling is its own refusal
        check(volumeCeiling(reported: "inf") == .failure(.notFinite(reported: "inf")), "S6 inf refused as notFinite")

        // S7 an unparsable ceiling carries the string as passed
        check(volumeCeiling(reported: "loud") == .failure(.notANumber(reported: "loud")), "S7 loud refused as notANumber")

        // S8 an empty ceiling is empty, not a number
        check(volumeCeiling(reported: "") == .failure(.empty), "S8 empty refused as empty")

        // S9 a volume at the ceiling is within it, not clamped
        check(volumeAgainstCeiling(volume: 100.0, ceiling: .ceiling(100.0)) == .within(100.0), "S9 at ceiling is within")

        // S10 a volume above the ceiling is reported as clamped to the ceiling
        check(volumeAgainstCeiling(volume: 140.0, ceiling: .ceiling(100.0)) == .clamped(to: 100.0), "S10 above ceiling is clamped")

        // S11 an absent ceiling is its own answer, not a silent clamp
        check(volumeAgainstCeiling(volume: 90.0, ceiling: .unavailable) == .ceilingUnavailable(90.0), "S11 absent ceiling reported as such")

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
    static func main() { VOLMAXRunner.main() }
}
