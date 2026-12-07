// main.swift - in2-10 WireStroker fixtures. Reference values stated per case.
// Tolerance: stamp covers p0..p1 end to end within 1e-9.
import Foundation

var failures = 0
func check(_ name: String, _ cond: Bool, _ detail: String) {
    print("\(cond ? "PASS" : "FAIL") | \(name) | \(detail)")
    if !cond { failures += 1 }
}

typealias P = WireStroker.Point
let g = WireStroker.GlyphMetrics(advanceWidth: 0.26, glyphHeight: 0.70, glyphWidth: 0.10, ascent: 0.80, descent: 0.20)
let tol = 1e-9

func covers(_ seg: WireStroker.Segment, _ st: WireStroker.Stamp) -> Bool {
    // end to end: covered length == segment length; centre at the midpoint;
    // stamp axis aligned with the segment direction.
    let dx = seg.p1.x - seg.p0.x, dy = seg.p1.y - seg.p0.y
    let len = (dx * dx + dy * dy).squareRoot()
    guard abs(WireStroker.coveredLength(st, g) - len) < tol else { return false }
    guard abs(st.translation.x - (seg.p0.x + seg.p1.x) / 2) < tol,
          abs(st.translation.y - (seg.p0.y + seg.p1.y) / 2) < tol else { return false }
    // direction of the stamp's length axis (glyph vertical rotated by rotation):
    let ax = -sin(st.rotation), ay = cos(st.rotation)
    return abs(ax - dx / len) < 1e-9 && abs(ay - dy / len) < 1e-9
}

// Horizontal, vertical, 45 degree, reversed.
let segs: [(String, WireStroker.Segment)] = [
    ("horizontal", .init(p0: P(x: 0, y: 0), p1: P(x: 3, y: 0), lineWidth: 0.02)),
    ("vertical",   .init(p0: P(x: 0, y: 0), p1: P(x: 0, y: 4), lineWidth: 0.02)),
    ("45 degree",  .init(p0: P(x: 0, y: 0), p1: P(x: 1, y: 1), lineWidth: 0.05)),
    ("reversed",   .init(p0: P(x: 3, y: 2), p1: P(x: 0, y: 0), lineWidth: 0.02)),
]
print("segment     rot(rad)   scaleL     scaleW     tx       ty")
for (name, seg) in segs {
    let st = WireStroker.stamp(seg, g)
    if let st = st {
        print(String(format: "%-11s %+8.4f   %.6f   %.6f   %.3f    %.3f",
                     name, st.rotation, st.scaleLength, st.scaleWidth, st.translation.x, st.translation.y))
    }
    check("\(name) covers end to end", st != nil && covers(seg, st!),
          st == nil ? "stamp nil" : "within \(tol)")
}
// Reference values: horizontal rot -pi/2, scaleL 3/0.70, scaleW 0.02/0.10; vertical rot 0; 45deg rot -pi/4; reversed rot +pi/2... computed, not assumed:
if let h = WireStroker.stamp(segs[0].1, g) {
    check("horizontal references", abs(h.rotation + .pi / 2) < tol && abs(h.scaleLength - 3 / 0.70) < tol && abs(h.scaleWidth - 0.2) < tol,
          "rot -pi/2, scaleL 3/0.70, scaleW 0.2")
}
if let v = WireStroker.stamp(segs[1].1, g) {
    check("vertical references", abs(v.rotation) < tol && abs(v.scaleLength - 4 / 0.70) < tol, "rot 0, scaleL 4/0.70")
}
if let d = WireStroker.stamp(segs[2].1, g) {
    check("45 degree references", abs(d.rotation + .pi / 4) < tol, "rot -pi/4")
}

// nil cases.
check("zero-length nil", WireStroker.stamp(.init(p0: P(x: 1, y: 1), p1: P(x: 1, y: 1), lineWidth: 0.02), g) == nil, "p0 == p1")
check("non-finite nil", WireStroker.stamp(.init(p0: P(x: 0, y: 0), p1: P(x: .nan, y: 0), lineWidth: 0.02), g) == nil, "nan endpoint")
check("zero width nil", WireStroker.stamp(.init(p0: P(x: 0, y: 0), p1: P(x: 1, y: 0), lineWidth: 0), g) == nil, "lineWidth 0")
check("non-positive metric nil", WireStroker.stamp(segs[0].1, .init(advanceWidth: 0.26, glyphHeight: 0, glyphWidth: 0.10, ascent: 0.8, descent: 0.2)) == nil, "glyphHeight 0")

// Axis mapping: endpoints, clamp, monotonic (axis range 100...900, a weight-axis example).
check("axis endpoints", WireStroker.axisValue(weight: 0, axisMin: 100, axisMax: 900) == 100
      && WireStroker.axisValue(weight: 1, axisMin: 100, axisMax: 900) == 900, "w=0 -> 100, w=1 -> 900")
check("axis rest weight", WireStroker.axisValue(weight: 0.2, axisMin: 100, axisMax: 900) == 260, "WireWeight.rest 0.2 -> 260")
check("axis clamped", WireStroker.axisValue(weight: -0.5, axisMin: 100, axisMax: 900) == 100
      && WireStroker.axisValue(weight: 1.5, axisMin: 100, axisMax: 900) == 900, "outside 0...1 clamps")
var mono = true, prev = -Double.infinity
var w = 0.0
while w <= 1.0 {
    let a = WireStroker.axisValue(weight: w, axisMin: 100, axisMax: 900)!
    if a < prev { mono = false }
    prev = a; w += 0.02
}
check("axis monotonic", mono, "non-decreasing over w 0...1 step 0.02")
check("axis non-finite nil", WireStroker.axisValue(weight: .nan, axisMin: 100, axisMax: 900) == nil, "nan weight")

print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
