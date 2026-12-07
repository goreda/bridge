// main.swift - in2-11 fit/cover fixtures. Expected rectangles computed by hand
// (stated per case); each fixture carries its tolerance.
import Foundation

typealias R = WireFitFixtures.Rect
let A = 16.0 / 9.0   // the film aspect
var failures = 0
func check(_ name: String, _ cond: Bool, _ detail: String) {
    print("\(cond ? "PASS" : "FAIL") | \(name) | \(detail)")
    if !cond { failures += 1 }
}
func near(_ a: R, _ b: R, _ eps: Double) -> Bool {
    func eq(_ x: Double, _ y: Double) -> Bool {
        (x.isNaN && y.isNaN) || abs(x - y) <= eps
    }
    return eq(a.x, b.x) && eq(a.y, b.y) && eq(a.width, b.width) && eq(a.height, b.height)
}

// Hand-computed expectations:
// 498.4x487.2: fit height = 498.4*9/16 = 280.35, y = (487.2-280.35)/2 = 103.425.
//              cover width = 487.2*16/9 = 866.13333, x = 249.2-433.06667 = -183.86667.
// 1017.6x837.1: fit height = 1017.6*9/16 = 572.4, y = 132.35.
//               cover width = 837.1*16/9 = 1488.17778, x = 508.8-744.08889 = -235.28889.
let fixtures: [WireFitFixtures.Fixture] = [
    .init(name: "film chrome 498.4x487.2 (owner log)",
          rect: R(x: 0, y: 0, width: 498.4, height: 487.2), aspect: A,
          expectedFit: R(x: 0, y: 103.425, width: 498.4, height: 280.35),
          expectedCover: R(x: -183.8666666667, y: 0, width: 866.1333333333, height: 487.2),
          tolerance: 1e-6),
    .init(name: "film chrome 1017.6x837.1 (owner log)",
          rect: R(x: 0, y: 0, width: 1017.6, height: 837.1), aspect: A,
          expectedFit: R(x: 0, y: 132.35, width: 1017.6, height: 572.4),
          expectedCover: R(x: -235.2888888889, y: 0, width: 1488.1777777778, height: 837.1),
          tolerance: 1e-6),
    .init(name: "16:9 rect 1920x1080",
          rect: R(x: 10, y: 20, width: 1920, height: 1080), aspect: A,
          expectedFit: R(x: 10, y: 20, width: 1920, height: 1080),
          expectedCover: R(x: 10, y: 20, width: 1920, height: 1080),
          tolerance: 1e-9),
    .init(name: "tall extreme 100x10000",
          rect: R(x: 0, y: 0, width: 100, height: 10000), aspect: A,
          expectedFit: R(x: 0, y: 4971.875, width: 100, height: 56.25),
          expectedCover: R(x: -8838.8888888889, y: 0, width: 17777.7777777778, height: 10000),
          tolerance: 1e-6),
    .init(name: "wide extreme 10000x100",
          rect: R(x: 0, y: 0, width: 10000, height: 100), aspect: A,
          expectedFit: R(x: 4911.1111111111, y: 0, width: 177.7777777778, height: 100),
          expectedCover: R(x: 0, y: -2762.5, width: 10000, height: 5625),
          tolerance: 1e-6),
]
// Degenerate inputs return the rect unchanged (the guard).
let degenerate: [(String, R, Double)] = [
    ("zero width", R(x: 5, y: 5, width: 0, height: 100), A),
    ("negative height", R(x: 0, y: 0, width: 100, height: -5), A),
    ("non-finite size", R(x: 0, y: 0, width: .nan, height: 100), A),
    ("non-finite aspect", R(x: 0, y: 0, width: 100, height: 100), .nan),
    ("zero aspect", R(x: 0, y: 0, width: 100, height: 100), 0),
]

print("rect                   aspect  fit                              cover")
var coverAlwaysContains = true
var centreAlwaysHeld = true
for f in fixtures + degenerate.map({ WireFitFixtures.Fixture(name: $0.0, rect: $0.1, aspect: $0.2, expectedFit: $0.1, expectedCover: $0.1, tolerance: 1e-12) }) {
    let fit = WireFitFixtures.fit(aspect: f.aspect, in: f.rect)
    let cov = WireFitFixtures.cover(aspect: f.aspect, in: f.rect)
    print("\(f.rect.width)x\(f.rect.height) a=\(f.aspect) | fit \(fit.width)x\(fit.height)@(\(fit.x),\(fit.y)) | cover \(cov.width)x\(cov.height)@(\(cov.x),\(cov.y))")
    let degenerateCase = !(f.aspect > 0 && f.rect.width > 0 && f.rect.height > 0)
    if !degenerateCase {
        if !WireFitFixtures.contains(cov, f.rect, eps: f.tolerance) { coverAlwaysContains = false }
        if !WireFitFixtures.centreHeld(fit, f.rect, eps: f.tolerance) { centreAlwaysHeld = false }
        if !WireFitFixtures.centreHeld(cov, f.rect, eps: f.tolerance) { centreAlwaysHeld = false }
    }
    check("\(f.name) fit", near(fit, f.expectedFit, f.tolerance), "expected \(f.expectedFit.width)x\(f.expectedFit.height), tol \(f.tolerance)")
    check("\(f.name) cover", near(cov, f.expectedCover, f.tolerance), "expected \(f.expectedCover.width)x\(f.expectedCover.height), tol \(f.tolerance)")
}
print("REPORT: cover(aspect, rect) always contains rect: \(coverAlwaysContains ? "YES" : "NO")")
print("REPORT: centre never moves (fit and cover): \(centreAlwaysHeld ? "YES" : "NO")")
check("cover always contains", coverAlwaysContains, "no input where cover is smaller than rect on an axis")
check("centre never moves", centreAlwaysHeld, "fit and cover stay centred on rect")
print(failures == 0 ? "ALL PASS" : "FAILURES: \(failures)")
