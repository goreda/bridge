import Foundation
import GorAVPlaybackCore

// 1ns-189 standalone harness for LabCropEngine (card 1ns-189, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVPlaybackCore/LabCropEngine.swift. NOT_RUN: no toolchain on this machine.
// Grep of the d323efd5 tree: no test target references LabCrop*; no caller in Sources
// (additive seam behind the pinned TapCropDetector surface); the card's statement holds.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }

// LabCropParams.isValid (:33-38)
check("P1-defaults-valid", LabCropParams().isValid)
func params(_ edit: (inout LabCropParams) -> Void) -> LabCropParams { var p = LabCropParams(); edit(&p); return p }
check("P2-blackthreshold-range", params { $0.blackThreshold = -1 }.isValid == false
      && params { $0.blackThreshold = 256 }.isValid == false && params { $0.blackThreshold = 255 }.isValid == true)
check("P3-align-range", params { $0.align = 0 }.isValid == false && params { $0.align = 65 }.isValid == false
      && params { $0.align = 64 }.isValid == true)
check("P4-histlen-range", params { $0.histLen = 0 }.isValid == false && params { $0.histLen = 65 }.isValid == false)
check("P5-samplestep", params { $0.sampleStep = 0 }.isValid == false)
check("P6-min-dims", params { $0.minW = 0 }.isValid == false && params { $0.minH = 0 }.isValid == false)
check("P7-shrinkhold", params { $0.shrinkHold = -1 }.isValid == false && params { $0.shrinkHold = 0 }.isValid == true)
check("P8-noise-pct", params { $0.noisePixelsPctX100 = 10001 }.isValid == false
      && params { $0.noisePixelsPctX100 = 10000 }.isValid == true)
check("P9-detect-nil-on-invalid", LabCropEngine.detect(LabCropFrame(planes: [[UInt8](repeating: 200, count: 64)],
      strides: [8], width: 8, height: 8, format: .gray8, range: .full)!, params: params { $0.align = 0 }) == nil)

// LabCropFrame init (:51-63)
check("F1-empty-planes", LabCropFrame(planes: [], strides: [], width: 8, height: 8, format: .gray8, range: .full) == nil)
check("F2-bad-dims", LabCropFrame(planes: [[0]], strides: [1], width: 0, height: 8, format: .gray8, range: .full) == nil
      && LabCropFrame(planes: [[0]], strides: [1], width: 8, height: -1, format: .gray8, range: .full) == nil)
check("F3-maxdim", LabCropFrame(planes: [[0]], strides: [1], width: 32769, height: 1, format: .gray8, range: .full) == nil)
check("F4-stride-bpp", LabCropFrame(planes: [[UInt8](repeating: 0, count: 24)], strides: [23], width: 8, height: 1,
      format: .rgb24, range: .full) == nil)
check("F5-plane-too-small", LabCropFrame(planes: [[UInt8](repeating: 0, count: 100)], strides: [10], width: 10,
      height: 20, format: .gray8, range: .full) == nil)

// luma (:93-114): BT.709 integer, ranges
func grayFrame(_ w: Int, _ h: Int, _ v: UInt8, _ range: LabCropRange = .full) -> LabCropFrame {
    LabCropFrame(planes: [[UInt8](repeating: v, count: w * h)], strides: [w], width: w, height: h,
                 format: .gray8, range: range)!
}
check("L1-gray-full", LabCropEngine.luma(grayFrame(4, 4, 200), x: 0, y: 0) == 200)
check("L2-limited-black", LabCropEngine.luma(grayFrame(4, 4, 16, .limited), x: 0, y: 0) == 0)
check("L3-limited-white", LabCropEngine.luma(grayFrame(4, 4, 235, .limited), x: 0, y: 0) == 255)
check("L4-limited-mid", LabCropEngine.luma(grayFrame(4, 4, 128, .limited), x: 0, y: 0) == 130) // (128-16)*255/219
check("L5-limited-clamp", LabCropEngine.luma(grayFrame(4, 4, 0, .limited), x: 0, y: 0) == 0)
func packedFrame(_ bytes: [UInt8], _ bpp: Int, _ format: LabCropPixelFormat) -> LabCropFrame {
    LabCropFrame(planes: [bytes], strides: [bpp * 4], width: 4, height: 1, format: format, range: .full)!
}
check("L6-rgb24-white", LabCropEngine.luma(packedFrame([255, 255, 255] + [UInt8](repeating: 0, count: 9), 3, .rgb24), x: 0, y: 0) == 255)
check("L7-rgba-red", LabCropEngine.luma(packedFrame([255, 0, 0, 0] + [UInt8](repeating: 0, count: 12), 4, .rgba), x: 0, y: 0) == 54)
check("L8-bgra-red", LabCropEngine.luma(packedFrame([0, 0, 255, 0] + [UInt8](repeating: 0, count: 12), 4, .bgra), x: 0, y: 0) == 54)
check("L9-rgb24-green", LabCropEngine.luma(packedFrame([0, 255, 0] + [UInt8](repeating: 0, count: 9), 3, .rgb24), x: 0, y: 0) == 182)

// detect (:123-160): content rect, blank, alignment, identity
func blockFrame(_ w: Int, _ h: Int, _ x0: Int, _ y0: Int, _ x1: Int, _ y1: Int) -> LabCropFrame {
    var p = [UInt8](repeating: 0, count: w * h)
    for y in y0...y1 { for x in x0...x1 { p[y * w + x] = 200 } }
    return LabCropFrame(planes: [p], strides: [w], width: w, height: h, format: .gray8, range: .full)!
}
check("D1-blank-frame", LabCropEngine.detect(grayFrame(8, 8, 0))!.valid == false
      && LabCropEngine.detect(grayFrame(8, 8, 0))!.rect == LabCropRect(x: 0, y: 0, w: 8, h: 8))
let tiny = params { $0.minW = 1; $0.minH = 1 }
let d2 = LabCropEngine.detect(grayFrame(8, 8, 200))!
check("D2-identity-crop", d2.rect == LabCropRect(x: 0, y: 0, w: 8, h: 8) && d2.valid)
let d3 = LabCropEngine.detect(blockFrame(8, 8, 3, 3, 4, 4), params: tiny)!
check("D3-block-aligned-out", d3.rect == LabCropRect(x: 2, y: 2, w: 4, h: 4) && d3.valid)
check("D4-minW-fallback", LabCropEngine.detect(blockFrame(16, 8, 4, 2, 4, 5), params: params { $0.noisePixelsMin = 1; $0.noisePixelsPctX100 = 0 })!
      .rect == LabCropRect(x: 0, y: 0, w: 16, h: 8)) // 1-wide column < minW 16, height 4 < minH 16 -> full frame
check("D5-samplestep-skips-rows", LabCropEngine.detect(blockFrame(8, 8, 2, 3, 5, 3),
      params: params { $0.sampleStep = 2 })!.valid == false) // bright row 3 never sampled
let d6 = LabCropEngine.detect(blockFrame(8, 8, 2, 2, 5, 2),
      params: params { $0.sampleStep = 2; $0.noisePixelsMin = 1; $0.noisePixelsPctX100 = 0; $0.minW = 1; $0.minH = 1 })!
check("D6-samplestep-bot-extends", d6.rect == LabCropRect(x: 2, y: 2, w: 4, h: 2) && d6.valid) // bot = 2 + (2-1) = 3 -> h 2
check("D7-noise-min-blocks-single-pixel", LabCropEngine.detect(blockFrame(8, 8, 4, 4, 4, 4))!.valid == false)

// LabCropStabilizer (:166-217): grow at once, shrink hold, geometry reset
var stab = LabCropStabilizer(params: params { $0.histLen = 4; $0.shrinkHold = 2; $0.minW = 1; $0.minH = 1 })!
let small = blockFrame(8, 8, 3, 3, 4, 4)   // detects (2,2,4,4)
let big = blockFrame(8, 8, 1, 1, 6, 6)     // detects (0,0,8,8)
let r1 = stab.process(small)!
check("T1-first-stable-is-detected", r1.stable == LabCropRect(x: 2, y: 2, w: 4, h: 4) && r1.stableChanged)
let r2 = stab.process(big)!
check("T2-grow-at-once", r2.stable == LabCropRect(x: 0, y: 0, w: 8, h: 8))
var last = stab.process(small)!; last = stab.process(small)!; last = stab.process(small)!
check("T3-window-union-holds", last.stable == LabCropRect(x: 0, y: 0, w: 8, h: 8)) // big still inside histLen 4
let s0 = stab.process(small)! // big ages out; first tighter frame, count 1 < shrinkHold 2
check("T4-shrink-holds-first", s0.stable == LabCropRect(x: 0, y: 0, w: 8, h: 8))
let s1 = stab.process(small)! // count 2 >= shrinkHold 2: shrink applies here (:207-209)
check("T5-shrink-after-hold", s1.stable == LabCropRect(x: 2, y: 2, w: 4, h: 4))
let blankR = stab.process(grayFrame(8, 8, 0))!
check("T6-blank-keeps-stable", blankR.detectedValid == false && blankR.stable == LabCropRect(x: 2, y: 2, w: 4, h: 4))
let resized = stab.process(grayFrame(16, 16, 200))!
check("T7-geometry-change-resets", resized.stable == LabCropRect(x: 0, y: 0, w: 16, h: 16))
check("T8-invalid-params-nil", LabCropStabilizer(params: params { $0.histLen = 0 }) == nil)

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
