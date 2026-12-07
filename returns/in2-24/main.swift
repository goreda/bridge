import Foundation
typealias M = FaceHoldMachine
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
let m = M()
let face: [Double] = [0, 0, 1, 1]
func fr(_ t: Double, pose: [Double]? = [0.1, 0.2, 0.3], shape: [Double]? = [1, 2, 3], hand: [Double]? = nil, conf: Double = 0.9, box: [Double] = face) -> M.Input {
    .init(clockMs: t, headPose: pose, shape: shape, faceBox: box, handBox: hand, landmarkConfidence: conf)
}
var rows: [(String, String, String)] = []
func row(_ n: String, _ o: M.Output) { rows.append((n, { if case .holding(let r) = o.mode { return "holding(\(r.rawValue))" } else { return "tracking" } }(), o.log ?? "-")) }
let onFace: [Double] = [0, 0, 1, 1], offFace: [Double] = [5, 5, 1, 1]
// tracking, shape follows
var o = m.step(fr(0), state: .init()); row("good frame", o)
check(o.mode == .tracking && o.log == nil && o.shape == [1, 2, 3] && o.badReason == nil, "good frame stays tracking, shape follows, no log")
// each reason from tracking
let oFail = m.step(fr(1000, pose: nil), state: .init()); row("no pose", oFail)
check(oFail.mode == .holding(.fail) && oFail.log == "[face] hold reason=fail ms=0", "no pose: hold reason=fail", oFail.log ?? "")
let oHand = m.step(fr(1000, hand: onFace), state: .init()); row("hand on face", oHand)
check(oHand.mode == .holding(.hand) && oHand.log == "[face] hold reason=hand ms=0", "hand overlap: hold reason=hand", oHand.log ?? "")
let oConf = m.step(fr(1000, conf: 0.39), state: .init()); row("confidence 0.39", oConf)
check(oConf.mode == .holding(.conf) && oConf.log == "[face] hold reason=conf ms=0", "confidence 0.39: hold reason=conf", oConf.log ?? "")
check(m.step(fr(1, conf: 0.4), state: .init()).mode == .tracking, "confidence exactly 0.4 is good (strict <)")
check(m.step(fr(1, hand: offFace), state: .init()).mode == .tracking, "hand away from the face is good")
check(m.step(fr(1, hand: [0, 0, 0.45, 0.45]), state: .init()).mode == .holding(.hand), "overlap 0.2025 holds")
check(m.step(fr(1, hand: [0, 0, 0.2, 1]), state: .init()).mode == .holding(.hand), "overlap exactly 0.20 holds (>=, same epsilon as FaceHold)")
check(m.step(fr(1, hand: [0, 0, 0.19, 1]), state: .init()).mode == .tracking, "overlap 0.19 does not hold")
// priority
check(m.step(fr(1, pose: nil, hand: onFace, conf: 0.1), state: .init()).mode == .holding(.fail), "priority: fail beats hand and conf")
check(m.step(fr(1, hand: onFace, conf: 0.1), state: .init()).mode == .holding(.hand), "priority: hand beats conf")
// elapsed ms in the log; shape held, head pose updates
var st = M.State()
o = m.step(fr(0, shape: [7, 7, 7]), state: st); st = o.state
o = m.step(fr(100, pose: nil, shape: [9, 9, 9]), state: st); st = o.state; row("t=100 fail enters", o)
check(o.log == "[face] hold reason=fail ms=0" && o.shape == [7, 7, 7], "enter: ms=0, shape is the last good one")
o = m.step(fr(133.4, pose: [0.5, 0.6, 0.7], shape: [8, 8, 8], hand: onFace), state: st); st = o.state; row("t=133.4 reason hand", o)
check(o.log == "[face] hold reason=hand ms=33" && o.mode == .holding(.hand), "reason change during the hold: hand, ms=33 since the hold start (rounded)", o.log ?? "")
check(o.shape == [7, 7, 7] && o.headPose == [0.5, 0.6, 0.7], "while held: shape is the last good one, head pose updated")
o = m.step(fr(250, pose: [0.9, 0.9, 0.9], shape: [6, 6, 6], conf: 0.1), state: st); st = o.state; row("t=250 reason conf", o)
check(o.log == "[face] hold reason=conf ms=150" && o.headPose == [0.9, 0.9, 0.9] && o.shape == [7, 7, 7], "reason conf, ms=150, head pose still updating, shape unchanged", o.log ?? "")
// good frames: 2 stay held, third leaves
o = m.step(fr(300, pose: [1, 1, 1], shape: [5, 5, 5]), state: st); st = o.state; row("good 1 of 3", o)
check(o.mode == .holding(.conf) && o.log == "[face] hold reason=conf ms=200" && o.shape == [7, 7, 7] && o.headPose == [1, 1, 1] && o.left == false, "good frame 1: still held (reason stays conf), ms=200", o.log ?? "")
o = m.step(fr(333, shape: [5, 5, 5]), state: st); st = o.state; row("good 2 of 3", o)
check(o.mode == .holding(.conf) && o.left == false, "good frame 2: 2 good frames stay held")
o = m.step(fr(366, shape: [4, 4, 4]), state: st); st = o.state; row("good 3 of 3", o)
check(o.mode == .tracking && o.left && o.log == nil && o.shape == [4, 4, 4], "good frame 3: leaves hold, shape is the current one, no log")
// a bad frame in the streak resets it
st = m.step(fr(0, pose: nil), state: .init()).state
st = m.step(fr(10), state: st).state; st = m.step(fr(20), state: st).state
o = m.step(fr(30, conf: 0), state: st); st = o.state; row("bad after 2 good", o)
check(o.mode == .holding(.conf) && st.goodStreak == 0, "bad frame after 2 good clears the streak")
for k in 0..<2 { o = m.step(fr(40 + Double(k)), state: st); st = o.state }
check(o.mode == .holding(.conf), "then 2 good are still held")
o = m.step(fr(50), state: st); check(o.mode == .tracking && o.left, "then the 3rd leaves")
// tracking again: the next bad frame starts a new hold at ms=0
let again = m.step(fr(60, pose: nil), state: o.state); check(again.log == "[face] hold reason=fail ms=0", "new hold starts at ms=0")
// non-finite input
check(m.step(fr(1, pose: [.nan, 0, 0]), state: .init()).mode == .holding(.fail), "NaN head pose: fail")
check(m.step(fr(1, box: [0, 0, .infinity, 1]), state: .init()).mode == .holding(.fail), "infinite face box: fail")
check(m.step(fr(1, box: [0, 0, 1]), state: .init()).mode == .holding(.fail), "malformed face box: fail")
check(m.step(fr(1, hand: [0, 0, .nan, 1]), state: .init()).mode == .tracking, "NaN hand box counts as no hand")
check(m.step(fr(1, conf: .nan), state: .init()).mode == .holding(.conf), "NaN confidence: conf")
let nanHold = m.step(fr(5, pose: [.nan, 0, 0]), state: M.State(mode: .holding(.hand), holdStartMs: 0, goodStreak: 0, lastGoodShape: [7], lastHeadPose: [0.1]))
check(nanHold.headPose == [0.1] && nanHold.shape == [7], "NaN head pose while held: head pose keeps the last finite value")
let nanShape = m.step(fr(1, shape: [.nan]), state: M.State(mode: .tracking, holdStartMs: 0, goodStreak: 0, lastGoodShape: [7], lastHeadPose: nil))
check(nanShape.shape == [7] && nanShape.mode == .tracking, "NaN shape while tracking: keeps the last good shape, not held")
let nanT = m.step(fr(.nan, pose: nil), state: .init()); check(nanT.log == "[face] hold reason=fail ms=0", "non-finite clock: ms=0, no crash")
let back = m.step(fr(50), state: M.State(mode: .holding(.fail), holdStartMs: 100)); check(back.heldMs == 0, "clock earlier than the hold start: ms=0")
// first frame bad, no last good shape
check(oFail.shape == nil, "bad first frame: no last good shape, shape nil")
// custom config
let c2 = M(config: .init(confThreshold: 0.5, goodFramesToLeave: 1))
check(c2.step(fr(1, conf: 0.45), state: .init()).mode == .holding(.conf), "config: confThreshold is a parameter")
let c2s = c2.step(fr(1, pose: nil), state: .init()).state; check(c2.step(fr(2), state: c2s).mode == .tracking, "config: goodFramesToLeave is a parameter (1)")
// 90 frames long run
var s90 = M.State(); var logs: [String] = []
for k in 0..<90 {
    let bad = k >= 20 && k < 50, t = Double(k) * 33
    let o = m.step(fr(t, pose: bad ? nil : [0.1, 0.2, 0.3]), state: s90); s90 = o.state; if let l = o.log { logs.append(l) }
}
check(logs.count == 32 && logs.first == "[face] hold reason=fail ms=0" && s90.mode == .tracking, "90 frames: bad 20..49 then 2 more held then released", "\(logs.count) held frames, last \(logs.last ?? "")")
print(""); print("case                 mode                  log")
for (n, md, l) in rows { print("\(n.padding(toLength: 20, withPad: " ", startingAt: 0)) \(md.padding(toLength: 21, withPad: " ", startingAt: 0)) \(l)") }
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
