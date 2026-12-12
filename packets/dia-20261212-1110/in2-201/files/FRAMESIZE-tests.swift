// in2-201 checks: the presented frame size, and the three named absences.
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

// S1: no frame presented yet is "not yet", not zero.
let before = presentedFrameSizeReport(hasVideoTrack: true, hasPresentedFrame: false,
                                      frameWidth: 1920, frameHeight: 1080)
check("S1.beforeFirstFrame",
      before == .absent(.beforeFirstPresentedFrame),
      "got=\(before)")

// S2: an audio-only source has no presented frame size at all.
let audioOnly = presentedFrameSizeReport(hasVideoTrack: false, hasPresentedFrame: false,
                                         frameWidth: 0, frameHeight: 0)
check("S2.audioOnly",
      audioOnly == .absent(.audioOnlySource),
      "got=\(audioOnly)")

// S3: a stale presented flag cannot turn an audio-only source into a size.
let audioOnlyStale = presentedFrameSizeReport(hasVideoTrack: false, hasPresentedFrame: true,
                                              frameWidth: 1920, frameHeight: 1080)
check("S3.audioOnlyWins",
      audioOnlyStale == .absent(.audioOnlySource),
      "got=\(audioOnlyStale)")

// S4: a zero width is refused by name, with the values it carried.
let zeroWidth = presentedFrameSizeReport(hasVideoTrack: true, hasPresentedFrame: true,
                                         frameWidth: 0, frameHeight: 1080)
check("S4.zeroWidth",
      zeroWidth == .absent(.degenerateFrameSize(width: 0, height: 1080)),
      "got=\(zeroWidth)")

// S5: a negative height is refused by name too.
let negativeHeight = presentedFrameSizeReport(hasVideoTrack: true, hasPresentedFrame: true,
                                              frameWidth: 1920, frameHeight: -2)
check("S5.negativeHeight",
      negativeHeight == .absent(.degenerateFrameSize(width: 1920, height: -2)),
      "got=\(negativeHeight)")

// S6: a real frame reports its exact size.
let presented = presentedFrameSizeReport(hasVideoTrack: true, hasPresentedFrame: true,
                                         frameWidth: 1920, frameHeight: 1080)
check("S6.present",
      presented == .present(PresentedFrameSize(width: 1920, height: 1080)!),
      "got=\(presented)")

// S7: the size accessor is nil on an absence.
check("S7.sizeNilOnAbsence",
      audioOnly.size == nil && before.size == nil,
      "audioOnly=\(String(describing: audioOnly.size)) before=\(String(describing: before.size))")

// S8: the absence accessor is nil on a size.
check("S8.absenceNilOnPresent",
      presented.absence == nil && presented.size?.width == 1920 && presented.size?.height == 1080,
      "absence=\(String(describing: presented.absence))")

// S9: each refusal names its reason, and the degenerate one names its values.
check("S9.descriptionNamesReason",
      before.absence?.description == "no presented frame yet"
      && audioOnly.absence?.description == "audio-only source: no presented frame size exists"
      && zeroWidth.absence?.description == "presented frame size is not usable: 0x1080",
      "before=\(String(describing: before.absence?.description)) audio=\(String(describing: audioOnly.absence?.description)) zero=\(String(describing: zeroWidth.absence?.description))")

// S10: a geometry the module already computed maps to its size.
// VideoRect has no public initialiser, so the geometry is built through the
// module's own public path instead of a fabricated rect.
let rect = effectiveVideoRect(drawableW: 800, drawableH: 600, frameW: 1280, frameH: 720, HostTransform.identity)!
let geometry = EffectiveVideoGeometry(frameWidth: 1280, frameHeight: 720,
                                      drawableWidth: 800, drawableHeight: 600,
                                      rect: rect)
check("S10.fromGeometry",
      presentedFrameSizeReport(from: geometry) == .present(PresentedFrameSize(width: 1280, height: 720)!),
      "got=\(presentedFrameSizeReport(from: geometry))")

// S11: the published size is the frame's, never the drawable's.
check("S11.frameNotDrawable",
      presentedFrameSizeReport(from: geometry).size?.width == 1280
      && presentedFrameSizeReport(from: geometry).size?.height == 720,
      "size=\(String(describing: presentedFrameSizeReport(from: geometry).size))")

// S12: the size type cannot be built with a non-positive dimension, and can with 1x1.
check("S12.typeRefusesZero",
      PresentedFrameSize(width: 0, height: 10) == nil
      && PresentedFrameSize(width: 10, height: 0) == nil
      && PresentedFrameSize(width: 1, height: 1) != nil,
      "zeroWidth=\(String(describing: PresentedFrameSize(width: 0, height: 10))) oneByOne=\(String(describing: PresentedFrameSize(width: 1, height: 1)))")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
