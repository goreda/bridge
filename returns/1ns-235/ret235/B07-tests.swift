import Foundation
import GorAVSubtitles

// 1ns-235 (PROP-sub-scale) counting runner, built from the card's fragment
// files/B07-tests.swift per packets/dia-20261211-0105/COUNTING-RUNNER.md.
// The 6 assertions and their explanatory comments below are the fragment's
// lines byte for byte, at their original indentation; the fragment's
// "to append to / check(_:_:) assumed" header is replaced by this runner
// header. The wrapper - imports, @main, the check(_:_:) helper, the
// counters - is new. ALL_CHECKS_PASS n=6 and exit 0 on success,
// FAILURES=n and exit 1 on failure, FAILURES=0-but-no-checks and exit 1
// when no check ran.
@main
struct B07Tests {
    static var passed = 0
    static var failures = 0
    static func check(_ cond: Bool, _ name: String) {
        if cond { passed += 1 } else { failures += 1; FileHandle.standardError.write(Data(("FAIL: \(name)\n").utf8)) }
    }

    static func main() {
// Q1: a reported value carries with source .property.
check(SubtitleCue.readSubScale(raw: 1.5, launchFallback: 1) == .value(SubScale(factor: 1.5), source: .property), "Q1 reported value, source property")
// Q2: an unset property falls back to the launch value, source reported.
check(SubtitleCue.readSubScale(raw: nil, launchFallback: 1) == .value(SubScale(factor: 1), source: .launchFallback), "Q2 unset falls back to launch default 1, source named")
// Q2b: a restored launch preference carries as the fallback value.
check(SubtitleCue.readSubScale(raw: nil, launchFallback: 1.25) == .value(SubScale(factor: 1.25), source: .launchFallback), "Q2b restored preference carries as fallback")
// Q3: a present but non-finite report is .nonFinite and does NOT fall back.
check(SubtitleCue.readSubScale(raw: .nan, launchFallback: 1) == .nonFinite, "Q3 NaN report refuses, no silent fallback")
// Q4: a non-finite fallback is refused, never coerced.
check(SubtitleCue.readSubScale(raw: nil, launchFallback: .infinity) == .nonFinite, "Q4 non-finite fallback refused")
// Q5: zero is a real reported value, not an unset stand-in.
check(SubtitleCue.readSubScale(raw: 0, launchFallback: 1) == .value(SubScale(factor: 0), source: .property), "Q5 zero carries with source property")

        if failures == 0 && passed == 0 { FileHandle.standardError.write(Data(("FAILURES=0-but-no-checks\n").utf8)); exit(1) }
        if failures == 0 { print("ALL_CHECKS_PASS n=\(passed)") } else { print("FAILURES=\(failures)") }
        exit(failures == 0 ? 0 : 1)
    }
}
