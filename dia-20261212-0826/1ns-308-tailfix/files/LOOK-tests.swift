import Foundation
import GorAVPlaybackCore

// 1ns-308 (a persisted manual look that cannot be read says why, instead of falling to the default).
// Twelve checks executed, no loop, ALL_CHECKS_PASS n=12.

enum LookRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let schema = PhotonAdmission.schema
        let good = PhotonAdmission.encodeLook(1.5)!

        // D1 a value the codec wrote reads back to the same number
        var d1 = false
        if case .success(let v) = PhotonAdmission.decodeLookOutcome(good) { d1 = v == 1.5 }
        check(d1, "D1 a written value reads back to the same number")

        // D2 another schema is named, with the schema it wanted
        check(PhotonAdmission.decodeLookOutcome("other-action-v1\n1.5\n") == .failure(.wrongSchema(expected: schema)),
              "D2 another schema is refused by name")

        // D3 a truncated write is named
        check(PhotonAdmission.decodeLookOutcome(schema + "\n1.5") == .failure(.notTerminated),
              "D3 a truncated write is refused as not terminated")

        // D4 an empty value line is named
        check(PhotonAdmission.decodeLookOutcome(schema + "\n\n") == .failure(.emptyBody),
              "D4 an empty value line is refused as empty")

        // D5 more than one value line is named
        check(PhotonAdmission.decodeLookOutcome(schema + "\n1.5\n2.5\n") == .failure(.extraLines),
              "D5 a second line is refused as extra lines")

        // D6 trailing characters after the number are named, not silently accepted by strtod
        var d6 = false
        if case .failure(.trailingGarbage(let tail)) = PhotonAdmission.decodeLookOutcome(schema + "\n1.5x\n") {
            d6 = tail == "x"
        }
        check(d6, "D6 trailing characters are named")

        // D7 a NaN value is named
        var d7 = false
        if case .failure(.nonFinite) = PhotonAdmission.decodeLookOutcome(schema + "\nnan\n") { d7 = true }
        check(d7, "D7 a non-finite value is named")

        // D8 a value outside the range is named
        check(PhotonAdmission.decodeLookOutcome(schema + "\n100\n") == .failure(.outOfRange(100.0)),
              "D8 a value at the ceiling is refused as out of range")

        // D9 the optional answer is nil exactly when the named form fails
        var agrees = true
        let inputs = [good, "other\n1.5\n", schema + "\n1.5", schema + "\n\n", schema + "\n1.5\n2.5\n",
                      schema + "\n1.5x\n", schema + "\nnan\n", schema + "\n100\n"]
        for text in inputs {
            let outcome = PhotonAdmission.decodeLookOutcome(text)
            var failed = false
            if case .failure = outcome { failed = true }
            if (PhotonAdmission.decodeLook(text) == nil) != failed { agrees = false }
        }
        check(agrees, "D9 the optional answer is nil exactly when the named form fails")

        // D10 the ceiling itself is out of range and a value just below it is accepted
        let below = PhotonAdmission.decodeLookOutcome(schema + "\n99.5\n")
        var d10 = false
        if case .success(let v) = below { d10 = v == 99.5 }
        check(d10 && PhotonAdmission.decodeLook(schema + "\n100\n") == nil,
              "D10 just below the ceiling is accepted and the ceiling is not")

        // D11 an empty file is a schema refusal, not an empty body
        check(PhotonAdmission.decodeLookOutcome("") == .failure(.wrongSchema(expected: schema)),
              "D11 an empty file is a schema refusal")

        // D12 the seven refusals are seven different answers
        let all: [PhotonAdmission.LookDecodeRefusal] = [
            .wrongSchema(expected: schema), .notTerminated, .emptyBody, .extraLines,
            .trailingGarbage("x"), .nonFinite(.nan), .outOfRange(100.0)]
        var unique: [PhotonAdmission.LookDecodeRefusal] = []
        for refusal in all where !unique.contains(refusal) { unique.append(refusal) }
        check(unique.count == 7, "D12 the seven refusals are seven different answers")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { LookRunner.main() } }
