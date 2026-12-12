import Foundation
import GorAVSubtitles

// 1ns-233 v2 (mpv's sub-margin-x / sub-margin-y become the safe rectangle's inset,
// once, and margins that leave no area are refused rather than clamped).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum MarginRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        guard let screen = SafeRectangle(minX: 0, minY: 0, width: 100, height: 50) else {
            check(false, "fixture"); print("FAILURES=1"); exit(1)
        }

        // S1 no margins leaves the rectangle untouched
        check(screen.insetBy(marginX: nil, marginY: nil) == .success(screen),
              "S1 no margins leaves the screen alone")
        // S2 a horizontal margin is removed from both sides
        var horizontal = false
        if case .success(let r) = screen.insetBy(marginX: "10", marginY: nil) {
            horizontal = r.minX == 10 && r.width == 80 && r.minY == 0 && r.height == 50
        }
        check(horizontal, "S2 marginX is removed from both sides")
        // S3 a vertical margin is removed from top and bottom
        var vertical = false
        if case .success(let r) = screen.insetBy(marginX: nil, marginY: "5") {
            vertical = r.minY == 5 && r.height == 40 && r.minX == 0 && r.width == 100
        }
        check(vertical, "S3 marginY is removed from top and bottom")
        // S4 both margins together
        var both = false
        if case .success(let r) = screen.insetBy(marginX: "10", marginY: "5") {
            both = r.minX == 10 && r.width == 80 && r.minY == 5 && r.height == 40
        }
        check(both, "S4 both margins are applied once")
        // S5 margins that meet exactly leave no area, and that is refused
        check(screen.insetBy(marginX: "50", marginY: nil)
                == .failure(.noSafeArea(axis: "width", available: 0)),
              "S5 meeting margins are refused")
        // S6 margins that cross are refused with what was left
        check(screen.insetBy(marginX: nil, marginY: "30")
                == .failure(.noSafeArea(axis: "height", available: -10)),
              "S6 crossing margins are refused with the remainder")
        // S7 a negative margin is not a margin, and its refusal has its own text
        var negativeNamed = false
        if case .failure(let r) = screen.insetBy(marginX: "-5", marginY: nil) {
            negativeNamed = r == .negative("-5") && r.description.contains("negative")
        }
        check(negativeNamed, "S7 a negative margin is refused with its own text")
        // S8 a non-number is refused and named
        var names = false
        if case .failure(let r) = screen.insetBy(marginX: "wide", marginY: nil) {
            names = r == .notANumber("wide") && r.description.contains("wide")
        }
        check(names, "S8 a non-number is refused and named")
        // S9 a blank margin is no margin
        check(screen.insetBy(marginX: "  ", marginY: nil) == .success(screen),
              "S9 a blank margin is no margin")
        // S10 the inset feeds propose: the result is a safe rectangle it accepts
        var feeds = false
        if case .success(let safe) = screen.insetBy(marginX: "10", marginY: "5"),
           let block = SubtitleBlockRect(minX: 10, minY: 5, width: 50, height: 10) {
            feeds = SubtitlePositionBounds.propose(safe: safe, block: block, position: 0.5)
                != .failure(.invalidPosition)
        }
        check(feeds, "S10 the inset is a safe rectangle propose accepts")
        // S11 a refused margin yields no rectangle at all
        var produced: SafeRectangle? = nil
        var refused = false
        switch screen.insetBy(marginX: "60", marginY: nil) {
        case .success(let r): produced = r
        case .failure(.noSafeArea): refused = true
        case .failure: break
        }
        check(produced == nil && refused, "S11 a refused margin yields no rectangle")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { MarginRunner.main() } }
