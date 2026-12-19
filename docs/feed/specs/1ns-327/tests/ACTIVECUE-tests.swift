import Foundation
import GorAVSubtitles

// Acceptance for 1ns-327: a slot with no cue says which of the three reasons it is.
// Base arm: this file does not compile against the base SubtitleController.swift, because
// ActiveCueOutcome and activeCueOutcome do not exist there - the red arm is by construction.

var pass = 0
var fail = 0

func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok {
        pass += 1
        print("PASS \(name)")
    } else {
        fail += 1
        print("FAIL \(name) \(detail())")
    }
}

func track() -> SubtitleTrack.Track {
    SubtitleTrack.Track(format: "srt",
                        cues: [SubtitleCue(index: 1, startSeconds: 1.0, endSeconds: 2.0,
                                           lines: ["one"], styleName: nil)],
                        styles: [], unsupportedOverrides: [], skippedStyles: [],
                        playResX: nil, playResY: nil)
}

var c = SubtitleController()

// 1. an empty slot is .noTrack, not a silent nil
check("an empty primary slot is noTrack", c.activeCueOutcome(at: 1.5, slot: .primary) == .noTrack)
check("an empty secondary slot is noTrack", c.activeCueOutcome(at: 1.5, slot: .secondary) == .noTrack)

// 2. a hidden slot is .hidden, and that is not the same answer
c.setVisible(false, slot: .primary)
check("a hidden primary slot is hidden", c.activeCueOutcome(at: 1.5, slot: .primary) == .hidden)
c.setVisible(true, slot: .primary)

// 3. a loaded slot answers the cue inside its span and names the gap outside it
c.selectPrimary(track())
switch c.activeCueOutcome(at: 1.5, slot: .primary) {
case .cue(let cue):
    check("a cue inside its span is returned", cue.index == 1)
    check("the cue keeps its lines", cue.lines == ["one"])
default:
    check("a cue inside its span is returned", false)
}
check("a time outside every cue is noCueAtThisTime",
      c.activeCueOutcome(at: 5.0, slot: .primary) == .noCueAtThisTime)

// 4. hidden wins over loaded, and the delay moves the window
c.setVisible(false, slot: .primary)
check("a hidden slot with a track is hidden", c.activeCueOutcome(at: 1.5, slot: .primary) == .hidden)
c.setVisible(true, slot: .primary)
c.setDelay(1.0, slot: .primary)
switch c.activeCueOutcome(at: 2.5, slot: .primary) {
case .cue(let cue): check("the delay shifts the cue window", cue.index == 1)
default: check("the delay shifts the cue window", false)
}
check("the unshifted time is no longer covered",
      c.activeCueOutcome(at: 1.5, slot: .primary) == .noCueAtThisTime)

// 5. the old surface is unchanged for callers that do not want the reason
c.setDelay(0, slot: .primary)
check("activeCue still returns the cue", c.activeCue(at: 1.5, slot: .primary)?.index == 1)
check("activeCue still answers nil outside the span", c.activeCue(at: 5.0, slot: .primary) == nil)
check("activeCueIdentity still returns an identity", c.activeCueIdentity(at: 1.5, slot: .primary)?.cueIndex == 1)

if pass == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
if fail > 0 {
    print("CHECKS_FAILED n=\(fail)")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(pass)")
