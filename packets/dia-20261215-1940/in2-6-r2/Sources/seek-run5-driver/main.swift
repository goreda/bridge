// seek-run5-driver: drive the pinned SeekLandingStateMachine through the RUN5 shape and through the RUN4 contrast.
// Effects are asserted, not log lines. Exit 0 when every check passes, 1 otherwise.
import Foundation
import GorAVPlaybackCore

var checks = 0
var fails = 0
func check(_ ok: Bool, _ name: String) {
    checks += 1
    if ok { print("RUN5 PASS \(name)") } else { fails += 1; print("RUN5 FAIL \(name)") }
}
func hasMute(_ effects: [SeekLegEffect]) -> Bool {
    effects.contains { if case .closeAudioTypedMute = $0 { return true }; return false }
}

// RUN5: gate torn down with frames in the pipeline, nothing shown yet. This must re-arm, never time out, never mute.
var m = SeekLandingStateMachine()
let e0 = m.advance(.beginSeek(seconds: 8.0))
check(e0 == [.stopAndJoinProducer], "beginSeek stops and joins the producer")
let g = m.generation
check(g == 1, "beginSeek opens exactly one generation")
check(m.advance(.videoCommitted, taggedGeneration: g) == [.awaitFrame0Gate], "video commit arms the frame0 gate")
let run5 = Frame0Poll(tornDown: true, cancelled: false, shown: 0, submitted: 2,
                      nilSubmitIDs: 0, refusalCount: 0, stalePulls: 1)
let e1 = m.advance(.gatePoll(run5, elapsedSeconds: 13.04), taggedGeneration: g)
check(e1 == [.resetRingForSeek], "teardown nil with frames in flight re-arms")
check(!hasMute(e1), "no typed mute on the landing path")
check(m.phase == .rearmedLanding, "phase is rearmedLanding, not failed")
check(m.advance(.firstPresentedFrame, taggedGeneration: g) == [], "first accepted present lands the anchor")
check(m.phase == .awaitingAudioLanding, "phase is awaitingAudioLanding")
let e2 = m.advance(.firstAudioLanding, taggedGeneration: g)
check(e2 == [.unmuteAudio, .startClock], "audio landing unmutes and starts the clock")
check(m.phase == .landed, "terminal phase is landed")
check(m.clockStarted, "clock started after a landed frame")

// RUN4 contrast: gate alive, nothing submitted, window elapsed. A genuine timeout still fails, and still does not mute.
var m4 = SeekLandingStateMachine()
_ = m4.advance(.beginSeek(seconds: 8.0))
let g4 = m4.generation
_ = m4.advance(.videoCommitted, taggedGeneration: g4)
let run4 = Frame0Poll(tornDown: false, cancelled: false, shown: 0, submitted: 0,
                      nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0)
let e4 = m4.advance(.gatePoll(run4, elapsedSeconds: 13.04), taggedGeneration: g4)
check(e4 == [.failSeek(reason: "frame0Timeout")], "RUN4 shape still times out")
check(!hasMute(e4), "the timeout carries no mute")

// Teardown with nothing presentable is a typed failure, distinct from the timeout and from the re-arm.
var m3 = SeekLandingStateMachine()
_ = m3.advance(.beginSeek(seconds: 8.0))
let g3 = m3.generation
_ = m3.advance(.videoCommitted, taggedGeneration: g3)
let empty = Frame0Poll(tornDown: true, cancelled: false, shown: 0, submitted: 0,
                       nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0)
check(m3.advance(.gatePoll(empty, elapsedSeconds: 1.0), taggedGeneration: g3) == [.failSeek(reason: "frame0UnavailableAtTeardown")],
      "teardown with nothing presentable fails by name")

// A late event from an older generation is dropped.
var m5 = SeekLandingStateMachine()
_ = m5.advance(.beginSeek(seconds: 8.0))
let old = m5.generation
_ = m5.advance(.beginSeek(seconds: 4.0))
check(m5.advance(.videoCommitted, taggedGeneration: old) == [], "an older generation's event is dropped")

print("RUN5 SUMMARY checks=\(checks) fails=\(fails)")
exit(fails == 0 ? 0 : 1)
