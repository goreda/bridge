import Foundation
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
typealias P = WireStroker.Point
let ws = WireFrameStep(), wr3 = WireFrameStepR3()
let good: [Double] = [0.1,0.2,0.3,0.01,0.02,0.03], jump: [Double] = [0.9,-0.8,0.7,0.4,-0.3,0.2], face: [Double] = [0,0,1,1]
let pts: [(Double,Double)] = [(0,0),(0.02,0.02),(0.04,0.05),(0.05,0.07),(0.06,0.09),(0.03,0.04),(0.04,0.08),(0.05,0.11),(0.06,0.14),(0.01,0.045),(0.015,0.09),(0.02,0.12),(0.025,0.15),(-0.01,0.04),(-0.01,0.08),(-0.01,0.11),(-0.01,0.14),(-0.03,0.03),(-0.035,0.06),(-0.04,0.08),(-0.045,0.10)]
func hand(z: Double?) -> [HandPoint] { pts.map { HandPoint(x: $0.0, y: $0.1, z: z, confidence: 0.9) } }
let roles = Array(Set(MeshTriangles.edgeNames.flatMap { [$0.0, $0.1] })).sorted()
func ring(_ sign: Double) -> [String: P] { var m: [String: P] = [:]; for (k, r) in roles.enumerated() { let a = sign * 2 * Double.pi * Double(k) / Double(roles.count); m[r] = P(x: 0.5 + 0.4 * cos(a), y: 0.5 + 0.4 * sin(a)) }; return m }
let ccw = ring(1), cw = ring(-1)
func inp3(raw: [Double] = good, outlier: Bool = false, joints: [HandPoint]? = nil, box: [Double]? = nil) -> WireFrameStep.Input {
    .init(lastGoodPose: good, rawPose: raw, outlier: outlier, faceBox: face, handJoints: joints, handBox: box, wireWeight: 0.2)
}
func toR3(_ i: WireFrameStep.Input) -> WireFrameStepR3.Input {
    var o = WireFrameStepR3.Input(lastGoodPose: i.lastGoodPose, rawPose: i.rawPose, outlier: i.outlier, faceBox: i.faceBox, handJoints: i.handJoints, handBox: i.handBox, wireWeight: i.wireWeight)
    o.cropMode = i.cropMode == .tracked ? .tracked : .centreCover; o.trackedCentre = .init(x: i.trackedCentre.x, y: i.trackedCentre.y); o.cropWindow = i.cropWindow; o.cropAspect = i.cropAspect
    o.face = i.face.map { .init(elapsedMs: $0.elapsedMs, headPose: $0.headPose, shape: $0.shape, landmarkConfidence: $0.landmarkConfidence) }
    o.meshPoints = i.meshPoints; o.meshWeight = i.meshWeight; o.glyphConfig = i.glyphConfig
    return o
}
func same(_ a: WireFrameStep.Output, _ b: WireFrameStepR3.Output) -> Bool {
    a.hold == b.hold && a.bones == b.bones && a.palm == b.palm && a.stamps == b.stamps && a.axis == b.axis && a.picture == b.picture
        && a.state.framesHeld == b.state.framesHeld && a.state.faceMachine == b.state.faceMachine && a.faceHold == b.faceHold && a.glyphRun == b.glyphRun && a.meshEdgesSkipped == b.meshEdgesSkipped && a.fill == nil
}
// ---- fill off equals the earlier (r3) output
let win = WireCropVariants.Rect(x: 0, y: 0, width: 498.4, height: 487.2)
var cases: [WireFrameStep.Input] = [inp3(), inp3(raw: jump, outlier: true), inp3(raw: jump, outlier: true, joints: hand(z: nil), box: [0,0,1,1]), inp3(joints: hand(z: 0.5), box: [5,5,1,1])]
var withAll = inp3(joints: hand(z: 0.5), box: [5,5,1,1]); withAll.cropWindow = win; withAll.cropMode = .tracked; withAll.trackedCentre = .init(x: 0.65, y: 0.5)
withAll.face = .init(elapsedMs: 10, headPose: [0,0,0], shape: [1], landmarkConfidence: 0.2); withAll.meshPoints = ccw; withAll.glyphConfig = .init(maxStamps: 50)
cases.append(withAll)
var withMeshNoFill = inp3(); withMeshNoFill.meshPoints = ccw; withMeshNoFill.meshZ = [:]; cases.append(withMeshNoFill)
check(cases.allSatisfy { same(ws.step($0, state: .init()), wr3.step(toR3($0), state: .init())) }, "fill off equals the earlier r3 output, 6 cases (all fields, incl. crop, face machine, stamp run)")
var sA = WireFrameStep.State(), sB = WireFrameStepR3.State(); var eq30 = true
for k in 0..<30 {
    var i = inp3(raw: jump, outlier: true, joints: hand(z: nil), box: [0,0,1,1]); i.cropWindow = win; i.cropMode = k < 15 ? .centreCover : .tracked
    i.face = .init(elapsedMs: Double(k) * 33, headPose: k % 7 == 3 ? nil : [0.1, 0.2, 0.3], shape: [Double(k)], landmarkConfidence: 0.9); i.meshPoints = ccw; i.glyphConfig = .init()
    let a = ws.step(i, state: sA), b = wr3.step(toR3(i), state: sB); sA = a.state; sB = b.state
    if !same(a, b) { eq30 = false }
}
check(eq30 && sA.faceMachine == sB.faceMachine, "fill off, 30 frames with carried state: equals r3 every frame")
func fi(_ shade: TriangleShade? = TriangleShade(), pos: [String: P]? = ccw, z: [String: Double]? = nil) -> WireFrameStep.Input { var i = inp3(); i.fill = shade; i.meshPoints = pos; i.meshZ = z; return i }
check(ws.step(inp3(), state: .init()).fill == nil, "fill is nil by default")
// ---- fill on with z
func zAll(_ f: (String, P) -> Double) -> [String: Double] { var z: [String: Double] = [:]; for r in roles { z[r] = f(r, ccw[r]!) }; return z }
let flat = ws.step(fi(z: zAll { _, _ in 0 }), state: .init()).fill!
check(flat.triangles.count == 8 && flat.triangles.allSatisfy { abs($0.brightness - 1) < 1e-12 && $0.reason == .lit }, "fill on, z all 0, roles counter-clockwise: 8 triangles all 1.0 lit")
let back = ws.step(fi(pos: cw, z: zAll { _, _ in 0 }), state: .init()).fill!
check(back.triangles.allSatisfy { $0.brightness == 0 && $0.reason == .backFacing }, "same, roles clockwise: all back-facing 0")
let slope = ws.step(fi(z: zAll { _, p in p.x }), state: .init()).fill!
check(slope.triangles.allSatisfy { abs($0.brightness - 0.5.squareRoot()) < 1e-9 && $0.reason == .lit }, "plane z = x: every triangle 1/sqrt(2) (analytic)", String(format: "%.6f", slope.triangles[0].brightness))
let k2 = ws.step(fi(z: zAll { _, p in 2 * p.x }), state: .init()).fill!
check(k2.triangles.allSatisfy { abs($0.brightness - 1 / 5.0.squareRoot()) < 1e-9 }, "plane z = 2x: 1/sqrt(5)")
let sideLight = ws.step(fi(TriangleShade(light: .init(x: -1, y: 0, z: 1)), z: zAll { _, p in p.x }), state: .init()).fill!
check(sideLight.triangles.allSatisfy { abs($0.brightness - 1.0) < 1e-9 }, "plane z = x with the light along the normal: 1.0")
check(flat.triangles.map { $0.roles } == MeshTriangles.triangles.map { $0.roles }, "triangles are the mesh table's 8 faces, in table order")
// ---- fill on without z
let noZ = ws.step(fi(z: nil), state: .init()).fill!
check(noZ.triangles.allSatisfy { $0.brightness == 1.0 && $0.reason == .missingZ && $0.meanZ == nil }, "fill on, no z: constant 1.0, reason missing z")
check(ws.step(fi(TriangleShade(missingZValue: 0.6), z: nil), state: .init()).fill!.triangles.allSatisfy { $0.brightness == 0.6 }, "no z: the constant is TriangleShade's parameter (0.6)")
var oneMissing = zAll { _, _ in 0 }; let tr0 = MeshTriangles.triangles[0]; oneMissing.removeValue(forKey: tr0.a)
let om = ws.step(fi(z: oneMissing), state: .init()).fill!
check(om.triangles[0].reason == .missingZ && om.triangles.filter { $0.reason == .missingZ }.count == MeshTriangles.triangles.filter { $0.roles.contains(tr0.a) }.count, "one role without z: only the triangles that use it get the constant")
var noPos = ccw; noPos.removeValue(forKey: tr0.b)
let np = ws.step(fi(pos: noPos, z: zAll { _, _ in 0 }), state: .init()).fill!
check(np.triangles[0].reason == .nonFinite && np.triangles[0].brightness == 0, "role without a position: non-finite vertex, brightness 0, reason")
let nilPos = ws.step(fi(pos: nil, z: zAll { _, _ in 0 }), state: .init()).fill!
check(nilPos.triangles.allSatisfy { $0.reason == .nonFinite } && nilPos.drawOrder == Array(0..<8), "fill on but no mesh points: all non-finite, order 0...7, no crash")
// ---- draw order
let zr = zAll { r, _ in Double(roles.firstIndex(of: r)!) }
let ord = ws.step(fi(z: zr), state: .init()).fill!
check(Set(ord.drawOrder) == Set(0..<8) && ord.drawOrder.count == 8 && zip(ord.drawOrder, ord.drawOrder.dropFirst()).allSatisfy { ord.triangles[$0].meanZ! <= ord.triangles[$1].meanZ! }, "draw order: permutation of 0..<8, non-decreasing mean z", "\(ord.drawOrder)")
check(flat.drawOrder == Array(0..<8), "draw order stable for equal z: table order 0...7")
let ord2 = ws.step(fi(z: zr), state: .init()).fill!; check(ord == ord2, "draw order repeatable")
var oneNearer = zAll { _, _ in 0 }; for r in MeshTriangles.triangles[3].roles { oneNearer[r] = 5 }
let on = ws.step(fi(z: oneNearer), state: .init()).fill!
check(on.drawOrder.last == on.triangles.indices.max { on.triangles[$0].meanZ! < on.triangles[$1].meanZ! }, "the nearest triangle draws last")
check(on.drawOrder.first(where: { on.triangles[$0].meanZ! == 0 }) == 0 && on.drawOrder.filter { on.triangles[$0].meanZ! == 0 } == on.drawOrder.filter { on.triangles[$0].meanZ! == 0 }.sorted(), "equal-z triangles keep table order beside a nearer one")
// ---- fill with everything else on, 30 frames
var sf = WireFrameStep.State(); var ok30 = true
for k in 0..<30 {
    var i = inp3(raw: jump, outlier: true, joints: hand(z: nil), box: [0,0,1,1]); i.cropWindow = win; i.meshPoints = ccw; i.glyphConfig = .init(); i.fill = TriangleShade(); i.meshZ = zAll { _, p in p.x * Double(k) / 10 }
    i.face = .init(elapsedMs: Double(k) * 33, headPose: [0, 0, 0], shape: [1], landmarkConfidence: 0.9)
    let o = ws.step(i, state: sf); sf = o.state
    if o.fill?.triangles.count != 8 || o.glyphRun?.stamps.count != 91 || o.picture == nil || o.faceHold == nil { ok30 = false }
}
check(ok30, "fill, stamp run, crop and face machine together over 30 frames, state carried")
// ===== r2 (in2-38): winding parameter and the missing equality case =====
func fiw(_ w: WireFrameFill.Winding, pos: [String: P]? = ccw, z: [String: Double]? = nil, shade: TriangleShade = TriangleShade()) -> WireFrameStep.Input { var i = fi(shade, pos: pos, z: z); i.fillWinding = w; return i }
let zFlat = zAll { _, _ in 0 }
// default is sorted and equals the earlier output
check(WireFrameStep.Input(lastGoodPose: good, rawPose: good, outlier: false, faceBox: face, handJoints: nil, handBox: nil, wireWeight: 0.2).fillWinding == .sorted, "winding default is .sorted")
check(ws.step(fiw(.sorted, z: zFlat), state: .init()).fill == flat, "winding .sorted explicitly equals the earlier fill (flat, ccw)")
check(ws.step(fiw(.sorted, pos: cw, z: zFlat), state: .init()).fill == back, "winding .sorted explicitly equals the earlier fill (flat, cw)")
check(ws.step(fiw(.sorted, z: zAll { _, p in p.x }), state: .init()).fill == slope, "winding .sorted explicitly equals the earlier fill (z = x)")
// reversed flips a flat triangle that faces the light
let rFlat = ws.step(fiw(.reversed, z: zFlat), state: .init()).fill!
check(flat.triangles.allSatisfy { $0.brightness == 1 && $0.reason == .lit } && rFlat.triangles.allSatisfy { $0.brightness == 0 && $0.reason == .backFacing }, "reversed: flat ccw, light on the viewer: 1.0 lit becomes 0 back-facing on all 8")
let rBack = ws.step(fiw(.reversed, pos: cw, z: zFlat), state: .init()).fill!
check(rBack.triangles.allSatisfy { abs($0.brightness - 1) < 1e-12 && $0.reason == .lit }, "reversed: flat cw: 0 back-facing becomes 1.0 lit on all 8")
let rSlope = ws.step(fiw(.reversed, z: zAll { _, p in p.x }), state: .init()).fill!
check(rSlope.triangles.allSatisfy { $0.reason == .backFacing && $0.brightness == 0 }, "reversed: plane z = x (lit 1/sqrt(2) when sorted) is back-facing 0")
check(rFlat.triangles.map { $0.roles } == flat.triangles.map { $0.roles } && rFlat.drawOrder == flat.drawOrder && rSlope.drawOrder == slope.drawOrder, "reversed keeps role lists, table order and draw order")
check(rFlat.triangles.map { $0.meanZ } == flat.triangles.map { $0.meanZ }, "reversed keeps mean z")
let rNoZ = ws.step(fiw(.reversed, z: nil), state: .init()).fill!
check(rNoZ == noZ, "reversed with no z: unchanged (missing z is constant 1.0 whatever the order)")
let rNoPos = ws.step(fiw(.reversed, pos: nil, z: zFlat), state: .init()).fill!
check(rNoPos == nilPos, "reversed with no mesh points: unchanged (all non-finite)")
// the direct call
let dSorted = WireFrameFill.compute(positions: ccw, z: zFlat, shade: TriangleShade())
let dRev = WireFrameFill.compute(positions: ccw, z: zFlat, shade: TriangleShade(), winding: .reversed)
check(dSorted == flat && dRev == rFlat, "WireFrameFill.compute: default equals .sorted, .reversed matches the step")
// the missing equality case: non-empty meshZ with fill nil equals the r3 output
let zNon = zAll { _, p in p.x + 0.25 }
var nz1 = inp3(); nz1.meshPoints = ccw; nz1.meshZ = zNon
var nz2 = inp3(raw: jump, outlier: true, joints: hand(z: 0.5), box: [0,0,1,1]); nz2.meshPoints = ccw; nz2.meshZ = zNon; nz2.glyphConfig = .init(maxStamps: 50); nz2.cropWindow = win; nz2.cropMode = .tracked
nz2.face = .init(elapsedMs: 10, headPose: [0,0,0], shape: [1], landmarkConfidence: 0.2)
var nz3 = inp3(); nz3.meshPoints = nil; nz3.meshZ = zNon
var nz4 = inp3(); nz4.meshPoints = ccw; nz4.meshZ = zNon; nz4.fillWinding = .reversed
let nzCases: [WireFrameStep.Input] = [nz1, nz2, nz3, nz4]
var nzOk = true
for c in nzCases { let a = ws.step(c, state: .init()), b = wr3.step(toR3(c), state: .init()); if !same(a, b) { nzOk = false } }
check(nzOk, "non-empty meshZ with fill nil equals the r3 output, 4 cases (mesh, all-on, no mesh points, reversed winding set)")
check(nzCases.allSatisfy { ws.step($0, state: .init()).fill == nil }, "non-empty meshZ with fill nil: fill output stays nil")
var sC = WireFrameStep.State(), sD = WireFrameStepR3.State(); var nz30 = true
for k in 0..<30 {
    var i = inp3(raw: jump, outlier: true, joints: hand(z: nil), box: [0,0,1,1]); i.cropWindow = win
    i.face = .init(elapsedMs: Double(k) * 33, headPose: k % 7 == 3 ? nil : [0.1, 0.2, 0.3], shape: [Double(k)], landmarkConfidence: 0.9); i.meshPoints = ccw; i.glyphConfig = .init()
    i.meshZ = zAll { _, p in p.x * Double(k) / 10 }; i.fillWinding = k % 2 == 0 ? .sorted : .reversed
    let a = ws.step(i, state: sC), b = wr3.step(toR3(i), state: sD); sC = a.state; sD = b.state
    if !same(a, b) { nz30 = false }
}
check(nz30 && sC.faceMachine == sD.faceMachine, "non-empty meshZ with fill nil, 30 frames with carried state: equals r3 every frame")
// ===== in2-39: the crop model as one named Config =====
var cropBase = inp3(); cropBase.cropWindow = win
var cropDef = cropBase
check(cropDef.crop == WireFrameStep.CropConfig() && cropDef.crop == .centreCover && cropDef.crop.mode == .centreCover, "CropConfig default is centreCover, centre 0.5/0.5, aspect 16/9")
let picDefault = ws.step(cropDef, state: .init()).picture
var cropCentre = cropBase; cropCentre.crop = .centreCover
check(ws.step(cropCentre, state: .init()).picture == picDefault && picDefault != nil, "setting crop = .centreCover equals the default picture")
var cropTrk = cropBase; cropTrk.crop = .tracked(x: 0.65, y: 0.5)
let picTrk = ws.step(cropTrk, state: .init()).picture
check(picTrk != nil && picTrk != picDefault, "setting crop = .tracked(0.65, 0.5) gives a different picture than centreCover (the pair)")
var cropOld = cropBase; cropOld.cropMode = .tracked; cropOld.trackedCentre = .init(x: 0.65, y: 0.5)
check(ws.step(cropOld, state: .init()).picture == picTrk && cropOld.crop == cropTrk.crop, "crop = .tracked equals the three old fields set one by one")
check(cropTrk.cropMode == .tracked && cropTrk.trackedCentre == .init(x: 0.65, y: 0.5) && cropTrk.cropAspect == 16.0 / 9.0, "the named Config writes the existing fields (no second copy)")
var cropAsp = cropBase; cropAsp.crop = .tracked(x: 0.3, y: 0.5, aspect: 4.0 / 3.0)
check(cropAsp.cropAspect == 4.0 / 3.0 && ws.step(cropAsp, state: .init()).picture != picTrk, "crop aspect travels with the Config")
var cropBack = cropTrk; cropBack.crop = .centreCover
check(ws.step(cropBack, state: .init()).picture == picDefault, "switching the Config back to centreCover restores the default picture")
check(ws.step(inp3(), state: .init()).picture == nil, "no crop window: picture nil whatever the Config (unchanged)")
var cropNoWin = inp3(); cropNoWin.crop = .tracked(x: 0.9, y: 0.9); check(ws.step(cropNoWin, state: .init()).picture == nil, "no crop window with a tracked Config: picture nil")
var cropEq = true
for k in 0..<30 {
    var a = inp3(raw: jump, outlier: true, joints: hand(z: nil), box: [0,0,1,1]); a.cropWindow = win
    var b = a
    if k % 2 == 0 { a.cropMode = .tracked; a.trackedCentre = .init(x: Double(k) / 30, y: 0.5) ; b.crop = .tracked(x: Double(k) / 30, y: 0.5) }
    let oa = ws.step(a, state: .init()), ob = ws.step(b, state: .init())
    if oa.picture != ob.picture || oa.stamps != ob.stamps || oa.hold != ob.hold { cropEq = false }
}
check(cropEq, "30 frames: the Config and the three fields give the same output")
print(""); print("winding case                 sorted           reversed")
for (n, a, b) in [("flat ccw", flat, rFlat), ("flat cw", back, rBack), ("z = x", slope, rSlope)] { print("\(n.padding(toLength: 28, withPad: " ", startingAt: 0)) \(String(format: "%.6f", a.triangles[0].brightness)) \(a.triangles[0].reason.rawValue.prefix(10).padding(toLength: 10, withPad: " ", startingAt: 0)) \(String(format: "%.6f", b.triangles[0].brightness)) \(b.triangles[0].reason.rawValue)") }
print(""); print("case                         brightness reason"); 
for (n, o) in [("flat ccw", flat), ("flat cw", back), ("z = x", slope), ("z = 2x", k2), ("no z", noZ)] { print("\(n.padding(toLength: 28, withPad: " ", startingAt: 0)) \(String(format: "%.6f", o.triangles[0].brightness)) \(o.triangles[0].reason.rawValue)   order \(o.drawOrder)") }
print("rising z by role index: order \(ord.drawOrder)")
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
exit(Int32(failures))
