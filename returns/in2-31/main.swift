import Foundation
typealias Q = StampQuads
typealias P = WireStroker.Point
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
let glyph = WireStroker.GlyphMetrics(advanceWidth: 0.26, glyphHeight: 0.70, glyphWidth: 0.10, ascent: 0.80, descent: 0.20)
func stamp(_ a: P, _ b: P, w: Double) -> WireStroker.Stamp { WireStroker.stamp(.init(p0: a, p1: b, lineWidth: w), glyph)! }
func near(_ a: Q.Vec2, _ x: Double, _ y: Double) -> Bool { abs(a.x - x) < 1e-9 && abs(a.y - y) < 1e-9 }
func mid(_ a: Q.Vec2, _ b: Q.Vec2) -> Q.Vec2 { .init(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2) }
func dist(_ a: Q.Vec2, _ b: Q.Vec2) -> Double { ((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot() }
var table: [(String, [Q.Vec2])] = []
let cases: [(String, P, P)] = [("horizontal", P(x: 0, y: 0), P(x: 1, y: 0)), ("vertical", P(x: 0.5, y: 0), P(x: 0.5, y: 2)), ("45 degrees", P(x: 0, y: 0), P(x: 1, y: 1)), ("reversed horizontal", P(x: 1, y: 0), P(x: 0, y: 0)), ("reversed 45", P(x: 3, y: 3), P(x: 1, y: 1)), ("down-left offset", P(x: -2, y: 5), P(x: -4, y: 4))]
for (n, a, b) in cases {
    let o = Q.quads([stamp(a, b, w: 0.1)], glyph: glyph)
    table.append((n, o.vertices))
    check(o.vertices.count == 4 && o.indices == [0, 1, 2, 0, 2, 3] && o.dropped == 0, "\(n): 4 vertices, indices 0 1 2 0 2 3")
    check(near(mid(o.vertices[0], o.vertices[1]), a.x, a.y) && near(mid(o.vertices[2], o.vertices[3]), b.x, b.y), "\(n): corners within 1e-9 of the stroke ends", "p0 end \(a.x),\(a.y) p1 end \(b.x),\(b.y)")
    let len = ((b.x - a.x) * (b.x - a.x) + (b.y - a.y) * (b.y - a.y)).squareRoot()
    check(abs(dist(o.vertices[0], o.vertices[1]) - 0.1) < 1e-9 && abs(dist(o.vertices[3], o.vertices[0]) - len) < 1e-9, "\(n): width 0.1 and length equal the segment")
}
// explicit horizontal values
let h = Q.quads([stamp(P(x: 0, y: 0), P(x: 1, y: 0), w: 0.1)], glyph: glyph).vertices
let wantX: [Double] = [0, 0, 1, 1], wantY: [Double] = [0.05, -0.05, -0.05, 0.05]
var hOK = true
for i in 0..<4 { if abs(h[i].x - wantX[i]) > 1e-9 || abs(h[i].y - wantY[i]) > 1e-9 { hOK = false } }
check(hOK, "horizontal p0 to p1: v0 (0,0.05) v1 (0,-0.05) v2 (1,-0.05) v3 (1,0.05)")
// consistent winding across all cases (same sign of area), reversed stamps included
func area(_ v: [Q.Vec2]) -> Double { var s = 0.0; for i in 0..<4 { let a = v[i], b = v[(i + 1) % 4]; s += a.x * b.y - b.x * a.y }; return s / 2 }
var signs = Set<Bool>(); var rectOK = true
for (_, v) in table { let ar = area(v); signs.insert(ar > 0); let w = dist(v[0], v[1]); let l = dist(v[1], v[2]); if abs(abs(ar) - w * l) > 1e-9 { rectOK = false } }
check(signs.count == 1, "all quads have the same winding, reversed stamps included")
check(rectOK, "each quad is a rectangle (area = width x length)")
// empty
let e = Q.quads([], glyph: glyph); check(e.vertices.isEmpty && e.indices.isEmpty && e.dropped == 0 && e.sourceIndex.isEmpty, "empty list")
// 256 stamps
let many = (0..<256).map { i in stamp(P(x: Double(i), y: 0), P(x: Double(i), y: 1 + Double(i % 5)), w: 0.05) }
let m = Q.quads(many, glyph: glyph)
check(m.vertices.count == 1024 && m.indices.count == 1536 && m.dropped == 0, "256 stamps: 1024 vertices, 1536 indices")
check(m.indices.max() == 1023 && m.indices.allSatisfy { $0 < 1024 } && m.sourceIndex == Array(0..<256), "indices stay inside the vertex list, stamp order kept")
var ownOK = true
for k in 0..<256 {
    let base = UInt32(4 * k)
    let exp: [UInt32] = [base, base + 1, base + 2, base, base + 2, base + 3]
    let got: [UInt32] = Array(m.indices[(6 * k)..<(6 * k + 6)])
    if got != exp { ownOK = false }
}
check(ownOK, "every quad uses its own 4 vertices")
// non-finite dropped and counted
let good = stamp(P(x: 0, y: 0), P(x: 1, y: 0), w: 0.1)
let nan1 = WireStroker.Stamp(translation: P(x: .nan, y: 0), rotation: 0, scaleLength: 1, scaleWidth: 1)
let nan2 = WireStroker.Stamp(translation: P(x: 0, y: 0), rotation: .infinity, scaleLength: 1, scaleWidth: 1)
let zeroS = WireStroker.Stamp(translation: P(x: 0, y: 0), rotation: 0, scaleLength: 0, scaleWidth: 1)
let negS = WireStroker.Stamp(translation: P(x: 0, y: 0), rotation: 0, scaleLength: 1, scaleWidth: -1)
let huge = WireStroker.Stamp(translation: P(x: 0, y: .greatestFiniteMagnitude), rotation: 0, scaleLength: .greatestFiniteMagnitude, scaleWidth: 1)
let mixed = Q.quads([good, nan1, good, nan2, zeroS, negS, huge, good], glyph: glyph)
check(mixed.dropped == 5 && mixed.vertices.count == 12 && mixed.indices.count == 18 && mixed.sourceIndex == [0, 2, 7], "non-finite, zero, negative and overflowing stamps dropped and counted (5), kept stamps numbered densely", "kept \(mixed.sourceIndex)")
check(mixed.indices.max() == 11 && mixed.vertices.allSatisfy { $0.x.isFinite && $0.y.isFinite }, "no index points at a dropped quad, all vertices finite")
let badGlyph = Q.quads([good], glyph: .init(advanceWidth: 1, glyphHeight: 0, glyphWidth: 0.1, ascent: 1, descent: 0))
check(badGlyph.vertices.isEmpty && badGlyph.dropped == 1, "unusable glyph metrics: all dropped and counted")
// from a WireGlyphRun result, cap and order untouched
let weights: [Double] = [0.9, 0.1, 0.5, 0.1, 0.7, 0.3, 0.1, 0.8, 0.6, 0.2]
var lines: [WireGlyphRun.Line] = []
for i in 0..<10 {
    let y = Double(i)
    lines.append(WireGlyphRun.Line(p0: P(x: 0, y: y), p1: P(x: 1, y: y), weight: weights[i], role: i % 2 == 0 ? "a" : "b"))
}
let run = WireGlyphRun.run(lines: lines, glyph: glyph, config: WireGlyphRun.Config(maxStamps: 6))
let fromRun = Q.quads(run, glyph: glyph)
check(fromRun.vertices.count == 24 && fromRun.sourceIndex == [0, 1, 2, 3, 4, 5] && run.droppedByCap == 4 && fromRun.dropped == 0, "from a capped WireGlyphRun (cap 6): 6 quads in the run's order, the cap is not redone here")
var onLine = true
for k in 0..<6 {
    let y = lines[run.stamps[k].sourceIndex].p0.y
    if !(near(mid(fromRun.vertices[4 * k], fromRun.vertices[4 * k + 1]), 0, y) && near(mid(fromRun.vertices[4 * k + 2], fromRun.vertices[4 * k + 3]), 1, y)) { onLine = false }
}
check(onLine, "each run stamp's quad sits on its own line, in the run's order")
print(""); print("vertex table (3 stamps, width 0.1)")
print("stamp                 v0                  v1                  v2                  v3")
for (n, v) in table.prefix(3) { print("\(n.padding(toLength: 21, withPad: " ", startingAt: 0)) " + v.map { String(format: "(%8.4f,%8.4f)", $0.x, $0.y) }.joined(separator: " ")) }
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
