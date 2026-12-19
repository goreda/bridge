// LongClosure/main.swift
// Stereo gaze and blink controls.
// Uses: Foundation and existing module imports
// Engine: both
import Foundation
var fails = 0
func check(_ ok: Bool, _ m: String) { if !ok { fails += 1; print("FAIL: \(m)") } }
func run(_ segs: [(Double, Double, Double, Bool)]) -> [(LongClosurePause.Action, Double)] {
    var d = LongClosurePause(); var t = 0.0; var out: [(LongClosurePause.Action, Double)] = []
    for _ in 0..<15 { _ = d.feed(t: t, left: 0.3, right: 0.3, reliable: true); t += 0.033 }
    for (dur, l, r, rel) in segs {
        let e = t + dur
        while t < e { if let a = d.feed(t: t, left: l, right: r, reliable: rel) { out.append((a, t)) }; t += 0.033 }
    }
    return out
}
let O = (0.3, 0.3, true)
check(run([(1,O.0,O.1,true),(0.4,0.05,0.05,true),(0.3,O.0,O.1,true),(0.4,0.05,0.05,true),(1,O.0,O.1,true)]).isEmpty, "blinks do nothing")
let r = run([(1,O.0,O.1,true),(3,0.05,0.05,true),(1,O.0,O.1,true)])
check(r.map{$0.0} == [.closedLong, .reopened], "3s closure pauses once, resumes once")
check(run([(1,O.0,O.1,true),(3,0.05,0.3,true),(1,O.0,O.1,true)]).isEmpty, "wink does nothing")
check(run([(1,O.0,O.1,true),(1.9,0.05,0.05,true),(1,O.0,O.1,true)]).isEmpty, "1.9s does nothing")
check(run([(1,O.0,O.1,true),(1.5,0.05,0.05,true),(1,0.05,0.05,false),(1.5,0.05,0.05,true),(1,O.0,O.1,true)]).isEmpty, "unreliable gap restarts timer")
let r2 = run([(1,O.0,O.1,true),(2.5,0.05,0.05,true),(1,0.3,0.3,false),(1,0.05,0.05,true),(1,O.0,O.1,true)])
check(r2.map{$0.0} == [.closedLong, .reopened], "gap after fire: no early reopen/refire")
check(run([(1,O.0,O.1,true),(1.0,0.05,0.05,true),(1.0,0.05,0.3,true),(0.1,0.05,0.05,true),(1,O.0,O.1,true)]).isEmpty, "interrupted closure (1s both, 1s wink, 0.1s both) never fires")
check(run([(1,O.0,O.1,true),(1.0,0.05,0.05,true),(0.2,0.25,0.25,true),(1.0,0.05,0.05,true),(1,O.0,O.1,true)]).isEmpty, "reopen mid-closure restarts")
// caller-state (LongClosureOwnership)
do {
    var o = LongClosureOwnership()
    check(o.closedLong(playing: false) == false && o.reopened() == false, "pre-paused media never owned or resumed")
    check(o.closedLong(playing: true), "playing: pause sent")
    o.playbackChanged(active: false)
    check(o.owned, "ownership claimed only after playback drops")
    o.retire()   // blink off
    check(o.reopened() == false, "blink off/on while paused: old pause not resumed")
    var p = LongClosureOwnership(); _ = p.closedLong(playing: true); p.playbackChanged(active: false); p.playbackChanged(active: true)
    check(p.reopened() == false, "manual play ends ownership")
    var q = LongClosureOwnership(); _ = q.closedLong(playing: true); q.retire(); q.playbackChanged(active: false)
    check(q.owned == false && q.reopened() == false, "late pause confirmation after retire is not claimed")
    var r = LongClosureOwnership(); _ = r.closedLong(playing: true)
    check(r.reopened(), "reopen before confirmation explicitly cancels in-flight pause")
    check(r.reopened() == false, "resume only once")
}
if fails == 0 { print("LongClosure ALL PASS") } else { exit(1) }

