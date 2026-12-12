import Foundation
import GorAVPlaybackCore

var pass = 0
var fail = 0
func check(_ name: String, _ ok: Bool, _ detail: @autoclosure () -> String = "") {
    if ok { pass += 1 } else { fail += 1; print("FAIL \(name) \(detail())") }
}

// S1 an aspect of exactly 1 is the coded size
let s1 = displaySize(codedWidth: 1920, codedHeight: 1080, pixelAspect: 1.0)
check("S1", (try? s1.get()) == DisplaySize(width: 1920, height: 1080, pixelAspect: 1.0, codedWidth: 1920, codedHeight: 1080), "got \(String(describing: try? s1.get()))")

// S2 an anamorphic aspect of 2 doubles the width and leaves the height alone
check("S2", (try? displaySize(codedWidth: 720, codedHeight: 576, pixelAspect: 2.0).get())?.width == 1440
      && (try? displaySize(codedWidth: 720, codedHeight: 576, pixelAspect: 2.0).get())?.height == 576, "anamorphic")

// S3 an aspect below 1 narrows the width
check("S3", (try? displaySize(codedWidth: 1440, codedHeight: 1080, pixelAspect: 0.5).get())?.width == 720, "half aspect")

// S4 an absent aspect is a refusal - the coded size is NOT returned in its place
let s4 = displaySize(codedWidth: 1920, codedHeight: 1080, pixelAspect: nil)
check("S4", s4 == .failure(.aspectUnknown), "got \(s4)")

// S5 a zero coded width is not a size
check("S5", displaySize(codedWidth: 0, codedHeight: 1080, pixelAspect: 1.0) == .failure(.noCodedSize(width: 0, height: 1080)), "zero width")

// S6 a negative coded height is not a size
check("S6", displaySize(codedWidth: 1920, codedHeight: -1, pixelAspect: 1.0) == .failure(.noCodedSize(width: 1920, height: -1)), "negative height")

// S7 NaN is a broken aspect, not an aspect of 1
check("S7", displaySize(codedWidth: 1920, codedHeight: 1080, pixelAspect: .nan) == .failure(.aspectNotFinite(.nan)) || {
    if case .failure(.aspectNotFinite) = displaySize(codedWidth: 1920, codedHeight: 1080, pixelAspect: .nan) { return true }; return false }(), "nan")

// S8 an infinite aspect is refused
if case .failure(.aspectNotFinite) = displaySize(codedWidth: 1920, codedHeight: 1080, pixelAspect: .infinity) { check("S8", true) }
else { check("S8", false, "infinity") }

// S9 a zero aspect is refused, not clamped to 1
check("S9", displaySize(codedWidth: 1920, codedHeight: 1080, pixelAspect: 0) == .failure(.aspectNotPositive(0)), "zero aspect")

// S10 a negative aspect is refused
check("S10", displaySize(codedWidth: 1920, codedHeight: 1080, pixelAspect: -1.5) == .failure(.aspectNotPositive(-1.5)), "negative aspect")

// S11 rounding is nearest, halves away from zero: 3 * 1.5 = 4.5 -> 5
check("S11", (try? displaySize(codedWidth: 3, codedHeight: 2, pixelAspect: 1.5).get())?.width == 5, "rounding")

// S12 a display width never rounds down to zero
check("S12", (try? displaySize(codedWidth: 1, codedHeight: 2, pixelAspect: 0.25).get())?.width == 1, "clamped to 1")

// S13 the result carries the coded size and the aspect it used, so the number is auditable
let s13 = try? displaySize(codedWidth: 720, codedHeight: 480, pixelAspect: 1.25).get()
check("S13", s13?.codedWidth == 720 && s13?.codedHeight == 480 && s13?.pixelAspect == 1.25 && s13?.width == 900, "audit fields \(String(describing: s13))")

// S14 the display size equals the coded size only when the aspect is 1: a substitution is detectable
let s14a = try? displaySize(codedWidth: 640, codedHeight: 360, pixelAspect: 1.0).get()
let s14b = try? displaySize(codedWidth: 640, codedHeight: 360, pixelAspect: 1.2).get()
check("S14", s14a?.width == 640 && s14b?.width == 768, "a=\(String(describing: s14a)) b=\(String(describing: s14b))")

// S15 the geometry overload uses the DISPLAY size: an anamorphic 720x576 at aspect 2 fits as 1440x576
let g15 = effectiveVideoGeometry(drawableW: 1920, drawableH: 1080, codedWidth: 720, codedHeight: 576, pixelAspect: 2.0, HostTransform(panX: 0, panY: 0, log2Zoom: 0)!)
check("S15", g15?.frameWidth == 1440 && g15?.frameHeight == 576, "got \(String(describing: g15))")

// S16 an absent aspect makes the geometry unavailable - it never reports the coded size as the display size
let g16 = effectiveVideoGeometry(drawableW: 1920, drawableH: 1080, codedWidth: 720, codedHeight: 576, pixelAspect: nil, HostTransform(panX: 0, panY: 0, log2Zoom: 0)!)
check("S16", g16 == nil, "got \(String(describing: g16))")

// S17 an aspect of 1 gives the same geometry as the existing builder, so the overload is additive
let t17 = HostTransform(panX: 0, panY: 0, log2Zoom: 0)!
let g17a = effectiveVideoGeometry(drawableW: 1920, drawableH: 1080, codedWidth: 1280, codedHeight: 720, pixelAspect: 1.0, t17)
let g17b = effectiveVideoGeometry(drawableW: 1920, drawableH: 1080, frameW: 1280, frameH: 720, t17)
check("S17", g17a == g17b, "a=\(String(describing: g17a)) b=\(String(describing: g17b))")

print("ALL_CHECKS_PASS n=\(pass) FAIL=\(fail)")
if fail > 0 { exit(1) }
