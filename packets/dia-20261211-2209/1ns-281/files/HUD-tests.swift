import Foundation
import GorAVPlaybackCore

// 1ns-281 (the HUD stops reporting a peak it never measured) tests. Counting runner.
// Eleven top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum HUDRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 an absent peak renders n/a
        check(HUDStateModel.peakText(.optNum(nil)) == "n/a", "S1 absent peak renders n/a")
        // S2 a measured peak renders its number
        check(HUDStateModel.peakText(.optNum(100)) == "100", "S2 measured peak renders the number")
        // S3 a .num cell is not a peak and renders n/a
        check(HUDStateModel.peakText(.num(100)) == "n/a", "S3 a plain num cell is not read as a peak")
        // S4 no cell at all renders n/a
        check(HUDStateModel.peakText(nil) == "n/a", "S4 no cell renders n/a")
        // S5 a non-finite peak renders n/a rather than a number
        check(HUDStateModel.peakText(.optNum(.infinity)) == "n/a", "S5 non-finite peak renders n/a")
        // S6 a measured zero is a value
        check(HUDStateModel.peakText(.optNum(0)) == "0", "S6 measured zero is a value")
        // S7 a sample without hdr_peak_str leaves the cell empty, not zero
        var m7 = HUDStateModel()
        m7.applyPhoton(HUDSubsystemSample(fields: ["enabled_str": "true", "is_hdr_str": "true"]))
        check(m7.photonState?["hdr_peak"] == .optNum(nil), "S7 unmeasured peak cell is empty")
        // S8 a measured peak reaches the cell
        var m8 = HUDStateModel()
        m8.applyPhoton(HUDSubsystemSample(fields: ["hdr_peak_str": "100"]))
        check(m8.photonState?["hdr_peak"] == .optNum(100), "S8 measured peak reaches the cell")
        // S9 an out-of-range peak is rejected, not clamped to zero
        var m9 = HUDStateModel()
        m9.applyPhoton(HUDSubsystemSample(fields: ["hdr_peak_str": "200000"]))
        check(m9.photonState?["hdr_peak"] == .optNum(nil), "S9 out-of-range peak is empty, not zero")
        // S10 a non-numeric peak is empty too
        var m10 = HUDStateModel()
        m10.applyPhoton(HUDSubsystemSample(fields: ["hdr_peak_str": "abc"]))
        check(m10.photonState?["hdr_peak"] == .optNum(nil), "S10 non-numeric peak is empty")
        // S11 hold-last-good: a good peak then a bad one keeps the good one
        var m11 = HUDStateModel()
        m11.applyPhoton(HUDSubsystemSample(fields: ["hdr_peak_str": "100"]))
        m11.applyPhoton(HUDSubsystemSample(fields: ["hdr_peak_str": "abc"]))
        check(m11.photonState?["hdr_peak"] == .optNum(100), "S11 hold-last-good keeps the measured peak")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { HUDRunner.main() } }
