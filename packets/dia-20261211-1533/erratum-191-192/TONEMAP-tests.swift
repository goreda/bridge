import Foundation
import GorAVPlaybackCore

// in2-191 (CONF-hdr-fix-tone-mapping) tests. Counting runner. Twelve top-level
// check statements, no loop, so the run must print ALL_CHECKS_PASS n=12.

enum TONEMAPRunner {
    static var passed = 0
    static var failed = 0

    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 the seeded profile value reads as the curve it names, with the table's own wire ID
        check(selectToneCurve(configured: "mobius") == .success(ToneMappingSelection(curve: .mobius, wireID: 2)), "S1 mobius is curve mobius with ID 2")

        // S2 clip
        check(selectToneCurve(configured: "clip") == .success(ToneMappingSelection(curve: .clip, wireID: 1)), "S2 clip is curve clip with ID 1")

        // S3 hable
        check(selectToneCurve(configured: "hable") == .success(ToneMappingSelection(curve: .hable, wireID: 3)), "S3 hable is curve hable with ID 3")

        // S4 reinhard
        check(selectToneCurve(configured: "reinhard") == .success(ToneMappingSelection(curve: .reinhard, wireID: 4)), "S4 reinhard is curve reinhard with ID 4")

        // S5 none is a real curve, not an absence
        check(selectToneCurve(configured: "none") == .success(ToneMappingSelection(curve: .none, wireID: 0)), "S5 none is curve none with ID 0")

        // S6 surrounding whitespace is trimmed before the match
        check(selectToneCurve(configured: " mobius ") == .success(ToneMappingSelection(curve: .mobius, wireID: 2)), "S6 padded mobius is curve mobius")

        // S7 no configured value is empty, and the caller keeps curveOverride nil
        check(selectToneCurve(configured: nil) == .failure(.empty), "S7 nil is empty")

        // S8 a blank value is empty too
        check(selectToneCurve(configured: "") == .failure(.empty), "S8 blank is empty")

        // S9 auto is the product's own policy value, refused by name and never read as a curve
        check(selectToneCurve(configured: "auto") == .failure(.policyDecides(reported: "auto")), "S9 auto refused as policyDecides")

        // S10 an mpv mode the module has no curve for is refused as unknown, carrying the value
        check(selectToneCurve(configured: "bt.2390") == .failure(.unknownValue(reported: "bt.2390")), "S10 bt.2390 refused as unknownValue")

        // S11 the match is case-sensitive: an upper-case name is not the curve
        check(selectToneCurve(configured: "MOBIUS") == .failure(.unknownValue(reported: "MOBIUS")), "S11 MOBIUS refused as unknownValue")

        // S12 every wire ID comes from the module's own table rather than being re-derived here
        check(FrameUniforms.curveID(.none) == 0 && FrameUniforms.curveID(.clip) == 1
              && FrameUniforms.curveID(.mobius) == 2 && FrameUniforms.curveID(.hable) == 3
              && FrameUniforms.curveID(.reinhard) == 4,
              "S12 wire IDs come from FrameUniforms.curveID")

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
    static func main() { TONEMAPRunner.main() }
}
