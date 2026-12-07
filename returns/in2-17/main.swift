import Foundation
typealias W = WireCropVariants
typealias R = WireCropVariants.Rect
var failures = 0
let tol = 1e-6                      // fixtures: hand/reference values are good to ~1e-12; 1e-6 stated tolerance
func near(_ a: R, _ b: R) -> Bool { abs(a.x - b.x) <= tol && abs(a.y - b.y) <= tol && abs(a.width - b.width) <= tol && abs(a.height - b.height) <= tol }
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
func f(_ r: R) -> String { String(format: "x=%9.4f y=%8.4f w=%9.4f h=%8.4f", r.x, r.y, r.width, r.height) }
let A = 16.0 / 9.0
let r1 = R(x: 0, y: 0, width: 498.4, height: 487.2)
let r2 = R(x: 0, y: 0, width: 1017.6, height: 837.1)
// Reference values: independent exact-fraction derivation (python Fraction, written separately from this Swift).
let ref1: [(Double, R)] = [
    (0,    R(x: 0.0, y: 0, width: 866.1333333333333, height: 487.2)),
    (0.25, R(x: 0.0, y: 0, width: 866.1333333333333, height: 487.2)),
    (0.3,  R(x: -10.64, y: 0, width: 866.1333333333333, height: 487.2)),
    (0.5,  R(x: -183.86666666666667, y: 0, width: 866.1333333333333, height: 487.2)),
    (0.65, R(x: -313.7866666666667, y: 0, width: 866.1333333333333, height: 487.2)),
    (0.75, R(x: -367.73333333333335, y: 0, width: 866.1333333333333, height: 487.2)),
    (1,    R(x: -367.73333333333335, y: 0, width: 866.1333333333333, height: 487.2)),
]
let ref2: [(Double, R)] = [
    (0,    R(x: 0.0, y: 0, width: 1488.1777777777777, height: 837.1)),
    (0.3,  R(x: 0.0, y: 0, width: 1488.1777777777777, height: 837.1)),
    (0.5,  R(x: -235.2888888888889, y: 0, width: 1488.1777777777777, height: 837.1)),
    (0.65, R(x: -458.5155555555556, y: 0, width: 1488.1777777777777, height: 837.1)),
    (0.75, R(x: -470.5777777777778, y: 0, width: 1488.1777777777777, height: 837.1)),
    (1,    R(x: -470.5777777777778, y: 0, width: 1488.1777777777777, height: 837.1)),
]
// centre-cover fixtures (same values as the tracked cx=0.5 row)
check(near(W.centreCover(aspect: A, in: r1), ref1[3].1), "centre-cover 498.4x487.2", f(W.centreCover(aspect: A, in: r1)))
check(near(W.centreCover(aspect: A, in: r2), ref2[2].1), "centre-cover 1017.6x837.1", f(W.centreCover(aspect: A, in: r2)))
for (cx, e) in ref1 { let g = W.trackedCover(aspect: A, in: r1, centreX: cx, centreY: 0.5); check(near(g, e), "tracked 498.4x487.2 cx=\(cx)", f(g)) }
for (cx, e) in ref2 { let g = W.trackedCover(aspect: A, in: r2, centreX: cx, centreY: 0.5); check(near(g, e), "tracked 1017.6x837.1 cx=\(cx)", f(g)) }
// identical at the centre, both rects, any cy (the picture is exactly as tall as the window)
for (n, r) in [("498.4x487.2", r1), ("1017.6x837.1", r2)] {
    check(near(W.trackedCover(aspect: A, in: r, centreX: 0.5, centreY: 0.5), W.centreCover(aspect: A, in: r)), "tracked (0.5,0.5) equals centre-cover \(n)")
    for cy in [0.0, 0.2, 1.0] { check(near(W.trackedCover(aspect: A, in: r, centreX: 0.5, centreY: cy), W.centreCover(aspect: A, in: r)), "cy=\(cy) changes nothing \(n) (no vertical overflow)") }
}
// clamp at the frame edges
for (n, r) in [("498.4x487.2", r1), ("1017.6x837.1", r2)] {
    let left = W.trackedCover(aspect: A, in: r, centreX: 0, centreY: 0.5), right = W.trackedCover(aspect: A, in: r, centreX: 1, centreY: 0.5)
    check(abs(left.x - r.x) <= tol, "left edge: picture left = window left \(n)")
    check(abs(right.maxX - r.maxX) <= tol, "right edge: picture right = window right \(n)")
    check(near(W.trackedCover(aspect: A, in: r, centreX: -5, centreY: 0.5), left), "cx -5 clamps to 0 \(n)")
    check(near(W.trackedCover(aspect: A, in: r, centreX: 7, centreY: 0.5), right), "cx 7 clamps to 1 \(n)")
    check(near(W.trackedCover(aspect: A, in: r, centreX: .nan, centreY: 0.5), W.centreCover(aspect: A, in: r)), "cx NaN falls back to centre \(n)")
    let inf = W.trackedCover(aspect: A, in: r, centreX: .infinity, centreY: -.infinity)
    check(near(inf, W.trackedCover(aspect: A, in: r, centreX: 0.5, centreY: 0.5)), "infinite centre falls back to 0.5 on each axis \(n)")
}
// vertical overflow rect (wider than 16:9): reference values from the same independent derivation
let wide = R(x: 0, y: 0, width: 1920, height: 800)
check(near(W.trackedCover(aspect: A, in: wide, centreX: 0.5, centreY: 0), R(x: 0, y: -280, width: 1920, height: 1080)), "wide 1920x800 cy=0: picture top = window top")
check(near(W.trackedCover(aspect: A, in: wide, centreX: 0.5, centreY: 0.5), R(x: 0, y: -140, width: 1920, height: 1080)), "wide 1920x800 cy=0.5 = centre-cover")
check(near(W.trackedCover(aspect: A, in: wide, centreX: 0.5, centreY: 1), R(x: 0, y: 0, width: 1920, height: 1080)), "wide 1920x800 cy=1: picture bottom = window bottom")
check(near(W.trackedCover(aspect: A, in: wide, centreX: 0.5, centreY: 0.25), R(x: 0, y: -280, width: 1920, height: 1080)), "wide 1920x800 cy=0.25 clamps to the top")
check(near(W.trackedCover(aspect: A, in: wide, centreX: 0.5, centreY: 0.5), W.centreCover(aspect: A, in: wide)), "wide: tracked centre equals centre-cover")
// offset rect (non-zero origin)
let off = R(x: 100, y: 50, width: 498.4, height: 487.2)
let go = W.trackedCover(aspect: A, in: off, centreX: 0.3, centreY: 0.5)
check(near(go, R(x: 89.36, y: 50, width: 866.1333333333333, height: 487.2)), "offset rect keeps the window origin (cx=0.3)", f(go))
// invariant sweep: the picture always covers the window, size never changes
var sweepOK = true
for r in [r1, r2, wide, off, R(x: -30, y: 12, width: 300, height: 900)] {
    for i in 0...20 { for j in 0...20 {
        let g = W.trackedCover(aspect: A, in: r, centreX: Double(i) / 20 * 1.4 - 0.2, centreY: Double(j) / 20 * 1.4 - 0.2)
        let c = W.centreCover(aspect: A, in: r)
        if !W.covers(g, r) || abs(g.width - c.width) > 1e-9 || abs(g.height - c.height) > 1e-9 { sweepOK = false }
    } }
}
check(sweepOK, "sweep 5 rects x 441 centres (incl. out of range): picture covers the window, size equals centre-cover")
// degenerate input
check(W.trackedCover(aspect: 0, in: r1, centreX: 0.2, centreY: 0.2) == r1, "aspect 0 returns rect")
check(W.trackedCover(aspect: A, in: R(x: 0, y: 0, width: 0, height: 10), centreX: 0.2, centreY: 0.2) == R(x: 0, y: 0, width: 0, height: 10), "zero width returns rect")
check(W.trackedCover(aspect: .nan, in: r1, centreX: 0.2, centreY: 0.2) == r1, "NaN aspect returns rect")

// printed table: both variants per rect
print("")
print("rect          cx    variant        picture rect (view coords, window = rect)                 shift vs centre-cover")
for (n, r) in [("498.4x487.2", r1), ("1017.6x837.1", r2)] {
    let c = W.centreCover(aspect: A, in: r)
    print("\(n.padding(toLength: 13, withPad: " ", startingAt: 0)) 0.50  centre-cover   \(f(c))   0.0000")
    for cx in [0.0, 0.25, 0.3, 0.5, 0.65, 0.75, 1.0] {
        let t = W.trackedCover(aspect: A, in: r, centreX: cx, centreY: 0.5)
        print("\(n.padding(toLength: 13, withPad: " ", startingAt: 0)) \(String(format: "%.2f", cx))  tracked        \(f(t))   \(String(format: "%9.4f", t.x - c.x))")
    }
}
let c1 = W.centreCover(aspect: A, in: r1), c2 = W.centreCover(aspect: A, in: r2)
print("")
print(String(format: "largest difference: 498.4x487.2 = %.4f pt (cx 0 or 1), 1017.6x837.1 = %.4f pt (cx 0 or 1); the picture overflows the window by %.4f and %.4f pt horizontally; the variants agree at cx 0.5 and on the vertical axis (no vertical overflow at these rects).", abs(W.trackedCover(aspect: A, in: r1, centreX: 0, centreY: 0.5).x - c1.x), abs(W.trackedCover(aspect: A, in: r2, centreX: 0, centreY: 0.5).x - c2.x), c1.width - r1.width, c2.width - r2.width))
print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
exit(Int32(failures))
