import Foundation
import GorAVPlaybackCore

// 1ns-282 (the HDR panel stops reporting numbers it never measured) tests. Counting runner.
// Eleven top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum PanelRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func sample(_ fields: [String: String]) -> HUDSubsystemSample {
        HUDSubsystemSample(fields: fields)
    }
    static func main() {
        // S1 a number the model does not have renders n/a
        check(HUDStateModel.numText(.optNum(nil)) == "n/a", "S1 absent number renders n/a")
        // S2 a measured number renders at the default two decimals
        check(HUDStateModel.numText(.optNum(1.5)) == "1.50", "S2 measured number renders at two decimals")
        // S3 the decimals are the caller's
        check(HUDStateModel.numText(.optNum(1.5), decimals: 4) == "1.5000", "S3 four decimals on request")
        // S4 a plain num cell was never marked as a measurement
        check(HUDStateModel.numText(.num(1.5)) == "n/a", "S4 a plain num cell renders n/a")
        // S5 a measured zero is a value
        check(HUDStateModel.numText(.optNum(0)) == "0.00", "S5 measured zero renders as zero")
        // S6 a sample without the panel's fields leaves the cells empty
        var m6 = HUDStateModel()
        m6.applyPhoton(sample(["enabled_str": "true"]))
        check(m6.photonState?["hdr_pq"] == .optNum(nil) && m6.photonState?["ring"] == .optNum(nil),
              "S6 unmeasured panel cells are empty")
        // S7 the zone is mid between the thresholds
        var m7 = HUDStateModel()
        m7.applyPhoton(sample(["hdr_pq_str": "0.5", "hdr_dark_thresh_str": "0.2", "hdr_bright_thresh_str": "0.8"]))
        check(HUDStateModel.hdrZone(m7.photonState) == "mid", "S7 pq between the thresholds is mid")
        // S8 below the dark threshold is dark
        var m8 = HUDStateModel()
        m8.applyPhoton(sample(["hdr_pq_str": "0.1", "hdr_dark_thresh_str": "0.2", "hdr_bright_thresh_str": "0.8"]))
        check(HUDStateModel.hdrZone(m8.photonState) == "dark", "S8 below the dark threshold is dark")
        // S9 above the bright threshold is bright
        var m9 = HUDStateModel()
        m9.applyPhoton(sample(["hdr_pq_str": "0.9", "hdr_dark_thresh_str": "0.2", "hdr_bright_thresh_str": "0.8"]))
        check(HUDStateModel.hdrZone(m9.photonState) == "bright", "S9 above the bright threshold is bright")
        // S10 without pq there is no zone to report
        var m10 = HUDStateModel()
        m10.applyPhoton(sample(["hdr_dark_thresh_str": "0.2", "hdr_bright_thresh_str": "0.8"]))
        check(HUDStateModel.hdrZone(m10.photonState) == "unknown", "S10 a missing pq has no zone")
        // S11 no state at all has no zone either
        check(HUDStateModel.hdrZone(nil) == "unknown", "S11 no state has no zone")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { PanelRunner.main() } }
