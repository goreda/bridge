import Foundation
import GorAVPlaybackCore

// 1ns-263 v2 (PROP-current-window-scale) tests. Counting runner. Eleven top-level
// check statements, no loop, so the run must print ALL_CHECKS_PASS n=11.

enum WINSCALERunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let frame = WindowFrame(x: 10, y: 20, width: 640, height: 360)

        // S1 the absent scale is .unavailable, never a scale of zero
        check(windowScale(reported: nil) == .success(.unavailable), "S1 absent scale is unavailable")

        // S2 a plain scale reads as its value
        check(windowScale(reported: "1.0") == .success(.scale(1.0)), "S2 1.0 reads as scale 1.0")

        // S3 surrounding whitespace is trimmed before the parse
        check(windowScale(reported: " 1.5 ") == .success(.scale(1.5)), "S3 padded 1.5 reads as scale 1.5")

        // S4 a zero scale is refused carrying the value
        check(windowScale(reported: "0") == .failure(.nonPositive(reported: "0")), "S4 zero scale refused")

        // S5 a negative scale is refused, not clamped
        check(windowScale(reported: "-2") == .failure(.nonPositive(reported: "-2")), "S5 negative scale refused")

        // S6 a non-finite scale is its own refusal
        check(windowScale(reported: "nan") == .failure(.notFinite(reported: "nan")), "S6 nan refused as notFinite")

        // S7 an unparsable scale carries the string as passed
        check(windowScale(reported: "Big") == .failure(.notANumber(reported: "Big")), "S7 Big refused as notANumber")

        // S8 an empty scale is empty, not a number
        check(windowScale(reported: "") == .failure(.empty), "S8 empty refused as empty")

        // S9 a scale with a frame carries the module's own WindowFrame beside it
        check(scaledWindowFrame(scale: "1.0", frame: frame) == .success(ScaledWindowFrame(scale: .scale(1.0), frame: frame)), "S9 frame carried beside the scale")

        // S10 a refused scale refuses the pair and does not drop the frame silently
        check(scaledWindowFrame(scale: "0", frame: frame) == .failure(.nonPositive(reported: "0")), "S10 refused scale refuses the pair")

        // S11 an absent scale is carried as .unavailable with the frame unchanged,
        // never as an unmeasured 1.0 and never as a missing pair
        check(scaledWindowFrame(scale: nil, frame: frame) == .success(ScaledWindowFrame(scale: .unavailable, frame: frame)), "S11 absent scale carried as unavailable with the frame")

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
    static func main() { WINSCALERunner.main() }
}
