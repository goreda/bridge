// LongClosure/ChainMain.swift  (build as main.swift)
// Pure chain: real LongClosurePause.feed -> real LongClosureOwnership -> captured setPause commands.
// The glue mirrors VR180Controller's onLongClosure closure (closedLong: pause only if ownership says so; reopened: resume only if ownership says so).
// Not AppKit, not native. Sample rate 30 Hz.
import Foundation
var fails = 0
func check(_ ok: Bool, _ m: String) { if !ok { fails += 1; print("FAIL: \(m)") } }
final class Rig {
    var det = LongClosurePause(); var own = LongClosureOwnership()
    var playing = true; var t = 0.0; var cmds: [Bool] = []   // true = setPause(true), false = setPause(false)
    init(playing: Bool = true) { self.playing = playing; for _ in 0..<15 { _ = det.feed(t: t, left: 0.3, right: 0.3, reliable: true); t += 0.033 } }
    func seg(_ dur: Double, _ l: Double, _ r: Double, reliable: Bool = true) {
        let e = t + dur
        while t < e {
            if let a = det.feed(t: t, left: l, right: r, reliable: reliable) {
                switch a {
                case .closedLong:
                    if own.closedLong(playing: playing) { cmds.append(true); playing = false; own.playbackChanged(active: false) }  // player confirms the drop
                case .reopened:
                    if own.reopened() { cmds.append(false); playing = true; own.playbackChanged(active: true) }
                }
            }
            t += 0.033
        }
    }
}
// 1. long closure with many closed samples: exactly one pause, exactly one resume on the first clean reopen
do { let g = Rig(); g.seg(1, 0.3, 0.3); g.seg(6, 0.05, 0.05); check(g.cmds == [true], "6s closed: exactly 1 pause, no resume yet (got \(g.cmds))")
     g.seg(2, 0.3, 0.3); check(g.cmds == [true, false], "clean reopen: exactly 1 resume (got \(g.cmds))") }
// 2. pre-paused media: closure and reopen send nothing
do { let g = Rig(playing: false); g.seg(1, 0.3, 0.3); g.seg(4, 0.05, 0.05); g.seg(2, 0.3, 0.3); check(g.cmds.isEmpty, "pre-paused: 0 commands (got \(g.cmds))") }
// 3. stop / file boundary (retire) while paused by us: reopen sends no late resume
do { let g = Rig(); g.seg(1, 0.3, 0.3); g.seg(3, 0.05, 0.05); g.own.retire(); g.seg(2, 0.3, 0.3); check(g.cmds == [true], "retire after pause: 0 late resume (got \(g.cmds))") }
// 4. manual play while we hold the pause: reopen sends no resume
do { let g = Rig(); g.seg(1, 0.3, 0.3); g.seg(3, 0.05, 0.05); g.playing = true; g.own.playbackChanged(active: true); g.seg(2, 0.3, 0.3); check(g.cmds == [true], "manual play: no resume (got \(g.cmds))") }
// 5. blinks / wink / short closure: nothing
do { let g = Rig(); g.seg(1, 0.3, 0.3); g.seg(0.4, 0.05, 0.05); g.seg(1, 0.3, 0.3); g.seg(3, 0.05, 0.3); g.seg(1.9, 0.05, 0.05); g.seg(1, 0.3, 0.3); check(g.cmds.isEmpty, "blink/wink/1.9s: 0 commands (got \(g.cmds))") }
// 6. repeated cycles: one pause and one resume each
do { let g = Rig(); for _ in 0..<3 { g.seg(1, 0.3, 0.3); g.seg(3, 0.05, 0.05); g.seg(1.5, 0.3, 0.3) }; check(g.cmds == [true, false, true, false, true, false], "3 cycles pair up (got \(g.cmds))") }
// 7. unreliable gap after firing: still one pause, one resume
do { let g = Rig(); g.seg(1, 0.3, 0.3); g.seg(2.5, 0.05, 0.05); g.seg(1, 0.3, 0.3, reliable: false); g.seg(1, 0.05, 0.05); g.seg(1.5, 0.3, 0.3); check(g.cmds == [true, false], "gap after fire (got \(g.cmds))") }
// 8. producer level: one continuous closure emits exactly one closedLong (fired latch) and the first clean reopen exactly one reopened
do { var d = LongClosurePause(); var t = 0.0; var acts: [LongClosurePause.Action] = []
     func s(_ dur: Double, _ l: Double, _ r: Double) { let e = t + dur; while t < e { if let a = d.feed(t: t, left: l, right: r, reliable: true) { acts.append(a) }; t += 0.033 } }
     s(0.5, 0.3, 0.3); s(0.5, 0.3, 0.3); s(6, 0.05, 0.05); s(2, 0.3, 0.3)
     check(acts == [.closedLong, .reopened], "producer emits exactly one closedLong and one reopened (got \(acts))") }
print("chain commands checked; fails=\(fails)")
if fails == 0 { print("LongClosureChain ALL PASS") } else { exit(1) }
