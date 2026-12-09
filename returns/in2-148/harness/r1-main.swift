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
// ===== r2 (in2-34) =====

let handFirst = M(config: .init(priority: [.hand, .fail, .conf]))
// priority hand > fail
check(handFirst.step(fr(1, pose: nil, hand: onFace, conf: 0.1), state: .init()).mode == .holding(.hand), "r2 priority hand>fail>conf: no pose + hand + low conf reports hand")
check(handFirst.step(fr(1, pose: nil, conf: 0.1), state: .init()).mode == .holding(.fail), "r2 priority hand>fail: no pose, no hand, low conf reports fail")
check(handFirst.step(fr(1, pose: nil, hand: onFace), state: .init()).mode == .holding(.hand), "r2 priority hand>fail: no pose + hand reports hand")
check(handFirst.step(fr(1, hand: onFace, conf: 0.1), state: .init()).mode == .holding(.hand), "r2 priority hand>fail: hand + low conf still hand")
check(handFirst.step(fr(1, conf: 0.1), state: .init()).mode == .holding(.conf), "r2 priority hand>fail: low conf only reports conf")
check(handFirst.step(fr(1, hand: onFace, box: [0, 0, .infinity, 1]), state: .init()).mode == .holding(.fail), "r2 priority hand>fail: unusable face box, overlap cannot be measured, so fail")
let handFirstLog = handFirst.step(fr(1000, pose: nil, hand: onFace), state: .init()); row("hand>fail, no pose+hand", handFirstLog)
check(handFirstLog.log == "[face] hold reason=hand ms=0", "r2 priority hand>fail: log text names hand", handFirstLog.log ?? "")
// conf first, and incomplete or duplicate lists
let confFirst = M(config: .init(priority: [.conf, .hand, .fail]))
check(confFirst.step(fr(1, pose: nil, hand: onFace, conf: 0.1), state: .init()).mode == .holding(.conf), "r2 priority conf>hand>fail: all three apply, conf wins")
let partial = M(config: .init(priority: [.conf]))
check(partial.step(fr(1, pose: nil, hand: onFace, conf: 0.1), state: .init()).mode == .holding(.conf) && partial.effectivePriority == [.conf, .fail, .hand], "r2 incomplete list [conf] is completed in default order", "\(partial.effectivePriority)")
let dup = M(config: .init(priority: [.hand, .hand, .hand]))
check(dup.effectivePriority == [.hand, .fail, .conf], "r2 duplicate list is deduplicated and completed", "\(dup.effectivePriority)")
let emptyP = M(config: .init(priority: []))
check(emptyP.effectivePriority == [.fail, .hand, .conf] && emptyP.step(fr(1, pose: nil, hand: onFace), state: .init()).mode == .holding(.fail), "r2 empty list gives the default order")
check(M().effectivePriority == [.fail, .hand, .conf], "r2 default priority is fail, hand, conf")
// reason change while holding follows the priority
var sp = handFirst.step(fr(0, pose: nil, hand: onFace), state: .init()).state
check(sp.mode == .holding(.hand), "r2 hold entered with the configured reason")
// leave counts 1 and 5
func leaveRun(_ n: Int) -> (heldAfterGood: [Bool], leftAt: Int?) {
    let mm = M(config: .init(goodFramesToLeave: n))
    var st = mm.step(fr(0, pose: nil), state: .init()).state
    var held: [Bool] = []; var leftAt: Int? = nil
    for k in 1...8 {
        let o = mm.step(fr(Double(k) * 10), state: st); st = o.state
        if o.left && leftAt == nil { leftAt = k }
        if case .holding = o.mode { held.append(true) } else { held.append(false) }
    }
    return (held, leftAt)
}
let l1 = leaveRun(1), l3 = leaveRun(3), l5 = leaveRun(5)
check(l1.leftAt == 1, "r2 leave count 1: leaves on the first good frame", "\(String(describing: l1.leftAt))")
check(l3.leftAt == 3, "r2 leave count 3 (default): leaves on the third good frame", "\(String(describing: l3.leftAt))")
check(l5.leftAt == 5 && l5.heldAfterGood[0..<4].allSatisfy { $0 }, "r2 leave count 5: 4 good frames stay held, the 5th leaves", "\(String(describing: l5.leftAt))")
let m5 = M(config: .init(goodFramesToLeave: 5))
var st5 = m5.step(fr(0, pose: nil), state: .init()).state
for k in 1...3 { st5 = m5.step(fr(Double(k)), state: st5).state }
let broke = m5.step(fr(4, conf: 0), state: st5); check(broke.state.goodStreak == 0 && broke.mode == .holding(.conf), "r2 leave count 5: a bad frame after 3 good clears the streak")
check(M(config: .init(goodFramesToLeave: 0)).step(fr(1), state: M.State(mode: .holding(.fail), holdStartMs: 0)).left, "r2 leave count 0 acts as 1 (r1 behaviour kept)")
check(M(config: .init(goodFramesToLeave: -4)).step(fr(1), state: M.State(mode: .holding(.fail), holdStartMs: 0)).left, "r2 negative leave count acts as 1")
let both = M(config: .init(goodFramesToLeave: 5, priority: [.conf, .hand, .fail]))
check(both.config.goodFramesToLeave == 5 && both.effectivePriority == [.conf, .hand, .fail], "r2 both parameters set together")
// default Config equals the in2-24 output over a 90-frame run (reference = verbatim in2-24 copy, renamed)
typealias R = FaceHoldMachineR1
func rfr(_ i: M.Input) -> R.Input { .init(clockMs: i.clockMs, headPose: i.headPose, shape: i.shape, faceBox: i.faceBox, handBox: i.handBox, landmarkConfidence: i.landmarkConfidence) }
func modeText(_ m: M.Mode) -> String { if case .holding(let r) = m { return "holding(" + r.rawValue + ")" } else { return "tracking" } }
func rmodeText(_ m: R.Mode) -> String { if case .holding(let r) = m { return "holding(" + r.rawValue + ")" } else { return "tracking" } }
func scripted(_ k: Int) -> M.Input {
    let t = Double(k) * 33
    let noPose = (k >= 10 && k < 14) || (k >= 40 && k < 43) || k == 77
    let handOn = (k >= 12 && k < 30) || (k >= 60 && k < 64)
    let lowConf = (k >= 25 && k < 35) || (k >= 62 && k < 70) || k == 5
    let nanConf = k == 50
    let badBox = k == 80
    return M.Input(clockMs: k == 85 ? Double.nan : t, headPose: noPose ? nil : [Double(k) * 0.01, 0.2, 0.3],
                   shape: k % 17 == 0 ? [Double.nan] : [Double(k), 2],
                   faceBox: badBox ? [0, 0, Double.infinity, 1] : [0, 0, 1, 1],
                   handBox: handOn ? [0, 0, 0.5, 0.5] : (k == 70 ? [0, 0, Double.nan, 1] : nil),
                   landmarkConfidence: nanConf ? Double.nan : (lowConf ? 0.2 : 0.9))
}
var cur = M.State(); var ref = R.State(); var equalAll = true; var firstDiff = -1; var heldFrames = 0
let mDef = M(); let rDef = R()
for k in 0..<90 {
    let inp = scripted(k)
    let a = mDef.step(inp, state: cur); cur = a.state
    let b = rDef.step(rfr(inp), state: ref); ref = b.state
    if case .holding = a.mode { heldFrames += 1 }
    let same = modeText(a.mode) == rmodeText(b.mode) && a.shape == b.shape && a.headPose == b.headPose && a.log == b.log
        && a.heldMs == b.heldMs && a.badReason?.rawValue == b.badReason?.rawValue && a.left == b.left
        && modeText(cur.mode) == rmodeText(ref.mode) && cur.holdStartMs == ref.holdStartMs && cur.goodStreak == ref.goodStreak
        && cur.lastGoodShape == ref.lastGoodShape && cur.lastHeadPose == ref.lastHeadPose
    if !same && equalAll { equalAll = false; firstDiff = k }
}
check(equalAll, "r2 default Config output equals the in2-24 output on a 90-frame run (every output field and the state)", "first diff frame \(firstDiff), \(heldFrames) held frames")
check(heldFrames > 20, "the 90-frame equality run exercises hold, reason changes and leaving", "\(heldFrames) held frames")
// the same run with default priority spelled out and leave 3 spelled out also equals
let mExplicit = M(config: .init(confThreshold: 0.4, goodFramesToLeave: 3, priority: [.fail, .hand, .conf], overlapThreshold: 0.20))
var cur2 = M.State(); var cur3 = M.State(); var same2 = true
for k in 0..<90 { let a = mDef.step(scripted(k), state: cur2); cur2 = a.state; let b = mExplicit.step(scripted(k), state: cur3); cur3 = b.state; if a != b { same2 = false } }
check(same2, "r2 explicitly spelled default Config equals the default Config on 90 frames")
// a different priority really changes the output on the same run
let mAlt = M(config: .init(priority: [.conf, .hand, .fail])); var cur4 = M.State(); var cur5 = M.State(); var changed = 0
for k in 0..<90 { let a = mDef.step(scripted(k), state: cur4); cur4 = a.state; let b = mAlt.step(scripted(k), state: cur5); cur5 = b.state; if a.log != b.log { changed += 1 } }
check(changed > 0, "r2 a changed priority changes the log on the same 90 frames", "\(changed) frames differ")

print(""); print("case                 mode                  log")
for (n, md, l) in rows { print("\(n.padding(toLength: 20, withPad: " ", startingAt: 0)) \(md.padding(toLength: 21, withPad: " ", startingAt: 0)) \(l)") }
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
exit(Int32(failures))
