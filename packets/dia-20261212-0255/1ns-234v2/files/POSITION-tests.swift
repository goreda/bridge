import Foundation
import GorAVSubtitles

// 1ns-234 v2 (mpv's sub-pos percentage becomes the normalized position propose
// takes, once, and one step outside the band is refused rather than clamped).
// Eleven checks executed, no loop, ALL_CHECKS_PASS n=11.

enum PositionRunner {
    static var passed = 0
    static var failed = 0
    static func check(_ condition: Bool, _ label: String) {
        if condition { passed += 1 } else { failed += 1; print("FAIL \(label)") }
    }

    static func main() {
        // S1 absent keeps the caller's default
        check(SubtitlePositionBounds.normalized(configuredPercent: nil) == .success(nil),
              "S1 absent keeps the default")
        // S2 blank is the same answer
        check(SubtitlePositionBounds.normalized(configuredPercent: "  ") == .success(nil),
              "S2 blank keeps the default")
        // S3 the top edge is inside the band
        check(SubtitlePositionBounds.normalized(configuredPercent: "0") == .success(0.0),
              "S3 0% is 0.0")
        // S4 the bottom edge is inside the band
        check(SubtitlePositionBounds.normalized(configuredPercent: "100") == .success(1.0),
              "S4 100% is 1.0")
        // S5 the default mpv position converts
        check(SubtitlePositionBounds.normalized(configuredPercent: "50") == .success(0.5),
              "S5 50% is 0.5")
        // S6 one step below the band is refused, not clamped
        check(SubtitlePositionBounds.normalized(configuredPercent: "-1") == .failure(.outOfRange(-1)),
              "S6 -1% is refused")
        // S7 one step above the band is refused, not clamped
        check(SubtitlePositionBounds.normalized(configuredPercent: "101") == .failure(.outOfRange(101)),
              "S7 101% is refused")
        // S8 a non-number is refused and named
        var names = false
        if case .failure(let r) = SubtitlePositionBounds.normalized(configuredPercent: "middle") {
            names = r == .notANumber("middle") && r.description.contains("middle")
        }
        check(names, "S8 a non-number is refused and named")
        // S9 the reading feeds propose: its output is a position propose accepts
        var accepted = false
        if case .success(let p?) = SubtitlePositionBounds.normalized(configuredPercent: "25"),
           let safe = SafeRectangle(minX: 0, minY: 0, width: 100, height: 100),
           let block = SubtitleBlockRect(minX: 0, minY: 0, width: 50, height: 10) {
            accepted = SubtitlePositionBounds.propose(safe: safe, block: block, position: p)
                != .failure(.invalidPosition)
        }
        check(accepted, "S9 the converted position is one propose accepts")
        // S10 a refused value produces no position at all: the refusal is named,
        // and the sentinel is untouched because the success branch never runs
        var produced: Double? = -1
        var refusedByValue = false
        switch SubtitlePositionBounds.normalized(configuredPercent: "101") {
        case .success(let v): produced = v
        case .failure(.outOfRange(101)): refusedByValue = true
        case .failure: break
        }
        check(produced == -1 && refusedByValue, "S10 a refused value yields no position")
        // S11 the edges agree with propose's own band: 0 and 1 are both accepted
        var edges = false
        if let safe = SafeRectangle(minX: 0, minY: 0, width: 100, height: 100),
           let block = SubtitleBlockRect(minX: 0, minY: 0, width: 50, height: 10),
           case .success(let top?) = SubtitlePositionBounds.normalized(configuredPercent: "0"),
           case .success(let bottom?) = SubtitlePositionBounds.normalized(configuredPercent: "100") {
            edges = SubtitlePositionBounds.propose(safe: safe, block: block, position: top)
                        != .failure(.invalidPosition)
                 && SubtitlePositionBounds.propose(safe: safe, block: block, position: bottom)
                        != .failure(.invalidPosition)
        }
        check(edges, "S11 both edges are positions propose accepts")

        if passed + failed == 0 { print("ALL_CHECKS_PASS n=0"); exit(1) }
        if failed == 0 { print("ALL_CHECKS_PASS n=\(passed)"); exit(0) }
        print("FAILURES=\(failed)"); exit(1)
    }
}

@main
struct Main { static func main() { PositionRunner.main() } }
