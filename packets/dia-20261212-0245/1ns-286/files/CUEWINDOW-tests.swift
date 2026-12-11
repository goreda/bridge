import Foundation
import GorAVSubtitles

// 1ns-286 (an inverted cue is a named refusal, not an empty membership test).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum CueWindowRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }
    static func cue(_ s: Double, _ e: Double) -> SubtitleCue {
        SubtitleCue(index: 1, startSeconds: s, endSeconds: e, lines: ["a"])
    }

    static func main() {
        // S1 a healthy cue has a window
        check(cue(1.0, 2.0).window == .success(CueWindow(startSeconds: 1.0, endSeconds: 2.0)),
              "S1 a healthy cue has a window")
        // S2 an inverted cue is refused by name, not read as "never shows"
        check(cue(2.0, 1.0).window == .failure(.inverted(start: 2.0, end: 1.0)),
              "S2 an inverted cue is refused")
        // S3 the refusal says which way round it was
        var says = false
        if case .failure(let r) = cue(2.0, 1.0).window {
            says = r.description.contains("inverted") && r.description.contains("2.0")
        }
        check(says, "S3 the refusal names the inversion")
        // S4 a zero-length cue is a real window, not an inversion
        check(cue(1.0, 1.0).window == .success(CueWindow(startSeconds: 1.0, endSeconds: 1.0)),
              "S4 a zero-length cue is still a window")
        // S5 an infinite bound is refused for its own reason
        var nonFinite = false
        if case .failure(.nonFinite) = cue(1.0, .infinity).window { nonFinite = true }
        check(nonFinite, "S5 an infinite bound is refused as non-finite")
        // S6 a NaN bound is refused too
        var nan = false
        if case .failure(.nonFinite) = cue(.nan, 1.0).window { nan = true }
        check(nan, "S6 a NaN bound is refused")
        // S7 the window's duration is the interval's length
        var duration = false
        if case .success(let w) = cue(1.5, 4.0).window { duration = w.durationSeconds == 2.5 }
        check(duration, "S7 the window knows its duration")
        // S8 the window's own membership agrees with the cue's for a healthy cue
        let c = cue(1.0, 2.0)
        var agrees = false
        if case .success(let w) = c.window {
            agrees = w.contains(seconds: 1.0) == c.contains(seconds: 1.0)
                && w.contains(seconds: 2.0) == c.contains(seconds: 2.0)
                && w.contains(seconds: 0.5) == c.contains(seconds: 0.5)
        }
        check(agrees, "S8 the window and the cue agree on membership")
        // S9 the half-open end is preserved: the end instant is outside
        var halfOpen = false
        if case .success(let w) = c.window { halfOpen = !w.contains(seconds: 2.0) }
        check(halfOpen, "S9 the end instant stays outside")
        // S10 an inverted cue still answers false through contains, and that is
        // exactly why the window exists: the two answers are now separable
        let inv = cue(2.0, 1.0)
        var separable = false
        if case .failure(.inverted) = inv.window { separable = inv.contains(seconds: 1.5) == false }
        check(separable, "S10 contains stays false where the window refuses")
        // S11 a healthy cue is not a refusal, and an inverted one is not a window
        var disjoint = false
        if case .success = cue(0.0, 10.0).window, case .failure = cue(10.0, 0.0).window {
            disjoint = true
        }
        check(disjoint, "S11 the two states never collapse")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { CueWindowRunner.main() } }
