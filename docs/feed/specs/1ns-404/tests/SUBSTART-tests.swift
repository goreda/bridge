import Foundation
import GorAVSubtitles

// Acceptance for 1ns-404: a sub-start read says why it answered nothing.
// Base arm: this file does not compile against the base SubtitleCueOutput.swift, because
// SubStartOutcome and subStartOutcome do not exist there - the red arm is by construction.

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

func track(start: Double, end: Double) -> SubtitleTrack.Track {
    SubtitleTrack.Track(format: "srt",
                        cues: [SubtitleCue(index: 1, startSeconds: start, endSeconds: end,
                                           lines: ["line"], styleName: nil)],
                        styles: [], unsupportedOverrides: [], skippedStyles: [],
                        playResX: nil, playResY: nil)
}

let output = SubtitleCueOutput(session: 4)
var controller = SubtitleController()

// 1. the wrong session is named, with both sessions in the case
check("a foreign session is named",
      output.subStartOutcome(session: 9, clock: 1.0, controller: controller)
      == .foreignSession(expected: 4, received: 9))
// 2. a non-finite clock is named
check("a non-finite clock is named",
      output.subStartOutcome(session: 4, clock: .nan, controller: controller) == .nonFiniteClock)
// 3. nothing on screen is its own case, not the same nil
check("nothing on screen is its own case",
      output.subStartOutcome(session: 4, clock: 1.0, controller: controller) == .noCueOnScreen)

// 4. a cue that starts at 0 is a real zero
controller.selectPrimary(track(start: 0, end: 3))
check("a cue starting at 0 answers start(0)",
      output.subStartOutcome(session: 4, clock: 1.0, controller: controller) == .start(0))
check("the old surface answers 0.0, not nil",
      output.subStart(session: 4, clock: 1.0, controller: controller) == 0.0)

// 5. a cue that starts later answers its own start
var second = SubtitleController()
second.selectPrimary(track(start: 12.5, end: 14))
check("a later cue answers its own start",
      output.subStartOutcome(session: 4, clock: 13.0, controller: second) == .start(12.5))

// 6. outside the cue's span is noCueOnScreen, not a start
check("outside the span is noCueOnScreen",
      output.subStartOutcome(session: 4, clock: 20.0, controller: second) == .noCueOnScreen)

// 7. the old surface keeps its nil
check("subStart still answers nil for a foreign session",
      output.subStart(session: 9, clock: 1.0, controller: controller) == nil)
check("subStart still answers nil for a non-finite clock",
      output.subStart(session: 4, clock: .infinity, controller: controller) == nil)
check("subStart still answers nil with no cue",
      output.subStart(session: 4, clock: 20.0, controller: second) == nil)

if pass == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
if fail > 0 {
    print("CHECKS_FAILED n=\(fail)")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(pass)")
