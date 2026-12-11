import Foundation
import GorAVPlaybackCore

// 1ns-285 (the negativ panel stops naming a stock it was not told about) tests. Counting runner.
// Eleven top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum NegRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func sample(_ fields: [String: String]) -> HUDSubsystemSample {
        HUDSubsystemSample(fields: fields)
    }
    static func main() {
        // S1 a sample without stock_idx leaves the cell empty
        var m1 = HUDStateModel()
        m1.applyNegativ(sample(["enabled_str": "true"]))
        check(m1.negativState?["stock_idx"] == .optNum(nil), "S1 unmeasured stock_idx is empty")
        // S2 a measured stock_idx reaches the cell
        var m2 = HUDStateModel()
        m2.applyNegativ(sample(["stock_idx_str": "2"]))
        check(m2.negativState?["stock_idx"] == .optNum(2), "S2 measured stock_idx reaches the cell")
        // S3 no state names no stock
        check(HUDStateModel.negativStockName(nil) == "n/a", "S3 no state names n/a")
        // S4 an unmeasured index names nothing
        check(HUDStateModel.negativStockName(m1.negativState) == "n/a", "S4 unmeasured index is n/a")
        // S5 the index names the stock: the guard is 1...100, so 2 is the second stock
        check(HUDStateModel.negativStockName(m2.negativState) == "C-41", "S5 index 2 is C-41")
        // S6 the producer's first index is 1, and 0 is outside the guard rather than a stock
        var m6 = HUDStateModel()
        m6.applyNegativ(sample(["stock_idx_str": "1"]))
        var m6b = HUDStateModel()
        m6b.applyNegativ(sample(["stock_idx_str": "3"]))
        var m6c = HUDStateModel()
        m6c.applyNegativ(sample(["stock_idx_str": "0"]))
        check(HUDStateModel.negativStockName(m6.negativState) == "ECN-2"
                && HUDStateModel.negativStockName(m6b.negativState) == "vintage-warm"
                && HUDStateModel.negativStockName(m6c.negativState) == "n/a",
              "S6 index 1 is ECN-2, 3 is vintage-warm, 0 is outside the guard")
        // S7 an index outside the table names nothing
        var m7 = HUDStateModel()
        m7.applyNegativ(sample(["stock_idx_str": "9"]))
        check(HUDStateModel.negativStockName(m7.negativState) == "n/a", "S7 index outside the table is n/a")
        // S8 mask_gain and gamma are empty when absent
        check(m1.negativState?["mask_gain"] == .optNum(nil) && m1.negativState?["gamma"] == .optNum(nil),
              "S8 absent mask and gamma are empty")
        // S9 a measured mask renders its number and an empty one renders n/a
        var m9 = HUDStateModel()
        m9.applyNegativ(sample(["mask_gain_str": "1.5"]))
        check(HUDStateModel.numText(m1.negativState?["mask_gain"]) == "n/a"
                && HUDStateModel.numText(m9.negativState?["mask_gain"]) == "1.50",
              "S9 mask renders n/a or its number")
        // S10 hue and mode are unchanged by this card
        check(m1.negativState?["hue"] == .optNum(nil) && m1.negativState?["mode"] == .str("mask"),
              "S10 hue and mode unchanged")
        // S11 an out-of-range mask_gain is rejected, not clamped
        var m11 = HUDStateModel()
        m11.applyNegativ(sample(["mask_gain_str": "5000"]))
        check(m11.negativState?["mask_gain"] == .optNum(nil), "S11 out-of-range mask is empty")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { NegRunner.main() } }
