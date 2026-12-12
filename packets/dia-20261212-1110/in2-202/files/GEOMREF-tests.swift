// in2-202 checks: a refused video-geometry input names the field that failed.
// Rows OBS-F01, OBS-F02. Counting runner: success prints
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

let identity = HostTransform.identity

// S1: a good input returns exactly the rect the plain path returns.
let plain = effectiveVideoRect(drawableW: 800, drawableH: 600, frameW: 1920, frameH: 1080, identity)
let checked = checkedVideoRect(drawableW: 800, drawableH: 600, frameW: 1920, frameH: 1080, identity)
switch checked {
case .success(let rect):
    check("S1.matchesPlainPath",
          rect == plain,
          "checked=\(rect) plain=\(String(describing: plain))")
case .failure(let refusal):
    check("S1.matchesPlainPath", false, "refused=\(refusal)")
}

// S2: a zero drawable width names drawableWidth.
check("S2.drawableWidth",
      checkedVideoRect(drawableW: 0, drawableH: 600, frameW: 1920, frameH: 1080, identity)
        == .failure(.nonPositive(field: .drawableWidth, value: 0)),
      "got=\(checkedVideoRect(drawableW: 0, drawableH: 600, frameW: 1920, frameH: 1080, identity))")

// S3: a negative drawable height names drawableHeight and carries the value.
check("S3.drawableHeight",
      checkedVideoRect(drawableW: 800, drawableH: -1, frameW: 1920, frameH: 1080, identity)
        == .failure(.nonPositive(field: .drawableHeight, value: -1)),
      "got=\(checkedVideoRect(drawableW: 800, drawableH: -1, frameW: 1920, frameH: 1080, identity))")

// S4: a zero frame width names frameWidth.
check("S4.frameWidth",
      checkedVideoRect(drawableW: 800, drawableH: 600, frameW: 0, frameH: 1080, identity)
        == .failure(.nonPositive(field: .frameWidth, value: 0)),
      "got=\(checkedVideoRect(drawableW: 800, drawableH: 600, frameW: 0, frameH: 1080, identity))")

// S5: a zero frame height names frameHeight.
check("S5.frameHeight",
      checkedVideoRect(drawableW: 800, drawableH: 600, frameW: 1920, frameH: 0, identity)
        == .failure(.nonPositive(field: .frameHeight, value: 0)),
      "got=\(checkedVideoRect(drawableW: 800, drawableH: 600, frameW: 1920, frameH: 0, identity))")

// S6: with every field bad, the first field in declaration order is the one named.
check("S6.firstFieldWins",
      checkedVideoRect(drawableW: 0, drawableH: 0, frameW: 0, frameH: 0, identity)
        == .failure(.nonPositive(field: .drawableWidth, value: 0)),
      "got=\(checkedVideoRect(drawableW: 0, drawableH: 0, frameW: 0, frameH: 0, identity))")

// S7: the description names the field and the value.
let refusal = VideoGeometryRefusal.nonPositive(field: .frameHeight, value: -7)
check("S7.descriptionNamesField",
      refusal.description == "video geometry input frameHeight is not positive: -7",
      "got=\(refusal.description)")

// S8: the checked geometry carries the frame and drawable dimensions.
switch checkedVideoGeometry(drawableW: 800, drawableH: 600, frameW: 1920, frameH: 1080, identity) {
case .success(let geometry):
    check("S8.geometrySuccess",
          geometry.frameWidth == 1920 && geometry.frameHeight == 1080
          && geometry.drawableWidth == 800 && geometry.drawableHeight == 600,
          "geometry=\(geometry)")
case .failure(let refusal):
    check("S8.geometrySuccess", false, "refused=\(refusal)")
}

// S9: the checked geometry refuses a bad frame size with the field named.
check("S9.geometryRefusal",
      checkedVideoGeometry(drawableW: 800, drawableH: 600, frameW: 1920, frameH: -1080, identity)
        == .failure(.nonPositive(field: .frameHeight, value: -1080)),
      "got=\(checkedVideoGeometry(drawableW: 800, drawableH: 600, frameW: 1920, frameH: -1080, identity))")

// S10: the boundary is > 0, not > 1 - a 1x1 frame in a 1x1 drawable still succeeds.
switch checkedVideoRect(drawableW: 1, drawableH: 1, frameW: 1, frameH: 1, identity) {
case .success(let rect):
    check("S10.oneByOneSucceeds", rect.w > 0 && rect.h > 0, "rect=\(rect)")
case .failure(let refusal):
    check("S10.oneByOneSucceeds", false, "refused=\(refusal)")
}

// S11: with a pan/zoom transform the checked path still equals the plain path.
let moved = HostTransform(panX: 0.25, panY: -0.5, log2Zoom: 1.5)!
switch checkedVideoRect(drawableW: 1280, drawableH: 720, frameW: 640, frameH: 480, moved) {
case .success(let rect):
    let reference = effectiveVideoRect(drawableW: 1280, drawableH: 720, frameW: 640, frameH: 480, moved)
    check("S11.transformNoDrift", rect == reference, "checked=\(rect) plain=\(String(describing: reference))")
case .failure(let refusal):
    check("S11.transformNoDrift", false, "refused=\(refusal)")
}

// S12: two different fields are two different refusals.
check("S12.fieldsDistinct",
      VideoGeometryRefusal.nonPositive(field: .drawableWidth, value: 0)
        != VideoGeometryRefusal.nonPositive(field: .frameWidth, value: 0)
      && VideoGeometryRefusal.nonPositive(field: .frameWidth, value: 0)
        != VideoGeometryRefusal.nonPositive(field: .frameWidth, value: 1),
      "refusals compare equal when they must differ")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
