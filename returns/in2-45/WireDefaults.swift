// WireDefaults.swift (in2-45). Pure, Foundation only. Every default the in2 modules ship, in one struct.
// Each value is READ from the module that declares it (a default argument, a default property or a static),
// by constructing that module's value with its defaults. No number or case is retyped here.
// The hand tie rules are not stored values in the module: they live inside HandInputChoice.decide, so they are
// read by calling decide on tie observations (both buffers see hands, neither does) from each starting buffer.
// This file chooses nothing. goreda and the owner pick from the printed table.
import Foundation

struct WireDefaults: Equatable {
    // WireGlyphRun.Config
    let stampCap: Int
    let axisMin: Double
    let axisMax: Double
    let lineWidth: Double
    // WireFrameStep.Input
    let meshWeight: Double
    let fillWinding: WireFrameFill.Winding
    let cropMode: WireFrameStep.CropMode
    let cropTrackedCentre: WireFrameStep.TrackedCentre
    let cropAspect: Double
    // TriangleShade
    let missingZValue: Double
    // FaceHoldMachine.Config and FaceHold
    let faceConfidenceThreshold: Double
    let faceOverlapThreshold: Double
    let leaveCount: Int
    let priority: [FaceHoldMachine.Reason]
    let maxHoldFrames: Int
    // SeekLandingStateMachine
    let gatePollComparison: GatePollComparison
    let gateWindowSeconds: Double
    // HandDepthStyle and HandInputChoice
    let handJointConfidenceThreshold: Double
    let handFullSizeSwitch: Bool
    let handFirstBuffer: HandInputChoice.Buffer
    let handTieBothSeeHandsFromCopy: HandInputChoice.Buffer
    let handTieBothSeeHandsFromFull: HandInputChoice.Buffer
    let handTieNeitherSeesHandFromCopy: HandInputChoice.Buffer
    let handTieNeitherSeesHandFromFull: HandInputChoice.Buffer

    static func read() -> WireDefaults {
        let run = WireGlyphRun.Config()
        let input = WireFrameStep.Input(lastGoodPose: [], rawPose: [], outlier: false, faceBox: [], handJoints: nil, handBox: nil, wireWeight: 0)
        let crop = WireFrameStep.CropConfig()
        let fm = FaceHoldMachine.Config()
        let hic = HandInputChoice()
        func tie(_ n: Int, from: HandInputChoice.Buffer) -> HandInputChoice.Buffer {
            let r = HandInputChoice.BufferResult(count: n, width: 640, height: 360)
            let o = HandInputChoice.Observation(worker: "w", copy: r, full: r, orientation: "up", mirrored: false)
            var st = HandInputChoice.State()
            st.workers["w"] = HandInputChoice.WorkerState(current: from)
            return hic.decide(o, state: st).0.buffer
        }
        return WireDefaults(
            stampCap: run.maxStamps, axisMin: run.axisMin, axisMax: run.axisMax, lineWidth: run.defaultLineWidth,
            meshWeight: input.meshWeight, fillWinding: input.fillWinding,
            cropMode: crop.mode, cropTrackedCentre: crop.trackedCentre, cropAspect: crop.aspect,
            missingZValue: TriangleShade().missingZValue,
            faceConfidenceThreshold: fm.confThreshold, faceOverlapThreshold: fm.overlapThreshold,
            leaveCount: fm.goodFramesToLeave, priority: fm.priority, maxHoldFrames: FaceHold().maxHoldFrames,
            gatePollComparison: SeekLandingStateMachine().gatePollComparison,
            gateWindowSeconds: SeekLandingStateMachine().gateWindowSeconds,
            handJointConfidenceThreshold: HandDepthStyle.confidenceThreshold,
            handFullSizeSwitch: hic.fullSizeSwitch, handFirstBuffer: HandInputChoice.WorkerState().current,
            handTieBothSeeHandsFromCopy: tie(1, from: .copy), handTieBothSeeHandsFromFull: tie(1, from: .full),
            handTieNeitherSeesHandFromCopy: tie(0, from: .copy), handTieNeitherSeesHandFromFull: tie(0, from: .full))
    }

    /// name, value as text (from the struct), the module symbol it was read from.
    var rows: [(name: String, value: String, symbol: String)] {
        func f(_ d: Double) -> String { String(d) }
        return [
            ("stamp cap", String(stampCap), "WireGlyphRun.Config.maxStamps"),
            ("axis min", f(axisMin), "WireGlyphRun.Config.axisMin"),
            ("axis max", f(axisMax), "WireGlyphRun.Config.axisMax"),
            ("line width", f(lineWidth), "WireGlyphRun.Config.defaultLineWidth"),
            ("mesh weight", f(meshWeight), "WireFrameStep.Input.meshWeight"),
            ("fill winding", "\(fillWinding)", "WireFrameStep.Input.fillWinding"),
            ("crop mode", cropMode.rawValue, "WireFrameStep.CropConfig.mode"),
            ("crop tracked centre", "\(cropTrackedCentre.x),\(cropTrackedCentre.y)", "WireFrameStep.CropConfig.trackedCentre"),
            ("crop aspect", f(cropAspect), "WireFrameStep.CropConfig.aspect"),
            ("missing z value", f(missingZValue), "TriangleShade.init missingZValue"),
            ("face confidence threshold", f(faceConfidenceThreshold), "FaceHoldMachine.Config.confThreshold"),
            ("face overlap threshold", f(faceOverlapThreshold), "FaceHoldMachine.Config.overlapThreshold"),
            ("leave count (good frames)", String(leaveCount), "FaceHoldMachine.Config.goodFramesToLeave"),
            ("priority", priority.map { $0.rawValue }.joined(separator: ","), "FaceHoldMachine.Config.priority"),
            ("max hold frames", String(maxHoldFrames), "FaceHold.init maxHoldFrames"),
            ("gate poll comparison", "\(gatePollComparison)", "SeekLandingStateMachine.gatePollComparison"),
            ("gate window seconds", f(gateWindowSeconds), "SeekLandingStateMachine.gateWindowSeconds"),
            ("hand joint confidence threshold", f(handJointConfidenceThreshold), "HandDepthStyle.confidenceThreshold"),
            ("hand full-size switch", String(handFullSizeSwitch), "HandInputChoice.fullSizeSwitch"),
            ("hand first buffer", handFirstBuffer.rawValue, "HandInputChoice.WorkerState.current"),
            ("hand tie, both see hands, from copy", handTieBothSeeHandsFromCopy.rawValue, "HandInputChoice.decide"),
            ("hand tie, both see hands, from full", handTieBothSeeHandsFromFull.rawValue, "HandInputChoice.decide"),
            ("hand tie, neither sees a hand, from copy", handTieNeitherSeesHandFromCopy.rawValue, "HandInputChoice.decide"),
            ("hand tie, neither sees a hand, from full", handTieNeitherSeesHandFromFull.rawValue, "HandInputChoice.decide"),
        ]
    }
}
