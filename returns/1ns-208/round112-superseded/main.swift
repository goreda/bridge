import Foundation
import GorAVSubtitles

// 1ns-208 host: CONF-global-blend-subtitles on SubtitleCueOutput.
// Pure checks, no I/O. Prints PASS/FAIL per check; exit 0 when all pass.

var failures = 0
func check(_ name: String, _ ok: Bool) {
    print(ok ? "PASS: \(name)" : "FAIL: \(name)")
    if !ok { failures += 1 }
}

func cue(_ index: Int, _ start: Double, _ end: Double, _ line: String) -> SubtitleCue {
    SubtitleCue(index: index, startSeconds: start, endSeconds: end, lines: [line], styleName: nil)
}
func track(_ cues: [SubtitleCue]) -> SubtitleTrack.Track {
    SubtitleTrack.Track(format: "srt", cues: cues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil)
}
func controller() -> SubtitleController {
    var c = SubtitleController()
    c.selectPrimary(track([cue(0, 1, 5, "p1"), cue(1, 6, 8, "p2")]))
    c.selectSecondary(track([cue(0, 2, 4, "s1")]))
    return c
}
func slots(_ events: [CueOutputEvent]) -> [SubtitleController.Slot] {
    events.map { e in switch e { case .appeared(let s, _, _): return s; case .disappeared(let s, _): return s } }
}

// Blend YES (the default): primary and secondary both emitted, primary first.
var out = SubtitleCueOutput(session: 7)
check("default is blend YES", out.blendSubtitles)
let atTwo = out.sample(session: 7, clock: 2, controller: controller())
check("blend YES: both slots appear, primary before secondary", slots(atTwo) == [.primary, .secondary])
let atFourHalf = out.sample(session: 7, clock: 4.5, controller: controller())
check("blend YES: secondary cue end emits disappeared on the secondary slot only",
      atFourHalf.count == 1 && slots(atFourHalf) == [.secondary])
let atSeven = out.sample(session: 7, clock: 7, controller: controller())
check("blend YES: within a slot disappeared precedes the replacing appeared",
      atSeven.count == 2 && slots(atSeven) == [.primary, .primary])
if case .disappeared(_, let oldID) = atSeven[0], case .appeared(_, let newID, let newCue) = atSeven[1] {
    check("blend YES: replacement carries old and new identity and the new cue",
          oldID.cueIndex == 0 && newID.cueIndex == 1 && newCue.lines == ["p2"])
} else { check("blend YES: replacement carries old and new identity and the new cue", false) }
let clears = out.reset()
check("blend YES: reset clears the active primary slot", clears.count == 1 && slots(clears) == [.primary])

// Blend NO: only the primary slot ever emits.
var noBlend = SubtitleCueOutput(session: 7, blendSubtitles: false)
var secondaryEvents = 0
var firstEvents: [CueOutputEvent] = []
for clock in [2.0, 3.0, 4.5, 7.0] {
    let events = noBlend.sample(session: 7, clock: clock, controller: controller())
    if clock == 2.0 { firstEvents = events }
    secondaryEvents += events.filter { e in switch e { case .appeared(let s, _, _): return s == .secondary; case .disappeared(let s, _): return s == .secondary } }.count
}
check("blend NO: first sample emits the primary cue only", slots(firstEvents) == [.primary])
check("blend NO: no secondary event at any clock", secondaryEvents == 0)
check("blend NO: counters count only primary transitions", noBlend.counters.appeared == 2 && noBlend.counters.disappeared == 1)

// Session fencing and the non-finite clock rule are unchanged.
var fenced = SubtitleCueOutput(session: 7)
_ = fenced.sample(session: 99, clock: 2, controller: controller())
check("wrong session fenced with no events", fenced.counters.fencedSamples == 1)
_ = fenced.sample(session: 7, clock: .nan, controller: controller())
check("non-finite clock skipped with no events", fenced.counters.skippedNonFiniteClock == 1)

print(failures == 0 ? "ALL_CHECKS_PASS" : "FAILURES=\(failures)")
exit(failures == 0 ? 0 : 1)
