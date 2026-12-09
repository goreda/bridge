import Foundation
var fails = 0, n = 0
func check(_ c: Bool, _ name: String) { n += 1; print("\(c ? "PASS" : "FAIL") \(name)"); if !c { fails += 1 } }
typealias FL = CameraHelperIPC.FaceLandmarks
func lm(_ box: [Double] = [0.3, 0.4, 0.2, 0.25], yaw: Double? = 0.11, conf: Double = 0.9, lc: Double = 0.8) -> FL {
    FL(box: box, yaw: yaw, pitch: -0.05, roll: 0.02, confidence: conf, landmarksConfidence: lc, faceCount: 1,
       leftEye: [[0.1, 0.2], [0.15, 0.22]], rightEye: [[0.3, 0.2]], leftPupil: nil, rightPupil: [[0.31, 0.21]],
       faceContour: [[0.0, 0.0], [0.5, 0.9], [1.0, 0.0]], leftEyebrow: nil, rightEyebrow: nil,
       nose: [[0.5, 0.5]], noseCrest: nil, medianLine: nil, outerLips: [[0.4, 0.1], [0.6, 0.1]], innerLips: nil)
}
// 1 round-trip, bit-identical over mixed present/absent fields
let l1 = lm()
check(FaceHoldWire.unflatten(FaceHoldWire.flatten(l1)) == l1, "flatten/unflatten round-trips bit-identical (mixed regions, nil pupils/eyebrows)")
let l2 = lm(yaw: nil)
check(FaceHoldWire.unflatten(FaceHoldWire.flatten(l2)) == l2, "round-trip with yaw absent")
check(FaceHoldWire.unflatten([1, 2, 3]) == nil, "short vector refused")
var bad = FaceHoldWire.flatten(l1); bad[5] = .nan
check(FaceHoldWire.unflatten(bad) == nil, "non-finite vector refused")
var trunc = FaceHoldWire.flatten(l1); trunc.removeLast()
check(FaceHoldWire.unflatten(trunc) == nil, "truncated vector refused")
// 2 headPose
check(FaceHoldWire.headPose(l1) == [0.11, -0.05, 0.02], "headPose channels present")
check(FaceHoldWire.headPose(l2) == nil, "headPose nil when a channel is missing")
// 3 handBox
let hb0 = FaceHoldWire.handBox(joints: [[0.5, 0.5, 0.9], [0.7, 0.9, 0.8], [0, 0, 0]])
check(hb0 != nil && hb0![0] == 0.5 && hb0![1] == 0.5 && hb0![2] == 0.7 - 0.5 && hb0![3] == 0.9 - 0.5, "handBox is the joint bounding box, [0,0,0] joints skipped")
check(FaceHoldWire.handBox(joints: nil) == nil && FaceHoldWire.handBox(joints: [[0, 0, 0]]) == nil, "handBox nil without usable joints")
// 4 input builder
let inp = FaceHoldWire.input(now: 1.25, landmarks: l1, handBox: [0.1, 0.1, 0.05, 0.05])
check(inp.clockMs == 1250 && inp.faceBox == l1.box && inp.landmarkConfidence == 0.8 && inp.handBox == [0.1, 0.1, 0.05, 0.05], "input maps seconds to ms and carries box/confidence/handBox")
let inpNil = FaceHoldWire.input(now: 2, landmarks: nil, handBox: nil)
check(inpNil.faceBox.isEmpty && inpNil.landmarkConfidence == 0 && inpNil.headPose == nil && inpNil.shape == nil, "no landmarks: empty box, zero confidence, nil pose/shape")
// 5 scripted run through the adapter, default Config
let m = FaceHoldMachine()
var st = FaceHoldMachine.State()
var heldShape: FL?
for k in 0..<5 { let o = m.step(FaceHoldWire.input(now: Double(k) * 0.033, landmarks: lm(), handBox: nil), state: st); st = o.state; check(o.mode == .tracking, "frame \(k): tracking") }
let good = st.lastGoodShape
check(good != nil, "last good shape captured while tracking")
// 4 no-pose frames: hold with reason fail, shape is the captured one
for k in 5..<9 {
    let o = m.step(FaceHoldWire.input(now: Double(k) * 0.033, landmarks: nil, handBox: nil), state: st); st = o.state
    check(o.mode == .holding(.fail) && o.log?.hasPrefix("[face] hold reason=fail ms=") == true, "held frame \(k): reason fail, log text")
    let rebuilt = o.shape.flatMap { FaceHoldWire.unflatten($0) }
    check(rebuilt == lm(), "held frame \(k): drawn shape is the last good one, rebuilt")
    heldShape = rebuilt
}
check(heldShape == lm(), "held shape stable across the hold")
// 2 good frames: still held; the 3rd leaves
for k in 9..<11 { let o = m.step(FaceHoldWire.input(now: Double(k) * 0.033, landmarks: lm(), handBox: nil), state: st); st = o.state; check(o.mode == .holding(.fail) && !o.left, "good frame \(k): still held (streak \(k - 8))") }
let oLeave = m.step(FaceHoldWire.input(now: 11 * 0.033, landmarks: lm(), handBox: nil), state: st); st = oLeave.state
check(oLeave.mode == .tracking && oLeave.left, "3rd good frame leaves the hold")
// 6 hand reason via an overlapping derived handBox
var st2 = FaceHoldMachine.State()
_ = m.step(FaceHoldWire.input(now: 0, landmarks: lm(), handBox: nil), state: st2).state
let hb = FaceHoldWire.handBox(joints: [[0.35, 0.45, 0.9], [0.45, 0.6, 0.9]])!
let oHand = m.step(FaceHoldWire.input(now: 0.033, landmarks: lm(), handBox: hb), state: st2)
check(oHand.mode == .holding(.hand), "overlapping hand box holds with reason hand")
// 7 conf reason
let oConf = m.step(FaceHoldWire.input(now: 0.033, landmarks: lm(lc: 0.3), handBox: nil), state: st2)
check(oConf.mode == .holding(.conf), "landmark confidence 0.3 holds with reason conf")
print("TOTAL \(n) fails \(fails)"); print(fails == 0 ? "ALL PASS" : "FAILURES")
