// main.swift (in2-41): fixtures for WireDrawList and the printed item table.
import Foundation
typealias P = WireStroker.Point
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
let glyph = WireStroker.GlyphMetrics(advanceWidth: 0.26, glyphHeight: 0.70, glyphWidth: 0.10, ascent: 0.80, descent: 0.20)
let roles = Array(Set(MeshTriangles.edgeNames.flatMap { [$0.0, $0.1] })).sorted()
func ring(_ sign: Double) -> [String: P] { var m: [String: P] = [:]; for (k, r) in roles.enumerated() { let a = sign * 2 * Double.pi * Double(k) / Double(roles.count); m[r] = P(x: 0.5 + 0.4 * cos(a), y: 0.5 + 0.4 * sin(a)) }; return m }
let ccw = ring(1)
func zr(_ f: (Int) -> Double) -> [String: Double] { var z: [String: Double] = [:]; for (k, r) in roles.enumerated() { z[r] = f(k) }; return z }
let fill = WireFrameFill.compute(positions: ccw, z: zr { 0.01 * Double($0) }, shade: TriangleShade())
var lines: [WireGlyphRun.Line] = []
for k in 0..<5 {
    let x0: Double = 0.1 * Double(k)
    let y1: Double = 0.2 + 0.01 * Double(k)
    let w: Double = 0.2 * Double(k + 1)
    lines.append(WireGlyphRun.Line(p0: P(x: x0, y: 0), p1: P(x: x0 + 0.05, y: y1), weight: w, role: k < 3 ? "hand" : "mesh"))
}
let run = WireGlyphRun.run(lines: lines, glyph: glyph)
check(fill.triangles.count == 8 && run.stamps.count == 5, "fixture: 8 triangles, 5 stamps")
// empty
let e0 = WireDrawList.build(fill: nil, positions: [:], run: nil, glyph: glyph)
check(e0.items.isEmpty && e0.triangleInput == 0 && e0.stampInput == 0, "empty: no fill, no run: empty list")
let e1 = WireDrawList.build(fill: WireFrameFill.Output(triangles: [], drawOrder: []), positions: ccw, run: WireGlyphRun.run(lines: [], glyph: glyph), glyph: glyph)
check(e1.items.isEmpty && e1.droppedTriangles == 0 && e1.droppedStamps == 0, "empty: zero triangles, zero stamps: empty list")
// stamps only
let so = WireDrawList.build(fill: nil, positions: [:], run: run, glyph: glyph)
check(so.items.count == 5 && so.items.allSatisfy { $0.kind == .stamp && $0.vertices.count == 4 && $0.indices == [0, 1, 2, 0, 2, 3] && $0.brightness == nil && $0.weight != nil }, "stamps only: 5 items, 4 vertices and 6 indices each")
check(so.items.map { $0.sourceIndex } == [0, 1, 2, 3, 4] && so.items.map { $0.label } == run.stamps.map { $0.role }, "stamps only: run order and roles kept")
let quads = StampQuads.quads(run, glyph: glyph)
var qOK = true
for (k, it) in so.items.enumerated() { if it.vertices != Array(quads.vertices[(4 * k)..<(4 * k + 4)]) { qOK = false } }
check(qOK, "stamps only: vertices equal StampQuads output")
// fill only
let fo = WireDrawList.build(fill: fill, positions: ccw, run: nil, glyph: glyph)
check(fo.items.count == 8 && fo.items.allSatisfy { $0.kind == .meshTriangle && $0.vertices.count == 3 && $0.indices == [0, 1, 2] && $0.weight == nil && $0.brightness != nil }, "fill only: 8 triangle items")
check(fo.items.map { $0.sourceIndex } == fill.drawOrder, "fill only: back to front, the fill's drawOrder", "\(fill.drawOrder)")
check(fo.items.map { $0.brightness! } == fill.drawOrder.map { fill.triangles[$0].brightness }, "fill only: brightness per triangle from the fill")
// both
let both = WireDrawList.build(fill: fill, positions: ccw, run: run, glyph: glyph)
check(both.items.count == 13 && both.items.prefix(8).allSatisfy { $0.kind == .meshTriangle } && both.items.suffix(5).allSatisfy { $0.kind == .stamp }, "both: 8 triangles first, then 5 stamps")
check(Array(both.items.prefix(8)) == fo.items && Array(both.items.suffix(5)) == so.items, "both: equals fill-only followed by stamps-only")
check(both == WireDrawList.build(fill: fill, positions: ccw, run: run, glyph: glyph), "order stable: same input, same list")
// equal depth keeps table order
let flatFill = WireFrameFill.compute(positions: ccw, z: zr { _ in 0 }, shade: TriangleShade())
check(WireDrawList.build(fill: flatFill, positions: ccw, run: nil, glyph: glyph).items.map { $0.sourceIndex } == Array(0..<8), "equal depth: table order kept")
// dropped triangles and stamps
var partial = ccw; partial[fill.triangles[3].roles[0]] = nil
let pf = WireFrameFill.compute(positions: partial, z: zr { 0.01 * Double($0) }, shade: TriangleShade())
let pd = WireDrawList.build(fill: pf, positions: partial, run: nil, glyph: glyph)
let missingCount = pf.triangles.filter { $0.reason == .nonFinite }.count
check(pd.droppedTriangles == missingCount && missingCount > 0 && pd.items.count == 8 - missingCount && pd.triangleInput == 8, "dropped triangles: missing-role triangles dropped and counted, items = input - dropped", "dropped \(pd.droppedTriangles)")
check(pd.items.allSatisfy { $0.vertices.allSatisfy { $0.x.isFinite && $0.y.isFinite } }, "dropped triangles: every kept vertex is finite")
let bad = WireGlyphRun.Entry(stamp: WireStroker.Stamp(translation: P(x: .nan, y: 0), rotation: 0, scaleLength: 1, scaleWidth: 1), role: "x", weight: 1, axis: 500, sourceIndex: 9)
let badRun = WireGlyphRun.Output(stamps: [run.stamps[0], bad, run.stamps[1]], groups: [], removedUnstampable: 0, droppedByCap: 0, inputCount: 3)
let bd = WireDrawList.build(fill: nil, positions: [:], run: badRun, glyph: glyph)
check(bd.droppedStamps == 1 && bd.items.count == 2 && bd.stampInput == 3 && bd.items.map { $0.sourceIndex } == [0, 2], "dropped stamps: non-finite stamp dropped and counted, source indices keep the gap")
// counts add up on every combination
var countsOK = true
for f in [nil, fill, pf] as [WireFrameFill.Output?] { for r in [nil, run, badRun] as [WireGlyphRun.Output?] {
    let o = WireDrawList.build(fill: f, positions: f?.triangles.count == 8 && f == pf ? partial : ccw, run: r, glyph: glyph)
    if o.items.count != (o.triangleInput - o.droppedTriangles) + (o.stampInput - o.droppedStamps) { countsOK = false } } }
check(countsOK, "counts: items = (triangles - dropped) + (stamps - dropped) on all 9 input combinations")
// bad drawOrder falls back to table order
let badOrder = WireFrameFill.Output(triangles: fill.triangles, drawOrder: [0, 0, 1])
check(WireDrawList.build(fill: badOrder, positions: ccw, run: nil, glyph: glyph).items.map { $0.sourceIndex } == Array(0..<8), "a drawOrder that is not a permutation: table order, nothing dropped")
// printed table
print(""); print("idx kind          src label                 brightness/weight  vertices")
for (i, it) in both.items.enumerated() {
    let bw = it.brightness.map { String(format: "b=%.6f", $0) } ?? it.weight.map { String(format: "w=%.6f", $0) } ?? "-"
    let vs = it.vertices.map { String(format: "(%.3f,%.3f)", $0.x, $0.y) }.joined(separator: " ")
    print("\(String(i).padding(toLength: 3, withPad: " ", startingAt: 0)) \(it.kind.rawValue.padding(toLength: 13, withPad: " ", startingAt: 0)) \(String(it.sourceIndex).padding(toLength: 3, withPad: " ", startingAt: 0)) \(it.label.padding(toLength: 21, withPad: " ", startingAt: 0)) \(bw.padding(toLength: 18, withPad: " ", startingAt: 0)) \(vs)")
}
print("items=\(both.items.count) triangles \(both.triangleInput) dropped \(both.droppedTriangles); stamps \(both.stampInput) dropped \(both.droppedStamps)")
print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
exit(Int32(failures))
