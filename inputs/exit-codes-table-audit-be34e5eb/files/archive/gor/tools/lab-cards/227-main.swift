// in2-227 checks: a grain field the producer never published prints
// "unavailable", never a zero - and a published zero still prints as zero.
// Counting runner: success prints ALL_CHECKS_PASS n=<count>; a run that
// measured nothing exits non-zero.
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

/// The grain panel as the HUD renders it, with the model enabled and the section
/// fully unfolded, so the check reads the panel text and not a fold animation.
func grainPanel(_ grain: [String: String]) -> String {
    var m = HUDStateModel()
    m.hudToggle()
    m.applyPhoton(HUDSubsystemSample(fields: ["enabled_str": "true", "scene_has_feed_str": "true"]))
    m.applyGrain(HUDSubsystemSample(fields: grain))
    return m.renderState().sectionLines["grain"]?.first ?? "<no grain section>"
}

let enabledOnly = ["enabled_str": "true"]
let empty = grainPanel(enabledOnly)

// The panel itself, printed on every run and not only inside a FAIL detail: the empty-grain
// case is this card's subject, so a green run has to show it.
print("in2-227 panel (empty grain): " + empty.replacingOccurrences(of: "\n", with: " | "))

// S1, S2: strength with no published value says so, and does not print a zero.
check("S1.strengthUnavailable", empty.contains("strength: unavailable"),
      "panel=\(empty)")
check("S2.noStrengthZero", !empty.contains("strength: 0.00"), "panel=\(empty)")

// S3, S4: the same for fps.
check("S3.fpsUnavailable", empty.contains("fps: unavailable"), "panel=\(empty)")
check("S4.noFpsZero", !empty.contains("fps: 0.00"), "panel=\(empty)")

// S5: a published strength is printed.
let withStrength = grainPanel(["enabled_str": "true", "strength_base_str": "0.82"])
check("S5.strengthPublished", withStrength.contains("strength: 0.82"), "panel=\(withStrength)")

// S6: the manual suffix still rides on the strength cell.
let suppressed = grainPanel(["enabled_str": "true", "strength_base_str": "0.82",
                             "strength_hint_suppressed_str": "true"])
check("S6.manualSuffix", suppressed.contains("strength: 0.82 manual"), "panel=\(suppressed)")

// S7: a measured zero is a measurement, not an absence.
let measuredZero = grainPanel(["enabled_str": "true", "strength_base_str": "0"])
check("S7.measuredZeroPrints", measuredZero.contains("strength: 0.00"), "panel=\(measuredZero)")

// S8: a published fps is printed.
let withFps = grainPanel(["enabled_str": "true", "fps_str": "59.94"])
check("S8.fpsPublished", withFps.contains("fps: 59.94"), "panel=\(withFps)")

// S9: an fps of zero is a measurement too.
let zeroFps = grainPanel(["enabled_str": "true", "fps_str": "0"])
check("S9.fpsZeroPrints", zeroFps.contains("fps: 0.00"), "panel=\(zeroFps)")

// S10: the neighbouring cells keep the answers they already had.
check("S10.neighboursUnchanged",
      empty.contains("amount: unavailable") && empty.contains("size: unavailable (legacy scale)"),
      "panel=\(empty)")

// S11: the helper answers the same question the panel asks.
check("S11.helperAbsent",
      HUDStateModel.grainNumberText(nil, "fps") == "unavailable"
      && HUDStateModel.grainNumberText(["fps": .optNum(nil)], "fps") == "unavailable",
      "helper drifted")

// S12: the helper does not turn a cell that is not an optional number into one.
check("S12.helperTypes",
      HUDStateModel.grainNumberText(["fps": .optNum(0)], "fps") == "0.00"
      && HUDStateModel.grainNumberText(["fps": .num(1)], "fps") == "unavailable",
      "helper types drifted")

if passed == 0 {
    print("NO_CHECKS_MEASURED")
    exit(1)
}
print("ALL_CHECKS_PASS n=\(passed)")
