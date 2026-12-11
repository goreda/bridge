import Foundation
import GorAVPlaybackCore

// 1ns-264 (PROP-secondary-sid) tests. Counting runner. Twelve top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=12.

enum SECONDARYSIDRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 an unpublished value is unavailable, never a track
        check(secondarySidReading(.none) == .success(.unavailable), "S1 .none is unavailable")

        // S2 mpv's "no" is its own case, not a missing value and not a track
        check(secondarySidReading(.string("no")) == .success(.noSecondary), "S2 no is noSecondary")

        // S3 an integer track id reads as that track
        check(secondarySidReading(.int(2)) == .success(.track(2)), "S3 int 2 is track 2")

        // S4 a string track id reads as the same track
        check(secondarySidReading(.string("2")) == .success(.track(2)), "S4 string 2 is track 2")

        // S5 surrounding whitespace is trimmed before the parse
        check(secondarySidReading(.string(" 3 ")) == .success(.track(3)), "S5 padded 3 is track 3")

        // S6 a track id of zero is refused, not accepted as track 0
        check(secondarySidReading(.int(0)) == .failure(.zeroOrNegativeTrack(reported: "0")), "S6 zero refused")

        // S7 a negative track id is refused, not clamped
        check(secondarySidReading(.int(-2)) == .failure(.zeroOrNegativeTrack(reported: "-2")), "S7 negative refused")

        // S8 an unparsable string is refused carrying the string as passed
        check(secondarySidReading(.string("Big")) == .failure(.notATrack(reported: "Big")), "S8 Big refused as notATrack")

        // S9 an empty string is refused as notATrack, not read as unavailable
        check(secondarySidReading(.string("")) == .failure(.notATrack(reported: "")), "S9 empty refused as notATrack")

        // S10 a double is the wrong shape: refused, never coerced to a track id
        check(secondarySidReading(.double(2)) == .failure(.wrongShape(.double(2))), "S10 double refused as wrongShape")

        // S11 a bool is the wrong shape too
        check(secondarySidReading(.bool(true)) == .failure(.wrongShape(.bool(true))), "S11 bool refused as wrongShape")

        // S12 the property carries mpv's own name and the surface now has 21 cases
        check(ObservationProperty.secondarySid.rawValue == "secondary-sid"
              && ObservationProperty.allCases.count == 21,
              "S12 property name and case count")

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
    static func main() { SECONDARYSIDRunner.main() }
}
