// FaceHoldSweep.swift (in2-47). TEST SUPPORT ONLY, not product. Pure, Foundation only.
// Runs FaceHoldMachine (in2-34, r2) over the in2-33 90-frame script for every priority order the machine offers
// (the 6 orders of fail, hand, conf, each given in full) and goodFramesToLeave 2, 3, 4, 5.
// One row per pair: frames held, longest hold, number of hold starts, first frame of each hold.
// Nothing is ranked or chosen here. The inputs per frame are the ones WireFrameStep hands the machine in the in2-33 script.
import Foundation

struct FaceHoldSweep {
    typealias M = FaceHoldMachine

    struct Row: Equatable {
        let priority: [M.Reason]
        let leave: Int
        let framesHeld: Int
        let longestHold: Int
        let holdStarts: Int
        let holdStartFrames: [Int]
        let heldFrames: [Int]
        /// extra column: held frames by the reason the machine reports (fail, hand, conf). Priority changes this, not the held count.
        let byReason: [Int]
        var priorityText: String { priority.map { $0.rawValue }.joined(separator: ">") }
        var text: String {
            "priority=\(priorityText.padding(toLength: 14, withPad: " ", startingAt: 0)) leave=\(leave) held=\(framesHeld) longest=\(longestHold) starts=\(holdStarts) first=\(holdStartFrames.map(String.init).joined(separator: ",")) reasonFrames(fail,hand,conf)=\(byReason.map(String.init).joined(separator: ","))"
        }
    }

    /// The machine input of frame f in the in2-33 script.
    static func input(_ f: Int) -> M.Input {
        let hasHand = !Wire90Frames.handMissing(f)
        let overlap = Wire90Frames.handOverlapsFace(f)
        let handBox: [Double]? = hasHand ? (overlap ? [0.4, 0.4, 0.3, 0.3] : [0.8, 0.8, 0.1, 0.1]) : nil
        return M.Input(clockMs: Double(f) * 33.0, headPose: Wire90Frames.poseMissing(f) ? nil : [0, 0, 0, 0, 0, 0],
                       shape: [Double(f) * 0.01, 0.5], faceBox: [0.3, 0.3, 0.4, 0.4], handBox: handBox,
                       landmarkConfidence: Wire90Frames.lowConfidence(f) ? 0.2 : 0.9)
    }

    /// All 6 orders of the three reasons, in a fixed order.
    static let priorities: [[M.Reason]] = [[.fail, .hand, .conf], [.fail, .conf, .hand], [.hand, .fail, .conf],
                                           [.hand, .conf, .fail], [.conf, .fail, .hand], [.conf, .hand, .fail]]
    static let leaves = [2, 3, 4, 5]

    static func row(priority: [M.Reason], leave: Int, inputs: [M.Input]) -> Row {
        var cfg = M.Config(); cfg.priority = priority; cfg.goodFramesToLeave = leave
        return summarize(M(config: cfg), priority: priority, leave: leave, inputs: inputs)
    }

    static func summarize(_ m: M, priority: [M.Reason], leave: Int, inputs: [M.Input]) -> Row {
        var st = M.State()
        var held: [Int] = [], starts: [Int] = []
        var wasHolding = false, run = 0, longest = 0
        var byReason = [0, 0, 0]
        for (f, inp) in inputs.enumerated() {
            let o = m.step(inp, state: st); st = o.state
            var isHeld = false
            if case .holding(let r) = o.mode { isHeld = true; byReason[r == .fail ? 0 : (r == .hand ? 1 : 2)] += 1 }
            if isHeld { held.append(f); run += 1; longest = max(longest, run); if !wasHolding { starts.append(f) } } else { run = 0 }
            wasHolding = isHeld
        }
        return Row(priority: priority, leave: leave, framesHeld: held.count, longestHold: longest, holdStarts: starts.count, holdStartFrames: starts, heldFrames: held, byReason: byReason)
    }

    static func table() -> [Row] {
        let inputs = (0..<Wire90Frames.frameCount).map { input($0) }
        var rows: [Row] = []
        for p in priorities { for l in leaves { rows.append(row(priority: p, leave: l, inputs: inputs)) } }
        return rows
    }

    /// The in2-34 scripted 90-frame run (main.swift of in2-34), default config, for the check against the in2-34 log.
    static func in234Scripted() -> [M.Input] {
        (0..<90).map { k in
            let noPose = (k >= 10 && k < 14) || (k >= 40 && k < 43) || k == 77
            let handOn = (k >= 12 && k < 30) || (k >= 60 && k < 64)
            let lowConf = (k >= 25 && k < 35) || (k >= 62 && k < 70) || k == 5
            let nanConf = k == 50
            let badBox = k == 80
            return M.Input(clockMs: k == 85 ? Double.nan : Double(k) * 33, headPose: noPose ? nil : [Double(k) * 0.01, 0.2, 0.3],
                           shape: k % 17 == 0 ? [Double.nan] : [Double(k), 2],
                           faceBox: badBox ? [0, 0, Double.infinity, 1] : [0, 0, 1, 1],
                           handBox: handOn ? [0, 0, 0.5, 0.5] : (k == 70 ? [0, 0, Double.nan, 1] : nil),
                           landmarkConfidence: nanConf ? Double.nan : (lowConf ? 0.2 : 0.9))
        }
    }
}
