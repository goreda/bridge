// portable/main.swift
// StereoCropFitGeometry portable check: crop/fit geometry contracts of SBSGeometry, StereoMenuGeometry, SBSEyeCrop and CropSourcePacking, extracted verbatim from the real Stereo/StereoGeometry.swift by run.sh. Linux headless; not native, not AppKit, no product code.
// Uses: Foundation
// Engine: none
import Foundation


var bad = 0, n = 0
func check(_ ok: Bool, _ what: String) { n += 1; if !ok { bad += 1; print("MISMATCH", what) } }
func approx(_ a: Double, _ b: Double) -> Bool { (a - b).magnitude < 1e-9 }
func cropEq(_ a: (Double, Double)?, _ w: Double, _ h: Double) -> Bool { guard let a else { return false }; return approx(a.0, w) && approx(a.1, h) }
func gray(_ width: Int, _ height: Int, _ bright: (Int, Int) -> UInt8) -> Data {
    var a = [UInt8](repeating: 0, count: width * height)
    for y in 0..<height { for x in 0..<width { a[y * width + x] = bright(x, y) } }
    return Data(a)
}

// SBSGeometry.parseCrop: mpv crop strings, prefix form only, positive dims.
check(cropEq(SBSGeometry.parseCrop("1920x800"), 1920, 800), "parseCrop plain")
check(cropEq(SBSGeometry.parseCrop("1920x1080+0+140"), 1920, 1080), "parseCrop offsets")
check(cropEq(SBSGeometry.parseCrop("1920x800+0"), 1920, 800), "parseCrop trailing plus")
check(cropEq(SBSGeometry.parseCrop("19.5x20.5+3+4"), 19.5, 20.5), "parseCrop decimals")
check(SBSGeometry.parseCrop(nil) == nil, "parseCrop nil input")
check(SBSGeometry.parseCrop("") == nil, "parseCrop empty")
check(SBSGeometry.parseCrop("0x1080") == nil, "parseCrop zero width")
check(SBSGeometry.parseCrop("1920x0") == nil, "parseCrop zero height")
check(SBSGeometry.parseCrop("garbage") == nil, "parseCrop garbage")
check(SBSGeometry.parseCrop("zz1920x800") == nil, "parseCrop anchored at start")
check(SBSGeometry.parseCrop("1920x800extra") == nil, "parseCrop trailing junk")

// SBSGeometry.packing: explicit filename token first, else frame layout at ratio 3.0.
var pk = SBSGeometry.packing(width: 3840, height: 1080, filename: "movie fsbs.mkv")
check(pk.full && pk.basis == "explicitFullToken", "packing fsbs token")
pk = SBSGeometry.packing(width: 3840, height: 1080, filename: "movie.full-sbs.1080p.mkv")
check(pk.full && pk.basis == "explicitFullToken", "packing full-sbs token")
pk = SBSGeometry.packing(width: 3840, height: 1080, filename: "movie.hsbs.mkv")
check(!pk.full && pk.basis == "explicitHalfToken", "packing hsbs token")
pk = SBSGeometry.packing(width: 3840, height: 1080, filename: "movie half_sbs.mkv")
check(!pk.full && pk.basis == "explicitHalfToken", "packing half_sbs token")
pk = SBSGeometry.packing(width: 3840, height: 1080, filename: "afsbs.mkv")
check(pk.full && pk.basis == "block185FrameLayout", "packing token needs a boundary")
pk = SBSGeometry.packing(width: 2560, height: 1440, filename: "plain.mkv")
check(!pk.full && pk.basis == "block185FrameLayout", "packing layout half below 3.0")
pk = SBSGeometry.packing(width: 3000, height: 1000, filename: "plain.mkv")
check(pk.full && pk.basis == "block185FrameLayout", "packing layout full at 3.0")
pk = SBSGeometry.packing(width: 2560, height: 1440, filename: "fsbs.mkv")
check(pk.full && pk.basis == "explicitFullToken", "packing token beats layout")

// SBSGeometry.resolve: one eye aspect; crop dims are the complete packed frame.
check(SBSGeometry.resolve(width: 3840, height: 1080, pixelAspect: 1, filename: "plain.mkv", stereoProven: false) == nil, "resolve needs stereo proof")
var r = SBSGeometry.resolve(width: 3840, height: 1080, pixelAspect: 1, filename: "plain.mkv", stereoProven: true)
check(r != nil && approx(r!.aspect, 16.0 / 9.0) && r!.packing == "full", "resolve full layout aspect")
r = SBSGeometry.resolve(width: 3840, height: 1080, pixelAspect: 1, filename: "movie.hsbs.mkv", stereoProven: true)
check(r != nil && approx(r!.aspect, 3840.0 / 1080.0) && r!.packing == "half", "resolve half token aspect")
r = SBSGeometry.resolve(width: 2560, height: 1440, pixelAspect: 1, filename: "fsbs.mkv", stereoProven: true)
check(r != nil && approx(r!.aspect, 8.0 / 9.0), "resolve token over layout")
r = SBSGeometry.resolve(width: 3840, height: 1080, pixelAspect: 1, filename: "plain.mkv", stereoProven: true, cropWidth: 1920, cropHeight: 800)
check(r != nil && approx(r!.aspect, 1.2), "resolve applies the container crop to the aspect")
r = SBSGeometry.resolve(width: 3840, height: 1080, pixelAspect: 1, filename: "plain.mkv", stereoProven: true, cropWidth: 3840, cropHeight: 1080)
check(r != nil && approx(r!.aspect, 16.0 / 9.0), "resolve full-size crop is a no-op")
check(SBSGeometry.resolve(width: 3840, height: 1080, pixelAspect: 1, filename: "plain.mkv", stereoProven: true, cropWidth: 4000, cropHeight: 800) == nil, "resolve rejects crop wider than coded")
r = SBSGeometry.resolve(width: 3840, height: 1080, pixelAspect: 1, filename: "plain.mkv", stereoProven: true, cropWidth: 1920, cropHeight: nil)
check(r != nil && approx(r!.aspect, 8.0 / 9.0), "resolve width-only crop")
r = SBSGeometry.resolve(width: 3840, height: 1080, pixelAspect: 0, filename: "plain.mkv", stereoProven: true)
check(r != nil && approx(r!.aspect, 16.0 / 9.0), "resolve invalid PAR falls back to 1")
r = SBSGeometry.resolve(width: 3840, height: 1080, pixelAspect: 2, filename: "plain.mkv", stereoProven: true)
check(r != nil && approx(r!.aspect, 32.0 / 9.0), "resolve PAR applies once")
check(SBSGeometry.resolve(width: 0, height: 1080, pixelAspect: 1, filename: "plain.mkv", stereoProven: true) == nil, "resolve rejects zero width")

// SBSEyeCrop.scan: per-eye conservative bounds, one nonblack sampled pixel keeps the edge.
var sc = SBSEyeCrop.scan(gray(64, 32) { x, y in ((x == 3 && y == 5) || (x == 42 && y == 20)) ? 100 : 0 }, width: 64, height: 32)
check(sc == [SBSEyeCrop.Bounds(x: 3, y: 5, width: 1, height: 1), SBSEyeCrop.Bounds(x: 10, y: 20, width: 1, height: 1)], "scan per-eye single pixels")
check(SBSEyeCrop.scan(gray(64, 32) { _, _ in 0 }, width: 64, height: 32) == nil, "scan all black")
check(SBSEyeCrop.scan(gray(64, 32) { _, _ in 12 }, width: 64, height: 32) == nil, "scan threshold 12 is dark")
sc = SBSEyeCrop.scan(gray(64, 32) { _, _ in 13 }, width: 64, height: 32)
check(sc == [SBSEyeCrop.Bounds(x: 0, y: 0, width: 32, height: 32), SBSEyeCrop.Bounds(x: 0, y: 0, width: 32, height: 32)], "scan threshold 13 is bright")
check(SBSEyeCrop.scan(gray(63, 32) { _, _ in 255 }, width: 63, height: 32) == nil, "scan rejects odd width")
check(SBSEyeCrop.scan(Data(repeating: 255, count: 100), width: 64, height: 32) == nil, "scan rejects wrong byte count")
sc = SBSEyeCrop.scan(gray(32, 64) { x, y in ((x == 9 && y == 3) || (x == 7 && y == 40)) ? 100 : 0 }, width: 32, height: 64, topBottom: true)
check(sc == [SBSEyeCrop.Bounds(x: 9, y: 3, width: 1, height: 1), SBSEyeCrop.Bounds(x: 7, y: 8, width: 1, height: 1)], "scan top-bottom eye rows")

// SBSEyeCrop.sourceCrop: common horizontal union over both eyes and every sampled frame, 1px guard.
let cropFrames = (0..<3).map { _ in gray(64, 32) { x, _ in (x % 32) >= 4 && (x % 32) <= 27 ? 200 : 0 } }
let nc = SBSEyeCrop.sourceCrop(cropFrames, width: 64, height: 32)
check(nc != nil && approx(nc!.x, 3.0 / 32.0) && approx(nc!.y, 0) && approx(nc!.width, 26.0 / 32.0) && approx(nc!.height, 1), "sourceCrop union with guard")
var mixed = cropFrames + [gray(64, 32) { _, _ in 0 }]
check(SBSEyeCrop.sourceCrop(mixed, width: 64, height: 32) == nil, "sourceCrop drops when any sampled frame fails")
check(SBSEyeCrop.sourceCrop(Array(cropFrames.prefix(2)), width: 64, height: 32) == nil, "sourceCrop needs three frames")
check(SBSEyeCrop.sourceCrop(cropFrames, width: 64, height: 32, topBottom: true) == nil, "sourceCrop stays SBS-only")

// SBSEyeCrop.eyeAspect: measured content aspect; packing factor and SAR applied once; median over frames.
let full = (0..<3).map { _ in gray(64, 32) { _, _ in 255 } }
var ea = SBSEyeCrop.eyeAspect(full, width: 64, height: 32, codedWidth: 3840, codedHeight: 2160, sar: 1, full: true)
check(ea != nil && approx(ea!, 8.0 / 9.0), "eyeAspect full packing")
ea = SBSEyeCrop.eyeAspect(full, width: 64, height: 32, codedWidth: 3840, codedHeight: 2160, sar: 1, full: false)
check(ea != nil && approx(ea!, 16.0 / 9.0), "eyeAspect half packing doubles width")
ea = SBSEyeCrop.eyeAspect(full, width: 64, height: 32, codedWidth: 3840, codedHeight: 2160, sar: 2, full: true)
check(ea != nil && approx(ea!, 16.0 / 9.0), "eyeAspect SAR applies once")
ea = SBSEyeCrop.eyeAspect(full, width: 64, height: 32, codedWidth: 3840, codedHeight: 2160, sar: 0, full: true)
check(ea != nil && approx(ea!, 8.0 / 9.0), "eyeAspect zero SAR falls back to 1")
let bars = (0..<3).map { _ in gray(64, 32) { _, y in y >= 8 && y < 24 ? 255 : 0 } }
ea = SBSEyeCrop.eyeAspect(bars, width: 64, height: 32, codedWidth: 3840, codedHeight: 2160, sar: 1, full: true)
check(ea != nil && approx(ea!, 16.0 / 9.0), "eyeAspect measures the cropped content, not the coded frame")
let med = [gray(64, 32) { _, y in y < 16 ? 255 : 0 }, gray(64, 32) { _, _ in 255 }, gray(64, 32) { _, y in y < 8 ? 255 : 0 }]
ea = SBSEyeCrop.eyeAspect(med, width: 64, height: 32, codedWidth: 6400, codedHeight: 2000, sar: 1, full: true)
check(ea != nil && approx(ea!, 3.2), "eyeAspect median over frames")
ea = SBSEyeCrop.eyeAspect([full[0], gray(64, 32) { _, _ in 0 }, full[2]], width: 64, height: 32, codedWidth: 3840, codedHeight: 2160, sar: 1, full: true)
check(ea == nil, "eyeAspect needs three valid scans")
let fullTB = (0..<3).map { _ in gray(64, 32) { _, _ in 255 } }
ea = SBSEyeCrop.eyeAspect(fullTB, width: 64, height: 32, codedWidth: 1920, codedHeight: 1080, sar: 1, full: false, topBottom: true)
check(ea != nil && approx(ea!, 16.0 / 9.0), "eyeAspect top-bottom half")
ea = SBSEyeCrop.eyeAspect(fullTB, width: 64, height: 32, codedWidth: 1920, codedHeight: 1080, sar: 1, full: true, topBottom: true)
check(ea != nil && approx(ea!, 32.0 / 9.0), "eyeAspect top-bottom full")

// SBSEyeCrop.circularEdge: fisheye votes need dark corners, bright axis and centre in both eyes.
let fish = (0..<3).map { _ in gray(64, 32) { x, y in
    let lx = x % 32
    return (lx == 1 || lx == 30) && (y == 1 || y == 30) ? 0 : 30
} }
check(SBSEyeCrop.circularEdge(fish, width: 64, height: 32), "circularEdge fisheye profile")
check(!SBSEyeCrop.circularEdge(full, width: 64, height: 32), "circularEdge rejects flat bright")

// StereoMenuGeometry.plan: crop is a viewport; display aspect comes from override or source.
var pl = StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: nil, cropAspect: nil, gap: 0)
check(pl != nil && approx(pl!.scaleX, 1) && approx(pl!.scaleY, 1) && approx(pl!.eyeAspect, 16.0 / 9.0) && approx(pl!.windowAspect, 32.0 / 9.0), "plan base")
pl = StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: nil, cropAspect: 4.0 / 3.0, gap: 0)
check(pl != nil && approx(pl!.scaleX, 0.75) && approx(pl!.scaleY, 1) && approx(pl!.eyeAspect, 4.0 / 3.0) && approx(pl!.windowAspect, 8.0 / 3.0), "plan narrower crop letterboxes X")
pl = StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: nil, cropAspect: 2.0, gap: 0)
check(pl != nil && approx(pl!.scaleX, 1) && approx(pl!.scaleY, 8.0 / 9.0) && approx(pl!.eyeAspect, 2.0) && approx(pl!.windowAspect, 4.0), "plan wider crop letterboxes Y")
pl = StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: 2.0, cropAspect: nil, gap: 0)
check(pl != nil && approx(pl!.eyeAspect, 2.0) && approx(pl!.scaleX, 1) && approx(pl!.scaleY, 1), "plan override wins over source")
pl = StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: 2.0, cropAspect: 4.0 / 3.0, gap: 0)
check(pl != nil && approx(pl!.scaleX, 2.0 / 3.0) && approx(pl!.scaleY, 1) && approx(pl!.eyeAspect, 4.0 / 3.0), "plan crop against override")
pl = StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: nil, cropAspect: nil, gap: 0.2)
check(pl != nil && approx(pl!.windowAspect, (16.0 / 9.0) / 0.45), "plan gap widens the window")
pl = StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: nil, cropAspect: nil, gap: -1)
check(pl != nil && approx(pl!.windowAspect, 32.0 / 9.0), "plan gap clamps low")
pl = StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: nil, cropAspect: nil, gap: 5)
check(pl != nil && approx(pl!.windowAspect, (16.0 / 9.0) / 0.45), "plan gap clamps high")
check(StereoMenuGeometry.plan(sourceAspect: 0, aspectOverride: nil, cropAspect: nil, gap: 0) == nil, "plan rejects zero source aspect")
check(StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: nil, cropAspect: nil, gap: .nan) == nil, "plan rejects NaN gap")
pl = StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: 0, cropAspect: .nan, gap: 0)
check(pl != nil && approx(pl!.eyeAspect, 16.0 / 9.0), "plan invalid override and crop fall back to source")

// StereoMenuGeometry.viewport: the detected crop owns the viewport unless the menu does.
let basePlan = StereoMenuGeometry.plan(sourceAspect: 16.0 / 9.0, aspectOverride: nil, cropAspect: nil, gap: 0)!
let rect = CGRect(x: 0.1, y: 0.2, width: 0.8, height: 0.6)
var vp = StereoMenuGeometry.viewport(basePlan, detected: rect, menuOwns: false)
check(approx(vp.scaleX, 0.8) && approx(vp.scaleY, 0.6) && approx(vp.centerX, 0.5) && approx(vp.centerY, 0.5) && approx(vp.windowAspect, (32.0 / 9.0) * (0.8 / 0.6)), "viewport detected crop owns")
vp = StereoMenuGeometry.viewport(basePlan, detected: rect, menuOwns: true)
check(approx(vp.scaleX, 1) && approx(vp.scaleY, 1) && approx(vp.centerX, 0.5) && approx(vp.windowAspect, 32.0 / 9.0), "viewport menu ownership ignores the detected crop")
vp = StereoMenuGeometry.viewport(basePlan, detected: nil, menuOwns: false)
check(approx(vp.scaleX, 1) && approx(vp.scaleY, 1) && approx(vp.windowAspect, 32.0 / 9.0), "viewport no detected crop")

// CropSourcePacking.flags: decoded source layout, independent of output.
check(CropSourcePacking.flags("flat-sbs") == (true, false), "flags flat-sbs")
check(CropSourcePacking.flags("vr180") == (true, false), "flags vr180")
check(CropSourcePacking.flags("flat-tb") == (true, true), "flags flat-tb")
check(CropSourcePacking.flags("vr180-tb") == (true, true), "flags vr180-tb")
check(CropSourcePacking.flags("vr360-tb") == (true, true), "flags vr360-tb")
check(CropSourcePacking.flags("vr360-mono") == (false, false), "flags vr360-mono")
check(CropSourcePacking.flags("flat-2d3d") == (false, false), "flags flat-2d3d")
check(CropSourcePacking.flags("") == (false, false), "flags empty")

print("cases \(n) mismatches \(bad)")
exit(bad == 0 ? 0 : 1)
