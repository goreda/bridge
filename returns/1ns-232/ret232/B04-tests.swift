import Foundation
import GorAVSubtitles

// 1ns-232 (CONF-global-sub-spacing) counting runner, built from the card's fragment
// files/B04-tests.swift per packets/dia-20261211-0105/COUNTING-RUNNER.md.
// The 4 assertions and their explanatory comments below are the fragment's
// lines byte for byte, at their original indentation; the fragment's
// "to append to / check(_:_:) assumed" header is replaced by this runner
// header. The wrapper - imports, @main, the check(_:_:) helper, the
// counters - is new. ALL_CHECKS_PASS n=4 and exit 0 on success,
// FAILURES=n and exit 1 on failure, FAILURES=0-but-no-checks and exit 1
// when no check ran.
@main
struct B04Tests {
    static var passed = 0
    static var failures = 0
    static func check(_ cond: Bool, _ name: String) {
        if cond { passed += 1 } else { failures += 1; FileHandle.standardError.write(Data(("FAIL: \(name)\n").utf8)) }
    }

    static func main() {
check(SubtitlePositionBounds.letterSpacing(configured: -0.25) == .success(-0.25), "K1 the row's -0.25 keeps its sign")
check(SubtitlePositionBounds.letterSpacing(configured: 0.5) == .success(0.5), "K2 positive carries")
check(SubtitlePositionBounds.letterSpacing(configured: .nan) == .failure(.nonFinite)
      && SubtitlePositionBounds.letterSpacing(configured: .infinity) == .failure(.nonFinite), "K3 non-finite refused")
check(SubtitlePositionBounds.letterSpacing(configured: -15) == .success(-15), "K4 negatives are valid in this seam (separate from line spacing)")

        if failures == 0 && passed == 0 { FileHandle.standardError.write(Data(("FAILURES=0-but-no-checks\n").utf8)); exit(1) }
        if failures == 0 { print("ALL_CHECKS_PASS n=\(passed)") } else { print("FAILURES=\(failures)") }
        exit(failures == 0 ? 0 : 1)
    }
}
