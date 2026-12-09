// FaceHoldWire.swift (in2-148, new, pure, Foundation only). Adapter between the camera helper's IPC face
// frame (CameraHelperIPC.FaceLandmarks / HandPose, both in Camera/Pose.swift) and FaceHoldMachine r2 (in2-34).
// The machine's shape is a flat [Double]; these are the flatten/unflatten pair and the input builder the
// HeadTracker call site uses. Defaults unchanged: FaceHoldMachine() with its own default Config.
import Foundation

enum FaceHoldWire {
    /// The landmark regions in the one fixed order flatten/unflatten use.
    private static func regions(_ l: CameraHelperIPC.FaceLandmarks) -> [[[Double]]?] {
        [l.leftEye, l.rightEye, l.leftPupil, l.rightPupil, l.faceContour, l.leftEyebrow,
         l.rightEyebrow, l.nose, l.noseCrest, l.medianLine, l.outerLips, l.innerLips]
    }

    /// Head pose channels [yaw, pitch, roll]; nil unless Vision estimated all three this frame.
    static func headPose(_ l: CameraHelperIPC.FaceLandmarks) -> [Double]? {
        guard let y = l.yaw, let p = l.pitch, let r = l.roll else { return nil }
        return [y, p, r]
    }

    /// Bounding box [x, y, w, h] of a hand's joints, in the same Vision normalized bottom-left space as
    /// FaceRect.box; nil when there are no usable joints. (The hand frame carries joints, not a box; deriving
    /// the box here is an in2-148 judgment call, flagged in the report.)
    static func handBox(joints: [[Double]]?) -> [Double]? {
        guard let joints else { return nil }
        var minX = Double.greatestFiniteMagnitude, minY = Double.greatestFiniteMagnitude
        var maxX = -Double.greatestFiniteMagnitude, maxY = -Double.greatestFiniteMagnitude
        for j in joints where j.count >= 2 && j[0].isFinite && j[1].isFinite && !(j[0] == 0 && j[1] == 0) {
            minX = min(minX, j[0]); maxX = max(maxX, j[0]); minY = min(minY, j[1]); maxY = max(maxY, j[1])
        }
        guard minX <= maxX, minY <= maxY else { return nil }
        return [minX, minY, maxX - minX, maxY - minY]
    }

    /// The machine input for one landmark-worker frame. `now` is CACurrentMediaTime seconds (Frame.now);
    /// the machine's clock is milliseconds. A frame without landmarks fails (empty box, confidence 0).
    static func input(now: Double, landmarks l: CameraHelperIPC.FaceLandmarks?, handBox: [Double]?) -> FaceHoldMachine.Input {
        FaceHoldMachine.Input(clockMs: now * 1000, headPose: l.flatMap(headPose), shape: l.map(flatten),
                              faceBox: l?.box ?? [], handBox: handBox, landmarkConfidence: l?.landmarksConfidence ?? 0)
    }

    /// Flat layout: box (4), then per optional scalar a present flag 0/1 and the value (yaw, pitch, roll),
    /// then confidence, landmarksConfidence, Double(faceCount), then per region in the fixed order the point
    /// count (-1 = absent) and the x,y pairs. Values are copied bit for bit.
    static func flatten(_ l: CameraHelperIPC.FaceLandmarks) -> [Double] {
        var v: [Double] = l.box
        for s in [l.yaw, l.pitch, l.roll] { v.append(s == nil ? 0 : 1); v.append(s ?? 0) }
        v.append(l.confidence); v.append(l.landmarksConfidence); v.append(Double(l.faceCount))
        for r in regions(l) {
            guard let r else { v.append(-1); continue }
            v.append(Double(r.count))
            for p in r { v.append(contentsOf: p) }
        }
        return v
    }

    /// The held shape back as FaceLandmarks; nil on a malformed vector (wrong length, bad count, non-finite).
    static func unflatten(_ v: [Double]) -> CameraHelperIPC.FaceLandmarks? {
        guard v.count >= 13, v.allSatisfy({ $0.isFinite }) else { return nil }
        var i = 0
        let box = Array(v[0..<4]); i = 4
        func scalar() -> Double?? {
            let present = v[i] == 1, value = v[i + 1]; i += 2
            return present ? .some(value) : .some(nil)
        }
        guard let yaw = scalar(), let pitch = scalar(), let roll = scalar() else { return nil }
        let confidence = v[i], landmarksConfidence = v[i + 1], faceCount = Int(v[i + 2]); i += 3
        var out: [[[Double]]?] = []
        for _ in 0..<12 {
            guard i < v.count else { return nil }
            let n = Int(v[i]); i += 1
            if n == -1 { out.append(nil); continue }
            guard n >= 0, v.count - i >= 2 * n else { return nil }
            var pts: [[Double]] = []
            for _ in 0..<n { pts.append([v[i], v[i + 1]]); i += 2 }
            out.append(pts)
        }
        guard i == v.count else { return nil }
        return CameraHelperIPC.FaceLandmarks(box: box, yaw: yaw, pitch: pitch, roll: roll,
                                             confidence: confidence, landmarksConfidence: landmarksConfidence,
                                             faceCount: faceCount, leftEye: out[0], rightEye: out[1],
                                             leftPupil: out[2], rightPupil: out[3], faceContour: out[4],
                                             leftEyebrow: out[5], rightEyebrow: out[6], nose: out[7],
                                             noseCrest: out[8], medianLine: out[9], outerLips: out[10],
                                             innerLips: out[11])
    }
}
