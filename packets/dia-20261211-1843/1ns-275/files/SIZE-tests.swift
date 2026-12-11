import Foundation
import GorAVPlaybackCore

// 1ns-275 (PROP-width, PROP-height) tests. Counting runner. Eleven top-level
// check statements, no loop, so the run must print ALL_CHECKS_PASS n=11.

enum SIZERunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func main() {
        // S1 before the first presented frame there is no size
        check(readPresentedSize(frameWidth: nil, frameHeight: nil) == .success(.unavailable), "S1 absent is unavailable")
        // S2 a real presented size
        check(readPresentedSize(frameWidth: 1920, frameHeight: 1080)
                == .success(.size(PresentedSize(width: 1920, height: 1080))), "S2 presented size")
        // S3 a portrait size is a size too
        check(readPresentedSize(frameWidth: 1080, frameHeight: 1920)
                == .success(.size(PresentedSize(width: 1080, height: 1920))), "S3 portrait size")
        // S4 width without height is half a size
        check(readPresentedSize(frameWidth: 1920, frameHeight: nil)
                == .failure(.halfSize(reported: "frameWidth present, frameHeight absent")), "S4 half size refused")
        // S5 height without width is half a size
        check(readPresentedSize(frameWidth: nil, frameHeight: 1080)
                == .failure(.halfSize(reported: "frameHeight present, frameWidth absent")), "S5 half size refused")
        // S6 a zero width is refused
        check(readPresentedSize(frameWidth: 0, frameHeight: 1080) == .failure(.nonPositiveWidth(reported: 0)),
              "S6 zero width refused")
        // S7 a negative height is refused
        check(readPresentedSize(frameWidth: 1920, frameHeight: -1) == .failure(.nonPositiveHeight(reported: -1)),
              "S7 negative height refused")
        // S8 the geometry's own presented fields are what the reading takes
        let g = effectiveVideoGeometry(drawableW: 3840, drawableH: 2160, frameW: 1920, frameH: 1080, .identity)!
        check(readPresentedSize(frameWidth: g.frameWidth, frameHeight: g.frameHeight)
                == .success(.size(PresentedSize(width: 1920, height: 1080))),
              "S8 reading takes the geometry's presented size")
        // S9 the presented size is not the drawable size
        check(readPresentedSize(frameWidth: g.frameWidth, frameHeight: g.frameHeight) != .success(.size(PresentedSize(width: 3840, height: 2160))),
              "S9 presented size is not the drawable size")
        // S10 unavailable is not a size
        check(PresentedSizeReading.unavailable != .size(PresentedSize(width: 0, height: 0)), "S10 unavailable is not a size")
        // S11 the refusal names the field
        let d = PresentedSizeRefusal.nonPositiveWidth(reported: 0).description
        check(d.lowercased().contains("width"), "S11 refusal names the field")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { SIZERunner.main() } }
