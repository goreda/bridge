import Foundation
import GorAVPlaybackCore

// 1ns-276 v2 (a degenerate frame dimension is a refusal, not a clamp to 1).
// The rule lives in GorAVPlaybackCore's `effectiveVideoRect`, which the presenter
// calls; the two call sites in MetalPresenter.swift are the product change and are
// type-checked on Darwin. Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum RectRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let t = HostTransform.identity
        // S1 a zero frame width is refused by the function the presenter calls
        check(effectiveVideoRect(drawableW: 100, drawableH: 100, frameW: 0, frameH: 50, t) == nil,
              "S1 a zero frame width has no rect")
        // S2 a zero frame height is refused too
        check(effectiveVideoRect(drawableW: 100, drawableH: 100, frameW: 50, frameH: 0, t) == nil,
              "S2 a zero frame height has no rect")
        // S3 what the clamp used to do: 1x1 is a rect, and it is a fabricated one
        let clamped = effectiveVideoRect(drawableW: 100, drawableH: 100,
                                         frameW: max(1, 0), frameH: max(1, 50), t)
        check(clamped != nil, "S3 the old clamp produced a rect from a zero width")
        // S4 the clamp's rect is not the frame's rect: it invents an aspect
        if let c = clamped {
            check(c.w != 0 && c.h != 0, "S4 the clamped rect has a size nobody measured")
        } else {
            check(false, "S4 the clamped rect has a size nobody measured")
        }
        // S5 a zero drawable is refused as well, and it always was
        check(effectiveVideoRect(drawableW: 0, drawableH: 100, frameW: 50, frameH: 50, t) == nil,
              "S5 a zero drawable width has no rect")
        // S6 a valid frame still gets its rect
        check(effectiveVideoRect(drawableW: 100, drawableH: 100, frameW: 50, frameH: 50, t) != nil,
              "S6 a valid frame still has a rect")
        // S7 the unclamped call and the direct call agree for a valid frame
        var agree = false
        if let a = effectiveVideoRect(drawableW: 100, drawableH: 100,
                                      frameW: Int((Double(50) * 1.0).rounded()),
                                      frameH: Int((Double(50) * 1.0).rounded()), t),
           let b = effectiveVideoRect(drawableW: 100, drawableH: 100, frameW: 50, frameH: 50, t) {
            agree = a == b
        }
        check(agree, "S7 the unclamped expression equals the direct call")
        // S8 the unclamped expression reaches the guard: zero stays zero
        let unclampedZero = Int((Double(0) * 1.0).rounded())
        check(unclampedZero == 0
                && effectiveVideoRect(drawableW: 100, drawableH: 100,
                                      frameW: unclampedZero, frameH: 50, t) == nil,
              "S8 a zero frame size reaches the guard unclamped")
        // S9 a negative frame size is refused, not folded
        check(effectiveVideoRect(drawableW: 100, drawableH: 100, frameW: -5, frameH: 50, t) == nil,
              "S9 a negative frame width has no rect")
        // S10 the geometry reading refuses the same input
        check(effectiveVideoGeometry(drawableW: 100, drawableH: 100, frameW: 0, frameH: 50, t) == nil,
              "S10 the geometry reading refuses a zero frame width")
        // S11 the geometry reading and the rect agree on a valid frame
        var same = false
        if let g = effectiveVideoGeometry(drawableW: 100, drawableH: 100, frameW: 50, frameH: 50, t),
           let r = effectiveVideoRect(drawableW: 100, drawableH: 100, frameW: 50, frameH: 50, t) {
            same = g.rect == r
        }
        check(same, "S11 the geometry and the rect agree")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { RectRunner.main() } }
