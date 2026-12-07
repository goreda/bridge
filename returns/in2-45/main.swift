// main.swift (in2-45): prints the defaults table and fails when a module default changes.
// The source file:line column is found by scanning the product files for the declaration text (the pattern is the
// only literal here, and only for the line lookup). The golden values below are the test: change a module default
// and the matching check prints FAIL.
import Foundation
var failures = 0
func check(_ c: Bool, _ n: String, _ d: String = "") { print("\(c ? "PASS" : "FAIL") \(n)\(d.isEmpty ? "" : " | " + d)"); if !c { failures += 1 } }
let d = WireDefaults.read()
let dir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "product"
let loc: [(String, String, String)] = [   // row name, file, text that is on the declaration line
    ("stamp cap", "WireGlyphRun.swift", "var maxStamps: Int"), ("axis min", "WireGlyphRun.swift", "var axisMin: Double"),
    ("axis max", "WireGlyphRun.swift", "var axisMax: Double"), ("line width", "WireGlyphRun.swift", "var defaultLineWidth"),
    ("mesh weight", "WireFrameStep.swift", "var meshWeight: Double"), ("fill winding", "WireFrameStep.swift", "var fillWinding"),
    ("crop mode", "WireFrameStep.swift", "var mode: CropMode"), ("crop tracked centre", "WireFrameStep.swift", "var trackedCentre: TrackedCentre = TrackedCentre(x: 0.5"),
    ("crop aspect", "WireFrameStep.swift", "var aspect: Double"), ("missing z value", "TriangleShade.swift", "init(light:"),
    ("face confidence threshold", "FaceHoldMachine.swift", "var confThreshold"), ("face overlap threshold", "FaceHoldMachine.swift", "var overlapThreshold"),
    ("leave count (good frames)", "FaceHoldMachine.swift", "var goodFramesToLeave"), ("priority", "FaceHoldMachine.swift", "var priority: [Reason]"),
    ("max hold frames", "FaceHold.swift", "init(maxHoldFrames"), ("gate poll comparison", "SeekLandingStateMachine.swift", "gatePollComparison: GatePollComparison = "),
    ("gate window seconds", "SeekLandingStateMachine.swift", "init(gateWindowSeconds"), ("hand joint confidence threshold", "HandDepthStyle.swift", "static let confidenceThreshold"),
    ("hand full-size switch", "HandInputChoice.swift", "init(fullSizeSwitch"), ("hand first buffer", "HandInputChoice.swift", "var current: Buffer"),
    ("hand tie, both see hands, from copy", "HandInputChoice.swift", "both buffers see hands"), ("hand tie, both see hands, from full", "HandInputChoice.swift", "both buffers see hands"),
    ("hand tie, neither sees a hand, from copy", "HandInputChoice.swift", "neither buffer sees a hand"), ("hand tie, neither sees a hand, from full", "HandInputChoice.swift", "neither buffer sees a hand"),
]
func lineOf(_ file: String, _ text: String, skipComments: Bool) -> Int? {
    guard let s = try? String(contentsOfFile: dir + "/" + file, encoding: .utf8) else { return nil }
    for (i, l) in s.components(separatedBy: "\n").enumerated() where l.contains(text) {
        if skipComments && l.trimmingCharacters(in: .whitespaces).hasPrefix("//") { continue }
        return i + 1
    }
    return nil
}
print("name                                      value              source file:line   symbol")
var located = 0
for r in d.rows {
    let l = loc.first { $0.0 == r.name }
    let ln: Int? = l.flatMap { lineOf($0.1, $0.2, skipComments: true) }
    if ln != nil { located += 1 }
    let ln2 = r.name == "crop tracked centre" ? lineOf("WireFrameStep.swift", "var mode: CropMode", skipComments: true).map { $0 + 1 } : ln
    let src = ln2.map { "\(l!.1):\($0)" } ?? "NOT FOUND"
    print("\(r.name.padding(toLength: 41, withPad: " ", startingAt: 0)) \(r.value.padding(toLength: 18, withPad: " ", startingAt: 0)) \(src.padding(toLength: 38, withPad: " ", startingAt: 0)) \(r.symbol)")
}
print("")
check(d.rows.count == 24 && located == 24, "every row has a source file:line", "rows \(d.rows.count) located \(located)")
check(d == WireDefaults.read(), "reading twice gives the same struct")
// golden values: the test that fails when a module default changes
check(d.stampCap == 256, "default stamp cap 256")
check(d.axisMin == 100 && d.axisMax == 900, "default axis range 100...900")
check(d.lineWidth == 0.01, "default line width 0.01")
check(d.meshWeight == 0.5, "default mesh weight 0.5")
check(d.missingZValue == 1.0, "default missing z value 1.0")
check(d.faceConfidenceThreshold == 0.4, "default face confidence threshold 0.4")
check(d.faceOverlapThreshold == 0.20, "default face overlap threshold 0.20")
check(d.leaveCount == 3, "default leave count 3")
check(d.priority == [.fail, .hand, .conf], "default priority fail, hand, conf")
check(d.fillWinding == .sorted, "default winding sorted")
check(d.cropMode == .centreCover && d.cropTrackedCentre == .init(x: 0.5, y: 0.5) && d.cropAspect == 16.0 / 9.0, "default crop centreCover, 0.5/0.5, 16:9")
check(d.gatePollComparison == .atLeast && d.gateWindowSeconds == 10.0, "default gate poll atLeast, window 10 s")
check(d.maxHoldFrames == 10 && d.handJointConfidenceThreshold == 0.3, "default max hold frames 10, hand joint confidence 0.3")
check(d.handFullSizeSwitch && d.handFirstBuffer == .copy, "default hand switch on, first buffer copy")
check(d.handTieBothSeeHandsFromCopy == .copy && d.handTieBothSeeHandsFromFull == .full, "hand tie, both see hands: keep the current buffer")
check(d.handTieNeitherSeesHandFromCopy == .copy && d.handTieNeitherSeesHandFromFull == .full, "hand tie, neither sees a hand: keep the current buffer")
print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
exit(Int32(failures))
