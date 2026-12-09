// FaceHold.swift
// Pure rule: hold the last good face pose while a hand box overlaps the face box.
// Foundation only. No product types; boxes and channels are plain arrays.
// Packet: in2-7 (dia-20261207-1415). Lab: in2.
import Foundation

/// Decides, per frame, whether a dropped (outlier) face pose should be held
/// because a hand is occluding the face, or accepted through.
///
/// Boxes are [x, y, width, height] in any consistent coordinate space.
/// Pose channels are the six PoseContinuity channels; only finiteness is read here.
struct FaceHold {
    enum Decision: String, Equatable {
        case hold
        case accept
    }

    struct Result: Equatable {
        let decision: Decision
        let reason: String
        /// Frames held after this frame: framesHeldSoFar + 1 on hold, 0 on accept.
        let framesHeld: Int
    }

    /// PROPOSAL: hold bound. At 30-60 fps this is ~0.17-0.33 s of occlusion.
    let maxHoldFrames: Int
    /// PROPOSAL: minimum intersection-over-face-area fraction that counts as
    /// "hand on face". Below this the hand is treated as not occluding.
    let overlapThreshold: Double

    init(maxHoldFrames: Int = 10, overlapThreshold: Double = 0.20) {
        self.maxHoldFrames = max(0, maxHoldFrames)
        self.overlapThreshold = overlapThreshold
    }

    /// Intersection area of two [x, y, w, h] boxes; 0 when they do not overlap.
    static func intersectionArea(_ a: [Double], _ b: [Double]) -> Double {
        let x1 = max(a[0], b[0]), y1 = max(a[1], b[1])
        let x2 = min(a[0] + a[2], b[0] + b[2]), y2 = min(a[1] + a[3], b[1] + b[3])
        return max(0, x2 - x1) * max(0, y2 - y1)
    }

    /// - Parameters:
    ///   - lastGood: last good pose channels (6 values).
    ///   - raw: raw pose channels this frame (6 values).
    ///   - faceBox: face box [x, y, w, h].
    ///   - handBox: hand box [x, y, w, h], nil = no hand this frame.
    ///   - outlier: the outlier verdict PoseContinuity.accept already returned
    ///     (true = this frame's channels were dropped as a one-frame impulse).
    ///   - framesHeldSoFar: how many consecutive frames have already been held.
    func decide(lastGood: [Double], raw: [Double], faceBox: [Double], handBox: [Double]?,
                outlier: Bool, framesHeldSoFar: Int) -> Result {
        // Non-finite or malformed input never holds; the reason names it.
        let boxesFinite = faceBox.count == 4 && faceBox.allSatisfy { $0.isFinite }
            && (handBox == nil || (handBox!.count == 4 && handBox!.allSatisfy { $0.isFinite }))
        guard lastGood.count == 6, raw.count == 6,
              lastGood.allSatisfy({ $0.isFinite }), raw.allSatisfy({ $0.isFinite }),
              boxesFinite else {
            return Result(decision: .accept, reason: "accept: non-finite input", framesHeld: 0)
        }
        // A jump that passed the outlier test is a real pose, not an occlusion artifact.
        guard outlier else {
            return Result(decision: .accept, reason: "accept: pose passed outlier test", framesHeld: 0)
        }
        // No hand present: a landmark jump is not held.
        guard let hand = handBox else {
            return Result(decision: .accept, reason: "accept: no hand box", framesHeld: 0)
        }
        // Overlap is measured against the face box area.
        let faceArea = faceBox[2] * faceBox[3]
        let overlap = faceArea > 0 ? Self.intersectionArea(faceBox, hand) / faceArea : 0
        // Threshold comparison carries a 1e-9 epsilon so an exact-boundary
        // overlap is not rejected by floating point rounding.
        guard overlap + 1e-9 >= overlapThreshold else {
            return Result(decision: .accept,
                          reason: "accept: overlap \(overlap) below threshold \(overlapThreshold)",
                          framesHeld: 0)
        }
        // Bounded hold: release after maxHoldFrames.
        guard framesHeldSoFar < maxHoldFrames else {
            return Result(decision: .accept,
                          reason: "accept: hold bound reached (\(maxHoldFrames) frames)",
                          framesHeld: 0)
        }
        return Result(decision: .hold,
                      reason: "hold: hand overlaps face (overlap \(overlap)), frame \(framesHeldSoFar + 1)/\(maxHoldFrames)",
                      framesHeld: framesHeldSoFar + 1)
    }
}
