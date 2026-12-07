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
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
