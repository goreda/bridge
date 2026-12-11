import Foundation
import GorAVPlaybackCore

// in2-193 v3 (the configured saturation, bound to the module's own selection).
// The card declares no type of its own: SaturationSelection, SaturationRefusal
// and selectSaturation already exist in StageGeometry.swift, and this only binds
// them to the factor DisplayTarget.saturation takes.
// Counting runner: eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum SaturationRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 no configured value keeps the caller's default, and it is not a refusal
        check(ColorStage.saturationFactor(configured: nil) == .success(nil),
              "S1 absent keeps the default")
        // S2 a blank value is the same answer
        check(ColorStage.saturationFactor(configured: "   ") == .success(nil),
              "S2 blank keeps the default")
        // S3 zero percent is unchanged, and it is a factor, not an absence
        check(ColorStage.saturationFactor(configured: "0") == .success(1.0),
              "S3 0% is factor 1.0")
        // S4 the lower edge is inside the band
        check(ColorStage.saturationFactor(configured: "-100") == .success(0.0),
              "S4 -100% is factor 0.0")
        // S5 the upper edge is inside the band
        check(ColorStage.saturationFactor(configured: "100") == .success(2.0),
              "S5 100% is factor 2.0")
        // S6 one step below the edge is refused by value, not clamped
        check(ColorStage.saturationFactor(configured: "-101")
                == .failure(.outOfBand(reported: "-101")),
              "S6 -101% is refused with its value")
        // S7 one step above the edge is refused by value, not clamped
        check(ColorStage.saturationFactor(configured: "101")
                == .failure(.outOfBand(reported: "101")),
              "S7 101% is refused with its value")
        // S8 a non-number is refused and names what it read
        var namesIt = false
        if case .failure(let r) = ColorStage.saturationFactor(configured: "abc") {
            namesIt = r == .notANumber(reported: "abc") && r.description.contains("abc")
        }
        check(namesIt, "S8 a non-number is refused and named")
        // S9 a value inside the band converts once
        check(ColorStage.saturationFactor(configured: "-50") == .success(0.5),
              "S9 -50% is factor 0.5")
        // S10 the factor reaches the plan the presenter packs
        let target = DisplayTarget(targetTRC: .bt709, peakNits: 100, saturation: 0.5)
        let plan = ColorStage.plan(source: SourceSignal(trc: .bt709),
                                   target: target!, hardwareToneMapper: false)
        check(plan.saturation == 0.5, "S10 the factor reaches the plan")
        // S11 the seam reads the module's own selection instead of re-deriving it
        var sameAsSelection = false
        if case .success(let factor) = ColorStage.saturationFactor(configured: "-30"),
           case .success(let selection) = selectSaturation(configured: "-30") {
            sameAsSelection = factor == selection.factor
        }
        check(sameAsSelection, "S11 the seam and selectSaturation agree")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { SaturationRunner.main() } }
