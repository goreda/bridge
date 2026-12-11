import Foundation
import GorAVPlaybackCore

// in2-193 (CONF-hdr-fix-saturation) tests. Counting runner. Eleven top-level
// check statements, no loop, so the run must print ALL_CHECKS_PASS n=11.

enum SATRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 the seeded -10 is a ten percent cut: 1 + (-10/100) = 0.9
        check(selectSaturation(configured: "-10") == .success(SaturationSelection(configuredPercent: -10, factor: 0.9)),
              "S1 -10 is factor 0.9")
        // S2 zero is unchanged, and is a value
        check(selectSaturation(configured: "0") == .success(SaturationSelection(configuredPercent: 0, factor: 1.0)),
              "S2 0 is factor 1.0")
        // S3 a positive value boosts
        check(selectSaturation(configured: "50") == .success(SaturationSelection(configuredPercent: 50, factor: 1.5)),
              "S3 50 is factor 1.5")
        // S4 the top band edge is accepted
        check(selectSaturation(configured: "100") == .success(SaturationSelection(configuredPercent: 100, factor: 2.0)),
              "S4 100 is the band edge")
        // S5 the bottom band edge is accepted
        check(selectSaturation(configured: "-100") == .success(SaturationSelection(configuredPercent: -100, factor: 0.0)),
              "S5 -100 is the bottom edge")
        // S6 one step above the band is refused, never clamped into it
        check(selectSaturation(configured: "101") == .failure(.outOfBand(reported: "101")),
              "S6 101 refused, not clamped")
        // S7 one step below the band is refused
        check(selectSaturation(configured: "-101") == .failure(.outOfBand(reported: "-101")),
              "S7 -101 refused")
        // S8 a fractional value keeps its precision
        check(selectSaturation(configured: "-12.5") == .success(SaturationSelection(configuredPercent: -12.5, factor: 0.875)),
              "S8 fractional value kept")
        // S9 an absent value is empty
        check(selectSaturation(configured: nil) == .failure(.empty), "S9 nil is empty")
        // S10 an unparsable value carries the string as passed
        check(selectSaturation(configured: "loud") == .failure(.notANumber(reported: "loud")), "S10 loud refused as notANumber")
        // S11 every accepted factor sits inside the band FrameUniformABI.valid enforces (0...2)
        let accepted: [Double] = ["-100", "-10", "0", "50", "100"].compactMap { s in
            switch selectSaturation(configured: s) {
            case .success(let sel): return sel.factor
            case .failure: return nil
            }
        }
        check(accepted.count == 5 && accepted.allSatisfy { (0...2).contains($0) },
              "S11 accepted factors sit in the module band")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { SATRunner.main() } }
