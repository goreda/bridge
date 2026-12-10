// 1ns-B09 (PROP-sub-start / PROP-sub-end) test block, to append to the
// cue/track target's main-tip test file (not bridge-readable; same REQUEST
// file prerequisite as 1ns-223). Chained on 1ns-223's SubtitleCue.swift.
// check(_:_:) assumed.

let b09cue = SubtitleCue(index: 7, startSeconds: 12.5, endSeconds: 14.25, lines: ["x"])

// T1: both read paths report the SAME cue.
check(SubtitleCue.readSubStart(activeCue: b09cue) == .value(SubtitleCue.CueTimeRead(cueIndex: 7, seconds: 12.5)), "T1 sub-start reports the cue and its start")
check(SubtitleCue.readSubEnd(activeCue: b09cue) == .value(SubtitleCue.CueTimeRead(cueIndex: 7, seconds: 14.25)), "T1b sub-end reports the SAME cue and its end")
// T2: no active cue refuses the SAME way on both ends (the family rule).
check(SubtitleCue.readSubStart(activeCue: nil) == .noActiveCue, "T2 no active cue: sub-start refuses named")
check(SubtitleCue.readSubEnd(activeCue: nil) == .noActiveCue, "T2b no active cue: sub-end refuses the same")
// T3: a cue at time zero is a real value, not a refusal.
let b09zero = SubtitleCue(index: 1, startSeconds: 0, endSeconds: 2, lines: ["y"])
check(SubtitleCue.readSubStart(activeCue: b09zero) == .value(SubtitleCue.CueTimeRead(cueIndex: 1, seconds: 0)), "T3 zero is a real start time")
