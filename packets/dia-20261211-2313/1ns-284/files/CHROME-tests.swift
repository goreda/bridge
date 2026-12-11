import Foundation
import GorAVPlaybackCore

// 1ns-284 (the chrome panel stops naming a filter it was not told about) tests. Counting runner.
// Eleven top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum ChromeRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func sample(_ fields: [String: String]) -> HUDSubsystemSample {
        HUDSubsystemSample(fields: fields)
    }
    static func main() {
        // S1 a sample without filter_idx leaves the cell empty
        var m1 = HUDStateModel()
        m1.applyChrome(sample(["enabled_str": "true"]))
        check(m1.chromeState?["filter_idx"] == .optNum(nil), "S1 unmeasured filter_idx is empty")
        // S2 a measured filter_idx reaches the cell
        var m2 = HUDStateModel()
        m2.applyChrome(sample(["filter_idx_str": "2"]))
        check(m2.chromeState?["filter_idx"] == .optNum(2), "S2 measured filter_idx reaches the cell")
        // S3 an out-of-range filter_idx is rejected
        var m3 = HUDStateModel()
        m3.applyChrome(sample(["filter_idx_str": "500"]))
        check(m3.chromeState?["filter_idx"] == .optNum(nil), "S3 out-of-range filter_idx is empty")
        // S4 no state names no filter
        check(HUDStateModel.chromeFilterName(nil) == "n/a", "S4 no state names n/a")
        // S5 the index names the filter
        check(HUDStateModel.chromeFilterName(m2.chromeState) == "yellow", "S5 index 2 is yellow")
        // S6 an index outside the table names nothing rather than defaulting
        var m6 = HUDStateModel()
        m6.applyChrome(sample(["filter_idx_str": "9"]))
        check(HUDStateModel.chromeFilterName(m6.chromeState) == "n/a", "S6 index outside the table is n/a")
        // S7 an unmeasured index names nothing
        check(HUDStateModel.chromeFilterName(m1.chromeState) == "n/a", "S7 unmeasured index is n/a")
        // S8 the measured cells are empty when absent
        check(m1.chromeState?["filter_strength"] == .optNum(nil) && m1.chromeState?["contrast_amount"] == .optNum(nil)
                && m1.chromeState?["shadow_lift"] == .optNum(nil) && m1.chromeState?["highlight_rolloff"] == .optNum(nil),
              "S8 absent measured cells are empty")
        // S9 an empty cell renders n/a and a measured one renders its number
        var m9 = HUDStateModel()
        m9.applyChrome(sample(["filter_strength_str": "12.5"]))
        check(HUDStateModel.numText(m1.chromeState?["filter_strength"]) == "n/a"
                && HUDStateModel.numText(m9.chromeState?["filter_strength"]) == "12.50",
              "S9 strength renders n/a or its number")
        // S10 a negative contrast is a value, not a refusal
        var m10 = HUDStateModel()
        m10.applyChrome(sample(["contrast_str": "-20"]))
        check(m10.chromeState?["contrast_amount"] == .optNum(-20), "S10 negative contrast is a value")
        // S11 the first filter name still resolves
        var m11 = HUDStateModel()
        m11.applyChrome(sample(["filter_idx_str": "0"]))
        check(HUDStateModel.chromeFilterName(m11.chromeState) == "red", "S11 index 0 is red")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { ChromeRunner.main() } }
