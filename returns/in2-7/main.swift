// main.swift - in2-7 FaceHold fixtures. Reference values stated per case.
// Tolerance: decisions and reasons are exact; printed overlap fractions are
// compared at 1e-12 where asserted.
import Foundation

var failures = 0
func check(_ name: String, _ cond: Bool, _ detail: String) {
    print("\(cond ? "PASS" : "FAIL") | \(name) | \(detail)")
    if !cond { failures += 1 }
}

let fh = FaceHold()  // maxHoldFrames 10 (proposal), overlapThreshold 0.20 (proposal)
let good: [Double] = [0.1, 0.2, 0.3, 0.01, 0.02, 0.03]
let jump: [Double] = [0.9, -0.8, 0.7, 0.4, -0.3, 0.2]
let face: [Double] = [0, 0, 1, 1]

// 1. Full overlap with a landmark jump -> hold. Reference overlap = 1.0.
let r1 = fh.decide(lastGood: good, raw: jump, faceBox: face, handBox: [0, 0, 1, 1], outlier: true, framesHeldSoFar: 0)
check("full overlap + jump holds", r1.decision == .hold && r1.framesHeld == 1, r1.reason)
check("full overlap fraction", abs(FaceHold.intersectionArea(face, [0, 0, 1, 1]) / 1.0 - 1.0) < 1e-12, "overlap == 1.0 (tol 1e-12)")

// 2. Partial overlap below threshold -> accept. Reference overlap = 0.1 < 0.2.
let r2 = fh.decide(lastGood: good, raw: jump, faceBox: face, handBox: [0.9, 0, 1, 1], outlier: true, framesHeldSoFar: 0)
check("partial overlap accepts", r2.decision == .accept && r2.framesHeld == 0, r2.reason)
check("partial overlap fraction", abs(FaceHold.intersectionArea(face, [0.9, 0, 1, 1]) - 0.1) < 1e-12, "overlap == 0.1 (tol 1e-12)")

// 2b. Overlap exactly at threshold -> hold (>= rule). Reference overlap = 0.2.
let r2b = fh.decide(lastGood: good, raw: jump, faceBox: face, handBox: [0.8, 0, 1, 1], outlier: true, framesHeldSoFar: 0)
check("overlap at threshold holds", r2b.decision == .hold, r2b.reason)

// 3. No hand -> accept even with a jump.
let r3 = fh.decide(lastGood: good, raw: jump, faceBox: face, handBox: nil, outlier: true, framesHeldSoFar: 0)
check("no hand accepts", r3.decision == .accept && r3.reason == "accept: no hand box", r3.reason)

// 4. Jump that passes the outlier test -> accept.
let r4 = fh.decide(lastGood: good, raw: jump, faceBox: face, handBox: [0, 0, 1, 1], outlier: false, framesHeldSoFar: 0)
check("passed outlier accepts", r4.decision == .accept && r4.reason == "accept: pose passed outlier test", r4.reason)

// 5. Hold released after maxHoldFrames (10, proposal).
let r5 = fh.decide(lastGood: good, raw: jump, faceBox: face, handBox: [0, 0, 1, 1], outlier: true, framesHeldSoFar: 10)
check("bound releases", r5.decision == .accept && r5.reason == "accept: hold bound reached (10 frames)", r5.reason)
let r5b = fh.decide(lastGood: good, raw: jump, faceBox: face, handBox: [0, 0, 1, 1], outlier: true, framesHeldSoFar: 9)
check("frame 9 of 10 still holds", r5b.decision == .hold && r5b.framesHeld == 10, r5b.reason)

// 6. Non-finite input -> accept, reason names it.
let r6a = fh.decide(lastGood: good, raw: [0.1, .nan, 0.3, 0, 0, 0], faceBox: face, handBox: [0, 0, 1, 1], outlier: true, framesHeldSoFar: 0)
let r6b = fh.decide(lastGood: good, raw: jump, faceBox: [0, 0, .infinity, 1], handBox: [0, 0, 1, 1], outlier: true, framesHeldSoFar: 0)
let r6c = fh.decide(lastGood: good, raw: jump, faceBox: face, handBox: [.nan, 0, 1, 1], outlier: true, framesHeldSoFar: 0)
check("non-finite raw accepts", r6a.decision == .accept && r6a.reason == "accept: non-finite input", r6a.reason)
check("non-finite face box accepts", r6b.decision == .accept && r6b.reason == "accept: non-finite input", r6b.reason)
check("non-finite hand box accepts", r6c.decision == .accept && r6c.reason == "accept: non-finite input", r6c.reason)

// 7. Hand leaves -> accept next frame, hold counter resets.
let s1 = fh.decide(lastGood: good, raw: jump, faceBox: face, handBox: [0, 0, 1, 1], outlier: true, framesHeldSoFar: 0)
let s2 = fh.decide(lastGood: good, raw: jump, faceBox: face, handBox: nil, outlier: true, framesHeldSoFar: s1.framesHeld)
check("hand leaves accepts next frame", s1.decision == .hold && s2.decision == .accept && s2.framesHeld == 0,
      "frame1: \(s1.reason) -> frame2: \(s2.reason)")

print(failures == 0 ? "ALL PASS (8 cases, 11 assertions)" : "FAILURES: \(failures)")
