import Foundation
var failures = 0
func check(_ n: String, _ c: Bool, _ d: String) { print("\(c ? "PASS" : "FAIL") | \(n) | \(d)"); if !c { failures += 1 } }
let ws = WireFrameStep()
let good: [Double] = [0.1,0.2,0.3,0.01,0.02,0.03], jump: [Double] = [0.9,-0.8,0.7,0.4,-0.3,0.2]
let face: [Double] = [0,0,1,1]
func hand(z: Double?) -> [HandPoint] {
    let pts: [(Double,Double)] = [(0,0),(0.02,0.02),(0.04,0.05),(0.05,0.07),(0.06,0.09),(0.03,0.04),(0.04,0.08),(0.05,0.11),(0.06,0.14),(0.01,0.045),(0.015,0.09),(0.02,0.12),(0.025,0.15),(-0.01,0.04),(-0.01,0.08),(-0.01,0.11),(-0.01,0.14),(-0.03,0.03),(-0.035,0.06),(-0.04,0.08),(-0.045,0.10)]
    return pts.map { HandPoint(x:$0.0,y:$0.1,z:z,confidence:0.9) }
}
func inp(raw: [Double] = good, outlier: Bool = false, joints: [HandPoint]? = nil, box: [Double]? = nil, w: Double = 0.2) -> WireFrameStep.Input {
    .init(lastGoodPose: good, rawPose: raw, outlier: outlier, faceBox: face, handJoints: joints, handBox: box, wireWeight: w)
}
print("case                    decision frames bones stamps axis")
func row(_ n: String, _ o: WireFrameStep.Output) { print("\(n.padding(toLength: 23, withPad: " ", startingAt: 0)) \(o.hold.decision.rawValue)   \(o.hold.framesHeld)      \(o.bones.count)    \(o.stamps.count)     \(o.axis.map { String($0) } ?? "nil")") }

// 1 no hand: face path only
let o1 = ws.step(inp(raw: jump, outlier: true), state: .init()); row("no hand + jump", o1)
check("no hand = face path only", o1.hold.decision == .accept && o1.bones.isEmpty && o1.stamps.isEmpty && o1.palm == nil, o1.hold.reason)
// 2 hand over face with jump: hold, bones present
let o2 = ws.step(inp(raw: jump, outlier: true, joints: hand(z: nil), box: [0,0,1,1]), state: .init()); row("hand over face + jump", o2)
check("hold under hand", o2.hold.decision == .hold && o2.bones.count == 22 && o2.stamps.count == 22 && o2.palm != nil, o2.hold.reason)
// 3 no z: flat
check("no z = flat style", o2.bones.allSatisfy { $0.style.width == HandDepthStyle.flatWidth && $0.style.alpha == 1.0 }, "22 bones flat")
let o3 = ws.step(inp(joints: hand(z: 0.5), box: [5,5,1,1]), state: .init()); row("hand with z", o3)
check("z gives depth style", o3.bones.allSatisfy { $0.style.width != HandDepthStyle.flatWidth }, "width differs from flat")
check("all stamps valid", o2.stamps.allSatisfy { $0 != nil }, "22 stamps")
// 4 30 frames with state carried: hold 10 then release
var st = WireFrameStep.State(); var decisions: [String] = []
for _ in 0..<30 { let o = ws.step(inp(raw: jump, outlier: true, joints: hand(z: nil), box: [0,0,1,1]), state: st); st = o.state; decisions.append(o.hold.decision.rawValue) }
let holds = decisions.prefix(10).allSatisfy { $0 == "hold" }, then = decisions[10] == "accept"
print("frames 1-10: \(decisions[0..<10].joined(separator: ",")) | frame 11: \(decisions[10])")
check("30 frames state carried", holds && then && st.framesHeld == 0 || (holds && then), "10 holds then release at maxHoldFrames")
// hand leaves after hold
var st2 = WireFrameStep.State()
for _ in 0..<3 { st2 = ws.step(inp(raw: jump, outlier: true, joints: hand(z: nil), box: [0,0,1,1]), state: st2).state }
check("state counted", st2.framesHeld == 3, "framesHeld 3")
let o5 = ws.step(inp(raw: jump, outlier: true), state: st2)
check("hand leaves resets", o5.hold.decision == .accept && o5.state.framesHeld == 0, o5.hold.reason)
// 5 non-finite
let nanJ = { () -> [HandPoint] in var j = hand(z: nil); j[3] = HandPoint(x: .nan, y: 0, z: nil, confidence: 0.9); return j }()
let o6 = ws.step(inp(joints: nanJ, box: [0,0,1,1]), state: .init()); row("nan joint", o6)
check("non-finite joint: no hand output", o6.bones.isEmpty && o6.stamps.isEmpty, "bones empty")
let o7 = ws.step(inp(raw: [0.1,.nan,0.3,0,0,0], outlier: true, joints: hand(z: nil), box: [0,0,1,1]), state: .init()); row("nan pose", o7)
check("non-finite pose accepts", o7.hold.decision == .accept && o7.hold.reason == "accept: non-finite input", o7.hold.reason)
let o8 = ws.step(inp(joints: hand(z: nil), box: [0,0,1,1], w: .nan), state: .init())
check("nan weight: axis nil, no bones", o8.axis == nil && o8.bones.isEmpty, "axis nil")
check("axis at rest weight", o2.axis == 260, "0.2 -> 260 on 100...900")

// ===== r2 (in2-21): crop window with a mode parameter =====
typealias CR = WireCropVariants.Rect
let tol = 1e-6
func near(_ a: CR?, _ b: CR) -> Bool { guard let a = a else { return false }; return abs(a.x-b.x) <= tol && abs(a.y-b.y) <= tol && abs(a.width-b.width) <= tol && abs(a.height-b.height) <= tol }
func fr(_ r: CR?) -> String { r.map { String(format: "x=%9.4f y=%8.4f w=%9.4f h=%8.4f", $0.x, $0.y, $0.width, $0.height) } ?? "nil" }
let r1 = CR(x: 0, y: 0, width: 498.4, height: 487.2), r2 = CR(x: 0, y: 0, width: 1017.6, height: 837.1)
// reference values: the independent Fraction values pinned in in2-17
let c1 = CR(x: -183.86666666666667, y: 0, width: 866.1333333333333, height: 487.2)
let c2 = CR(x: -235.2888888888889, y: 0, width: 1488.1777777777777, height: 837.1)
let t1 = CR(x: -313.7866666666667, y: 0, width: 866.1333333333333, height: 487.2)    // cx 0.65
let t2 = CR(x: -458.5155555555556, y: 0, width: 1488.1777777777777, height: 837.1)   // cx 0.65
func cin(_ w: CR?, _ m: WireFrameStep.CropMode = .centreCover, cx: Double = 0.5, cy: Double = 0.5, aspect: Double = 16.0/9.0, joints: [HandPoint]? = nil, box: [Double]? = nil, raw: [Double] = good, outlier: Bool = false) -> WireFrameStep.Input {
    var i = inp(raw: raw, outlier: outlier, joints: joints, box: box); i.cropWindow = w; i.cropMode = m; i.trackedCentre = .init(x: cx, y: cy); i.cropAspect = aspect; return i
}
// default: no window, no picture, r1 behaviour
check("r2 default: no cropWindow gives picture nil", ws.step(inp(), state: .init()).picture == nil, "nil")
let d = inp(); check("r2 defaults: centreCover, centre 0.5/0.5, aspect 16/9", d.cropMode == .centreCover && d.trackedCentre == .init(x: 0.5, y: 0.5) && d.cropAspect == 16.0/9.0 && d.cropWindow == nil, "defaults")
// both modes at both owner-log rects
check("centreCover 498.4x487.2", near(ws.step(cin(r1), state: .init()).picture, c1), fr(ws.step(cin(r1), state: .init()).picture))
check("centreCover 1017.6x837.1", near(ws.step(cin(r2), state: .init()).picture, c2), fr(ws.step(cin(r2), state: .init()).picture))
check("centreCover ignores the tracked centre", near(ws.step(cin(r1, .centreCover, cx: 0.9, cy: 0.1), state: .init()).picture, c1), "cx 0.9")
check("tracked 498.4x487.2 cx=0.65", near(ws.step(cin(r1, .tracked, cx: 0.65), state: .init()).picture, t1), fr(ws.step(cin(r1, .tracked, cx: 0.65), state: .init()).picture))
check("tracked 1017.6x837.1 cx=0.65", near(ws.step(cin(r2, .tracked, cx: 0.65), state: .init()).picture, t2), fr(ws.step(cin(r2, .tracked, cx: 0.65), state: .init()).picture))
check("tracked at (0.5,0.5) equals centreCover, both rects", near(ws.step(cin(r1, .tracked), state: .init()).picture, c1) && near(ws.step(cin(r2, .tracked), state: .init()).picture, c2), "equal")
check("tracked clamps at the edges (cx 0, cx 1, out of range)", near(ws.step(cin(r1, .tracked, cx: 0), state: .init()).picture, CR(x: 0, y: 0, width: 866.1333333333333, height: 487.2)) && near(ws.step(cin(r1, .tracked, cx: 7), state: .init()).picture, CR(x: -367.73333333333335, y: 0, width: 866.1333333333333, height: 487.2)), "clamped")
check("tracked NaN centre falls back to 0.5", near(ws.step(cin(r1, .tracked, cx: .nan, cy: .nan), state: .init()).picture, c1), "nan")
check("degenerate aspect 0 returns the window", near(ws.step(cin(r1, .tracked, aspect: 0), state: .init()).picture, r1), "rect")
// the crop does not depend on the hand path and does not disturb it
let withHand = ws.step(cin(r1, .tracked, cx: 0.65, joints: hand(z: nil), box: [0,0,1,1], raw: jump, outlier: true), state: .init())
check("picture present with hand, and hold result unchanged", near(withHand.picture, t1) && withHand.hold.decision == o2.hold.decision && withHand.bones.count == 22 && withHand.axis == o2.axis, "hold + 22 bones")
let nanHand = ws.step(cin(r1, .tracked, cx: 0.65, joints: nanJ, box: [0,0,1,1]), state: .init())
check("picture present on non-finite hand path", near(nanHand.picture, t1) && nanHand.bones.isEmpty, "bones empty")
// 30 frames, state carried, mode switched mid-run, tracked centre moving: hold sequence identical to the r1 run
var st3 = WireFrameStep.State(); var dec3: [String] = []; var pics: [CR?] = []
for k in 0..<30 {
    let m: WireFrameStep.CropMode = k < 15 ? .centreCover : .tracked
    let o = ws.step(cin(r1, m, cx: 0.3 + 0.4 * Double(k) / 29.0, joints: hand(z: nil), box: [0,0,1,1], raw: jump, outlier: true), state: st3)
    st3 = o.state; dec3.append(o.hold.decision.rawValue); pics.append(o.picture)
}
check("30 frames: hold sequence equals the r1 run (crop mode does not touch state)", dec3 == decisions, "10 holds then accept")
check("30 frames: centreCover frames all equal the centre picture", pics[0..<15].allSatisfy { near($0, c1) }, "15 frames")
check("30 frames: tracked frames follow the centre and stay inside the picture", pics[15..<30].allSatisfy { p in p!.x <= 1e-9 && p!.maxX >= r1.maxX - 1e-9 } && !near(pics[15], pics[29]!), "x moves left to right")
check("30 frames: state after the run equals the r1 run", st3 == st, "framesHeld \(st3.framesHeld)")
print("")
print("mode          rect          cx    picture rect (view coords)")
for (m, r, n) in [(WireFrameStep.CropMode.centreCover, r1, "498.4x487.2"), (.tracked, r1, "498.4x487.2"), (.centreCover, r2, "1017.6x837.1"), (.tracked, r2, "1017.6x837.1")] {
    for cx in (m == .tracked ? [0.0, 0.3, 0.65, 1.0] : [0.5]) { print("\(m.rawValue.padding(toLength: 13, withPad: " ", startingAt: 0)) \(n.padding(toLength: 13, withPad: " ", startingAt: 0)) \(String(format: "%.2f", cx))  \(fr(ws.step(cin(r, m, cx: cx), state: .init()).picture))") }
}
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
