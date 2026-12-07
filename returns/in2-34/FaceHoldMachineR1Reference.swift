// FaceHoldMachineR1.swift (in2-24). Pure, Foundation only, no Date: the clock is
// an injected value (milliseconds). The state machine around FaceHold (in2-7)
// for D3 / B5. States: tracking, holding(reason).
// Per frame a frame is BAD with a reason, or GOOD:
//   fail: the face fails: pose nil (no pose), or head pose / face box not finite.
//   hand: the face box overlaps the hand box by at least FaceHold.overlapThreshold of the face area
//         (FaceHold.intersectionArea, same 1e-9 epsilon as FaceHold; a non-finite hand box counts as no hand).
//   conf: landmark confidence below confThreshold (strict <; NaN counts as below).
// Reason priority when several apply: fail, then hand, then conf. PROPOSAL: fail
// first because with no pose the other two have nothing to describe; hand before conf
// because an occluding hand explains low confidence.
// Entering: a bad frame while tracking enters holding(reason) with the hold start = this frame's clock.
// While holding: the face SHAPE stays the last good one, only the head pose channels update (when
// finite). A bad frame sets the reason to its reason (reason change) and clears the good streak;
// the hold start does not move. A good frame adds one to the streak; at goodFramesToLeave (3)
// consecutive good frames the machine returns to tracking on that frame (2 stay held).
// Log text on every held frame: "[face] hold reason=<fail|hand|conf> ms=<n>" with n the whole
// milliseconds since the hold started (rounded to nearest, never negative; a non-finite or
// earlier clock gives 0). During the good streak the reason is the last bad reason.
import Foundation

struct FaceHoldMachineR1 {
    enum Reason: String, Equatable { case fail, hand, conf }
    enum Mode: Equatable { case tracking, holding(Reason) }

    struct Config: Equatable {
        var confThreshold: Double = 0.4        // from the packet
        var goodFramesToLeave: Int = 3         // from the packet
        var overlapThreshold: Double = FaceHold().overlapThreshold   // 0.20, the in2-7 PROPOSAL
    }

    struct Input {
        var clockMs: Double
        var headPose: [Double]?          // head pose channels; nil = no pose (the face failed)
        var shape: [Double]?             // face shape (landmark values) this frame; read when tracking
        var faceBox: [Double]            // [x, y, w, h]
        var handBox: [Double]?           // nil = no hand
        var landmarkConfidence: Double
    }

    struct State: Equatable {
        var mode: Mode = .tracking
        var holdStartMs: Double = 0
        var goodStreak: Int = 0
        var lastGoodShape: [Double]? = nil
        var lastHeadPose: [Double]? = nil
    }

    struct Output: Equatable {
        let mode: Mode
        let shape: [Double]?             // the shape to use: current when tracking, last good while holding
        let headPose: [Double]?          // latest finite head pose channels, also while holding
        let log: String?                 // set on every held frame
        let heldMs: Int?
        let badReason: Reason?           // this frame's own verdict (nil = good frame)
        let left: Bool                   // true on the frame the hold ended
        let state: State
    }

    let config: Config
    init(config: Config = Config()) { self.config = config }

    private static func finite(_ a: [Double]) -> Bool { a.allSatisfy { $0.isFinite } }

    /// This frame's own verdict, priority fail, hand, conf. nil = good.
    func verdict(_ i: Input) -> Reason? {
        guard let pose = i.headPose, Self.finite(pose), i.faceBox.count == 4, Self.finite(i.faceBox) else { return .fail }
        if let hb = i.handBox, hb.count == 4, Self.finite(hb) {
            let area = i.faceBox[2] * i.faceBox[3]
            let overlap = area > 0 ? FaceHold.intersectionArea(i.faceBox, hb) / area : 0
            if overlap + 1e-9 >= config.overlapThreshold { return .hand }
        }
        if !(i.landmarkConfidence >= config.confThreshold) { return .conf }
        return nil
    }

    func step(_ i: Input, state: State) -> Output {
        var s = state
        let bad = verdict(i)
        // Head pose channels always update when this frame has a finite pose.
        if let p = i.headPose, Self.finite(p) { s.lastHeadPose = p }
        let ms: (Double) -> Int = { start in
            let d = i.clockMs - start
            return d.isFinite && d > 0 ? Int(min(d, 9e15).rounded()) : 0
        }
        var left = false
        switch s.mode {
        case .tracking:
            if let r = bad {
                s.mode = .holding(r); s.holdStartMs = i.clockMs.isFinite ? i.clockMs : 0; s.goodStreak = 0
            } else if let sh = i.shape, Self.finite(sh) {
                s.lastGoodShape = sh
            }
        case .holding(let current):
            if let r = bad {
                s.mode = .holding(r); s.goodStreak = 0
            } else {
                s.goodStreak += 1
                if s.goodStreak >= max(1, config.goodFramesToLeave) {
                    s.mode = .tracking; s.goodStreak = 0; left = true
                    if let sh = i.shape, Self.finite(sh) { s.lastGoodShape = sh }
                } else {
                    s.mode = .holding(current)
                }
            }
        }
        switch s.mode {
        case .tracking:
            let shape = (i.shape.map { Self.finite($0) } ?? false) ? i.shape : s.lastGoodShape
            return Output(mode: .tracking, shape: shape, headPose: s.lastHeadPose, log: nil, heldMs: nil, badReason: bad, left: left, state: s)
        case .holding(let r):
            let n = ms(s.holdStartMs)
            return Output(mode: s.mode, shape: s.lastGoodShape, headPose: s.lastHeadPose,
                          log: "[face] hold reason=\(r.rawValue) ms=\(n)", heldMs: n, badReason: bad, left: false, state: s)
        }
    }
}
