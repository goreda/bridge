import Foundation
import GorAVPlaybackCore

// 1ns-283 (the grain panel stops reporting numbers it never measured) tests. Counting runner.
// Eleven top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum GrainRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func sample(_ fields: [String: String]) -> HUDSubsystemSample {
        HUDSubsystemSample(fields: fields)
    }
    static func main() {
        // S1 a sample without size_base leaves the cell empty
        var m1 = HUDStateModel()
        m1.applyGrain(sample(["enabled_str": "true"]))
        check(m1.grainState?["size_base"] == .optNum(nil), "S1 unmeasured size_base is empty")
        // S2 a measured size_base reaches the cell
        var m2 = HUDStateModel()
        m2.applyGrain(sample(["size_base_str": "1.25"]))
        check(m2.grainState?["size_base"] == .optNum(1.25), "S2 measured size_base reaches the cell")
        // S3 an out-of-range size_base is rejected, not clamped
        var m3 = HUDStateModel()
        m3.applyGrain(sample(["size_base_str": "500"]))
        check(m3.grainState?["size_base"] == .optNum(nil), "S3 out-of-range size_base is empty")
        // S4 the empty cell renders n/a
        check(HUDStateModel.numText(m1.grainState?["size_base"]) == "n/a", "S4 empty size_base renders n/a")
        // S5 a measured size_base renders its number
        check(HUDStateModel.numText(m2.grainState?["size_base"]) == "1.25", "S5 measured size_base renders")
        // S6 hue is measured or empty, never zero
        var m6 = HUDStateModel()
        m6.applyGrain(sample(["hue_str": "180"]))
        check(m6.grainState?["hue"] == .optNum(180), "S6 hue reaches the cell")
        // S7 the other measured cells are empty when absent
        check(m1.grainState?["amount"] == .optNum(nil) && m1.grainState?["coefficient"] == .optNum(nil)
                && m1.grainState?["strength_base"] == .optNum(nil), "S7 absent measured cells are empty")
        // S8 source_h and output_h are empty when absent
        check(m1.grainState?["source_h"] == .optNum(nil) && m1.grainState?["output_h"] == .optNum(nil),
              "S8 absent heights are empty")
        // S9 fps is empty when absent
        check(m1.grainState?["fps"] == .optNum(nil), "S9 absent fps is empty")
        // S10 size_trim keeps its own default: this card did not turn a default into an absence
        check(m1.grainState?["size_trim"] == .num(1), "S10 size_trim keeps its default of 1")
        // S11 hint_value is unchanged by this card
        check(m1.grainState?["hint_value"] == .optNum(nil), "S11 hint_value unchanged")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { GrainRunner.main() } }
