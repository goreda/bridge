import Foundation
import GorAVSubtitles

// 1ns-207 host: CONF-global-sub-fix-timing on SubtitleSchedule.
// Pure checks, no I/O. Prints PASS/FAIL per check; exit 0 when all pass.

var failures = 0
func check(_ name: String, _ ok: Bool) {
    print(ok ? "PASS: \(name)" : "FAIL: \(name)")
    if !ok { failures += 1 }
}

func cue(_ index: Int, _ start: Double, _ end: Double, _ line: String) -> SubtitleCue {
    SubtitleCue(index: index, startSeconds: start, endSeconds: end, lines: [line], styleName: nil)
}

// 1: no overlap -> untouched, nothing dropped.
let noOverlap = [cue(0, 0, 1, "a"), cue(1, 1, 2, "b")]
let r1 = SubtitleSchedule.fixTiming(noOverlap)
check("no overlap: cues kept untouched", r1.kept == noOverlap && r1.dropped.isEmpty)

// 2: overlap -> later cue trimmed at its start, end/index/lines preserved.
let r2 = SubtitleSchedule.fixTiming([cue(0, 0, 2, "a"), cue(1, 1, 3, "b")])
check("overlap: later cue start trimmed to previous kept end",
      r2.kept.count == 2 && r2.kept[1].startSeconds == 2 && r2.kept[1].endSeconds == 3
      && r2.kept[1].index == 1 && r2.kept[1].lines == ["b"] && r2.dropped.isEmpty)
check("overlap: earlier cue untouched", r2.kept[0] == cue(0, 0, 2, "a"))

// 3: swallowed cue -> dropped and reported with ORIGINAL times.
let swallowed = cue(1, 2, 3, "b")
let r3 = SubtitleSchedule.fixTiming([cue(0, 0, 10, "a"), swallowed])
check("swallowed cue dropped and reported with original times",
      r3.kept == [cue(0, 0, 10, "a")] && r3.dropped == [swallowed])

// 4: chain: each cue trims against the previous KEPT cue's end.
let r4 = SubtitleSchedule.fixTiming([cue(0, 0, 5, "a"), cue(1, 3, 6, "b"), cue(2, 4, 7, "c")])
check("chain: trim uses previous kept end, not the file-order neighbour",
      r4.kept.count == 3 && r4.kept[1].startSeconds == 5 && r4.kept[2].startSeconds == 6 && r4.kept[2].endSeconds == 7)

// 5: zero-length cue dropped; does not move the trim reference.
let r5 = SubtitleSchedule.fixTiming([cue(0, 4, 4, "z"), cue(1, 5, 6, "b")])
check("zero-length cue dropped, following cue not trimmed by it",
      r5.dropped == [cue(0, 4, 4, "z")] && r5.kept == [cue(1, 5, 6, "b")])

// 6: non-finite bounds -> untouched, never dropped, never the trim reference.
let nanCue = cue(0, .nan, 5, "n")
let r6 = SubtitleSchedule.fixTiming([nanCue, cue(1, 4, 6, "b")])
// Desk correction 2026-12-10: the original line asked kept.contains(nanCue), and a cue holding
// a NaN field is never equal to itself under the synthesised ==, so that check could not pass
// for any implementation. Compare by index and by the fields that are comparable instead.
check("non-finite cue passes through untouched",
      r6.kept.count == 2 && r6.kept[0].index == 0 && !r6.kept[0].startSeconds.isFinite
      && r6.kept[0].endSeconds == 5 && r6.kept[0].lines == nanCue.lines && r6.dropped.isEmpty)
check("non-finite cue never becomes the trim reference", r6.kept[1] == cue(1, 4, 6, "b"))

// 7: init(cues:fixTiming: true) applies the fix and reports dropped.
let sched = SubtitleSchedule(cues: [cue(0, 0, 2, "a"), cue(1, 1, 3, "b")], fixTiming: true)
check("init fixTiming YES: schedule cues are the fixed cues",
      sched.cues.count == 2 && sched.cues[1].startSeconds == 2 && sched.droppedByTimingFix.isEmpty)
check("init fixTiming YES: no overlap issue remains on fixed cues",
      !sched.issues.contains { if case .overlap = $0 { return true }; return false })

// 8: init(cues:) unchanged: original times kept, overlap still reported, nothing dropped.
let plain = SubtitleSchedule(cues: [cue(0, 0, 2, "a"), cue(1, 1, 3, "b")])
check("init(cues:) untouched times and empty droppedByTimingFix",
      plain.cues[1].startSeconds == 1 && plain.droppedByTimingFix.isEmpty)
check("init(cues:) overlap still reported", plain.issues.contains { if case .overlap = $0 { return true }; return false })

// 9: dropped cues surfaced through init.
let schedDrop = SubtitleSchedule(cues: [cue(0, 0, 10, "a"), cue(1, 2, 3, "b")], fixTiming: true)
check("init fixTiming YES: dropped cues on droppedByTimingFix",
      schedDrop.cues.count == 1 && schedDrop.droppedByTimingFix == [cue(1, 2, 3, "b")])

print(failures == 0 ? "ALL_CHECKS_PASS" : "FAILURES=\(failures)")
exit(failures == 0 ? 0 : 1)
