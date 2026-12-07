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

func check(_ c: Bool, _ n: String, _ d: String = "") { check(n, c, d) }
// ===== r3 (in2-25): compose WireGlyphRun and FaceHoldMachine =====
let wr2 = WireFrameStepR2()
func sameAsR2(_ i3: WireFrameStep.Input, _ st3: WireFrameStep.State, _ st2: WireFrameStepR2.State) -> Bool {
    var i2 = WireFrameStepR2.Input(lastGoodPose: i3.lastGoodPose, rawPose: i3.rawPose, outlier: i3.outlier, faceBox: i3.faceBox, handJoints: i3.handJoints, handBox: i3.handBox, wireWeight: i3.wireWeight)
    i2.cropMode = i3.cropMode == .tracked ? .tracked : .centreCover; i2.trackedCentre = .init(x: i3.trackedCentre.x, y: i3.trackedCentre.y); i2.cropWindow = i3.cropWindow; i2.cropAspect = i3.cropAspect
    let a = ws.step(i3, state: st3), b = wr2.step(i2, state: st2)
    return a.hold == b.hold && a.bones == b.bones && a.palm == b.palm && a.stamps == b.stamps && a.axis == b.axis && a.picture == b.picture && a.state.framesHeld == b.state.framesHeld
        && a.faceHold == nil && a.glyphRun == nil && a.meshEdgesSkipped == 0 && a.state.faceMachine == .init()
}
let cases3: [WireFrameStep.Input] = [inp(), inp(raw: jump, outlier: true), inp(raw: jump, outlier: true, joints: hand(z: nil), box: [0,0,1,1]), inp(joints: hand(z: 0.5), box: [5,5,1,1]), inp(joints: nanJ, box: [0,0,1,1]), inp(raw: [0.1,.nan,0.3,0,0,0], outlier: true, joints: hand(z: nil), box: [0,0,1,1]), inp(joints: hand(z: nil), box: [0,0,1,1], w: .nan), cin(r1, .tracked, cx: 0.65), cin(r2), cin(r1, .tracked, cx: 0.3, joints: hand(z: 0.5), box: [0,0,1,1], raw: jump, outlier: true)]
check(cases3.allSatisfy { sameAsR2($0, .init(), .init()) }, "absent new inputs equal the r2 output, 10 cases (hold, bones, palm, stamps, axis, picture, state)", "field by field against the renamed r2 file")
// 30 frames r2 vs r3, absent new inputs, state carried
var s3 = WireFrameStep.State(), s2 = WireFrameStepR2.State(); var same30 = true
for k in 0..<30 {
    let i = cin(r1, k < 15 ? .centreCover : .tracked, cx: 0.3 + 0.4 * Double(k) / 29.0, joints: hand(z: nil), box: [0,0,1,1], raw: jump, outlier: true)
    var i2 = WireFrameStepR2.Input(lastGoodPose: i.lastGoodPose, rawPose: i.rawPose, outlier: i.outlier, faceBox: i.faceBox, handJoints: i.handJoints, handBox: i.handBox, wireWeight: i.wireWeight)
    i2.cropMode = i.cropMode == .tracked ? .tracked : .centreCover; i2.trackedCentre = .init(x: i.trackedCentre.x, y: i.trackedCentre.y); i2.cropWindow = i.cropWindow
    let a = ws.step(i, state: s3), b = wr2.step(i2, state: s2); s3 = a.state; s2 = b.state
    if !(a.hold == b.hold && a.picture == b.picture && a.stamps == b.stamps && s3.framesHeld == s2.framesHeld) { same30 = false }
}
check(same30 && s3.faceMachine == .init(), "30 frames with carried state: r3 equals r2 every frame, face machine untouched")
// face machine through the step
func fi(_ t: Double, pose: [Double]? = [0.1, 0.2, 0.3], shape: [Double]? = [1, 2, 3], conf: Double = 0.9, hand hb: [Double]? = nil) -> WireFrameStep.Input {
    var i = inp(box: hb); i.face = .init(elapsedMs: t, headPose: pose, shape: shape, landmarkConfidence: conf); return i
}
var fs = WireFrameStep.State()
var q3 = ws.step(fi(0), state: fs); fs = q3.state
check(q3.faceHold?.mode == .tracking && q3.faceHold?.log == nil, "face given, good frame: tracking, no log")
q3 = ws.step(fi(100, pose: nil), state: fs); fs = q3.state
check(q3.faceHold?.log == "[face] hold reason=fail ms=0", "face fail: hold, log text carried in the step output", q3.faceHold?.log ?? "")
q3 = ws.step(fi(133), state: fs); fs = q3.state
check(q3.faceHold?.log == "[face] hold reason=fail ms=33" && q3.faceHold?.mode == .holding(.fail), "good 1 of 3: still held, ms=33")
q3 = ws.step(fi(166), state: fs); fs = q3.state
check(q3.faceHold?.mode == .holding(.fail), "good 2 of 3: still held")
q3 = ws.step(fi(200), state: fs); fs = q3.state
check(q3.faceHold?.mode == .tracking && q3.faceHold?.left == true && q3.faceHold?.log == nil, "good 3 of 3: recovered, tracking")
// hand overlap hold: the hand box is the existing handBox field
var ho = ws.step(fi(0, hand: [0, 0, 1, 1]), state: .init())
check(ho.faceHold?.log == "[face] hold reason=hand ms=0", "hand box overlapping the face: hold reason=hand", ho.faceHold?.log ?? "")
ho = ws.step(fi(0, hand: [5, 5, 1, 1]), state: .init()); check(ho.faceHold?.mode == .tracking, "hand box away from the face: tracking")
// conf
let lo = ws.step(fi(0, conf: 0.39), state: .init()), edge = ws.step(fi(0, conf: 0.4), state: .init())
check(lo.faceHold?.log == "[face] hold reason=conf ms=0" && edge.faceHold?.mode == .tracking, "conf 0.39 holds, 0.4 does not")
// the existing FaceHold (in2-7) decision still comes out unchanged next to the machine
let both = ws.step({ var i = inp(raw: jump, outlier: true, joints: hand(z: nil), box: [0,0,1,1]); i.face = .init(elapsedMs: 0, headPose: [0,0,0], shape: [1], landmarkConfidence: 0.9); return i }(), state: .init())
check(both.hold.decision == .hold && both.faceHold?.log == "[face] hold reason=hand ms=0", "FaceHold (in2-7) decision unchanged beside the machine's own hold")
// stamp list: mesh and bones
let roles = Array(Set(MeshTriangles.edgeNames.flatMap { [$0.0, $0.1] })).sorted()
var mp: [String: WireStroker.Point] = [:]
for (k, r) in roles.enumerated() { let a = 2 * Double.pi * Double(k) / Double(roles.count); mp[r] = .init(x: 0.5 + 0.4 * cos(a), y: 0.5 + 0.4 * sin(a)) }
func gi(_ cfg: WireGlyphRun.Config?, hand h: Bool = true, mesh: [String: WireStroker.Point]? = mp) -> WireFrameStep.Input {
    var i = inp(joints: h ? hand(z: 0.5) : nil, box: h ? [5, 5, 1, 1] : nil); i.meshPoints = mesh; i.glyphConfig = cfg; return i
}
let g0 = ws.step(gi(.init()), state: .init())
check(g0.glyphRun?.stamps.count == 91 && g0.glyphRun?.droppedByCap == 0 && g0.meshEdgesSkipped == 0, "stamp count without cap pressure: 22 bones + 69 mesh edges = 91", "\(g0.glyphRun?.stamps.count ?? -1)")
check(g0.glyphRun?.groups.map { $0.role } == ["hand", "mesh"] && g0.glyphRun?.groups[0].indices.count == 22, "groups: hand 22, then mesh 69")
let g1 = ws.step(gi(.init(maxStamps: 40)), state: .init())
check(g1.glyphRun?.stamps.count == 40 && g1.glyphRun?.droppedByCap == 51, "stamp count with cap 40: 40 kept, 51 dropped and counted")
let g2 = ws.step(gi(.init(), hand: false), state: .init())
check(g2.glyphRun?.stamps.count == 69 && g2.glyphRun?.groups.map { $0.role } == ["mesh"], "no hand: mesh edges only, 69")
let g3 = ws.step(gi(.init(), mesh: nil), state: .init())
check(g3.glyphRun?.stamps.count == 22, "no mesh points: bones only, 22")
var part = mp; part.removeValue(forKey: "C0")
let g4 = ws.step(gi(.init(), mesh: part), state: .init())
check(g4.meshEdgesSkipped == 1 && g4.glyphRun?.stamps.count == 90, "one mesh role without a position: its edge skipped and counted (1), 90 stamps")
let g5 = ws.step(gi(nil), state: .init())
check(g5.glyphRun == nil && g5.stamps.count == 22, "glyphConfig nil: no stamp list, r2 per-bone stamps still there")
let g6 = ws.step(gi(.init(), hand: true), state: .init()); check(g6.stamps.count == 22 && g6.glyphRun?.stamps.count == 91, "r2 stamps and the run coexist")
// non-finite hand: no bones, run has mesh only
var nfi = gi(.init()); nfi.handJoints = nanJ; nfi.handBox = [0,0,1,1]
let g7 = ws.step(nfi, state: .init()); check(g7.glyphRun?.stamps.count == 69 && g7.bones.isEmpty, "non-finite hand joint: no bones, mesh stamps only")
// glyph run stamp identical to WireStroker for a bone
if let e = g0.glyphRun?.stamps.first, let b = g0.bones.first {
    let j = hand(z: 0.5); let seg = WireStroker.Segment(p0: .init(x: j[b.from].x, y: j[b.from].y), p1: .init(x: j[b.to].x, y: j[b.to].y), lineWidth: b.style.width)
    check(e.stamp == WireStroker.stamp(seg, ws.glyph) && e.role == "hand", "first run stamp equals the r2 bone stamp")
}
// crop, faces and stamps together over 30 frames, state carried
var sa = WireFrameStep.State(); var logs: [String] = []; var picOK = true
for k in 0..<30 {
    var i = gi(.init(maxStamps: 60)); i.cropWindow = r1; i.cropMode = .tracked; i.trackedCentre = .init(x: 0.3 + 0.4 * Double(k) / 29.0, y: 0.5)
    let bad = k >= 5 && k < 12
    i.face = .init(elapsedMs: Double(k) * 33, headPose: bad ? nil : [0.1, 0.2, 0.3], shape: [Double(k)], landmarkConfidence: 0.9)
    let o = ws.step(i, state: sa); sa = o.state
    if let l = o.faceHold?.log { logs.append(l) }
    if o.picture == nil || o.glyphRun?.stamps.count != 60 { picOK = false }
}
check(picOK && logs.count == 9 && logs.first == "[face] hold reason=fail ms=0" && logs.last == "[face] hold reason=fail ms=264" && sa.faceMachine.mode == .tracking, "30 frames, state carried: crop and 60-stamp run every frame, hold from frame 5, 7 bad + 2 good held (9 logs), recovered by frame 14", "last \(logs.last ?? "")")
check(ws.step(fi(0), state: .init()).faceHold != nil && ws.step(inp(), state: .init()).faceHold == nil, "face machine runs only when a face state is given")
// state not disturbed when face is absent mid-run
var keep = WireFrameStep.State(); keep.faceMachine = ws.step(fi(0, pose: nil), state: .init()).state.faceMachine
check(ws.step(inp(), state: keep).state.faceMachine == keep.faceMachine, "a frame without face state leaves the machine state as it was")
print(""); print("case                              stamps capped skipped face log")
for (n, o) in [("bones+mesh, no cap", g0), ("bones+mesh, cap 40", g1), ("mesh only (no hand)", g2), ("bones only (no mesh)", g3), ("one role missing", g4), ("non-finite hand", g7)] {
    print("\(n.padding(toLength: 33, withPad: " ", startingAt: 0)) \(String(o.glyphRun?.stamps.count ?? -1).padding(toLength: 6, withPad: " ", startingAt: 0)) \(String(o.glyphRun?.droppedByCap ?? -1).padding(toLength: 6, withPad: " ", startingAt: 0)) \(String(o.meshEdgesSkipped).padding(toLength: 7, withPad: " ", startingAt: 0)) -")
}
for (n, o) in [("face fail", ws.step(fi(0, pose: nil), state: .init())), ("hand overlap", ho0()), ("conf 0.39", lo)] { print("\(n.padding(toLength: 33, withPad: " ", startingAt: 0)) -      -      -       \(o.faceHold?.log ?? "-")") }
func ho0() -> WireFrameStep.Output { ws.step(fi(0, hand: [0, 0, 1, 1]), state: .init()) }
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
