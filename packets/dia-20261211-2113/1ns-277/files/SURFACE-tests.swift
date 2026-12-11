import Foundation
import GorAVPlaybackCore

// 1ns-277 (the observation surface value's own shape) tests. Counting runner.
// Eleven top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum SurfaceRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 a double is a number
        let s1 = ObservationStore()
        s1.publish(.timePos, .double(3.5))
        check(readNumber(from: s1, property: .timePos) == .success(3.5), "S1 double reads as a number")
        // S2 an int is a number too
        let s2 = ObservationStore()
        s2.publish(.frameDropCount, .int(7))
        check(readNumber(from: s2, property: .frameDropCount) == .success(7.0), "S2 int reads as a number")
        // S3 a numeric-looking string is refused, not parsed
        let s3 = ObservationStore()
        s3.publish(.timePos, .string("3.5"))
        check(readNumber(from: s3, property: .timePos)
                == .failure(.wrongKind(property: .timePos, expected: .double, actual: .string)),
              "S3 numeric string refused, never coerced")
        // S4 a property with no value is unavailable, not zero
        let s4 = ObservationStore()
        check(readNumber(from: s4, property: .duration) == .failure(.unavailable(property: .duration)),
              "S4 absent property is unavailable")
        // S5 a bool is the wrong shape
        let s5 = ObservationStore()
        s5.publish(.pause, .bool(true))
        check(readNumber(from: s5, property: .pause)
                == .failure(.wrongKind(property: .pause, expected: .double, actual: .bool)),
              "S5 bool is the wrong kind")
        // S6 a dictionary is the wrong shape
        let s6 = ObservationStore()
        s6.publish(.metadata, .stringDict(["title": "x"]))
        check(readNumber(from: s6, property: .metadata)
                == .failure(.wrongKind(property: .metadata, expected: .double, actual: .stringDict)),
              "S6 stringDict is the wrong kind")
        // S7 an integer a Double cannot hold exactly is refused, not rounded
        let s7 = ObservationStore()
        s7.publish(.duration, .int(9007199254740993))
        check(readNumber(from: s7, property: .duration)
                == .failure(.inexactInteger(property: .duration, value: 9007199254740993)),
              "S7 2^53+1 refused as inexact")
        // S8 2^53 itself is exact and accepted
        let s8 = ObservationStore()
        s8.publish(.duration, .int(9007199254740992))
        check(readNumber(from: s8, property: .duration) == .success(9007199254740992.0),
              "S8 2^53 accepted exactly")
        // S9 the kind table covers exactly the enum's cases, in declaration order
        let kinds: [ObservationValueKind] = [
            ObservationValue.none.kind,
            ObservationValue.double(1).kind,
            ObservationValue.int(1).kind,
            ObservationValue.bool(true).kind,
            ObservationValue.string("x").kind,
            ObservationValue.stringDict([:]).kind,
        ]
        check(kinds == ObservationValueKind.allCases && ObservationValueKind.allCases.count == 6,
              "S9 kind table is exactly the six cases")
        // S10 a refusal's description names the property and both kinds
        let d = ObservationValueRefusal.wrongKind(property: .timePos, expected: .double, actual: .string).description
        check(d.contains("time-pos") && d.contains("double") && d.contains("string"),
              "S10 description names property and both kinds")
        // S11 the property is part of a refusal's identity
        check(ObservationValueRefusal.wrongKind(property: .timePos, expected: .double, actual: .string)
                != .wrongKind(property: .duration, expected: .double, actual: .string),
              "S11 refusals for two properties are not equal")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { SurfaceRunner.main() } }
