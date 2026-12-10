// 1ns-252 (CALLER-subtitles, the [gorav] log line) tests. Fragment: append to
// the GorAVSubtitles test target. Counting runner assumed. 14 top-level check
// statements, no loop, so the run must print ALL_CHECKS_PASS n=14.

let cueA = SubtitleCue(index: 1, startSeconds: 0.0, endSeconds: 2.0, lines: ["a"])
let idA = SubtitleController.CueIdentity(trackContentID: 7, cueIndex: 1)
let evA = CueOutputEvent.appeared(slot: .primary, identity: idA, cue: cueA)
let evB = CueOutputEvent.disappeared(slot: .primary, identity: idA)
let evC = CueOutputEvent.disappeared(slot: .secondary, identity: SubtitleController.CueIdentity(trackContentID: 7, cueIndex: 2))

let bEmpty = SubtitleCueBatch(session: 42, generation: 7, sequence: 3, reset: false, closed: false, events: [])
let bReset = SubtitleCueBatch(session: 42, generation: 7, sequence: 4, reset: true, closed: false, events: [evA])
let bClosed = SubtitleCueBatch(session: 42, generation: 7, sequence: 5, reset: false, closed: true, events: [evA, evB, evC])
let bOther = SubtitleCueBatch(session: 42, generation: 7, sequence: 6, reset: false, closed: false, events: [])

let lineEmpty = SubtitleLogLine.lines(for: bEmpty)
let lineReset = SubtitleLogLine.lines(for: bReset)
let lineClosed = SubtitleLogLine.lines(for: bClosed)

// L1 exactly one line per batch, never zero and never two
check(lineEmpty.count == 1, "L1 one line per batch")

// L2 the prefix the diag bundle greps for, byte for byte
check(lineEmpty.first?.hasPrefix("[gorav] subtitles ") == true, "L2 prefix is [gorav] subtitles ")

// L3 the session number is carried, so a line is attributable to a session
check(lineEmpty.first?.contains("session=42") == true, "L3 session carried")

// L4 the generation is carried, so a stale line is visible as stale
check(lineEmpty.first?.contains("gen=7") == true, "L4 generation carried")

// L5 the sequence is carried, so a gap in delivery is visible
check(lineEmpty.first?.contains("seq=3") == true, "L5 sequence carried")

// L6 reset=false renders as the digit 0, not as "false"
check(lineEmpty.first?.contains("reset=0") == true, "L6 reset false renders 0")

// L7 reset=true renders as the digit 1
check(lineReset.first?.contains("reset=1") == true, "L7 reset true renders 1")

// L8 closed=false renders as 0
check(lineEmpty.first?.contains("closed=0") == true, "L8 closed false renders 0")

// L9 closed=true renders as 1
check(lineClosed.first?.contains("closed=1") == true, "L9 closed true renders 1")

// L10 an empty batch still reports its event count as 0
check(lineEmpty.first?.contains("events=0") == true, "L10 empty batch reports events=0")

// L11 a three-event batch reports 3, counted from the batch and not stored
check(lineClosed.first?.contains("events=3") == true, "L11 three events report 3")

// L12 the line is one line: no newline inside it, so a grep never splits a record
check(lineClosed.first?.contains("\n") == false, "L12 single-line invariant")

// L13 two batches differing only in sequence produce different lines
check(lineEmpty.first != SubtitleLogLine.lines(for: bOther).first, "L13 sequence difference is visible")

// L14 formatting the same batch twice is byte-identical, so the log is deterministic
check(SubtitleLogLine.lines(for: bClosed) == SubtitleLogLine.lines(for: bClosed), "L14 formatting is deterministic")
