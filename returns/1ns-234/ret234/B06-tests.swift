import Foundation
import GorAVSubtitles

// 1ns-234 (PROP-sub-pos) counting runner, built from the card's fragment
// files/B06-tests.swift per packets/dia-20261211-0105/COUNTING-RUNNER.md.
// The 7 assertions and their explanatory comments below are the fragment's
// lines byte for byte, at their original indentation; the fragment's
// "to append to / check(_:_:) assumed" header is replaced by this runner
// header. The wrapper - imports, @main, the check(_:_:) helper, the
// counters - is new. ALL_CHECKS_PASS n=7 and exit 0 on success,
// FAILURES=n and exit 1 on failure, FAILURES=0-but-no-checks and exit 1
// when no check ran.
@main
struct B06Tests {
    static var passed = 0
    static var failures = 0
    static func check(_ cond: Bool, _ name: String) {
        if cond { passed += 1 } else { failures += 1; FileHandle.standardError.write(Data(("FAIL: \(name)\n").utf8)) }
    }

    static func main() {
// P1: an unset property is a NAMED case, not a zero.
check(SubtitleCue.readSubPos(raw: nil) == .unset, "P1 unset is named, not zero")
// P2: zero is a real position (top of screen), distinct from unset.
check(SubtitleCue.readSubPos(raw: 0) == .set(SubPosition(percentOfScreenHeight: 0)), "P2 zero carries as a position")
// P3: the original position 100 carries.
check(SubtitleCue.readSubPos(raw: 100) == .set(SubPosition(percentOfScreenHeight: 100)), "P3 100 carries")
// P4: non-finite is reported, never coerced to unset or zero.
check(SubtitleCue.readSubPos(raw: .nan) == .nonFinite, "P4 NaN is .nonFinite")
check(SubtitleCue.readSubPos(raw: .infinity) == .nonFinite, "P4b infinity is .nonFinite")
// P5: declared-range edge 150 carries; the read path does not re-clamp.
check(SubtitleCue.readSubPos(raw: 150) == .set(SubPosition(percentOfScreenHeight: 150)), "P5 150 carries")
// P6: out-of-range carries (enforcement is the caller's property guard).
check(SubtitleCue.readSubPos(raw: -5) == .set(SubPosition(percentOfScreenHeight: -5)), "P6 out-of-range carries, not reinterpreted")

        if failures == 0 && passed == 0 { FileHandle.standardError.write(Data(("FAILURES=0-but-no-checks\n").utf8)); exit(1) }
        if failures == 0 { print("ALL_CHECKS_PASS n=\(passed)") } else { print("FAILURES=\(failures)") }
        exit(failures == 0 ? 0 : 1)
    }
}
