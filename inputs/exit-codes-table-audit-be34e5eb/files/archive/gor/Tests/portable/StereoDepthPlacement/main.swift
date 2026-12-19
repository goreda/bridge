// portable/main.swift
// StereoDepthPlacement portable check: physical-pixel depth placement (clamp, swap, fallbacks) of enum StereoDepth, extracted verbatim from the real Stereo/StereoGeometry.swift by run.sh. Linux headless; not native, no product code.
// Uses: Foundation
// Engine: none
import Foundation

var bad = 0, n = 0
func check(_ ok: Bool, _ what: String) { n += 1; if !ok { bad += 1; print("MISMATCH", what) } }
func approx(_ a: Double, _ b: Double) -> Bool { (a - b).magnitude < 1e-9 }

let dpiScale = 25.4 / 227.0
func limit(_ d: Double, _ scale: Double) -> Double { 2 * d * tan(Double.pi / 360) / scale }

// Straight placement: disparity is split symmetrically, cross-eye sign by default.
var p = StereoDepth.placeDepth(disparityPX: 10, distanceMM: 500, mmPerPX: dpiScale, swapEyes: false)
check(approx(p.left, -5) && approx(p.right, 5) && approx(p.disparity, 10), "straight split, cross-eye sign")
p = StereoDepth.placeDepth(disparityPX: 10, distanceMM: 500, mmPerPX: dpiScale, swapEyes: true)
check(approx(p.left, 5) && approx(p.right, -5), "swap reverses both sides")
check(approx(p.left, -p.right), "placement stays symmetric")
p = StereoDepth.placeDepth(disparityPX: -10, distanceMM: 500, mmPerPX: dpiScale, swapEyes: false)
check(approx(p.left, 5) && approx(p.right, -5) && approx(p.disparity, -10), "negative disparity flips sign")

// Clamp at the 0.5-degree disparity budget for the viewing distance.
let lim = limit(500, dpiScale)
p = StereoDepth.placeDepth(disparityPX: 1000, distanceMM: 500, mmPerPX: dpiScale, swapEyes: false)
check(approx(p.disparity, lim) && approx(p.left, -lim / 2), "positive clamp at the budget")
p = StereoDepth.placeDepth(disparityPX: -1000, distanceMM: 500, mmPerPX: dpiScale, swapEyes: false)
check(approx(p.disparity, -lim) && approx(p.left, lim / 2), "negative clamp at the budget")
p = StereoDepth.placeDepth(disparityPX: lim, distanceMM: 500, mmPerPX: dpiScale, swapEyes: false)
check(approx(p.disparity, lim), "exactly at the budget is not clamped")

// Fallbacks: unknown distance is the 500mm reference, never a guessed live distance; a
// non-positive mm-per-pixel falls back to the 227 dpi reference scale.
p = StereoDepth.placeDepth(disparityPX: 10, distanceMM: nil, mmPerPX: dpiScale, swapEyes: false)
check(approx(p.disparity, 10), "nil distance uses the 500mm reference (inside budget)")
p = StereoDepth.placeDepth(disparityPX: 1000, distanceMM: nil, mmPerPX: dpiScale, swapEyes: false)
check(approx(p.disparity, limit(500, dpiScale)), "nil distance clamps at the 500mm budget")
p = StereoDepth.placeDepth(disparityPX: 1000, distanceMM: -3, mmPerPX: dpiScale, swapEyes: false)
check(approx(p.disparity, limit(500, dpiScale)), "non-positive distance uses the 500mm reference")
p = StereoDepth.placeDepth(disparityPX: 1000, distanceMM: 500, mmPerPX: 0, swapEyes: false)
check(approx(p.disparity, limit(500, dpiScale)), "zero mm-per-pixel falls back to the 227dpi scale")
p = StereoDepth.placeDepth(disparityPX: 1000, distanceMM: 1000, mmPerPX: dpiScale, swapEyes: false)
check(approx(p.disparity, limit(1000, dpiScale)), "double distance doubles the budget")
p = StereoDepth.placeDepth(disparityPX: 1000, distanceMM: 500, mmPerPX: dpiScale * 2, swapEyes: false)
check(approx(p.disparity, limit(500, dpiScale * 2)), "double scale halves the pixel budget")

print("cases \(n) mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
