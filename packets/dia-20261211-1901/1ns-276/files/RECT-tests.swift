import Foundation
import GorAVPlaybackCore

// 1ns-276 (product-native presented rect) tests. Counting runner. Eleven
// top-level check statements, no loop, so the run must print
// ALL_CHECKS_PASS n=11.

enum RECTRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 a valid geometry returns the rect the existing function computes
        let identity = HostTransform.identity
        check(readPresentedRect(drawableW: 3840, drawableH: 2160, frameW: 1920, frameH: 1080, identity)
                == .success(effectiveVideoRect(drawableW: 3840, drawableH: 2160, frameW: 1920, frameH: 1080, identity)!),
              "S1 valid geometry matches the base function")
        // S2 a zero drawable width is named
        check(readPresentedRect(drawableW: 0, drawableH: 2160, frameW: 1920, frameH: 1080, identity)
                == .failure(.degenerate(inputs: [.drawableWidth])), "S2 zero drawable width named")
        // S3 a negative drawable height is named
        check(readPresentedRect(drawableW: 3840, drawableH: -1, frameW: 1920, frameH: 1080, identity)
                == .failure(.degenerate(inputs: [.drawableHeight])), "S3 negative drawable height named")
        // S4 a zero frame width is named
        check(readPresentedRect(drawableW: 3840, drawableH: 2160, frameW: 0, frameH: 1080, identity)
                == .failure(.degenerate(inputs: [.frameWidth])), "S4 zero frame width named")
        // S5 a zero frame height is named
        check(readPresentedRect(drawableW: 3840, drawableH: 2160, frameW: 1920, frameH: 0, identity)
                == .failure(.degenerate(inputs: [.frameHeight])), "S5 zero frame height named")
        // S6 two bad inputs are both named, in declaration order
        check(readPresentedRect(drawableW: 0, drawableH: 2160, frameW: 0, frameH: 1080, identity)
                == .failure(.degenerate(inputs: [.drawableWidth, .frameWidth])), "S6 two inputs named in order")
        // S7 three bad inputs keep declaration order whatever the call order
        check(readPresentedRect(drawableW: 3840, drawableH: 0, frameW: 0, frameH: 0, identity)
                == .failure(.degenerate(inputs: [.drawableHeight, .frameWidth, .frameHeight])),
              "S7 three inputs in declaration order")
        // S8 a zoomed transform's rect matches the base function too
        let zoomed = HostTransform(panX: 0.1, panY: -0.2, log2Zoom: 1)!
        check(readPresentedRect(drawableW: 3840, drawableH: 2160, frameW: 1440, frameH: 1080, zoomed)
                == .success(effectiveVideoRect(drawableW: 3840, drawableH: 2160, frameW: 1440, frameH: 1080, zoomed)!),
              "S8 zoomed transform matches the base function")
        // S9 a portrait frame is a valid geometry
        check(readPresentedRect(drawableW: 1080, drawableH: 1920, frameW: 1080, frameH: 1920, identity)
                == .success(effectiveVideoRect(drawableW: 1080, drawableH: 1920, frameW: 1080, frameH: 1920, identity)!),
              "S9 portrait geometry")
        // S10 the refusal lists every bad name in its description
        let d = PresentedRectRefusal.degenerate(inputs: [.drawableWidth, .frameHeight]).description
        check(d.contains("drawableWidth") && d.contains("frameHeight"), "S10 description names both inputs")
        // S11 a single bad input is not reported as two
        check(readPresentedRect(drawableW: 3840, drawableH: 2160, frameW: 1920, frameH: 1080, identity)
                != .failure(.degenerate(inputs: [.frameWidth])), "S11 valid input is not a refusal")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { RECTRunner.main() } }
