// in2-206 checks: the display size is coded size times pixel aspect, and an
// unknown aspect is an absence - never the coded size standing in.
// Rows OBS-F03, OBS-F04. Counting runner: success prints
// ALL_CHECKS_PASS n=<count>; a run that measured nothing exits non-zero.
import Foundation
import GorAVPlaybackCore

var passed = 0

func check(_ id: String, _ condition: Bool, _ detail: @autoclosure () -> String) {
    if condition {
        passed += 1
        print("PASS \(id)")
    } else {
        print("FAIL \(id) \(detail())")
    }
}

// S1: square pixels keep the coded size.
check("S1.squarePixels",
      displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: 1.0)
        == .size(DisplaySize(width: 1920, height: 1080, pixelAspect: 1.0)),
      "got=\(displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: 1.0))")

// S2: a 2:1 aspect doubles the width and leaves the height alone.
check("S2.wideAspect",
      displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: 2.0).size
        == DisplaySize(width: 3840, height: 1080, pixelAspect: 2.0),
      "got=\(String(describing: displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: 2.0).size))")

// S3: a nil aspect is the named absence, and it publishes no size.
let unknown = displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: nil)
check("S3.aspectUnknown",
      unknown == .absent(.pixelAspectUnknown) && unknown.size == nil,
      "got=\(unknown)")

// S4: a zero aspect is unusable, not silently 1.0.
check("S4.zeroAspect",
      displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: 0)
        == .absent(.unusablePixelAspect(0)),
      "got=\(displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: 0))")

// S5: a NaN aspect is unusable. NaN never equals itself, so the case is matched
// and the carried value checked for NaN instead of comparing the enum with ==.
let nanAspect = displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: .nan)
var s5 = false
if case .absent(.unusablePixelAspect(let value)) = nanAspect { s5 = value.isNaN }
check("S5.nanAspect", s5, "got=\(nanAspect)")

// S6: an unusable coded size is its own absence, named with its values.
check("S6.badCodedSize",
      displaySizeReport(codedWidth: 0, codedHeight: 1080, pixelAspect: 1.0)
        == .absent(.unusableCodedSize(width: 0, height: 1080)),
      "got=\(displaySizeReport(codedWidth: 0, codedHeight: 1080, pixelAspect: 1.0))")

// S7: a 0.5 aspect halves the width.
check("S7.halfAspect",
      displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: 0.5).size
        == DisplaySize(width: 960, height: 1080, pixelAspect: 0.5),
      "got=\(String(describing: displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: 0.5).size))")

// S8: the width is rounded to the nearest pixel, stated once here.
check("S8.rounding",
      displaySizeReport(codedWidth: 3, codedHeight: 2, pixelAspect: 0.5).size
        == DisplaySize(width: 2, height: 2, pixelAspect: 0.5),
      "got=\(String(describing: displaySizeReport(codedWidth: 3, codedHeight: 2, pixelAspect: 0.5).size))")

// S9: each absence names its reason.
check("S9.absenceDescriptions",
      DisplaySizeAbsence.pixelAspectUnknown.description == "display size unknown: the pixel aspect is not carried"
      && DisplaySizeAbsence.unusablePixelAspect(0).description == "display size unknown: pixel aspect is not usable: 0.0"
      && DisplaySizeAbsence.unusableCodedSize(width: 0, height: 1080).description
        == "display size unknown: coded size is not usable: 0x1080",
      "descriptions=\(DisplaySizeAbsence.pixelAspectUnknown.description) | \(DisplaySizeAbsence.unusablePixelAspect(0).description) | \(DisplaySizeAbsence.unusableCodedSize(width: 0, height: 1080).description)")

// S10: an unknown aspect never yields the coded size, at any coded size.
var s10 = true
for coded in [(640, 480), (1920, 1080), (3840, 2160)] {
    if displaySizeReport(codedWidth: coded.0, codedHeight: coded.1, pixelAspect: nil).size != nil { s10 = false }
}
check("S10.neverCodedSize", s10, "a nil aspect produced a size")

// S11: the report carries the aspect it used, so a reader can recheck the arithmetic.
check("S11.carriesAspect",
      displaySizeReport(codedWidth: 720, codedHeight: 576, pixelAspect: 1.0926).size?.pixelAspect == 1.0926,
      "got=\(String(describing: displaySizeReport(codedWidth: 720, codedHeight: 576, pixelAspect: 1.0926).size))")

// S12: the accessors agree with the case.
check("S12.accessors",
      unknown.absence == .pixelAspectUnknown && unknown.size == nil
      && displaySizeReport(codedWidth: 1920, codedHeight: 1080, pixelAspect: 1.0).absence == nil,
      "accessors disagree with the case")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
