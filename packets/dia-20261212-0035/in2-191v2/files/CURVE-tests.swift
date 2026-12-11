import Foundation
import GorAVPlaybackCore

// in2-191 v2 (the configured tone-mapping string becomes a curve, with the
// consumer's own receipt as the proof). Counting runner: eleven top-level
// check statements, no loop, so the run must print ALL_CHECKS_PASS n=11.

enum CurveRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 an absent value is policy-selected, not a curve
        check(ToneMapCurve.select(configured: nil) == .success(nil),
              "S1 absent value is policy-selected")
        // S2 an empty value is the same answer as absent
        check(ToneMapCurve.select(configured: "  ") == .success(nil),
              "S2 empty value is policy-selected")
        // S3 auto is the policy's own choice, not a curve
        check(ToneMapCurve.select(configured: "auto") == .success(nil),
              "S3 auto is policy-selected")
        // S4 mobius is the curve mpv names
        check(ToneMapCurve.select(configured: "mobius") == .success(.mobius),
              "S4 mobius reads as mobius")
        // S5 none is a curve, and it is not the same answer as nil
        if case .success(.some(let c)) = ToneMapCurve.select(configured: "none") {
            check(c == .none, "S5 none reads as the none curve")
        } else {
            check(false, "S5 none reads as the none curve")
        }
        // S6 every curve in the enum round-trips by its own raw value
        check(ToneMapCurve.allCases.allSatisfy {
                  ToneMapCurve.select(configured: $0.rawValue) == .success($0)
              },
              "S6 every curve round-trips")
        // S7 a token with the wrong case is refused, not folded
        if case .failure(.unknownToken(let t)) = ToneMapCurve.select(configured: "Mobius") {
            check(t == "Mobius", "S7 wrong case is refused with its token")
        } else {
            check(false, "S7 wrong case is refused with its token")
        }
        // S8 an unknown token is refused and the refusal names it
        let bogus = ToneMapCurve.select(configured: "spline")
        var bogusNamesIt = false
        if case .failure(let refusal) = bogus {
            bogusNamesIt = bogus == .failure(.unknownToken("spline"))
                && refusal.description.contains("spline")
        }
        check(bogusNamesIt, "S8 unknown token is named in the refusal")
        // S9 surrounding whitespace is not part of the token
        check(ToneMapCurve.select(configured: "  hable ") == .success(.hable),
              "S9 whitespace around the token is trimmed")
        // S10 the reading enters the product decision: the plan records the override
        let target = DisplayTarget(targetTRC: .bt709, peakNits: 100, curveOverride: .hable)
        let source = SourceSignal(trc: .bt709)
        let plan = ColorStage.plan(source: source, target: target!, hardwareToneMapper: false)
        check(plan.curve == .hable && plan.receipts.contains("curve-override:hable"),
              "S10 the selected curve reaches the plan receipt")
        // S11 a configured none is not overridden by the policy's default.
        //
        // The spelling is load-bearing and this check exists because of it: in an
        // optional position `.none` is `Optional.none`, i.e. nil, NOT
        // `ToneMapCurve.none`. A caller that writes `curveOverride: .none` gets
        // policy-selection, which is the opposite of what it asked for. So the
        // curve is spelled in full here, and the trap is pinned in the same check.
        let noneTarget = DisplayTarget(targetTRC: .bt709, peakNits: 100,
                                       curveOverride: ToneMapCurve.none)
        let hdrSource = SourceSignal(trc: .bt709, sourcePeakNits: 1000)
        let nonePlan = ColorStage.plan(source: hdrSource, target: noneTarget!, hardwareToneMapper: false)
        let shorthand = DisplayTarget(targetTRC: .bt709, peakNits: 100, curveOverride: .none)!
        check(nonePlan.curve == .none
                && nonePlan.receipts.contains("curve-override:none")
                && shorthand.curveOverride == nil,
              "S11 a configured none stays none, and the shorthand `.none` is nil")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { CurveRunner.main() } }
