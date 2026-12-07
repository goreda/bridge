// main.swift - in2-8 HandDepthStyle fixtures. Reference values stated per case.
import Foundation

var failures = 0
func check(_ name: String, _ cond: Bool, _ detail: String) {
    print("\(cond ? "PASS" : "FAIL") | \(name) | \(detail)")
    if !cond { failures += 1 }
}

let hds = HandDepthStyle()

// 21 joints on a hand-ish layout (picture units), all confident, no z.
func hand(z: Double? = nil) -> [HandPoint] {
    // wrist at origin, fingers spread +x, palm joints along y
    let pts: [(Double, Double)] = [
        (0.00, 0.00), (0.02, 0.02), (0.04, 0.05), (0.05, 0.07), (0.06, 0.09),
        (0.03, 0.04), (0.04, 0.08), (0.05, 0.11), (0.06, 0.14),
        (0.01, 0.045), (0.015, 0.09), (0.02, 0.12), (0.025, 0.15),
        (-0.01, 0.04), (-0.01, 0.08), (-0.01, 0.11), (-0.01, 0.14),
        (-0.03, 0.03), (-0.035, 0.06), (-0.04, 0.08), (-0.045, 0.10),
    ]
    return pts.map { HandPoint(x: $0.0, y: $0.1, z: z, confidence: 0.9) }
}

// 1. Monotonic width and alpha in z (nearer = wider, more opaque).
var prevW = Double.infinity, prevA = Double.infinity, mono = true
var z = -1.0
while z <= 1.0 {
    let s = hds.style(meanZ: z)
    if s.width > prevW || s.alpha > prevA { mono = false }
    prevW = s.width; prevA = s.alpha
    z += 0.05
}
check("monotonic in z", mono, "width and alpha non-increasing as z goes -1..1 (step 0.05)")

// 2. Bounds at extreme z.
let sNear = hds.style(meanZ: -1000), sFar = hds.style(meanZ: 1000)
check("extreme z clamped", sNear.width == hds.nearWidth && sNear.alpha == hds.nearAlpha
      && sFar.width == hds.farWidth && sFar.alpha == hds.farAlpha,
      "z=-1000 -> w \(sNear.width) a \(sNear.alpha); z=1000 -> w \(sFar.width) a \(sFar.alpha)")

// 3. Missing joint breaks the chain like today: drop indexPIP (6).
var broken = hand(); broken[6] = HandPoint(x: 0.04, y: 0.08, z: nil, confidence: 0.1)
let bonesBroken = hds.bones(joints: broken)
let indexBones = bonesBroken.filter { [5, 6, 7, 8].contains($0.from) && [5, 6, 7, 8].contains($0.to) }
// Expect the index chain to yield only bone 7-8 (run breaks at 6);
// palm-outline bones 1-5 and 5-9 still exist and are filtered out here.
check("missing joint breaks chain", indexBones.count == 1 && indexBones[0].from == 7 && indexBones[0].to == 8,
      "index chain bones: \(indexBones.map { "\($0.from)-\($0.to)" })")

// 4. z-less input equals today's flat style exactly.
let flat = hds.bones(joints: hand())
let allFlat = flat.allSatisfy { $0.style.width == HandDepthStyle.flatWidth && $0.style.alpha == HandDepthStyle.flatAlpha }
// Today's full hand: chains give 4+3+3+3+3+6 = 22 bones.
check("z-less equals flat style", allFlat && flat.count == 22,
      "\(flat.count) bones, every width == \(HandDepthStyle.flatWidth), alpha == \(HandDepthStyle.flatAlpha)")

// 5. Palm polygon: no repeated index, closed, consistent winding.
let palm = hds.palmPolygon(joints: hand())
let palmOK = palm != nil && Set(palm!).count == palm!.count && palm!.count == 6
check("palm polygon closed, unique", palmOK, "palm indices: \(palm ?? [])")
// winding: signed area of returned polygon is non-negative (CCW convention).
if let palm = palm {
    let j = hand(); var area = 0.0
    for i in 0..<palm.count {
        let p = j[palm[i]], q = j[palm[(i + 1) % palm.count]]
        area += p.x * q.y - q.x * p.y
    }
    check("palm winding consistent", area >= 0, "signed area \(area) (CCW >= 0)")
    // reversed input layout (mirrored x) still returns the same winding convention.
    let mirrored = hand().map { HandPoint(x: -$0.x, y: $0.y, z: $0.z, confidence: $0.confidence) }
    let palm2 = hds.palmPolygon(joints: mirrored)!
    var area2 = 0.0
    for i in 0..<palm2.count {
        let p = mirrored[palm2[i]], q = mirrored[palm2[(i + 1) % palm2.count]]
        area2 += p.x * q.y - q.x * p.y
    }
    check("mirrored winding consistent", area2 >= 0, "signed area \(area2) (CCW >= 0)")
}
// missing palm joint -> nil (broken like today).
var noPalm = hand(); noPalm[9] = HandPoint(x: 0, y: 0, z: nil, confidence: 0.0)
check("missing palm joint -> nil", hds.palmPolygon(joints: noPalm) == nil, "middleMCP below confidence")

// 6. Printed width/alpha table for z = -1, 0, 1.
print("z     width      alpha")
for zz in [-1.0, 0.0, 1.0] {
    let s = hds.style(meanZ: zz)
    print(String(format: "%+.0f   %.7f  %.3f", zz, s.width, s.alpha))
}
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
