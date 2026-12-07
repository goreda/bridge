import Foundation
typealias G = WireGlyphRun
typealias P = WireStroker.Point
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
let glyph = WireStroker.GlyphMetrics(advanceWidth: 0.26, glyphHeight: 0.70, glyphWidth: 0.10, ascent: 0.80, descent: 0.20)
var table: [(String, Int, Int, Int, Int)] = []   // case, input, stamps, removed, capped
func rec(_ n: String, _ o: G.Output) { table.append((n, o.inputCount, o.stamps.count, o.removedUnstampable, o.droppedByCap)) }
func L(_ x0: Double, _ y0: Double, _ x1: Double, _ y1: Double, _ w: Double = 0.5, _ r: String = "a") -> G.Line { .init(p0: P(x: x0, y: y0), p1: P(x: x1, y: y1), weight: w, role: r) }
// 69-edge mesh frame: synthetic position per role on a circle, role group = letters of the first role
let roles = Array(Set(MeshTriangles.edgeNames.flatMap { [$0.0, $0.1] })).sorted()
var pos: [String: P] = [:]
for (i, r) in roles.enumerated() { let a = 2 * Double.pi * Double(i) / Double(roles.count); pos[r] = P(x: 0.5 + 0.4 * cos(a), y: 0.5 + 0.4 * sin(a)) }
func group(_ r: String) -> String { String(r.prefix { $0.isLetter }) }
let meshLines = MeshTriangles.edgeNames.map { e in G.Line(p0: pos[e.0]!, p1: pos[e.1]!, weight: 0.5, role: "mesh-" + group(e.0)) }
check(meshLines.count == 69, "mesh table has 69 edges", "\(meshLines.count)")
let mesh = G.run(lines: meshLines, glyph: glyph); rec("69-edge mesh frame", mesh)
check(mesh.stamps.count == 69 && mesh.removedUnstampable == 0 && mesh.droppedByCap == 0, "mesh: 69 stamps, none removed, none capped")
check(mesh.stamps.map { $0.sourceIndex } == Array(0..<69), "mesh: stamps in input order")
check(mesh.groups.flatMap { $0.indices }.sorted() == Array(0..<69) && Set(mesh.groups.map { $0.role }).count == mesh.groups.count, "mesh: every stamp in exactly one role group, roles unique", "\(mesh.groups.count) groups")
check(mesh.groups.allSatisfy { g in g.indices == g.indices.sorted() && g.indices.allSatisfy { mesh.stamps[$0].role == g.role } }, "mesh: groups hold their own role in input order")
check(mesh.groups.map { $0.role } == mesh.stamps.reduce(into: [String]()) { if !$0.contains($1.role) { $0.append($1.role) } }, "mesh: role order is first appearance")
check(mesh.stamps.allSatisfy { abs($0.axis - 500) < 1e-9 }, "mesh: weight 0.5 gives axis 500 on 100...900")
// every stamp equals WireStroker's own stamp for that segment
let direct = zip(meshLines, mesh.stamps).allSatisfy { l, e in WireStroker.stamp(.init(p0: l.p0, p1: l.p1, lineWidth: 0.01), glyph) == e.stamp }
check(direct, "mesh: each stamp equals WireStroker.stamp for its segment")
// hand 21 joints
let pts: [(Double,Double)] = [(0,0),(0.02,0.02),(0.04,0.05),(0.05,0.07),(0.06,0.09),(0.03,0.04),(0.04,0.08),(0.05,0.11),(0.06,0.14),(0.01,0.045),(0.015,0.09),(0.02,0.12),(0.025,0.15),(-0.01,0.04),(-0.01,0.08),(-0.01,0.11),(-0.01,0.14),(-0.03,0.03),(-0.035,0.06),(-0.04,0.08),(-0.045,0.10)]
let joints = pts.enumerated().map { HandPoint(x: $0.element.0, y: $0.element.1, z: Double($0.offset) / 20, confidence: 0.9) }
let bones = HandDepthStyle().bones(joints: joints)
let handLines = bones.map { b in G.Line(p0: P(x: joints[b.from].x, y: joints[b.from].y), p1: P(x: joints[b.to].x, y: joints[b.to].y), weight: b.style.alpha, role: "hand", lineWidth: b.style.width) }
let hand = G.run(lines: handLines, glyph: glyph); rec("hand 21-joint frame", hand)
check(hand.stamps.count == handLines.count && handLines.count == 22 && hand.groups.count == 1, "hand: 22 bones give 22 stamps in one group", "\(handLines.count)")
check(hand.stamps.allSatisfy { $0.axis >= 100 && $0.axis <= 900 } && zip(handLines, hand.stamps).allSatisfy { abs($1.weight - $0.weight) < 1e-12 }, "hand: weight from bone alpha, axis in range")
// mixed weights
let mixed = G.run(lines: [L(0,0,1,0,0.0,"x"), L(0,0,0,1,1.0,"y"), L(0,0,1,1,0.25,"x"), L(0,0,2,2,2.0,"y"), L(0,0,2,0,-3,"z")], glyph: glyph); rec("mixed weights", mixed)
check(mixed.stamps.map { $0.axis } == [100, 900, 300, 900, 100], "mixed: axis 100, 900, 300; weights above 1 and below 0 clamp")
check(mixed.stamps.map { $0.weight } == [0, 1, 0.25, 1, 0], "mixed: stored weights clamped")
check(mixed.groups == [G.Group(role: "x", indices: [0, 2]), G.Group(role: "y", indices: [1, 3]), G.Group(role: "z", indices: [4])], "mixed: groups x [0,2], y [1,3], z [4]")
// cap hit
var capLines: [G.Line] = []
for i in 0..<10 { capLines.append(L(0, 0, 1, Double(i) / 10 + 0.1, [0.9, 0.1, 0.5, 0.1, 0.7, 0.3, 0.1, 0.8, 0.6, 0.2][i], "c")) }
let cap = G.run(lines: capLines, glyph: glyph, config: G.Config(maxStamps: 6)); rec("cap hit (10 lines, cap 6)", cap)
check(cap.stamps.count == 6 && cap.droppedByCap == 4 && cap.removedUnstampable == 0, "cap: 6 kept, 4 dropped")
check(cap.stamps.map { $0.sourceIndex } == [0, 2, 4, 5, 7, 8], "cap: lowest weights dropped first (0.1 x3, then 0.2), survivors keep input order", "\(cap.stamps.map { $0.sourceIndex })")
let tie = G.run(lines: (0..<5).map { _ in L(0, 0, 1, 0, 0.4, "t") }, glyph: glyph, config: G.Config(maxStamps: 3))
check(tie.stamps.map { $0.sourceIndex } == [0, 1, 2] && tie.droppedByCap == 2, "cap: equal weights keep the earlier lines", "\(tie.stamps.map { $0.sourceIndex })")
check(G.run(lines: capLines, glyph: glyph, config: G.Config(maxStamps: 0)).stamps.isEmpty && G.run(lines: capLines, glyph: glyph, config: G.Config(maxStamps: -4)).droppedByCap == 10, "cap 0 and negative cap drop everything, counted")
check(G.run(lines: capLines, glyph: glyph, config: G.Config(maxStamps: 10)).droppedByCap == 0, "cap equal to the count drops nothing")
check(G.run(lines: meshLines + handLines, glyph: glyph).stamps.count == 91, "mesh plus hand = 91 stamps, under the proposed cap 256")
// zero-length and non-finite
let bad = G.run(lines: [L(0,0,1,0,0.5,"g"), L(2,2,2,2,0.5,"z"), L(.nan,0,1,1,0.5,"n"), L(0,0,1,1,.nan,"w"), L(0,0,.infinity,1,0.5,"i"), L(0,0,0,1,0.5,"g")], glyph: glyph); rec("zero-length and non-finite", bad)
check(bad.stamps.count == 2 && bad.removedUnstampable == 4 && bad.inputCount == 6, "bad: 2 kept, 4 removed and counted (zero-length, NaN point, NaN weight, infinite point)")
check(bad.stamps.map { $0.sourceIndex } == [0, 5] && bad.groups == [G.Group(role: "g", indices: [0, 1])], "bad: survivors keep their source index and group")
let badGlyph = G.run(lines: [L(0,0,1,0)], glyph: .init(advanceWidth: 0.26, glyphHeight: 0, glyphWidth: 0.1, ascent: 0.8, descent: 0.2)); rec("bad glyph metrics", badGlyph)
check(badGlyph.stamps.isEmpty && badGlyph.removedUnstampable == 1, "bad glyph metrics: all removed and counted")
let zeroWidth = G.run(lines: [G.Line(p0: P(x: 0, y: 0), p1: P(x: 1, y: 0), weight: 0.5, role: "w", lineWidth: 0)], glyph: glyph)
check(zeroWidth.removedUnstampable == 1, "zero line width removed and counted")
let none = G.run(lines: [], glyph: glyph); rec("empty input", none)
check(none.stamps.isEmpty && none.groups.isEmpty && none.removedUnstampable == 0 && none.droppedByCap == 0, "empty input")
// stability: same input, same output, repeated; input order is the only order
let a1 = G.run(lines: meshLines + handLines, glyph: glyph, config: G.Config(maxStamps: 40)), a2 = G.run(lines: meshLines + handLines, glyph: glyph, config: G.Config(maxStamps: 40))
check(a1 == a2 && a1.stamps.map { $0.sourceIndex } == a1.stamps.map { $0.sourceIndex }.sorted(), "order stable: two runs equal, source indices ascending")
check(a1.stamps.count + a1.droppedByCap + a1.removedUnstampable == a1.inputCount, "counts add up: stamps + capped + removed = input")
// custom axis range and width
let cfg = G.run(lines: [L(0,0,1,0,0.5)], glyph: glyph, config: G.Config(maxStamps: 5, axisMin: 0, axisMax: 1000, defaultLineWidth: 0.05))
check(cfg.stamps[0].axis == 500 && abs(cfg.stamps[0].stamp.scaleWidth - 0.5) < 1e-12, "axis range and default line width are parameters")
print(""); print("case                         input stamps removed capped")
for (n, i, s, r, c) in table { print("\(n.padding(toLength: 28, withPad: " ", startingAt: 0)) \(String(i).padding(toLength: 5, withPad: " ", startingAt: 0)) \(String(s).padding(toLength: 6, withPad: " ", startingAt: 0)) \(String(r).padding(toLength: 7, withPad: " ", startingAt: 0)) \(c)") }
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
