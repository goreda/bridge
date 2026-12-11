import Foundation
import GorAVPlaybackCore

// in2-193 v2 (mpv's saturation percentage becomes the module's own factor, once,
// and a value outside the band is refused rather than clamped). Counting runner:
// eleven checks executed, no loop, run must print ALL_CHECKS_PASS n=11.

enum SaturationRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 absent keeps the caller's default
        check(SaturationSelection.select(configuredPercent: nil) == .success(nil),
              "S1 absent keeps the default")
        // S2 empty keeps it too
        check(SaturationSelection.select(configuredPercent: "  ") == .success(nil),
              "S2 empty keeps the default")
        // S3 zero percent is unchanged, and it is a factor, not an absence
        check(SaturationSelection.select(configuredPercent: "0") == .success(1.0),
              "S3 0% is factor 1.0")
        // S4 the lower edge is inside the band
        check(SaturationSelection.select(configuredPercent: "-100") == .success(0.0),
              "S4 -100% is factor 0.0")
        // S5 the upper edge is inside the band
        check(SaturationSelection.select(configuredPercent: "100") == .success(2.0),
              "S5 100% is factor 2.0")
        // S6 one step below the edge is refused, not clamped
        check(SaturationSelection.select(configuredPercent: "-101") == .failure(.outOfBand(-101)),
              "S6 -101% is refused")
        // S7 one step above the edge is refused, not clamped
        check(SaturationSelection.select(configuredPercent: "101") == .failure(.outOfBand(101)),
              "S7 101% is refused")
        // S8 a non-number is refused and named
        var namesIt = false
        if case .failure(let r) = SaturationSelection.select(configuredPercent: "abc") {
            namesIt = r == .notANumber("abc") && r.description.contains("abc")
        }
        check(namesIt, "S8 a non-number is refused and named")
        // S9 a value inside the band converts once
        check(SaturationSelection.select(configuredPercent: "-50") == .success(0.5),
              "S9 -50% is factor 0.5")
        // S10 the factor reaches the plan the presenter packs
        let target = DisplayTarget(targetTRC: .bt709, peakNits: 100, saturation: 0.5)
        let plan = ColorStage.plan(source: SourceSignal(trc: .bt709),
                                   target: target!, hardwareToneMapper: false)
        check(plan.saturation == 0.5, "S10 the factor reaches the plan")
        // S11 a refusal produces no factor at all: 101 is not silently 2.0
        var produced: Double? = -1
        if case .success(let v) = SaturationSelection.select(configuredPercent: "101") { produced = v }
        check(produced == nil, "S11 a refused value yields no factor")
        // (the count stays eleven: the eleven checks above are the card's)

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { SaturationRunner.main() } }
