// Wire90Frames.swift (in2-33). TEST SUPPORT ONLY, no product use. Pure, Foundation only.
// A deterministic 90-frame script run through WireFrameStep (in2-28), HandInputChoice (in2-26) and
// EyeRectResolver (in2-27). No clock, no random source: every value is a function of the frame number.
import Foundation

struct Wire90Frames {
    struct FrameLine: Equatable {
        let text: String
        let inputCount: Int
        let stamps: Int
        let capped: Int
        let removed: Int
        var countsAddUp: Bool { stamps + capped + removed == inputCount }
    }

    static let frameCount = 90
    /// Frames where the hand is missing (dropouts).
    static func handMissing(_ f: Int) -> Bool { (10...14).contains(f) || (40...44).contains(f) || f == 70 || f == 71 }
    /// Frames where the hand box overlaps the face box.
    static func handOverlapsFace(_ f: Int) -> Bool { (20...35).contains(f) }
    static func poseOutlier(_ f: Int) -> Bool { (20...29).contains(f) }
    static func poseMissing(_ f: Int) -> Bool { (50...53).contains(f) }
    static func lowConfidence(_ f: Int) -> Bool { (60...62).contains(f) }
    static func meshRoleMissing(_ f: Int) -> Bool { (30...32).contains(f) }
    static func meshZMissing(_ f: Int) -> Bool { (45...47).contains(f) }
    static func nonFiniteJoint(_ f: Int) -> Bool { f == 80 }
    static func capSmall(_ f: Int) -> Bool { (60...69).contains(f) }

    static let meshRoles: [String] = {
        var seen: [String] = []
        for (a, b) in MeshTriangles.edgeNames {
            if !seen.contains(a) { seen.append(a) }
            if !seen.contains(b) { seen.append(b) }
        }
        return seen
    }()

    static func handPoints(_ f: Int) -> [HandPoint] {
        var out: [HandPoint] = []
        let n = HandDepthStyle.jointOrder.count
        for i in 0..<n {
            let finger = Double(i % 5), seg = Double(i / 5)
            var x = 0.3 + 0.1 * finger + 0.002 * Double(f % 7)
            let y = 0.4 + 0.05 * seg + 0.001 * Double(f % 5)
            if nonFiniteJoint(f) && i == 3 { x = Double.nan }
            out.append(HandPoint(x: x, y: y, z: 0.01 * Double(i), confidence: 0.9))
        }
        return out
    }

    static func meshPoints(_ f: Int) -> [String: WireStroker.Point] {
        var d: [String: WireStroker.Point] = [:]
        for (i, r) in meshRoles.enumerated() {
            if meshRoleMissing(f) && i % 9 == 0 { continue }
            let a = Double(i) * 0.37 + Double(f) * 0.01
            d[r] = WireStroker.Point(x: 0.5 + 0.3 * cos(a), y: 0.5 + 0.3 * sin(a * 1.3))
        }
        if (75...77).contains(f), let p0 = d[meshRoles[0]] { d[meshRoles[1]] = p0 }   // zero-length edge: unstampable
        return d
    }

    static func meshZ(_ f: Int) -> [String: Double]? {
        if meshZMissing(f) { return nil }
        var d: [String: Double] = [:]
        for (i, r) in meshRoles.enumerated() { d[r] = 0.2 * sin(Double(i) * 0.7 + Double(f) * 0.05) }
        return d
    }

    static func eyeLines(_ f: Int) -> [String] {
        let dx = Double(f % 10)
        let l = String(format: "eye=L %.1f 100.0 40.0 20.0", 200.0 + dx)
        let r = String(format: "eye=R %.1f 100.0 40.0 20.0", 300.0 + dx)
        if (25...27).contains(f) { return ["noise line", l] }          // right eye missing
        if f == 66 { return ["eye=L 1 2 three 4", r] }                  // malformed left line
        return [l, "other message content", r]
    }

    /// Runs all 90 frames; returns one line per frame.
    static func run() -> [FrameLine] {
        let step = WireFrameStep()
        let choice = HandInputChoice()
        var state = WireFrameStep.State()
        var cstate = HandInputChoice.State()
        var result: [FrameLine] = []
        for f in 0..<frameCount {
            let hasHand = !handMissing(f)
            let overlap = handOverlapsFace(f)
            let raw: [Double] = poseOutlier(f) ? [5, 5, 5, 5, 5, 5] : [0, 0, 0, 0, 0, 0]
            let handBox: [Double]? = hasHand ? (overlap ? [0.4, 0.4, 0.3, 0.3] : [0.8, 0.8, 0.1, 0.1]) : nil
            var inp = WireFrameStep.Input(lastGoodPose: [0, 0, 0, 0, 0, 0], rawPose: raw, outlier: poseOutlier(f),
                                          faceBox: [0.3, 0.3, 0.4, 0.4], handJoints: hasHand ? handPoints(f) : nil,
                                          handBox: handBox, wireWeight: 0.5)
            inp.face = WireFrameStep.FaceState(elapsedMs: Double(f) * 33.0,
                                               headPose: poseMissing(f) ? nil : [0, 0, 0, 0, 0, 0],
                                               shape: [Double(f) * 0.01, 0.5],
                                               landmarkConfidence: lowConfidence(f) ? 0.2 : 0.9)
            inp.meshPoints = meshPoints(f)
            inp.meshZ = meshZ(f)
            inp.fill = TriangleShade()
            var cfg = WireGlyphRun.Config()
            if capSmall(f) { cfg.maxStamps = 40 }
            inp.glyphConfig = cfg
            let out = step.step(inp, state: state)
            state = out.state
            // hand input choice: copy buffer sees the hand, the full buffer sees it only on some frames
            let n = (hasHand && !(36...39).contains(f)) ? 1 : 0                 // copy buffer misses the hand on 36...39
            let fullN = (hasHand && (f % 4 != 0 || (36...39).contains(f))) ? 1 : 0
            let fullW: Double = f == 55 ? 0 : 1920
            let obs = HandInputChoice.Observation(worker: "hand", copy: .init(count: n, width: 640, height: 480),
                                                  full: .init(count: fullN, width: fullW, height: 1080),
                                                  orientation: "up", mirrored: false)
            let (dec, ns) = choice.decide(obs, state: cstate)
            cstate = ns
            let eye = EyeRectResolver.resolve(lines: eyeLines(f), frameWidth: 640, frameHeight: 480)
            let g = out.glyphRun
            let stamps = g?.stamps.count ?? 0, capped = g?.droppedByCap ?? 0, removed = g?.removedUnstampable ?? 0
            let inCount = g?.inputCount ?? 0
            let mode = out.faceHold.map { "\($0.mode)" } ?? "none"
            let text = String(format: "F%02d hold=%@/%@ buf=%@ in=%d stamps=%d capped=%d removed=%d skipped=%d fill=%d eye=%@ pub=%@ rej=%d",
                              f, mode, out.hold.decision.rawValue, dec.buffer.rawValue, inCount, stamps, capped, removed,
                              out.meshEdgesSkipped, out.fill?.triangles.count ?? -1, eye.log, eye.published ? "yes" : "no", eye.rejectedLines.count)
            result.append(FrameLine(text: text, inputCount: inCount, stamps: stamps, capped: capped, removed: removed))
        }
        return result
    }
}
