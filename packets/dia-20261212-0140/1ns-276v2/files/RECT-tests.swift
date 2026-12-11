import Foundation
import GorAVPlaybackCore

// 1ns-276 v2 (a degenerate geometry input is a named refusal, not a clamp to 1).
// This test fails on the base tree on purpose: it reads readPresentedRect,
// GeometryInput and PresentedRectRefusal, which the card adds. Eleven checks
// executed, no loop, ALL_CHECKS_PASS n=11.

enum RectRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        let t = HostTransform.identity

        // S1 a valid geometry delegates to the function the presenter already used
        var matchesBase = false
        if case .success(let r) = readPresentedRect(drawableW: 100, drawableH: 100,
                                                    frameW: 50, frameH: 50, t),
           let b = effectiveVideoRect(drawableW: 100, drawableH: 100, frameW: 50, frameH: 50, t) {
            matchesBase = r == b
        }
        check(matchesBase, "S1 a valid geometry matches the base function")

        // S2 a zero frame width is refused, and the refusal names it
        check(readPresentedRect(drawableW: 100, drawableH: 100, frameW: 0, frameH: 50, t)
                == .failure(.degenerate(inputs: [.frameWidth])),
              "S2 a zero frame width names frameWidth")

        // S3 a zero frame height is refused by name
        check(readPresentedRect(drawableW: 100, drawableH: 100, frameW: 50, frameH: 0, t)
                == .failure(.degenerate(inputs: [.frameHeight])),
              "S3 a zero frame height names frameHeight")

        // S4 a zero drawable width is refused by name
        check(readPresentedRect(drawableW: 0, drawableH: 100, frameW: 50, frameH: 50, t)
                == .failure(.degenerate(inputs: [.drawableWidth])),
              "S4 a zero drawable width names drawableWidth")

        // S5 a zero drawable height is refused by name
        check(readPresentedRect(drawableW: 100, drawableH: 0, frameW: 50, frameH: 50, t)
                == .failure(.degenerate(inputs: [.drawableHeight])),
              "S5 a zero drawable height names drawableHeight")

        // S6 two bad inputs are listed in declaration order
        check(readPresentedRect(drawableW: 0, drawableH: 100, frameW: 0, frameH: 50, t)
                == .failure(.degenerate(inputs: [.drawableWidth, .frameWidth])),
              "S6 two bad inputs keep declaration order")

        // S7 three bad inputs keep that order
        check(readPresentedRect(drawableW: 0, drawableH: 0, frameW: 0, frameH: 50, t)
                == .failure(.degenerate(inputs: [.drawableWidth, .drawableHeight, .frameWidth])),
              "S7 three bad inputs keep declaration order")

        // S8 a negative input is degenerate too, not folded into zero
        check(readPresentedRect(drawableW: 100, drawableH: 100, frameW: -5, frameH: 50, t)
                == .failure(.degenerate(inputs: [.frameWidth])),
              "S8 a negative frame width is degenerate")

        // S9 the description names every bad input
        let d = PresentedRectRefusal.degenerate(inputs: [.frameWidth, .frameHeight]).description
        check(d.contains("frameWidth") && d.contains("frameHeight"),
              "S9 the refusal describes its inputs")

        // S10 the clamp this card removes: max(1, 0) still yields a rect, and the
        // reading refuses the same input - so the two cannot be confused again
        let clampedRect = effectiveVideoRect(drawableW: 100, drawableH: 100,
                                             frameW: max(1, 0), frameH: max(1, 50), t)
        var refused = false
        if case .failure = readPresentedRect(drawableW: 100, drawableH: 100,
                                             frameW: 0, frameH: 50, t) { refused = true }
        check(clampedRect != nil && refused,
              "S10 the clamp fabricates a rect where the reading refuses")

        // S11 a zoomed transform still matches the base function
        var zoomed = false
        if let tz = HostTransform(panX: 0, panY: 0, log2Zoom: 1.0),
           case .success(let r) = readPresentedRect(drawableW: 100, drawableH: 100,
                                                    frameW: 50, frameH: 50, tz),
           let b = effectiveVideoRect(drawableW: 100, drawableH: 100, frameW: 50, frameH: 50, tz) {
            zoomed = r == b
        }
        check(zoomed, "S11 a zoomed transform matches the base function")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { RectRunner.main() } }
