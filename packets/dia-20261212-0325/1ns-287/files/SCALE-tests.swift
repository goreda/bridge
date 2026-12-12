import Foundation
import GorAVSubtitles

// 1ns-287 (the scale adjustment's nil becomes three named refusals).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum ScaleRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 a plain add inside the range is accepted
        check(SubtitleTypography.adjustedScaleReading(current: 1.0, delta: 0.5, reset: false) == .success(1.5),
              "S1 an add inside the range is accepted")
        // S2 reset ignores the current value and returns the default
        check(SubtitleTypography.adjustedScaleReading(current: 4.0, delta: 3.0, reset: true)
                == .success(SubtitleTypography.defaultScale),
              "S2 reset returns the default")
        // S3 the minimum itself is inside the range
        check(SubtitleTypography.adjustedScaleReading(current: 0.2, delta: -0.1, reset: false) == .success(0.1),
              "S3 the minimum is inside the range")
        // S4 the maximum itself is inside the range
        check(SubtitleTypography.adjustedScaleReading(current: 9.5, delta: 0.5, reset: false) == .success(10.0),
              "S4 the maximum is inside the range")
        // S5 a target below the minimum is named, not a bare nil (the target is
        // compared by range rather than by a literal, so binary rounding of the
        // sum cannot make this check lie)
        var below = false
        if case .failure(.belowMinimum(let t)) =
            SubtitleTypography.adjustedScaleReading(current: 0.2, delta: -0.5, reset: false) {
            below = t < SubtitleTypography.minScale
        }
        check(below, "S5 below the minimum is named")
        // S6 a target above the maximum is named
        var above = false
        if case .failure(.aboveMaximum(let t)) =
            SubtitleTypography.adjustedScaleReading(current: 9.9, delta: 1.0, reset: false) {
            above = t > SubtitleTypography.maxScale
        }
        check(above, "S6 above the maximum is named")
        // S7 a non-finite delta is its own case
        var nonFinite = false
        if case .failure(.nonFinite) = SubtitleTypography.adjustedScaleReading(current: 1.0, delta: .infinity, reset: false) {
            nonFinite = true
        }
        check(nonFinite, "S7 a non-finite delta is its own case")
        // S8 a NaN current is its own case
        var nan = false
        if case .failure(.nonFinite) = SubtitleTypography.adjustedScaleReading(current: .nan, delta: 0.1, reset: false) {
            nan = true
        }
        check(nan, "S8 a NaN current is its own case")
        // S9 the refusal says which bound was crossed
        var says = false
        if case .failure(let r) = SubtitleTypography.adjustedScaleReading(current: 9.9, delta: 1.0, reset: false) {
            says = r.description.contains("above the maximum")
        }
        check(says, "S9 the refusal says which bound was crossed")
        // S10 the reading agrees with adjustedScale wherever it accepts
        var agrees = true
        for (c, d, r) in [(1.0, 0.5, false), (0.2, -0.1, false), (4.0, 3.0, true), (9.5, 0.5, false)] {
            if case .success(let v) = SubtitleTypography.adjustedScaleReading(current: c, delta: d, reset: r) {
                agrees = agrees && SubtitleTypography.adjustedScale(current: c, delta: d, reset: r) == v
            } else {
                agrees = false
            }
        }
        check(agrees, "S10 the reading agrees with adjustedScale where it accepts")
        // S11 the accepted scale is the one the renderer turns into a point size
        var renders = false
        if case .success(let scale) = SubtitleTypography.adjustedScaleReading(current: 1.0, delta: 0.0, reset: false) {
            renders = SubtitleTypography.renderedFontSize(scale: scale) == SubtitleTypography.baseCueFontSize
        }
        check(renders, "S11 the accepted scale renders at the base size")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { ScaleRunner.main() } }
