import Foundation
typealias P = TriangleShade.Point
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
let tol = 1e-12
let ts = TriangleShade()
var table: [(String, TriangleShade.Result)] = []
func run(_ n: String, _ s: TriangleShade, _ a: P, _ b: P, _ c: P) -> TriangleShade.Result { let r = s.shade(a, b, c); table.append((n, r)); return r }
let o = P(0,0,0), ex = P(1,0,0), ey = P(0,1,0)
let flat = run("flat, facing the light", ts, o, ex, ey)
check(abs(flat.brightness - 1) < tol && flat.reason == .lit, "flat triangle facing the light = 1.0")
let tilt = run("tilted 45 deg", ts, o, ex, P(0,1,1))
check(abs(tilt.brightness - 0.5.squareRoot() * 1) < 1e-12 && tilt.reason == .lit, "tilted 45 degrees = 1/sqrt(2)", "\(tilt.brightness)")
let back = run("back-facing (winding swapped)", ts, o, ey, ex)
check(back.brightness == 0 && back.reason == .backFacing, "back-facing = 0, reason back-facing")
let tilt2 = run("tilted 60 deg", ts, o, ex, P(0, 1, 3.0.squareRoot()))
check(abs(tilt2.brightness - 0.5) < 1e-12, "tilted 60 degrees from the light = 0.5", "\(tilt2.brightness)")
let side = run("light from the side", TriangleShade(light: .init(x: 1, y: 0, z: 0)), o, ex, ey)
check(side.brightness == 0 && side.reason == .unlit, "flat triangle, light edge-on = 0, front-facing unlit")
let unitLight = run("non-unit light (0,0,5)", TriangleShade(light: .init(x: 0, y: 0, z: 5)), o, ex, ey)
check(abs(unitLight.brightness - 1) < tol, "light is normalised: (0,0,5) = 1.0")
let scale = run("large triangle (x1000)", ts, o, P(1000,0,0), P(0,1000,0))
check(abs(scale.brightness - 1) < tol, "scale does not change brightness")
let miss = run("missing z (one vertex)", ts, o, ex, P(0,1))
check(miss.brightness == 1.0 && miss.reason == .missingZ, "missing z on any vertex = constant 1.0 (PROPOSAL)")
let miss3 = run("missing z (all)", ts, P(0,0), P(1,0), P(0,1))
check(miss3.brightness == 1.0 && miss3.reason == .missingZ, "no z at all = constant 1.0")
let missCustom = TriangleShade(missingZValue: 0.6).shade(P(0,0), P(1,0), P(0,1))
check(missCustom.brightness == 0.6, "missing-z constant is a parameter")
let missBig = TriangleShade(missingZValue: 7).shade(P(0,0), P(1,0), P(0,1))
check(missBig.brightness == 1, "constant is clamped to 0...1")
let deg = run("degenerate (collinear)", ts, o, P(1,1,1), P(2,2,2))
check(deg.brightness == 0 && deg.reason == .degenerate, "collinear = fallback 0.0, degenerate")
let deg2 = run("degenerate (same point)", ts, o, o, o)
check(deg2.reason == .degenerate, "three equal points = degenerate")
let nan = run("non-finite x", ts, P(.nan,0,0), ex, ey)
check(nan.brightness == 0 && nan.reason == .nonFinite, "NaN x = fallback 0.0, non-finite")
let inf = run("non-finite z", ts, o, ex, P(0,1,.infinity))
check(inf.reason == .nonFinite, "infinite z = non-finite")
let nanNoZ = run("non-finite x, z missing", ts, P(.nan,0), ex, ey)
check(nanNoZ.reason == .nonFinite, "non-finite xy beats missing z")
let zl = run("zero light", TriangleShade(light: .init(x: 0, y: 0, z: 0)), o, ex, ey)
check(zl.reason == .badLight && zl.brightness == 0, "zero light = fallback, bad light")
let nl = TriangleShade(light: .init(x: .nan, y: 0, z: 1)).shade(o, ex, ey)
check(nl.reason == .badLight, "NaN light = bad light")
let fb = TriangleShade(fallbackValue: .nan).shade(o, o, o)
check(fb.brightness == 0 && !fb.brightness.isNaN, "NaN fallback never leaks: 0")
// sweep: random-ish triangles, brightness always in 0...1 and finite
var bad = 0; var seed: UInt64 = 12345
func rnd() -> Double { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Double(seed >> 11) / Double(1 << 53) * 4 - 2 }
for _ in 0..<5000 { let r = ts.shade(P(rnd(), rnd(), rnd()), P(rnd(), rnd(), rnd()), P(rnd(), rnd(), rnd())); if !(r.brightness >= 0 && r.brightness <= 1) { bad += 1 } }
check(bad == 0, "5000 random triangles: brightness always finite in 0...1")
// draw order
check(TriangleShade.drawOrder(meanZ: [0.5, 0.1, 0.9, 0.3]) == [1, 3, 0, 2], "order: ascending mean z (back to front)")
check(TriangleShade.drawOrder(meanZ: [1, 1, 1, 1]) == [0, 1, 2, 3], "equal z keeps input order (stable)")
check(TriangleShade.drawOrder(meanZ: [2, 1, 2, 1, 2]) == [1, 3, 0, 2, 4], "ties inside groups keep input order")
check(TriangleShade.drawOrder(meanZ: [0.5, nil, 0.1, .nan, 0.9]) == [1, 3, 2, 0, 4], "no depth (nil or NaN) goes first in input order")
check(TriangleShade.drawOrder(meanZ: []) == [], "empty input")
// the 8 triangles of the mesh table
let tris = MeshTriangles.triangles
check(tris.count == 8, "mesh table has 8 triangles", "\(tris.count)")
let roles = Array(Set(tris.flatMap { $0.roles })).sorted()
var zOf: [String: Double] = [:]; for (i, r) in roles.enumerated() { zOf[r] = Double(i) / Double(roles.count) }
let pts = tris.map { t in t.roles.map { P(0, 0, zOf[$0]!) } }
let mz = pts.map { TriangleShade.meanZ($0[0], $0[1], $0[2]) }
let order = TriangleShade.drawOrder(meanZ: mz)
check(Set(order) == Set(0..<8) && order.count == 8, "mesh order is a permutation of 0..<8", "\(order)")
check(zip(order, order.dropFirst()).allSatisfy { mz[$0]! <= mz[$1]! }, "mesh order is non-decreasing in mean z")
let flatZ = tris.map { _ in P(0, 0, 0.25) }
check(TriangleShade.drawOrder(meanZ: tris.map { _ in TriangleShade.meanZ(flatZ[0], flatZ[0], flatZ[0]) }) == Array(0..<8), "mesh with equal z: order is the table order 0..7")
check(TriangleShade.meanZ(P(0,0,1), P(0,0,2), P(0,0,6)) == 3 && TriangleShade.meanZ(P(0,0,1), P(0,0), P(0,0,6)) == nil, "meanZ, and nil when a z is missing")
print("")
print("case                                 brightness  reason")
for (n, r) in table { print("\(n.padding(toLength: 36, withPad: " ", startingAt: 0)) \(String(format: "%.6f", r.brightness))    \(r.reason.rawValue)") }
print("mesh order (8 triangles, z rising with role index): \(order)")
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
