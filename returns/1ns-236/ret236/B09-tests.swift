import Foundation
import GorAVSubtitles

// 1ns-236 (PROP-sub-start and PROP-sub-end) counting runner, built from the card's fragment
// files/B09-tests.swift per packets/dia-20261211-0105/COUNTING-RUNNER.md.
// The 5 assertions and their explanatory comments below are the fragment's
// lines byte for byte, at their original indentation; the fragment's
// "to append to / check(_:_:) assumed" header is replaced by this runner
// header. The wrapper - imports, @main, the check(_:_:) helper, the
// counters - is new. ALL_CHECKS_PASS n=5 and exit 0 on success,
// FAILURES=n and exit 1 on failure, FAILURES=0-but-no-checks and exit 1
// when no check ran.
@main
struct B09Tests {
    static var passed = 0
    static var failures = 0
    static func check(_ cond: Bool, _ name: String) {
        if cond { passed += 1 } else { failures += 1; FileHandle.standardError.write(Data(("FAIL: \(name)\n").utf8)) }
    }

    static func main() {
let b09cue = SubtitleCue(index: 7, startSeconds: 12.5, endSeconds: 14.25, lines: ["x"])

// T1: both read paths report the SAME cue.
check(SubtitleCue.readSubStart(activeCue: b09cue) == .value(CueTimeRead(cueIndex: 7, seconds: 12.5)), "T1 sub-start reports the cue and its start")
check(SubtitleCue.readSubEnd(activeCue: b09cue) == .value(CueTimeRead(cueIndex: 7, seconds: 14.25)), "T1b sub-end reports the SAME cue and its end")
// T2: no active cue refuses the SAME way on both ends (the family rule).
check(SubtitleCue.readSubStart(activeCue: nil) == .noActiveCue, "T2 no active cue: sub-start refuses named")
check(SubtitleCue.readSubEnd(activeCue: nil) == .noActiveCue, "T2b no active cue: sub-end refuses the same")
// T3: a cue at time zero is a real value, not a refusal.
let b09zero = SubtitleCue(index: 1, startSeconds: 0, endSeconds: 2, lines: ["y"])
check(SubtitleCue.readSubStart(activeCue: b09zero) == .value(CueTimeRead(cueIndex: 1, seconds: 0)), "T3 zero is a real start time")

        if failures == 0 && passed == 0 { FileHandle.standardError.write(Data(("FAILURES=0-but-no-checks\n").utf8)); exit(1) }
        if failures == 0 { print("ALL_CHECKS_PASS n=\(passed)") } else { print("FAILURES=\(failures)") }
        exit(failures == 0 ? 0 : 1)
    }
}
