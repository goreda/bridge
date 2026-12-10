import Foundation

// 1ns-201 host: pins the tracked-crop cover geometry of Camera/Wireframe.swift.
// The product file does not build on Linux (AppKit, QuartzCore, CGPath), so the
// host carries the geometry VERBATIM from the changed file: CropWindow, both
// cover functions, both viewPoint functions, and fit for reference. Any edit to
// the product geometry must be mirrored here before the host is run.
// Convention: PASS:/FAIL: per check, ALL_CHECKS_PASS or FAILURES=<n>, exit 0/1
// (subtitle-tests / CoexistTest convention). Run: swiftc main.swift && ./main

var failures = 0
func check(_ cond: Bool, _ name: String) {
    if cond { print("PASS: \(name)") } else { print("FAIL: \(name)"); failures += 1 }
}

// ---- begin verbatim geometry (changed Camera/Wireframe.swift, WireGeometry) ----

struct CropWindow: Equatable {
    var targetX: CGFloat
    var targetY: CGFloat
    var width: CGFloat
    var height: CGFloat
}

func fit(aspect: CGFloat, in rect: CGRect) -> CGRect {
    guard aspect > 0, rect.width > 0, rect.height > 0 else { return rect }
    if rect.width / rect.height > aspect {
        let width: CGFloat = rect.height * aspect
        return CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: rect.height)
    }
    let height: CGFloat = rect.width / aspect
    return CGRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height)
}

func cover(aspect: CGFloat, in rect: CGRect) -> CGRect {
    guard aspect > 0, rect.width > 0, rect.height > 0 else { return rect }
    if rect.width / rect.height > aspect {
        let height: CGFloat = rect.width / aspect
        return CGRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height)
    }
    let width: CGFloat = rect.height * aspect
    return CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: rect.height)
}

func cover(aspect: CGFloat, in rect: CGRect, window: CropWindow) -> CGRect {
    let centre: CGRect = cover(aspect: aspect, in: rect)
    guard aspect > 0, rect.width > 0, rect.height > 0, centre.width > 0, centre.height > 0 else { return centre }
    let fullW: CGFloat = rect.width / centre.width
    let fullH: CGFloat = rect.height / centre.height
    var w: CGFloat = window.width
    var h: CGFloat = window.height
    if !(w > 0) || w > fullW { w = fullW }
    if !(h > 0) || h > fullH { h = fullH }
    var cx: CGFloat = window.targetX
    var cy: CGFloat = window.targetY
    if !cx.isFinite { cx = 0.5 }
    if !cy.isFinite { cy = 0.5 }
    cx = min(max(cx, w / 2), 1 - w / 2)
    cy = min(max(cy, h / 2), 1 - h / 2)
    if cx == 0.5, cy == 0.5, w == fullW, h == fullH { return centre }
    let width: CGFloat = rect.width / w
    let height: CGFloat = rect.height / h
    return CGRect(x: rect.minX - (cx - w / 2) * width,
                  y: rect.maxY + (cy - h / 2) * height - height,
                  width: width, height: height)
}

func viewPoint(_ p: CGPoint, in fitted: CGRect, mirrored: Bool) -> CGPoint {
    CGPoint(x: fitted.minX + (mirrored ? 1 - p.x : p.x) * fitted.width,
            y: fitted.maxY - p.y * fitted.height)
}

func viewPoint(_ p: CGPoint, aspect: CGFloat, in rect: CGRect, window: CropWindow, mirrored: Bool) -> CGPoint {
    viewPoint(p, in: cover(aspect: aspect, in: rect, window: window), mirrored: mirrored)
}

// ---- end verbatim geometry ----

// Case 1: a centred full-size window reproduces the current rect bit for bit.
// All numbers below are exact in binary floating point (halves, quarters, small integers).
let rect = CGRect(x: 0, y: 0, width: 1000, height: 500)
let aspect: CGFloat = 2
let centre = cover(aspect: aspect, in: rect)
let fullW = rect.width / centre.width
let fullH = rect.height / centre.height
let full = CropWindow(targetX: 0.5, targetY: 0.5, width: fullW, height: fullH)
check(cover(aspect: aspect, in: rect, window: full) == centre, "centred full-size window equals the centre-cover rect bit for bit")

// Same bit-for-bit requirement where the cover rect is LARGER than the view on one axis.
let tallView = CGRect(x: 10, y: 20, width: 400, height: 800)
let centreTall = cover(aspect: aspect, in: tallView) // wider than the view: cropped on x
check(centreTall.width == 1600 && centreTall.height == 800, "tall view centre-cover size")
let fullTall = CropWindow(targetX: 0.5, targetY: 0.5, width: tallView.width / centreTall.width, height: tallView.height / centreTall.height)
check(cover(aspect: aspect, in: tallView, window: fullTall) == centreTall, "centred full-size window equals the centre-cover rect bit for bit (oversized cover)")

// Degenerate input: the guard returns the rect unchanged through both paths.
let degenerate = CGRect(x: 0, y: 0, width: 0, height: 500)
check(cover(aspect: aspect, in: degenerate, window: full) == cover(aspect: aspect, in: degenerate), "degenerate view returns today's rect")

// Case 2: a window shifted right and down moves the wireframe by the same fraction.
// Same size (0.5, 0.5), centre moved (+0.25, +0.25): the drawn rect moves -0.25 * width in x
// and +0.25 * height in y (window moves right and down, the picture moves left and up under it).
let wA = CropWindow(targetX: 0.5, targetY: 0.5, width: 0.5, height: 0.5)
let wB = CropWindow(targetX: 0.75, targetY: 0.75, width: 0.5, height: 0.5)
let rA = cover(aspect: aspect, in: rect, window: wA)
let rB = cover(aspect: aspect, in: rect, window: wB)
check(rA == CGRect(x: -500, y: -250, width: 2000, height: 1000), "half window at centre: drawn rect (-500,-250,2000,1000)")
check(rB == CGRect(x: -1000, y: 0, width: 2000, height: 1000), "shifted half window: drawn rect (-1000,0,2000,1000)")
check(rB.minX - rA.minX == -0.25 * rA.width && rB.minY - rA.minY == 0.25 * rA.height, "window shift (+0.25,+0.25) moves the wireframe by the same fraction of the drawn size")
// The point at the window centre maps to the view centre, not to the crop origin.
check(viewPoint(CGPoint(x: 0.75, y: 0.75), aspect: aspect, in: rect, window: wB, mirrored: false) == CGPoint(x: rect.midX, y: rect.midY), "window centre maps to the view centre")
check(viewPoint(CGPoint(x: 0.5, y: 0.5), aspect: aspect, in: rect, window: wB, mirrored: false) == CGPoint(x: rect.minX, y: rect.maxY), "crop origin maps to the view top-left")

// Case 3: a mirrored shifted window still maps correctly: mirroring flips x inside the drawn
// rect, so the point that lands on the view centre is (1 - targetX, targetY).
check(viewPoint(CGPoint(x: 0.25, y: 0.75), aspect: aspect, in: rect, window: wB, mirrored: true) == CGPoint(x: rect.midX, y: rect.midY), "mirrored shifted window: (1-targetX, targetY) maps to the view centre")
check(viewPoint(CGPoint(x: 0.5, y: 0.5), aspect: aspect, in: rect, window: wB, mirrored: true) == CGPoint(x: rect.minX, y: rect.maxY), "mirrored shifted window: crop origin maps to the view top-left")

// Clamps: the window cannot zoom out past today's visible fraction, cannot leave the picture,
// and a non-finite target falls back to the centre.
check(cover(aspect: aspect, in: rect, window: CropWindow(targetX: 0.5, targetY: 0.5, width: 2, height: 2)) == centre, "oversize window clamps to full-size, bit for bit")
check(cover(aspect: aspect, in: rect, window: CropWindow(targetX: 0.99, targetY: 0.5, width: 0.5, height: 0.5)) == CGRect(x: -1000, y: -250, width: 2000, height: 1000), "target past the right edge clamps to the edge")
check(cover(aspect: aspect, in: rect, window: CropWindow(targetX: 0.01, targetY: 0.5, width: 0.5, height: 0.5)) == cover(aspect: aspect, in: rect, window: CropWindow(targetX: 0.25, targetY: 0.5, width: 0.5, height: 0.5)), "target past the left edge clamps to the edge")
check(cover(aspect: aspect, in: rect, window: CropWindow(targetX: .nan, targetY: 0.5, width: 0.5, height: 0.5)) == rA, "non-finite target falls back to the centre")
check(cover(aspect: aspect, in: rect, window: CropWindow(targetX: 0.5, targetY: 0.5, width: 0, height: -1)) == centre, "non-positive size falls back to full-size, bit for bit")

if failures == 0 { print("ALL_CHECKS_PASS") } else { print("FAILURES=\(failures)") }
exit(failures == 0 ? 0 : 1)
