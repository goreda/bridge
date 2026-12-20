// Camera/Wireframe.swift
// Camera wireframe layers: hand joints, head box with pose axes, eye contours with pupils, drawn over the picture.
// Uses: AppKit, Foundation, QuartzCore, App, Camera, Player, UI, ScreenCapture, ThreeD
// Engine: none
import AppKit
import Foundation
import QuartzCore
import CoreText

// Set camera-overlays (owner 2026-12-05 23:37 and 23:47: "separate white wireframe layers (lines, circles for control
// points) for hand gestures, head tracking and blink, over the camera picture and over a playing film while the camera
// reads in the background"). Four independent layers (hand, head = the face landmarks, blink = the eyes, pose = the face
// box with the axes); each one turns on its own detector in the camera helper, so a layer
// also works over a film. The geometry below is pure (Foundation types only) and is pinned by
// Tests/gorTests/CameraWireframeChecks.swift; the view and the switch are the only AppKit parts.
//
// Coordinates. A shape lives in picture units: x and y both 0...1, origin top-left, the camera picture UNMIRRORED (what
// Vision saw). Mirroring is applied only when a path is made for the view, so a shape never depends on the mirror choice.
// A circle radius is a fraction of the picture width.

/// The five layers (hand, head, blink, pose, mesh), in the order of the helper's detectors (set camera-wire-pose: pose is the rectangle pass).
enum WireLayerKind: Int, CaseIterable {
    case hand, head, blink, pose, mesh
    var title: String {
        switch self {
        case .hand: return "hand"
        case .head: return "head"
        case .blink: return "blink"
        case .pose: return "pose"
        case .mesh: return "mesh"
        }
    }
}

struct WireCircle: Equatable {
    var center: CGPoint
    var radius: CGFloat
}

/// What one layer draws for one camera frame.
struct WireShape: Equatable {
    var lines: [[CGPoint]] = []
    var circles: [WireCircle] = []
    /// Camera picture width / height; the view fits this aspect inside the picture rectangle it is given.
    var aspect: CGFloat = 16.0 / 9.0
    /// Owner 2026-12-06 20:37 point 11: the role of each line, parallel to `lines` (WirePoseRole raw values); empty = every line untagged (0).
    var lineRoles: [UInt8] = []
    var isEmpty: Bool { lines.isEmpty && circles.isEmpty }
    func role(of index: Int) -> UInt8 { index < lineRoles.count ? lineRoles[index] : 0 }
    /// The same shape with only the lines of one role (circles kept for role 0).
    func filtered(role r: UInt8) -> WireShape {
        var out = WireShape()
        out.aspect = aspect
        out.lines = lines.indices.filter { role(of: $0) == r }.map { lines[$0] }
        if r == 0 { out.circles = circles }
        return out
    }
}

/// Owner 2026-12-06 20:37 point 11: the pose layer's lines. The box is a grey; x, y and z take the spine traffic colours
/// (quit, minimize, fullscreen: SpineTrafficColors, the one shared source).
enum WirePoseRole: UInt8, CaseIterable {
    case box = 0, x, y, z
    var color: NSColor {
        switch self {
        case .box: return SpineTrafficColors.poseGrey
        case .x: return SpineTrafficColors.quit
        case .y: return SpineTrafficColors.minimize
        case .z: return SpineTrafficColors.fullscreen
        }
    }
}

enum WireGeometry {
    // First values, tuned from the [wire] log lines on the owner's Mac.
    /// A hand joint below this confidence is not drawn (the gesture recognizer uses the same 0.3).
    static let handPointConfidence: Double = 0.3
    /// Eye landmarks below this confidence are not drawn: a wrong contour flickers more than none.
    static let landmarksConfidence: Double = 0.4
    /// A frame older than this (seconds, host minus capture) is not drawn; the gesture recognizer reads the same 0.3 s.
    static let maxFrameAge: Double = 0.3
    /// Head pose axes are this fraction of the face box width long.
    static let axisLengthOfBoxWidth: Double = 0.6
    /// Set camera-dots (owner 2026-12-06 11:17): one dot size for every layer, the face's ratio (0.3 percent of the picture
    /// width): hand joints, pupils and face points. The line is derived from the dot (WireWeight.dotToLine).
    static let dotRadius: CGFloat = 0.0025   // owner 2026-12-06 11:33: between 0.2% and 0.3% of the picture width
    static let handJointRadius: CGFloat = dotRadius

    /// Vision point (normalized, origin bottom-left) -> picture unit (origin top-left).
    static func unit(_ x: Double, _ y: Double) -> CGPoint { CGPoint(x: x, y: 1 - y) }

    /// Bones as runs of joints; a run breaks where a joint is missing. The palm outline closes at the wrist.
    static let handChains: [[HandJoint]] = [
        [.wrist, .thumbCMC, .thumbMP, .thumbIP, .thumbTip],
        [.indexMCP, .indexPIP, .indexDIP, .indexTip],
        [.middleMCP, .middlePIP, .middleDIP, .middleTip],
        [.ringMCP, .ringPIP, .ringDIP, .ringTip],
        [.littleMCP, .littlePIP, .littleDIP, .littleTip],
        [.wrist, .thumbCMC, .indexMCP, .middleMCP, .ringMCP, .littleMCP, .wrist],
    ]

    /// Hand layer: 21 joints as circles, the bones as lines. nil when no joint is confident.
    static func hand(joints: [[Double]], aspect: CGFloat) -> WireShape? {
        guard joints.count == HandJoint.allCases.count else { return nil }
        func point(_ joint: HandJoint) -> CGPoint? {
            let value: [Double] = joints[joint.rawValue]
            guard value.count >= 3, value[2] >= handPointConfidence else { return nil }
            return unit(value[0], value[1])
        }
        var shape = WireShape()
        shape.aspect = aspect
        for chain in handChains {
            var run: [CGPoint] = []
            for joint in chain {
                if let p = point(joint) {
                    run.append(p)
                } else {
                    if run.count > 1 { shape.lines.append(run) }
                    run = []
                }
            }
            if run.count > 1 { shape.lines.append(run) }
        }
        for joint in HandJoint.allCases {
            if let p = point(joint) { shape.circles.append(WireCircle(center: p, radius: handJointRadius)) }
        }
        return shape.isEmpty ? nil : shape
    }

    /// The face's three axes projected on the picture (orthographic), as unit vectors with y UP: right, up, nose.
    /// Conventions are the measured ones of HeadTracker (2026-11-09, upright unmirrored buffer): yaw and roll positive are
    /// counterclockwise, pitch positive is a nod down; a user looking to their right gives a NEGATIVE yaw, which puts the
    /// nose on the image's left. Rotation: roll about z after pitch about x after yaw about y.
    static func headAxes(yaw: Double, pitch: Double, roll: Double) -> [(x: Double, y: Double)] {
        func rotate(_ v: (Double, Double, Double)) -> (x: Double, y: Double) {
            let (x0, y0, z0) = v
            let x1: Double = x0 * cos(yaw) + z0 * sin(yaw)          // yaw about y
            let z1: Double = -x0 * sin(yaw) + z0 * cos(yaw)
            let y2: Double = y0 * cos(pitch) - z1 * sin(pitch)       // pitch about x
            let x3: Double = x1 * cos(roll) - y2 * sin(roll)         // roll about z
            let y3: Double = x1 * sin(roll) + y2 * cos(roll)
            return (x: x3, y: y3)
        }
        return [rotate((1, 0, 0)), rotate((0, 1, 0)), rotate((0, 0, 1))]
    }

    /// Head layer: the face box and, when the pose is known, the three axes from the box centre. nil without a box.
    static func head(box: [Double], yaw: Double?, pitch: Double?, roll: Double?, aspect: CGFloat) -> WireShape? {
        guard box.count == 4, box[2] > 0, box[3] > 0 else { return nil }
        let x0: Double = box[0], y0: Double = box[1]
        let x1: Double = box[0] + box[2], y1: Double = box[1] + box[3]
        var shape = WireShape()
        shape.aspect = aspect
        shape.lines.append([unit(x0, y0), unit(x1, y0), unit(x1, y1), unit(x0, y1), unit(x0, y0)])
        if let yaw, let pitch, let roll {
            let centre: CGPoint = unit(box[0] + box[2] / 2, box[1] + box[3] / 2)
            let length: Double = axisLengthOfBoxWidth * box[2]
            shape.lineRoles = [WirePoseRole.box.rawValue]
            for (i, axis) in headAxes(yaw: yaw, pitch: pitch, roll: roll).enumerated() {
                shape.lineRoles.append(UInt8(i + 1))
                // y is up in the axis, down in picture units; one height unit is 1/aspect width units.
                let end: CGPoint = CGPoint(x: centre.x + CGFloat(length * axis.x),
                                           y: centre.y - CGFloat(length * axis.y) * aspect)
                shape.lines.append([centre, end])
            }
        }
        return shape
    }

    /// Blink layer: each eye contour as a closed line and a circle on the pupil (the eye centre when there is no pupil
    /// landmark). Landmark points are relative to the face box, like VNFaceLandmarkRegion2D.normalizedPoints.
    static func blink(landmarks: CameraHelperIPC.FaceLandmarks, aspect: CGFloat) -> WireShape? {
        let box: [Double] = landmarks.box
        guard box.count == 4, landmarks.landmarksConfidence >= landmarksConfidence else { return nil }
        func place(_ p: [Double]) -> (x: Double, y: Double)? {
            guard p.count >= 2 else { return nil }
            return (x: box[0] + p[0] * box[2], y: box[1] + p[1] * box[3])
        }
        func mean(_ points: [(x: Double, y: Double)]) -> (x: Double, y: Double)? {
            guard !points.isEmpty else { return nil }
            let n: Double = Double(points.count)
            return (x: points.reduce(0.0) { $0 + $1.x } / n, y: points.reduce(0.0) { $0 + $1.y } / n)
        }
        var shape = WireShape()
        shape.aspect = aspect
        let eyes: [([[Double]]?, [[Double]]?)] = [(landmarks.leftEye, landmarks.leftPupil), (landmarks.rightEye, landmarks.rightPupil)]
        for (eye, pupil) in eyes {
            guard let eye else { continue }
            let points: [(x: Double, y: Double)] = eye.compactMap(place)
            guard points.count > 2 else { continue }
            var contour: [CGPoint] = points.map { unit($0.x, $0.y) }
            contour.append(contour[0])
            shape.lines.append(contour)
            let centre: (x: Double, y: Double)? = mean((pupil ?? []).compactMap(place)) ?? mean(points)
            if let centre {
                shape.circles.append(WireCircle(center: unit(centre.x, centre.y), radius: dotRadius))
            }
        }
        return shape.isEmpty ? nil : shape
    }

    /// Set camera-face: every Vision face landmark region as returned, nothing added, MINUS the eyes and pupils: those are
    /// the blink layer's (owner 2026-12-08 03:25 tour item 1 - the eye contour came out of head AND blink on the same frame,
    /// the owner's overlapping picture). Closed loops: eyebrows, nose, outer and inner lips; open lines: face contour, nose
    /// crest, median line. Each point is a dot. Points are relative to the face box like VNFaceLandmarkRegion2D.normalizedPoints.
    /// nil below the landmark confidence.
    static let faceDotRadius: CGFloat = dotRadius
    static func face(landmarks: CameraHelperIPC.FaceLandmarks, aspect: CGFloat) -> WireShape? {
        let box: [Double] = landmarks.box
        guard box.count == 4, landmarks.landmarksConfidence >= landmarksConfidence else { return nil }
        func place(_ p: [Double]) -> CGPoint? {
            guard p.count >= 2 else { return nil }
            return unit(box[0] + p[0] * box[2], box[1] + p[1] * box[3])
        }
        var shape = WireShape()
        shape.aspect = aspect
        let regions: [(points: [[Double]]?, closed: Bool)] = [
            (landmarks.faceContour, false), (landmarks.leftEyebrow, true), (landmarks.rightEyebrow, true),
            (landmarks.nose, true), (landmarks.noseCrest, false),
            (landmarks.medianLine, false), (landmarks.outerLips, true), (landmarks.innerLips, true),
        ]
        for region in regions {
            guard let raw = region.points else { continue }
            let points: [CGPoint] = raw.compactMap(place)
            guard !points.isEmpty else { continue }
            if points.count > 1 { shape.lines.append(region.closed && points.count > 2 ? points + [points[0]] : points) }
            for p in points { shape.circles.append(WireCircle(center: p, radius: faceDotRadius)) }
        }
        return shape.isEmpty ? nil : shape
    }

    /// Set camera-face measurement: the real point count of every Vision region of one frame, one line.
    static func faceCountsLine(_ l: CameraHelperIPC.FaceLandmarks) -> String {
        let parts: [(String, [[Double]]?)] = [
            ("faceContour", l.faceContour), ("leftEyebrow", l.leftEyebrow), ("rightEyebrow", l.rightEyebrow),
            ("leftEye", l.leftEye), ("rightEye", l.rightEye), ("leftPupil", l.leftPupil), ("rightPupil", l.rightPupil),
            ("nose", l.nose), ("noseCrest", l.noseCrest), ("medianLine", l.medianLine),
            ("outerLips", l.outerLips), ("innerLips", l.innerLips),
        ]
        let total: Int = parts.reduce(0) { $0 + ($1.1?.count ?? 0) }
        let names: String = parts.map { "\($0.0)=\($0.1?.count ?? 0)" }.joined(separator: " ")
        return "[camera] face landmarks: \(names) sum=\(total) confidence=\(String(format: "%.2f", l.landmarksConfidence))"
    }

    /// The largest rectangle of the given aspect inside `rect`, centred. The camera in the player fills the picture
    /// rectangle exactly; over a film the camera picture is fitted inside the film's rectangle.
    static func fit(aspect: CGFloat, in rect: CGRect) -> CGRect {
        guard aspect > 0, rect.width > 0, rect.height > 0 else { return rect }
        if rect.width / rect.height > aspect {
            let width: CGFloat = rect.height * aspect
            return CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: rect.height)
        }
        let height: CGFloat = rect.width / aspect
        return CGRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height)
    }

    /// Owner 2026-12-06 20:37 point 8, evidenced by the owner's log (film-frame layout=3: the chrome rect is not 16:9 and the
    /// camera fills it, cropped): the smallest rectangle of the given aspect that covers `rect`, centred (centre-cover). It may be
    /// larger than `rect` on one axis. Assumes a centre crop; if the crop is tracked (crop-fit target_x/y) check after the next test.
    static func cover(aspect: CGFloat, in rect: CGRect) -> CGRect {
        guard aspect > 0, rect.width > 0, rect.height > 0 else { return rect }
        if rect.width / rect.height > aspect {
            let height: CGFloat = rect.width / aspect
            return CGRect(x: rect.minX, y: rect.midY - height / 2, width: rect.width, height: height)
        }
        let width: CGFloat = rect.height * aspect
        return CGRect(x: rect.midX - width / 2, y: rect.minY, width: width, height: rect.height)
    }

    /// A picture unit -> a point of a view whose origin is bottom-left (AppKit default); `mirrored` flips x.
    static func viewPoint(_ p: CGPoint, in fitted: CGRect, mirrored: Bool) -> CGPoint {
        CGPoint(x: fitted.minX + (mirrored ? 1 - p.x : p.x) * fitted.width,
                y: fitted.maxY - p.y * fitted.height)
    }

    /// Set camera-wire-tune (owner 2026-12-17 13:43 item 3): the rectangle a shape actually covers, in the same view points `path`
    /// draws with. nil for an empty shape.
    static func drawnBounds(_ shape: WireShape, in fitted: CGRect, mirrored: Bool) -> CGRect? {
        var minX = CGFloat.greatestFiniteMagnitude, minY = minX, maxX = -minX, maxY = -minX
        var any = false
        func take(_ p: CGPoint) {
            let v: CGPoint = viewPoint(p, in: fitted, mirrored: mirrored)
            minX = min(minX, v.x); maxX = max(maxX, v.x); minY = min(minY, v.y); maxY = max(maxY, v.y); any = true
        }
        for line in shape.lines { for p in line { take(p) } }
        for c in shape.circles {
            let v: CGPoint = viewPoint(c.center, in: fitted, mirrored: mirrored)
            let r: CGFloat = c.radius * fitted.width
            minX = min(minX, v.x - r); maxX = max(maxX, v.x + r); minY = min(minY, v.y - r); maxY = max(maxY, v.y + r); any = true
        }
        return any ? CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY) : nil
    }

    static func path(_ shape: WireShape, in rect: CGRect, mirrored: Bool, radiusScale: CGFloat = 1, minRadius: CGFloat = 0, lines: Bool = true, dots: Bool = true, cover: Bool = false) -> CGPath {
        let fitted: CGRect = cover ? WireGeometry.cover(aspect: shape.aspect, in: rect) : fit(aspect: shape.aspect, in: rect)
        let path = CGMutablePath()
        for line in shape.lines where lines {
            guard let first = line.first else { continue }
            path.move(to: viewPoint(first, in: fitted, mirrored: mirrored))
            for p in line.dropFirst() { path.addLine(to: viewPoint(p, in: fitted, mirrored: mirrored)) }
        }
        for circle in shape.circles where dots {
            let c: CGPoint = viewPoint(circle.center, in: fitted, mirrored: mirrored)
            let r: CGFloat = max(circle.radius * fitted.width * radiusScale, minRadius)
            path.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
        }
        return path
    }

    /// Set camera-wire-3d: one path drawing the shape into every rectangle (2D: one; SBS: both eye bands).
    static func path(_ shape: WireShape, in rects: [CGRect], mirrored: Bool, radiusScale: CGFloat = 1, minRadius: CGFloat = 0, lines: Bool = true, dots: Bool = true, cover: Bool = false) -> CGPath {
        let combined = CGMutablePath()
        for rect in rects {
            combined.addPath(path(shape, in: rect, mirrored: mirrored, radiusScale: radiusScale, minRadius: minRadius, lines: lines, dots: dots, cover: cover))
        }
        return combined
    }

    // Owner 2026-12-06 20:37 point 1, approved in renders 20:03-21:04 (v12 planes, v14 sparse outline; the owner's rules: symmetric, a
    // sparse deliberate outline, upper and lower lip lines with the same number of points so the mouth opens, no nose-to-mouth ties,
    // a diamond eye that closes, nose = tip + one wing each side, no nearest-neighbour ties). The mesh is a FIXED edge table by landmark
    // role: no Delaunay, nothing recomputed from geometry per frame, so it cannot flicker, cross the mouth opening or go asymmetric.
    // Roles are found per region from the landmarks' own geometry (sorted by x, split by the lip corner line) so a head turn or roll
    // does not change the table. If a region has too few points the mesh is not drawn at all (never wrong lines).
    /// The contour points kept (of Vision's 17, scaled to the actual count): ear, temple, jaw, chin and the mirror.
    static let meshContourKeep: [Int] = [0, 3, 6, 8, 10, 13, 16]
    /// The fixed edge table (69 -> 49 on 2026-12-08, fix-round review): 20 edges pruned because they drew another
    /// layer's own geometry (owner 03:25 tour item 1: two layers never draw the same segment): the 6 brow-chain edges
    /// (brows have exactly 4 points taken in x order, so the chain IS head's brow outline), the 6 lip-ring edges that
    /// coincide with head's outer-lip polyline on Vision's 14-point layout (CR-OU3, OU2-OU1, OU0-CL, CL-OD0, OD1-OD2,
    /// CR-OD3), and the 8 eye-diamond edges (the eyes are the blink layer's). The eyes stay anchored by the chord edges
    /// (C1-LEl, LB1-LEt, NL-LEr, ...). Any residual data-dependent coincidence is what the live overlap= audit counts.
    static let meshEdgeNames: [(String, String)] = [
        ("C0", "C1"), ("C1", "C2"), ("C1", "LB0"), ("C1", "NL"), ("C1", "LEl"), ("C1", "LEb"),
        ("C2", "C3"), ("C2", "CL"), ("C2", "OD0"), ("C3", "C4"), ("C3", "OD1"), ("C3", "OD2"),
        ("C4", "C5"), ("C4", "CR"), ("C4", "OD3"), ("C5", "C6"), ("C5", "RB3"), ("C5", "NR"),
        ("C5", "REr"), ("C5", "REb"), ("LB0", "LEl"), ("LB1", "LEt"),
        ("LB3", "RB0"), ("LB3", "NT"), ("LB3", "LEr"), ("RB0", "NT"),
        ("RB0", "REl"), ("RB2", "REt"), ("RB3", "REr"), ("NL", "NT"),
        ("NL", "LEr"), ("NR", "NT"), ("NR", "REl"), ("CR", "IR"),
        ("OU3", "OU2"), ("OU2", "IU1"), ("OU1", "OU0"), ("OU1", "IU0"),
        ("CL", "IL"), ("OD0", "OD1"), ("OD1", "ID0"), ("OD2", "OD3"),
        ("OD2", "ID1"), ("IR", "IU1"), ("IR", "ID1"), ("IU1", "IU0"), ("IU0", "IL"), ("IL", "ID0"),
        ("ID0", "ID1"),
    ]

    /// Pure: the named mesh points of one face, or nil when a region is missing or too small.
    static func meshRoles(landmarks: CameraHelperIPC.FaceLandmarks) -> [String: CGPoint]? {
        let box: [Double] = landmarks.box
        guard box.count == 4, box[2] > 0, box[3] > 0, landmarks.landmarksConfidence >= landmarksConfidence else { return nil }
        func region(_ r: [[Double]]?) -> [CGPoint] {
            (r ?? []).filter { $0.count >= 2 }.map { unit(box[0] + $0[0] * box[2], box[1] + $0[1] * box[3]) }
        }
        func even(_ a: [CGPoint], _ k: Int, of n: Int) -> CGPoint { a[Int((Double(k) * Double(a.count - 1) / Double(max(1, n - 1))).rounded())] }
        // Plausibility gate (owner 2026-12-07 18:06: the mesh "moved upward, separated" over motionless control points and he
        // calls it a code bug). The 17:48 session's "[wire] mesh roles" lines carry one frame with the lips fully ABOVE the
        // nose in picture units (lips y 0.54-0.66, nose y 0.32-0.52) - no head pose does that; the pose worker's rectangles
        // stayed put, so the face-landmarks worker fed one impossible frame. Drop the whole frame only on complete inversion
        // (the nose's highest point below the lips' lowest), so a far-tilted head still draws; the view keeps the last
        // plausible mesh until staleSeconds.
        // Picture units are y-DOWN (unit() maps Vision's y-up box-relative points to y-down): "highest" is the SMALLEST y.
        // 2026-12-08 fix-round: the condition below was inverted since 1f86d6093 - it dropped every normal face (nose's LOWEST
        // above the lips' HIGHEST) and kept the impossible one, so no normal frame ever produced roles after 12-07 18:08.
        let noseRegion = region(landmarks.nose), lipsRegion = region(landmarks.outerLips)
        if !noseRegion.isEmpty, !lipsRegion.isEmpty,
           let noseHighest = noseRegion.min(by: { $0.y < $1.y }), let lipsLowest = lipsRegion.max(by: { $0.y < $1.y }),
           noseHighest.y > lipsLowest.y { return nil }
        var out: [String: CGPoint] = [:]
        let contour = region(landmarks.faceContour)
        guard contour.count >= 9 else { return nil }
        for (q, k) in meshContourKeep.enumerated() { out["C\(q)"] = contour[Int((Double(k) * Double(contour.count - 1) / 16.0).rounded())] }
        // brows: the one with the smaller mean x is the picture-left one; 4 points each, sorted by x
        let b1 = region(landmarks.leftEyebrow), b2 = region(landmarks.rightEyebrow)
        guard b1.count >= 4, b2.count >= 4 else { return nil }
        func meanX(_ a: [CGPoint]) -> CGFloat { a.reduce(0) { $0 + $1.x } / CGFloat(a.count) }
        let (bl, br) = meanX(b1) <= meanX(b2) ? (b1, b2) : (b2, b1)
        for (prefix, brow) in [("LB", bl), ("RB", br)] {
            let sorted = brow.sorted { $0.x < $1.x }
            for k in 0..<4 { out["\(prefix)\(k)"] = even(sorted, k, of: 4) }
        }
        // nose: the two wings are the extreme x of the nose points, the tip is the lowest nose-crest point
        let nose = region(landmarks.nose), crest = region(landmarks.noseCrest)
        guard nose.count >= 2, !crest.isEmpty,
              let nl = nose.min(by: { $0.x < $1.x }), let nr = nose.max(by: { $0.x < $1.x }),
              let tip = crest.max(by: { $0.y < $1.y }) else { return nil }
        out["NL"] = nl; out["NR"] = nr; out["NT"] = tip
        // eyes: diamond = inner/outer corner (x extremes), top and bottom (y extremes)
        let e1 = region(landmarks.leftEye), e2 = region(landmarks.rightEye)
        guard e1.count >= 4, e2.count >= 4 else { return nil }
        let (el, er) = meanX(e1) <= meanX(e2) ? (e1, e2) : (e2, e1)
        for (prefix, eye) in [("L", el), ("R", er)] {
            out[prefix + "El"] = eye.min(by: { $0.x < $1.x })!; out[prefix + "Er"] = eye.max(by: { $0.x < $1.x })!
            out[prefix + "Et"] = eye.min(by: { $0.y < $1.y })!; out[prefix + "Eb"] = eye.max(by: { $0.y < $1.y })!
        }
        // lips. Owner run 2026-12-06 22:18 (gor_direct.log "[wire] mesh roles"): Vision's real layout is outerLips 14 = corner, 6 upper,
        // corner, 6 lower (indices 0, 1-6, 7, 8-13) and innerLips 6 = 3 upper (0-2) + 3 lower (3-5) with NO corner points. The x extremes
        // are not the corners (outer point 13 sat left of corner 0; the inner x extremes are an upper or a lower point), so the old
        // extreme-based split gave unbalanced sides in about a third of the frames and the whole mesh was dropped. With the real counts the
        // groups are taken by index; up/down is decided by the group's mean y, left/right by x, so roll and mirroring do not matter.
        let outer = region(landmarks.outerLips), inner = region(landmarks.innerLips)
        guard outer.count >= 10, inner.count >= 6 else { return nil }
        func meanY(_ a: [CGPoint]) -> CGFloat { a.reduce(0) { $0 + $1.y } / CGFloat(a.count) }
        func pick(_ a: [CGPoint], _ k: Int, of n: Int) -> CGPoint { even(a.sorted { $0.x < $1.x }, k, of: n) }
        let outerUp: [CGPoint], outerDown: [CGPoint], cl: CGPoint, cr: CGPoint
        if outer.count == 14 {
            let c = [outer[0], outer[7]].sorted { $0.x < $1.x }
            cl = c[0]; cr = c[1]
            let g1 = Array(outer[1...6]), g2 = Array(outer[8...13])
            (outerUp, outerDown) = meanY(g1) <= meanY(g2) ? (g1, g2) : (g2, g1)   // unit space: smaller y is higher
        } else {
            guard let l = outer.min(by: { $0.x < $1.x }), let r = outer.max(by: { $0.x < $1.x }) else { return nil }
            cl = l; cr = r
            let side: CGFloat = lineSide(cl, cr, tip)
            let rest = outer.filter { $0 != cl && $0 != cr }
            outerUp = rest.filter { lineSide(cl, cr, $0) * side > 0 }; outerDown = rest.filter { lineSide(cl, cr, $0) * side <= 0 }
        }
        guard outerUp.count >= 4, outerDown.count >= 4 else { return nil }
        out["CL"] = cl; out["CR"] = cr
        for k in 0..<4 { out["OU\(k)"] = pick(outerUp, k, of: 4); out["OD\(k)"] = pick(outerDown, k, of: 4) }
        let innerUp: [CGPoint], innerDown: [CGPoint]
        if inner.count == 6 {
            let g1 = Array(inner[0...2]), g2 = Array(inner[3...5])
            (innerUp, innerDown) = meanY(g1) <= meanY(g2) ? (g1, g2) : (g2, g1)
        } else {
            let side: CGFloat = lineSide(cl, cr, tip)
            innerUp = inner.filter { lineSide(cl, cr, $0) * side > 0 }; innerDown = inner.filter { lineSide(cl, cr, $0) * side <= 0 }
        }
        guard innerUp.count >= 2, innerDown.count >= 2 else { return nil }
        let iu = innerUp.sorted { $0.x < $1.x }, id = innerDown.sorted { $0.x < $1.x }
        // the inner mouth corners are the middle of each end pair (upper end, lower end)
        out["IL"] = CGPoint(x: (iu[0].x + id[0].x) / 2, y: (iu[0].y + id[0].y) / 2)
        out["IR"] = CGPoint(x: (iu[iu.count - 1].x + id[id.count - 1].x) / 2, y: (iu[iu.count - 1].y + id[id.count - 1].y) / 2)
        for k in 0..<2 { out["IU\(k)"] = even(iu, k, of: 2); out["ID\(k)"] = even(id, k, of: 2) }
        return out
    }
    private static func lineSide(_ a: CGPoint, _ b: CGPoint, _ p: CGPoint) -> CGFloat {
        (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)
    }

    /// One line for the log, once per distinct result: whether the planes roles were found on a real Vision face, which are missing,
    /// and the raw point order of the regions the roles are read from (rounded, Vision's own order), so the next run shows the real ordering.
    static func meshRolesLine(_ l: CameraHelperIPC.FaceLandmarks) -> String {
        let roles = meshRoles(landmarks: l)
        let missing: [String] = Set(meshEdgeNames.flatMap { [$0.0, $0.1] }).filter { roles?[$0] == nil }.sorted()
        func order(_ name: String, _ r: [[Double]]?) -> String {
            name + "=[" + (r ?? []).enumerated().map { String(format: "%d:%.2f,%.2f", $0.offset, $0.element.first ?? 0, $0.element.dropFirst().first ?? 0) }.joined(separator: " ") + "]"
        }
        return "[wire] mesh roles ok=\(roles != nil) roles=\(roles?.count ?? 0) missing=\(missing.isEmpty ? "-" : missing.joined(separator: ",")) "
            + [order("outerLips", l.outerLips), order("innerLips", l.innerLips), order("nose", l.nose), order("noseCrest", l.noseCrest), order("leftEye", l.leftEye)].joined(separator: " ")
    }

    /// Owner 2026-12-08 03:25 tour item 3: ONE simple mesh, the xyz clock's style (goreda/xyz face-data.js): the fixed edge table
    /// over the named points. The Delaunay path and the "mesh planes" menu version are gone. Lines only, the head layer owns the dots.
    /// Set camera-wire-mesh-all (owner 2026-12-17 card item 7, from his 2026-12-06 20:37 note 1): every pair of the same named
    /// roles instead of the fixed edge table. The table draws 49 edges over 40 roles; this draws 780, which is why it is its own
    /// row and off by default. Stable order: role names sorted, then i < j, so the same face always draws the same list.
    /// Set camera-wire-mesh-all: its own stored key. It is not a layer flag, so the mesh layer's own row and the five-flag
    /// persistence are untouched.
    static let meshAllKey: String = "cameraWireMeshAll"
    static func allPairs(_ names: [String]) -> [(String, String)] {
        let sorted: [String] = names.sorted()
        var out: [(String, String)] = []
        for i in 0..<sorted.count { for j in (i + 1)..<sorted.count { out.append((sorted[i], sorted[j])) } }
        return out
    }
    static func mesh(landmarks: CameraHelperIPC.FaceLandmarks, aspect: CGFloat, allPairs: Bool = false) -> WireShape? {
        guard let roles = meshRoles(landmarks: landmarks) else { return nil }
        var shape = WireShape(); shape.aspect = aspect
        let edges: [(String, String)] = allPairs ? WireGeometry.allPairs(Array(roles.keys)) : meshEdgeNames
        for (a, b) in edges { if let p = roles[a], let q = roles[b] { shape.lines.append([p, q]) } }
        return shape.isEmpty ? nil : shape
    }
}

// Set camera-weight (owner 2026-12-06 11:10: the wireframe line widths and dot sizes behave like the variable font: sound
// and mouse proximity thicken and thin them, smoothly). No new signal: VariationBroadcaster (UI/VariationBroadcaster.swift)
// already owns the smoothed audio level (AudioNormalizer, attack 18 ms, release 140 ms) and the mouse position; the weight is
// its audioBlend (mouse proximity curve plus audio) read the same way every other listener reads it (contract I9).
/// One smooth weight 0...1 drives both the line width and the dot radius; pure, pinned by CameraWireframeChecks.
enum WireWeight {
    /// Rest weight: no sound, mouse far (dot scale 1).
    static let rest: Double = 0.2
    // Set camera-dots (owner 2026-12-06 11:23): the dots are the heavy part and the lines the thin part, the dot diameter 3.5
    // times the line width (owner: "3 to 4 times"). The dots are filled discs of the shared size (WireGeometry.dotRadius of the
    // picture width) and the line is derived from the dot, so sound and mouse scale both together and the ratio never moves.
    // Owner 2026-12-06 20:37 point 6 ("still a bit too much"): 3.5 -> 4.0, the thin end of the owner's "3 to 4 times"; the one tunable constant.
    static let dotToLine: CGFloat = 4.0
    static let minDot: Double = 0.75, maxDot: Double = 2.0      // dot scale, 1.0 at rest (weight 0.2)
    /// A dot never gets smaller than this radius in points, however small the picture.
    static let minDotRadiusPt: CGFloat = 1.5
    /// Weights are rounded to this many steps, so the paths are rebuilt only when the weight visibly changed.
    static let steps: Double = 48
    /// Mouse reach in points and the curve power, one DriveProfile for the whole overlay.
    static let reach: CGFloat = 320
    static let power: Double = 2.0

    /// The broadcaster's blend 0...1 -> a weight from `rest` up to 1.
    static func weight(blend: Double) -> Double { rest + (1 - rest) * min(1, max(0, blend)) }
    /// The dot scale for a weight: 0.75 at weight 0, 1.0 at rest, 2.0 at weight 1.
    static func dotScale(weight: Double) -> CGFloat { CGFloat(minDot + (maxDot - minDot) * min(1, max(0, weight))) }
    /// The dot radius in points: `base` (the shared fraction of the fitted picture width) times the scale, never below the floor.
    static func dotRadius(base: CGFloat, weight: Double) -> CGFloat { max(minDotRadiusPt, base * dotScale(weight: weight)) }
    /// The line width that goes with a dot radius: the dot diameter over `dotToLine`.
    /// Block dia-20261207-1545 WL-6: the line is 0.7 of the width the dot ratio gives, never thinner than 1 point (the one tunable pair).
    static let lineScale: CGFloat = 0.7, minLinePt: CGFloat = 1.0
    static func lineWidth(dotRadius: CGFloat) -> CGFloat { max(minLinePt, lineScale * 2 * dotRadius / dotToLine) }
    static func quantized(_ weight: Double) -> Double { (min(1, max(0, weight)) * steps).rounded() / steps }
    /// Distance from a point to a rectangle, 0 inside.
    static func distance(from point: CGPoint, to rect: CGRect) -> CGFloat {
        let dx: CGFloat = max(rect.minX - point.x, 0, point.x - rect.maxX)
        let dy: CGFloat = max(rect.minY - point.y, 0, point.y - rect.maxY)
        return (dx * dx + dy * dy).squareRoot()
    }
    /// 1 on the shapes, 0 at `reach` or farther, then the curve.
    static func proximity(distance: CGFloat) -> Double {
        pow(Double(max(0, min(1, 1 - distance / reach))), power)
    }
}

/// Set camera-wire-size (owner 2026-12-08 03:25 tour item 5): the menu's three sizes scale the dynamic dot/line
/// base (the session's moving dot scale 0.33-0.50, weight 1.17-1.38) together, so the dot:line ratio never moves.
/// The point floor (WireWeight.minDotRadiusPt) stays absolute: a size never pushes a dot below visibility.
enum WireSize {
    static let storeKey: String = "cameraWireSize"
    /// small / medium (= the current base) / one notch up. The one tunable pair.
    static let factors: [Double] = [0.85, 1.0, 1.2]
    static let labels: [String] = ["size small", "size medium", "size large"]
    /// A stored index (nil = never stored, or out of range) clamps to medium.
    static func index(stored: Int?) -> Int { min(max(stored ?? 1, 0), factors.count - 1) }
    static func factor(stored: Int?) -> Double { factors[index(stored: stored)] }
}

// Set camera-tint (owner 2026-12-06 11:13: the wireframe takes its colour from the film behind it like the UI and the subtitles).
// No new sensing: ScreenCaptureEngine (ScreenCapture/ScreenCaptureEngine.swift) already samples the film window behind every
// registered element and decides white or black with its own thresholds, a 10 percent margin and 3 consecutive samples
// (registerElement, the two-level path SpineUI and SidebarUI use in UI/AdaptiveColor.swift). The wireframe registers one
// element, its drawn bounds, and applies the colour it gets with the same 1.2 s fade. The shadow takes the opposite tone.
enum WireTint {
    static let fade: TimeInterval = 1.2
    /// A light stroke (the engine's white) gets the dark shadow, a dark stroke (its black) the light one.
    static func isLightStroke(brightness: Double) -> Bool { brightness >= 0.5 }
    static func shadowBrightness(strokeBrightness: Double) -> Double { isLightStroke(brightness: strokeBrightness) ? 0 : 1 }

    // Set camera-wire-adaptive-inverse (owner 2026-12-06 20:45: "adaptive tepkileri oldukları rengin inverti olabilir"):
    // the pose layer's own colours (the grey box, the x/y/z spine traffic colours) are fixed, so on a light film they lose
    // their contrast instead of taking the engine's contrast colour. Their adaptive reaction is the INVERSE of the colour
    // they are: the stroke keeps its identity (which axis is which) and gets its contrast back. A dark film keeps the
    // colour itself. The reaction is evaluated at most `reactHz` times a second, not per frame: a flip per frame is colour
    // churn nobody sees and redraws the picture does not pay for.
    static let reactHz: Double = 4
    static var reactInterval: TimeInterval { 1 / reactHz }
    /// A colour in device RGB, the only shape the inversion rule needs (so the rule is testable without AppKit).
    struct Channels: Equatable {
        var r: Double, g: Double, b: Double
    }
    static func channels(of color: NSColor) -> Channels? {
        guard let rgb = color.usingColorSpace(.deviceRGB) else { return nil }
        return Channels(r: Double(rgb.redComponent), g: Double(rgb.greenComponent), b: Double(rgb.blueComponent))
    }
    static func color(_ c: Channels) -> NSColor {
        NSColor(srgbRed: CGFloat(min(1, max(0, c.r))), green: CGFloat(min(1, max(0, c.g))), blue: CGFloat(min(1, max(0, c.b))), alpha: 1)
    }
    static func inverted(_ c: Channels) -> Channels { Channels(r: 1 - c.r, g: 1 - c.g, b: 1 - c.b) }
    /// The colour a fixed-colour stroke draws with: itself on a dark film, its inverse on a light one.
    static func fixedStroke(_ c: Channels, lightFilm: Bool) -> Channels { lightFilm ? inverted(c) : c }
    /// The engine hands the CONTRAST colour for the film behind, so a dark stroke means a light film.
    static func filmIsLight(strokeBrightness: Double) -> Bool { !isLightStroke(brightness: strokeBrightness) }
    /// The 4 Hz gate: nil last means the first reaction always happens.
    static func reactNeeded(last: TimeInterval?, now: TimeInterval) -> Bool {
        guard let last else { return true }
        return now - last >= reactInterval
    }
}

/// Set camera-wire-menu (owner 2026-12-06 11:33): the pure rules of the wireframe menu, pinned by CameraWireframeChecks.
/// Which layers are on is remembered between sessions; with nothing stored every layer is on. The master toggle turns the
/// layers that are on off at once and the next press turns exactly those back on.
enum WireSwitches {
    static let storeKeys: [String] = ["cameraWireHand", "cameraWireHead", "cameraWireBlink", "cameraWirePose", "cameraWireMesh"]
    static let fillKey: String = "cameraWireFill"

    /// A stored choice per layer (nil = never stored) -> the flags. An UNSET layer is on only when a picture already exists: on a
    /// fresh start with nothing loaded every layer reads OFF, so the menu's check marks say exactly what is drawn. Owner 2026-12-17
    /// 13:43 item 1: the marks used to read ON with nothing drawn, and the first click then turned them all off - the click looked
    /// like a no-op and the wireframe never opened.
    static func initial(stored: [Bool?], pictureExists: Bool) -> [Bool] {
        (0..<storeKeys.count).map { $0 < stored.count ? (stored[$0] ?? pictureExists) : pictureExists }
    }
    /// Master toggle. Some on: all off, the on set is kept. None on: the kept set comes back, or all when nothing is kept.
    static func master(current: [Bool], kept: [Bool]?) -> (next: [Bool], kept: [Bool]?) {
        if current.contains(true) { return (current.map { _ in false }, current) }
        if let k = kept, k.contains(true) { return (k, nil) }
        return (current.map { _ in true }, nil)
    }
    static func showAll() -> [Bool] { storeKeys.map { _ in true } }
    static func load(pictureExists: Bool, _ defaults: UserDefaults = .standard) -> (flags: [Bool], fill: Bool, storedChoice: Bool) {
        let stored: [Bool?] = storeKeys.map { defaults.object(forKey: $0) as? Bool }
        return (initial(stored: stored, pictureExists: pictureExists), defaults.object(forKey: fillKey) as? Bool ?? true, stored.contains { $0 != nil })
    }
    /// Set camera-wire-anywhere (owner 2026-12-06 13:43, item 1: the wireframe must also open while the player is empty). The
    /// consumer opens while a layer is on AND (a picture exists OR the user ever stored a choice OR the user asked for a layer in
    /// this session). A fresh start with nothing loaded reads every unset layer OFF, so nothing opens the camera by itself; the
    /// first toggle stores the choice and is an explicit request, and from then on a layer on opens the camera even with nothing
    /// loaded (owner 2026-12-17 13:43 item 1: the request must never be dropped over an empty player).
    static func consumerWanted(any: Bool, pictureExists: Bool, storedChoice: Bool, explicitRequest: Bool) -> Bool {
        any && (pictureExists || storedChoice || explicitRequest)
    }
    static func save(flags: [Bool], fill: Bool, _ defaults: UserDefaults = .standard) {
        for (i, key) in storeKeys.enumerated() { defaults.set(flags[i], forKey: key) }
        defaults.set(fill, forKey: fillKey)
    }
}

/// Set camera-wire-multi (owner 2026-12-06 11:49: "iki-üç kişi olunca ne yapıyor... hepsini çiz"): how many people the
/// layers draw. Vision returns every face and the hand request can be asked for every hand; the primary person keeps the
/// single frame fields (gestures, blink, gaze and luma keep reading them) and the extras ride optional frame fields.
enum WireMulti {
    /// At most this many faces or hands are drawn per frame: the primary person plus three more.
    static let maxFaces: Int = 4
    static let maxHands: Int = 4
    /// The primary person plus the extra people of one frame, capped.
    static func faces<T>(_ primary: T?, extra: [T]?) -> [T] {
        Array(((primary.map { [$0] } ?? []) + (extra ?? [])).prefix(maxFaces))
    }
    static func hands(of f: CameraHelperIPC.Frame) -> [CameraHelperIPC.HandPose] {
        Array(((f.hand.map { [$0] } ?? []) + (f.extraHands ?? [])).prefix(maxHands))
    }
}

/// Set camera-wire-smooth (owner 2026-12-06 11:49: "surat detay noktaları sürekli yanıp sönüyor / stutter ediyor"). The cause:
/// Vision measures every frame on its own, with no temporal smoothing, and a frame without a detection cleared the layer
/// at once, so landmark jitter and single missed detections showed as stutter. One tracker per person per layer: a person
/// is matched to the drawn people by the nearest centroid (WireSmoothing.associate), a matched shape is the EMA of the
/// drawn shape and the new measurement (alpha is the new frame's share), a missing person keeps the last drawn shape for
/// holdSeconds (a blink of the detector is not a person leaving), and a shape whose topology changed (a hand closing
/// into a fist changes the bone runs) is taken as it is - blending across a topology change would draw a wrong skeleton.
enum WireSmoothing {
    /// The new measurement's share of a matched shape.
    /// The share AT THE 30 fps REFERENCE. The live share is alpha(for:): the same motion then takes the same wall time at any
    /// camera rate, and 30 fps keeps exactly this number (owner 2026-12-17 13:43 item 5).
    static let alpha: CGFloat = 0.5
    /// The frame interval the reference share is defined at.
    static let referenceDt: Double = 1.0 / 30.0
    /// The blend share for a measured frame interval: 1 - exp(-dt/tau), tau = referenceDt/ln2, so alpha(for: referenceDt) is
    /// exactly `alpha`. dt is clamped to [1 ms, 0.25 s]: a repeated, stalled or backwards timestamp stays inside (0, 1].
    static func alpha(for dt: Double) -> CGFloat {
        let step: Double = min(max(dt.isFinite ? dt : referenceDt, 0.001), 0.25)
        return CGFloat(1 - exp(-step / (referenceDt / log(2.0))))
    }
    /// A person missing from the measurements is drawn this long from the last shape, then leaves.
    static let holdSeconds: CFTimeInterval = 0.4
    /// WL-66 (owner 2026-12-10 tour item 5: "el yuzu kapatinza bozulma" - a hand over the face distorts the wire):
    /// a measurement that cannot be the same face is not drawn. The tracker keeps the LAST GOOD pose instead and
    /// resumes blending as soon as a plausible measurement arrives. Three limits, all in picture units / ratios:
    ///   jump     - the centroid moves farther than this in one step (a face does not teleport; a hand over it does)
    ///   scale    - the shape's extent collapses below or explodes above this ratio in one step
    ///   holdFor  - how long a last good pose may be continued before the layer leaves (never a zombie pose)
    /// A refused measurement is not thrown away: the NEXT measurement must agree with it (be plausible against it)
    /// before the new place is accepted. One frame of surprise - a fast move - is confirmed and blends on; a hand
    /// over the face keeps producing measurements that disagree with each other, so the last good pose holds.
    /// The jump limit is its own number, not the associator's: association decides WHO a measurement belongs to,
    /// this decides whether that measurement may be BELIEVED. It must sit strictly below trackingMatchRadius, or a
    /// refused pair is never made and the gate is dead code again; it must stay above ordinary fast motion, or a
    /// real move is held instead of blended. The two populations (fast motion vs occlusion) are NOT measurable in
    /// the held session records, so the Mac run measures them; see docs/wireframe-cards/WL-66-hand-face-overlap.md.
    static let plausibleMaxJumpPerStep: CGFloat = 0.35
    /// The radius the tracker itself matches within. It must be WIDER than plausibleMaxJumpPerStep, or the jump
    /// gate can never fire: association runs first, so a measurement that jumps farther than the gate
    /// allows is never paired with its track, becomes a new person, and the hold/pending path below is
    /// unreachable. That is what three cases failed on 2026-12-13: both constants were 0.25. Finite on
    /// purpose - a single candidate outside this radius is a different person, not a pose to hold.
    static let trackingMatchRadius: CGFloat = 0.6
    static let minScaleRatio: CGFloat = 0.5
    static let maxScaleRatio: CGFloat = 2.0
    static let maxHoldSeconds: CFTimeInterval = 1.5

    /// Owner 2026-12-17 13:43 item 5 (general responsiveness): the numbers the next tuning needs, and nothing else. The counters
    /// change no drawing: `accepted` counts measurements blended in, `refused` the ones the plausibility gate turned away, `held`
    /// the refused ones still drawn from the last good pose, `dt` the measured spacing between frames. The "wire smooth" line
    /// drains them once a second, so a run answers "slow because of the gate, or because of the frame spacing".
    struct Counts {
        var accepted: Int = 0
        var refused: Int = 0
        var held: Int = 0
        var frames: Int = 0
        var dtSum: Double = 0
    }
    private static var counts = Counts()
    static func drain() -> Counts { let c = counts; counts = Counts(); return c }

    /// One drawn person: the smoothed shape, when it was last measured, since when it is being held
    /// against an unusable measurement, and the refused measurement waiting to be confirmed
    /// (WL-66: a hand over the face is not a face, but a fast move is one frame of surprise).
    struct Tracked: Equatable {
        var shape: WireShape
        var seen: CFTimeInterval
        var heldSince: CFTimeInterval? = nil
        var pending: WireShape? = nil
    }

    static func centroid(_ s: WireShape) -> CGPoint? {
        var sumX: CGFloat = 0, sumY: CGFloat = 0, n: CGFloat = 0
        for line in s.lines { for p in line { sumX += p.x; sumY += p.y; n += 1 } }
        for c in s.circles { sumX += c.center.x; sumY += c.center.y; n += 1 }
        return n > 0 ? CGPoint(x: sumX / n, y: sumY / n) : nil
    }

    static func sameTopology(_ a: WireShape, _ b: WireShape) -> Bool {
        a.lines.count == b.lines.count && a.circles.count == b.circles.count
            && !zip(a.lines, b.lines).contains { $0.count != $1.count }
    }

    /// The EMA of two shapes of the same topology; a topology change takes the new shape as it is.
    static func blend(_ old: WireShape, _ new: WireShape, alpha: CGFloat) -> WireShape {
        guard sameTopology(old, new) else { return new }
        func p(_ a: CGPoint, _ b: CGPoint) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * alpha, y: a.y + (b.y - a.y) * alpha) }
        var out = WireShape()
        out.aspect = new.aspect
        out.lineRoles = new.lineRoles
        out.lines = zip(old.lines, new.lines).map { o, n in zip(o, n).map { p($0, $1) } }
        out.circles = zip(old.circles, new.circles).map { o, n in WireCircle(center: p(o.center, n.center), radius: o.radius + (n.radius - o.radius) * alpha) }
        return out
    }

    /// Greedy nearest-centroid matching between the people drawn last and the people measured now: the closest pair first,
    /// each person at most once.
    static func associate(old: [WireShape], new: [WireShape], maxDistance: CGFloat = trackingMatchRadius) -> (pairs: [(Int, Int)], oldOnly: [Int], newOnly: [Int]) {
        let oldCentroids: [CGPoint?] = old.map { centroid($0) }
        let newCentroids: [CGPoint?] = new.map { centroid($0) }
        var candidates: [(d: CGFloat, o: Int, n: Int)] = []
        for (oi, o) in oldCentroids.enumerated() {
            for (ni, n) in newCentroids.enumerated() {
                guard let o, let n else { continue }
                let d: CGFloat = ((o.x - n.x) * (o.x - n.x) + (o.y - n.y) * (o.y - n.y)).squareRoot()
                if d <= maxDistance { candidates.append((d, oi, ni)) }
            }
        }
        candidates.sort { $0.d < $1.d }
        var usedOld = Set<Int>(), usedNew = Set<Int>(), pairs: [(Int, Int)] = []
        for c in candidates where !usedOld.contains(c.o) && !usedNew.contains(c.n) {
            usedOld.insert(c.o); usedNew.insert(c.n); pairs.append((c.o, c.n))
        }
        return (pairs, old.indices.filter { !usedOld.contains($0) }, new.indices.filter { !usedNew.contains($0) })
    }

    /// The extent of a shape in picture units: the larger side of its bounding box.
    static func extent(_ s: WireShape) -> CGFloat {
        var minX = CGFloat.greatestFiniteMagnitude, minY = CGFloat.greatestFiniteMagnitude
        var maxX = -CGFloat.greatestFiniteMagnitude, maxY = -CGFloat.greatestFiniteMagnitude
        var n = 0
        func take(_ p: CGPoint) { minX = min(minX, p.x); minY = min(minY, p.y); maxX = max(maxX, p.x); maxY = max(maxY, p.y); n += 1 }
        for line in s.lines { for p in line { take(p) } }
        for c in s.circles { take(c.center) }
        guard n > 0 else { return 0 }
        return max(maxX - minX, maxY - minY)
    }

    /// WL-66: can `new` be the same person as `old`? A hand over the face produces a measurement that jumps or
    /// collapses; blending it in is what distorted the wire. Conservative on purpose: only clearly broken
    /// measurements are refused, so ordinary fast motion still blends.
    static func plausible(old: WireShape, new: WireShape) -> Bool {
        guard let a = centroid(old), let b = centroid(new) else { return false }
        let jump: CGFloat = ((a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y)).squareRoot()
        if jump > plausibleMaxJumpPerStep { return false }
        let before: CGFloat = extent(old), after: CGFloat = extent(new)
        if before > 0 {
            let ratio: CGFloat = after / before
            if ratio < minScaleRatio || ratio > maxScaleRatio { return false }
        }
        return true
    }

    /// One tracking step: matched people are smoothed, a measurement that cannot be the same person holds the last
    /// good pose (bounded by maxHoldSeconds), a missing person is held for holdSeconds, a new person is drawn at once.
    static func step(old: [Tracked], new: [WireShape], now: CFTimeInterval) -> [Tracked] {
        let m = associate(old: old.map { $0.shape }, new: new, maxDistance: trackingMatchRadius)
        var out: [Tracked] = []
        for (oi, ni) in m.pairs {
            let before: Tracked = old[oi]
            // The share and the reported interval come from this person's own last sighting: step runs once per LAYER per frame.
            let dt: Double = now - before.seen
            counts.frames += 1
            counts.dtSum += dt
            let a: CGFloat = WireSmoothing.alpha(for: dt)
            if plausible(old: before.shape, new: new[ni]) {
                counts.accepted += 1
                out.append(Tracked(shape: blend(before.shape, new[ni], alpha: a), seen: now))
                continue
            }
            // The measurement disagrees with the last good pose. Accept it only when the measurement refused
            // before it agrees: two consistent measurements are a real place, one is a surprise.
            if let candidate = before.pending, plausible(old: candidate, new: new[ni]) {
                counts.accepted += 1
                out.append(Tracked(shape: blend(before.shape, new[ni], alpha: a), seen: now))
                continue
            }
            // Unusable measurement: keep the last good pose, remember the candidate, and say since when the track
            // is held so a long occlusion cannot leave a frozen pose on screen forever.
            let since: CFTimeInterval = before.heldSince ?? now
            if now - since <= maxHoldSeconds {
                counts.refused += 1
                counts.held += 1
                out.append(Tracked(shape: before.shape, seen: now, heldSince: since, pending: new[ni]))
            }
        }
        for oi in m.oldOnly where now - old[oi].seen <= holdSeconds { out.append(old[oi]) }
        for ni in m.newOnly { out.append(Tracked(shape: new[ni], seen: now)) }
        return out
    }

    /// The per-person shapes merged into the one shape a layer draws.
    static func merge(_ shapes: [WireShape]) -> WireShape {
        var out = WireShape()
        out.aspect = shapes.first?.aspect ?? 16.0 / 9.0
        for s in shapes {
            out.lineRoles += s.lines.indices.map { s.role(of: $0) }
            out.lines += s.lines; out.circles += s.circles
        }
        return out
    }
}

/// Set camera-wire-gestures (owner 2026-12-06 13:43, item 2: in camera mode, opening the wireframe must switch
/// the control hand gestures on by itself; today they need 3D). The rule only says when the gestures should run:
/// the switch goes through the VR controller's own path with remember=false (PPController.setWireframeHandGestures),
/// so the stored 3D preference is never written and the user's own choice wins again once the wireframe or the
/// camera mode ends. Pure, pinned by CameraWireframeChecks.
/// Set camera-wire-overlap (owner 2026-12-08 03:25 tour item 1): two layers must never draw the same geometry in one
/// frame (head and blink both drew the eye contour - the owner's overlapping picture). The "wire 1s" line counts draws
/// per layer but never the same segment from two layers; this audit does. Pure, pinned by CameraWireframeChecks.
enum WireOverlap {
    /// A segment key in picture units, quantized (1/256) and direction-normalized so the same contour from two paths compares equal.
    /// 1/256, not 1/4096 (fix-round review 2026-12-08): the audit runs on the merged tracks AFTER WireSmoothing.step, and the
    /// layers are smoothed independently, so the same source segment lands a few 1/4096 cells apart across layers and a finer
    /// key would miss the match it exists to catch.
    static func key(_ a: CGPoint, _ b: CGPoint) -> String {
        func q(_ v: CGFloat) -> Int { Int((Double(v) * 256).rounded()) }
        let p = (q(a.x), q(a.y)), r = (q(b.x), q(b.y))
        return p <= r ? "\(p.0),\(p.1)-\(r.0),\(r.1)" : "\(r.0),\(r.1)-\(p.0),\(p.1)"
    }
    static func segments(_ s: WireShape) -> Set<String> {
        var out = Set<String>()
        for line in s.lines where line.count > 1 { for i in 0..<(line.count - 1) { out.insert(key(line[i], line[i + 1])) } }
        return out
    }
    /// The count of line segments the two shapes share; circles are per-layer dots by design.
    static func sharedSegments(_ a: WireShape, _ b: WireShape) -> Int { segments(a).intersection(segments(b)).count }
}

enum WireGestureAuto {
    /// dia-20261206-1830b C2: any wire layer on = the gesture leg on, in every player state (film, empty, camera); cameraLive stays a
    /// parameter for the log only. The stored gesture preference is never written from here (remember=false in the VR controller path).
    static func desired(anyLayerOn: Bool, cameraLive: Bool, userPreferred: Bool) -> Bool {
        anyLayerOn || userPreferred
    }
    static func reason(anyLayerOn: Bool, cameraLive: Bool, userPreferred: Bool) -> String {
        if anyLayerOn { return cameraLive ? "layer-on camera" : "layer-on" }
        return userPreferred ? "user-pref" : "no-layer"
    }
}

/// Set camera-wire-3d (owner 2026-12-06 11:49: "2d-to-3d SBS modda wireframe görünmüyor... her iki göz görüntüsüne de
/// çizilmeli"). The cause: the layout pass suspended the overlay for every 3D output (vrModeEnabled or a committed film
/// frame), so nothing was drawn. Where the overlay draws now: 2D keeps the display rectangle; SBS (replicating) draws into
/// the left eye's chrome band and the same band shifted into the right eye, so every eye sees the same coating, like the
/// chrome replicator mirrors the chrome; a committed film frame keeps its own rectangle (its shared-preview layouts carry
/// eyeShift 0 and draw once).
enum WireEyeLayout {
    /// dia-20261206-1830b C4: eyeMargin is the shader's own eye crop per side (PPController.liveD3Margin, the "[3d-crop] eye margin" line, one
    /// source). The eye band shows the picture cropped by that margin on each side, so the full picture spans the band widened by 1 / (1 - 2m)
    /// and shifted left by m of that width; the layers are fitted into that rectangle and the sides the shader cuts fall outside the band.
    /// 0 (2D, film frame, no crop published) keeps the old rectangles.
    static func rects(display: CGRect, chrome: CGRect, eyeShift: CGFloat, replicating: Bool, filmFrame: Bool, eyeMargin: CGFloat = 0) -> [CGRect] {
        var left: CGRect = filmFrame || replicating ? chrome : display
        if replicating, !filmFrame { left = croppedPicture(band: left, margin: eyeMargin) }
        guard replicating, eyeShift != 0 else { return [left] }
        return [left, left.offsetBy(dx: eyeShift, dy: 0)]
    }
    /// Block dia-20261207-1545 D2: the per-eye picture rectangles of the film-frame message (Y-up fractions of the window), as view rectangles
    /// (Y down, points). nil when the message carries no eye rectangles. No shift or crop is computed from anything else.
    static func published(frame: [String: Double], winW: CGFloat, winH: CGFloat) -> (left: CGRect, right: CGRect)? {
        // Block dia-20261207-1820 B7 (iii): the validation and the both-eyes-or-nothing semantics are EyeRectResolver's (in2-27, D2);
        // the resolver's rects are the published fractions unchanged, converted here to view points (Y down). nil unless both eyes are usable.
        func rect(_ p: String) -> EyeRectResolver.Rect? {
            guard let x = frame["eye\(p)x"], let y = frame["eye\(p)y"], let w = frame["eye\(p)w"], let h = frame["eye\(p)h"] else { return nil }
            return EyeRectResolver.Rect(x: x, y: y, width: w, height: h)
        }
        let out = EyeRectResolver.resolve(left: rect("L"), right: rect("R"), frameWidth: Double(winW), frameHeight: Double(winH))
        guard out.published, let l = out.left, let r = out.right else { return nil }
        func view(_ e: EyeRectResolver.Rect) -> CGRect {
            CGRect(x: CGFloat(e.x) * winW, y: (1 - CGFloat(e.y) - CGFloat(e.height)) * winH, width: CGFloat(e.width) * winW, height: CGFloat(e.height) * winH)
        }
        return (view(l), view(r))
    }
    private static var lastEyesLine: String = ""
    /// "[wire] eyes L=<rect> R=<rect> src=shader", or "[wire] eye-rect missing" when only the left eye is drawn; nil while unchanged. Main thread.
    static func eyesLine(rects: [CGRect], published: Bool) -> String? {
        func r(_ x: CGRect) -> String { String(format: "%.1f,%.1f,%.1fx%.1f", x.minX, x.minY, x.width, x.height) }
        let line: String = published && rects.count == 2 ? "[wire] eyes L=\(r(rects[0])) R=\(r(rects[1])) src=shader" : "[wire] eye-rect missing"
        if line == lastEyesLine { return nil }
        lastEyesLine = line
        return line
    }
    /// The full picture's rectangle for an eye band that shows it cropped by `margin` per side (0 <= margin < 0.25).
    static func croppedPicture(band: CGRect, margin: CGFloat) -> CGRect {
        guard margin > 0, margin < 0.25 else { return band }
        let full: CGFloat = band.width / (1 - 2 * margin)
        return CGRect(x: band.minX - margin * full, y: band.minY, width: full, height: band.height)
    }
}


/// dia-20261206-1830b C5: pure rule for "no wire path rebuild under 0.5 pt". Same count and every edge of every rectangle within the tolerance.
enum WireRectsDelta {
    static let tolerance: CGFloat = 0.5
    static func negligible(_ a: [CGRect]?, _ b: [CGRect]?, tolerance: CGFloat = WireRectsDelta.tolerance) -> Bool {
        guard let a, let b, a.count == b.count else { return false }
        return zip(a, b).allSatisfy { x, y in
            abs(x.minX - y.minX) < tolerance && abs(x.minY - y.minY) < tolerance && abs(x.maxX - y.maxX) < tolerance && abs(x.maxY - y.maxY) < tolerance
        }
    }
}

/// Set camera-wire-measure (owner 2026-12-06 13:43 item 3: the wireframe stays small in 3D; the log carries nothing to
/// compare the overlay rectangle with the picture). One line per CHANGE of the layout inputs, never per poll: the display
/// rectangle, the chrome band, the committed film frame (layout, instances), the overlay rectangles and the first fitted
/// rectangle of the camera aspect. Main thread only; the last key lives here so the controller needs no new stored state.
enum WireRectsLine {
    private static var last: String = ""
    static func format(display: CGRect, chrome: CGRect, filmLayout: Double?, filmInstances: Double?, rects: [CGRect], aspect: CGFloat, face: [Double], wire: CGRect?, ui: CGRect? = nil, zoom: (w: Double, h: Double) = (1, 1), uiClip: CGFloat = 0) -> String {
        func r(_ x: CGRect) -> String { String(format: "%.1f,%.1f,%.1fx%.1f", x.minX, x.minY, x.width, x.height) }
        let fittedRect: CGRect? = rects.first.map { WireGeometry.fit(aspect: aspect, in: $0) }
        let fitted: String = fittedRect.map(r) ?? "none"
        // Set camera-wire-tune (owner 2026-12-17 13:43 item 3): the measured face in the SAME view points as `fitted`, so the two
        // numbers on this line compare directly. The box arrives in picture units with y BOTTOM up (Vision's origin) and the wire's
        // picture units are y down, so the top edge is 1 - (y + h).
        let faceText: String
        if face.count == 4, let fr = fittedRect {
            faceText = String(format: "face=%.1f,%.1f,%.1fx%.1f", fr.minX + CGFloat(face[0]) * fr.width,
                              fr.minY + CGFloat(face[1]) * fr.height,
                              CGFloat(face[2]) * fr.width, CGFloat(face[3]) * fr.height)
        } else { faceText = "face=none" }
        let wireText: String = wire.map { "wire=" + r($0) } ?? "wire=none"
        let film: String = filmLayout.map { "layout=\(Int($0)) instances=\(Int(filmInstances ?? 1))" } ?? "layout=none instances=none"
        // Owner report 2026-12-19 (3D zoom, Himiko 1974): the line was read as if `fitted` were the UI overlay, and it is not -
        // it is the camera wire's 16:9 fit of the first rect (WireGeometry.fit above); 498.4x280.3 and 1017.6x572.4 are exactly
        // width/1.778, so it can never follow height. `ui` is the rect the chrome is laid out on (spineChromeBounds),
        // `zoom` is the film rect over its launch fit per axis (1.000x1.000 says plainly that nothing was zoomed), and
        // `uiClip` is how far that rect falls outside the overlay view, so "not clipped" is measured on the run.
        let uiText: String = ui.map { " ui=" + r($0) } ?? ""
        let zoomText: String = String(format: " zoom=%.3fx%.3f", zoom.w, zoom.h)
            + (abs(zoom.w - 1) < 1e-3 && abs(zoom.h - 1) < 1e-3 ? " zoom=NONE (the film rect equals its launch fit: nothing was zoomed in this state)" : "")
        let clipText: String = uiClip > 0.5 ? String(format: " uiClip=%.1fpt outside the overlay view", uiClip) : " uiClip=none"
        return "[wire] rects display=\(r(display)) chrome=\(r(chrome)) film-frame \(film) overlay=[\(rects.map(r).joined(separator: " | "))] fitted=\(fitted) aspect-assumed=\(String(format: "%.3f", Double(aspect)))\(uiText)\(zoomText)\(clipText) \(faceText) \(wireText)"
    }
    /// The line when it differs from the previous one, else nil.
    static func lineIfChanged(_ line: String) -> String? {
        guard line != last else { return nil }
        last = line
        return line
    }
}

/// Set camera-poll-gate (owner 13:43 item 5: the main thread is saturated, 300 polls per 10 s window at about 30 ms each, each one
/// pushing the sidebar time/progress through update(...) even when nothing moved, e.g. a live camera at time 0). The sidebar update
/// is a pure function of its time, duration and progress arguments (volume is not read), so identical arguments are skipped.
enum PollApplyGate {
    struct SidebarKey: Equatable { var time: Double; var duration: Double; var progress: Double }
    static func sidebarNeeded(last: SidebarKey?, now: SidebarKey) -> Bool { last != now }
}

/// WL-69 (the owner's own list, 2026-12-06 20:43: "... el ve font derived wf var"): the font-derived wireframe. The wire
/// is the outline of one glyph of a font that ships with the app (Resources/fonts/sixa), not a camera measurement, so it
/// needs no detector and draws the same shape on every frame. Default OFF: nothing is drawn until the menu row is
/// checked, and a fresh install has nothing stored. The derivation is pure and deterministic - the same font file and
/// glyph always give the same points - and it is bounded, because drawing cost is the owner's standing concern here.
enum WireFont {
    /// The font the shape is derived from, in preference order (Resources/fonts/sixa). The first one that resolves wins.
    static let fileNames: [String] = ["Milling-TriplexVAR.ttf", "Exposure-VAR.ttf"]
    /// The folder the fonts ship in, inside the app bundle.
    static let bundleFolder: String = "fonts/sixa"
    /// The glyph. One character, one place to change.
    static let glyph: Character = "A"
    /// The stored switch. Default OFF, unlike the Vision layers: a font shape is not a camera reading.
    static let storeKey: String = "cameraWireFont"
    static func enabled(stored: Bool?) -> Bool { stored ?? false }
    /// Curve control points -> polyline steps, fixed so the same glyph always gives the same points.
    static let curveSteps: Int = 8
    /// A contour with fewer points than this cannot be an outline.
    static let minContourPoints: Int = 3
    /// Two consecutive points closer than this (unit-box units) are one point.
    static let mergeEpsilon: CGFloat = 0.004
    /// The whole shape stays at or under this many points; the smallest contours go first.
    static let maxPoints: Int = 600

    /// Font coordinates are y-up and picture units are y-down (WireGeometry.unit), so the outline is flipped and fitted
    /// into the unit box. Deterministic: no randomness, the source order is kept, and the budget drops contours by area.
    static func normalise(_ contours: [[CGPoint]]) -> WireShape {
        var out = WireShape()
        let kept: [[CGPoint]] = contours.filter { $0.count >= minContourPoints }
        let all: [CGPoint] = kept.flatMap { $0 }
        guard let minX = all.map({ $0.x }).min(), let maxX = all.map({ $0.x }).max(),
              let minY = all.map({ $0.y }).min(), let maxY = all.map({ $0.y }).max() else { return out }
        let w: CGFloat = maxX - minX, h: CGFloat = maxY - minY
        guard w > 0, h > 0 else { return out }
        out.aspect = w / h
        var lines: [[CGPoint]] = kept.map { c in
            c.map { CGPoint(x: ($0.x - minX) / w, y: 1 - ($0.y - minY) / h) }
        }
        lines = lines.map { c in
            var k: [CGPoint] = []
            for p in c {
                if let last = k.last, hypot(last.x - p.x, last.y - p.y) < mergeEpsilon { continue }
                k.append(p)
            }
            return k
        }.filter { $0.count >= minContourPoints }
        func area(_ c: [CGPoint]) -> CGFloat {
            let xs = c.map({ $0.x }), ys = c.map({ $0.y })
            return ((xs.max() ?? 0) - (xs.min() ?? 0)) * ((ys.max() ?? 0) - (ys.min() ?? 0))
        }
        var order: [Int] = lines.indices.sorted { a, b in area(lines[a]) == area(lines[b]) ? a < b : area(lines[a]) < area(lines[b]) }
        var total: Int = lines.reduce(0) { $0 + $1.count }
        var dropped = Set<Int>()
        while total > maxPoints, let first = order.first {
            dropped.insert(first)
            total -= lines[first].count
            order.removeFirst()
        }
        out.lines = lines.indices.filter { !dropped.contains($0) }.map { lines[$0] }
        return out
    }

    /// macOS: the glyph's outline from the bundled font, as contours in font units (y up). Empty when the font or the
    /// glyph is not there - the caller then draws nothing rather than a guessed shape.
    static func outlines(fontFile: String, glyph: Character) -> [[CGPoint]] {
        let name: String = (fontFile as NSString).deletingPathExtension
        let ext: String = (fontFile as NSString).pathExtension
        guard let url = Bundle.main.url(forResource: name, withExtension: ext, subdirectory: bundleFolder)
                ?? Bundle.main.url(forResource: name, withExtension: ext),
              let provider = CGDataProvider(url: url as CFURL), let font = CGFont(provider) else { return [] }
        let ctFont = CTFontCreateWithGraphicsFont(font, 512, nil, nil)
        var chars: [UniChar] = Array(String(glyph).utf16)
        var glyphs: [CGGlyph] = [CGGlyph](repeating: 0, count: chars.count)
        guard CTFontGetGlyphsForCharacters(ctFont, &chars, &glyphs, chars.count), let g = glyphs.first,
              let path = CTFontCreatePathForGlyph(ctFont, g, nil) else { return [] }
        var state: OutlineState = OutlineState()
        path.applyWithBlock { (element: UnsafePointer<CGPathElement>) in
            state = applying(element.pointee, to: state)
        }
        return state.finished()
    }

    /// WL-69 shipped the walk below as one closure inside `outlines`, and the compiler could not type-check that
    /// single expression in reasonable time (Wireframe.swift:953:9, "try breaking up the expression into distinct
    /// sub-expressions"). The walk is split into small functions, each with one return type. The points, their order
    /// and the contour breaks are the ones WL-69 produced: a move or a close flushes the contour being built when it
    /// holds more than one point, a line appends one point, and a curve appends `curveSteps` points after the point it
    /// starts from (the last point appended, or the first control point when nothing is appended yet).
    struct OutlineState {
        var contours: [[CGPoint]] = []
        var current: [CGPoint] = []
        /// The closed contours plus the one still open, closed the way the walk closed it.
        func finished() -> [[CGPoint]] {
            var out: [[CGPoint]] = contours
            if current.count > 1 { out.append(current) }
            return out
        }
    }

    /// One path element applied to the contour being built. The switch lives here so the closure stays one call.
    static func applying(_ e: CGPathElement, to state: OutlineState) -> OutlineState {
        switch e.type {
        case .moveToPoint:
            return moving(e.points[0], to: state)
        case .addLineToPoint:
            return lining(e.points[0], to: state)
        case .addQuadCurveToPoint:
            return quadCurving(e.points[0], end: e.points[1], to: state)
        case .addCurveToPoint:
            return curving(e.points[0], control2: e.points[1], end: e.points[2], to: state)
        case .closeSubpath:
            return closing(state)
        @unknown default:
            return state
        }
    }

    static func moving(_ p: CGPoint, to state: OutlineState) -> OutlineState {
        var s: OutlineState = state
        if s.current.count > 1 { s.contours.append(s.current) }
        s.current = [p]
        return s
    }

    static func lining(_ p: CGPoint, to state: OutlineState) -> OutlineState {
        var s: OutlineState = state
        s.current.append(p)
        return s
    }

    static func closing(_ state: OutlineState) -> OutlineState {
        var s: OutlineState = state
        if s.current.count > 1 { s.contours.append(s.current) }
        s.current = []
        return s
    }

    static func quadCurving(_ control: CGPoint, end: CGPoint, to state: OutlineState) -> OutlineState {
        var s: OutlineState = state
        let start: CGPoint = s.current.last ?? control
        s.current.append(contentsOf: quadPoints(from: start, control: control, end: end))
        return s
    }

    static func curving(_ control1: CGPoint, control2: CGPoint, end: CGPoint, to state: OutlineState) -> OutlineState {
        var s: OutlineState = state
        let start: CGPoint = s.current.last ?? control1
        s.current.append(contentsOf: cubicPoints(from: start, control1: control1, control2: control2, end: end))
        return s
    }

    /// The `curveSteps` points a quadratic segment contributes after its start point (WL-69's loop, point for point).
    static func quadPoints(from start: CGPoint, control: CGPoint, end: CGPoint) -> [CGPoint] {
        var points: [CGPoint] = []
        let steps: Int = curveSteps
        for i in 1...steps {
            let t: CGFloat = CGFloat(i) / CGFloat(steps)
            let mt: CGFloat = 1 - t
            let a: CGFloat = mt * mt
            let b: CGFloat = 2 * mt * t
            let c: CGFloat = t * t
            let x: CGFloat = a * start.x + b * control.x + c * end.x
            let y: CGFloat = a * start.y + b * control.y + c * end.y
            points.append(CGPoint(x: x, y: y))
        }
        return points
    }

    /// The `curveSteps` points a cubic segment contributes after its start point (WL-69's loop, point for point).
    static func cubicPoints(from start: CGPoint, control1: CGPoint, control2: CGPoint, end: CGPoint) -> [CGPoint] {
        var points: [CGPoint] = []
        let steps: Int = curveSteps
        for i in 1...steps {
            let t: CGFloat = CGFloat(i) / CGFloat(steps)
            let mt: CGFloat = 1 - t
            let a: CGFloat = mt * mt * mt
            let b: CGFloat = 3 * mt * mt * t
            let c: CGFloat = 3 * mt * t * t
            let d: CGFloat = t * t * t
            let x: CGFloat = a * start.x + b * control1.x + c * control2.x + d * end.x
            let y: CGFloat = a * start.y + b * control1.y + c * control2.y + d * end.y
            points.append(CGPoint(x: x, y: y))
        }
        return points
    }

    /// The derived shape for the first font that resolves, computed once per file.
    private static var cache: [String: WireShape] = [:]
    static func shape() -> WireShape {
        for file in fileNames {
            if let hit = cache[file], !hit.isEmpty { return hit }
            let s: WireShape = normalise(outlines(fontFile: file, glyph: glyph))
            cache[file] = s
            if !s.isEmpty { return s }
        }
        return WireShape()
    }
}

/// The overlay view: one stroke layer per wireframe (white until the film behind says otherwise). It sits above the picture inside the player's view, never takes
/// a click, and shows nothing for a layer whose last shape is older than `staleSeconds`.
final class WireframeView: NSView {
    static let staleSeconds: CFTimeInterval = 0.6
    /// Set camera-wire-smooth: the tracked people of each layer (one entry per person, smoothed and briefly held).
    private var tracks: [[WireSmoothing.Tracked]] = WireLayerKind.allCases.map { _ in [] }
    private var strokes: [CAShapeLayer] = []
    /// Set camera-dots: one filled layer of dots per wireframe, above its lines.
    private var dotLayers: [CAShapeLayer] = []
    /// Point 11: the pose layer's own coloured strokes, one per WirePoseRole (fixed colours, not the adaptive tint).
    private var poseStrokes: [CAShapeLayer] = []
    /// WL-69: the font-derived wireframe's own layer, drawn only while `fontShape` is set (the menu row, default off).
    private var fontLayer: CAShapeLayer = CAShapeLayer()
    var fontShape: WireShape? = nil { didSet { if oldValue != fontShape { rebuild() } } }
    private var staleTimer: Timer?
    /// Set camera-weight: the current quantized weight and the broadcaster listener that moves it (only while a shape shows).
    private var weight: Double = WireWeight.rest
    private var weightListener: UUID?
    private var lastWeightLog: CFTimeInterval = 0
    private var tinted: Bool = false
    private var tintRegistered: Bool = false
    /// Filled dots (default) or rings in the line width (the stage 2 look). Menu: wireframe > fill.
    private var dotColor: CGColor = NSColor.white.cgColor
    var filled: Bool = true { didSet { if oldValue != filled { rebuild() } } }
    /// The menu's size factor (wireframe > size small/medium/large); the dot and line bases scale together.
    var sizeFactor: Double = 1.0 { didSet { if oldValue != sizeFactor { rebuild() } } }

    /// The camera's mirror choice; a change redraws every layer at once.
    var mirrored: Bool = true { didSet { if oldValue != mirrored { rebuild() } } }
    /// Set camera-wire-3d: the rectangles the layers draw into, in this view's coordinates. nil = the whole bounds (2D);
    /// in SBS both eye bands (PPController lays them out), so the coating shows in both eyes.
    /// dia-20261206-1830b C3: a layout change (different rectangles) first clears every path drawn into the old rectangles, then rebuilds.
    /// clearedPaths counts the layer paths dropped this way, for the "[wire] views= bands= cleared=" line.
    private(set) var clearedPaths: Int = 0
    /// Set camera-wire-tune (owner 2026-12-17 13:43 item 3): the rectangle the POSE layer drew last, in this view's points, so
    /// the "[wire] rects" line can print the drawn wire next to the measured face. nil when the pose layer drew nothing. Main
    /// thread only, written in rebuild().
    private(set) var drawnPoseBounds: CGRect? = nil
    /// dia-20261206-1830b C5: a rectangle change under 0.5 pt on every edge does not rebuild any path. The comparison is against the rectangles the
    /// paths were last built for (not the previous set), so small steps cannot add up to a visible drift.
    private var builtRects: [CGRect]? = nil
    /// Point 8: true in a committed film-frame layout, where the camera fills the (non-16:9) chrome rect: the wire covers it instead of fitting 16:9 inside.
    var coverFill: Bool = false { didSet { if oldValue != coverFill { clearOldPaths(); builtRects = nil; rebuild() } } }
    var drawRects: [CGRect]? = nil {
        didSet {
            if oldValue == drawRects { rebuild(); return }
            if WireRectsDelta.negligible(builtRects, drawRects) { return }
            clearOldPaths()
            builtRects = drawRects
            rebuild()
        }
    }
    private func clearOldPaths() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for layer in strokes + dotLayers + poseStrokes + [fontLayer] where layer.path != nil { layer.path = nil; clearedPaths += 1 }
        CATransaction.commit()
    }

    /// Set r2 P2: the instance inside the pip: no shadow (cheap on the pip's small layer) and no screen-tint registration.
    private var inPip: Bool = false
    static func forPip() -> WireframeView {
        let v = WireframeView(frame: .zero)
        v.inPip = true
        for l in v.strokes + v.dotLayers + v.poseStrokes + [v.fontLayer] { l.shadowOpacity = 0 }
        return v
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        for _ in WireLayerKind.allCases {
            let stroke = CAShapeLayer()
            stroke.fillColor = nil
            stroke.strokeColor = NSColor.white.cgColor
            stroke.lineWidth = WireWeight.lineWidth(dotRadius: WireWeight.minDotRadiusPt)
            stroke.lineJoin = .round
            stroke.lineCap = .round
            stroke.shadowColor = NSColor.black.cgColor
            stroke.shadowOpacity = 0.6
            stroke.shadowRadius = 1
            stroke.shadowOffset = .zero
            layer?.addSublayer(stroke)
            strokes.append(stroke)
            let dots = CAShapeLayer()
            dots.fillColor = NSColor.white.cgColor
            dots.strokeColor = nil
            dots.shadowColor = NSColor.black.cgColor
            dots.shadowOpacity = 0.6
            dots.shadowRadius = 1
            dots.shadowOffset = .zero
            layer?.addSublayer(dots)
            dotLayers.append(dots)
        }
        for role in WirePoseRole.allCases {
            let stroke = CAShapeLayer()
            stroke.fillColor = nil
            stroke.strokeColor = role.color.cgColor
            stroke.lineWidth = WireWeight.lineWidth(dotRadius: WireWeight.minDotRadiusPt)
            stroke.lineJoin = .round
            stroke.lineCap = .round
            stroke.shadowColor = NSColor.black.cgColor
            stroke.shadowOpacity = 0.6
            stroke.shadowRadius = 1
            stroke.shadowOffset = .zero
            layer?.addSublayer(stroke)
            poseStrokes.append(stroke)
        }
        installFontLayer()
    }

    required init?(coder: NSCoder) { fatalError() }

    /// WL-69: one more layer for the font-derived wireframe; it carries no dots (a glyph outline is lines only).
    private func installFontLayer() {
        fontLayer.fillColor = nil
        fontLayer.strokeColor = NSColor.white.cgColor
        fontLayer.lineWidth = WireWeight.lineWidth(dotRadius: WireWeight.minDotRadiusPt)
        fontLayer.lineJoin = .round
        fontLayer.lineCap = .round
        fontLayer.shadowColor = NSColor.black.cgColor
        fontLayer.shadowOpacity = 0.6
        fontLayer.shadowRadius = 1
        fontLayer.shadowOffset = .zero
        layer?.addSublayer(fontLayer)
    }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        guard window != nil, !tintRegistered, !inPip else { return }
        tintRegistered = true
        ScreenCaptureEngine.shared.registerElement(id: "wireframe") { [weak self] in
            guard let self, let window = self.window, let box = self.shapeBounds() else { return nil }
            return window.convertToScreen(self.convert(box, to: nil))
        } callback: { [weak self] color in
            DispatchQueue.main.async { self?.applyAdaptive(color) }
        }
    }

    /// Main thread: the colour the film behind asks for, faded in; the shadow takes the opposite tone. The pose layer's
    /// fixed colours (WL-67) react at most reactHz times a second: on a light film each one is drawn as the inverse of the
    /// colour it is, on a dark film as itself.
    private func applyAdaptive(_ color: NSColor) {
        guard let rgb = color.usingColorSpace(.deviceRGB) else { return }
        let light: Bool = WireTint.isLightStroke(brightness: Double(rgb.brightnessComponent))
        let shadow: NSColor = WireTint.shadowBrightness(strokeBrightness: Double(rgb.brightnessComponent)) > 0.5 ? .white : .black
        CATransaction.begin()
        CATransaction.setAnimationDuration(WireTint.fade)
        for (i, stroke) in strokes.enumerated() where i != WireLayerKind.pose.rawValue {   // the pose strokes keep their own colours
            stroke.strokeColor = rgb.cgColor
            stroke.shadowColor = shadow.cgColor
        }
        dotColor = rgb.cgColor
        for dots in dotLayers {
            if filled { dots.fillColor = rgb.cgColor } else { dots.strokeColor = rgb.cgColor }
            dots.shadowColor = shadow.cgColor
        }
        CATransaction.commit()
        applyAdaptiveInverse(lightFilm: WireTint.filmIsLight(strokeBrightness: Double(rgb.brightnessComponent)))
        if !tinted || now() - lastTintLog > 5 {
            lastTintLog = now()
            print("[camera] wireframe tint \(light ? "light" : "dark") stroke from the film behind (ScreenCaptureEngine)")
        }
        tinted = true
    }
    private var lastTintLog: CFTimeInterval = 0
    /// WL-67: when the pose layer's fixed colours last reacted (the 4 Hz gate).
    private var lastInverseReact: CFTimeInterval? = nil
    /// Main thread: the pose layer's own colours, the inverse of themselves on a light film, at most reactHz per second.
    private func applyAdaptiveInverse(lightFilm: Bool) {
        guard WireTint.reactNeeded(last: lastInverseReact, now: now()) else { return }
        lastInverseReact = now()
        CATransaction.begin()
        CATransaction.setAnimationDuration(WireTint.fade)
        for (i, role) in WirePoseRole.allCases.enumerated() where i < poseStrokes.count {
            guard let base = WireTint.channels(of: role.color) else { continue }
            poseStrokes[i].strokeColor = WireTint.color(WireTint.fixedStroke(base, lightFilm: lightFilm)).cgColor
        }
        CATransaction.commit()
    }
    private func now() -> CFTimeInterval { CACurrentMediaTime() }

    override func layout() {
        super.layout()
        rebuild()
    }

    /// Main thread: one frame's measured people of a layer (empty = the detector ran and found no one). The tracker
    /// smooths each measured person against the drawn one and holds a missing person for WireSmoothing.holdSeconds.
    /// Segments two layers shared in one delivery since the last drain (camera-wire-overlap). Each unordered layer pair
    /// counts once per set call (the later kind counts against the earlier ones).
    private(set) var overlapSegments: Int = 0
    func drainOverlap() -> Int { defer { overlapSegments = 0 }; return overlapSegments }

    func set(_ kind: WireLayerKind, _ shapes: [WireShape]) {
        dispatchPrecondition(condition: .onQueue(.main))
        tracks[kind.rawValue] = WireSmoothing.step(old: tracks[kind.rawValue], new: shapes, now: CACurrentMediaTime())
        let merged: WireShape = WireSmoothing.merge(tracks[kind.rawValue].map { $0.shape })
        if !merged.isEmpty {
            for other in WireLayerKind.allCases where other.rawValue < kind.rawValue {
                let otherMerged: WireShape = WireSmoothing.merge(tracks[other.rawValue].map { $0.shape })
                if !otherMerged.isEmpty { overlapSegments += WireOverlap.sharedSegments(merged, otherMerged) }
            }
        }
        rebuild(only: kind)   // heat: one detector frame rebuilds its own layer, not all five
        if tracks.contains(where: { !$0.isEmpty }), weightListener == nil {
            weightListener = VariationBroadcaster.shared.addListener(weakLifetime: self) { [weak self] in self?.updateWeight() }
        }
        if tracks.contains(where: { !$0.isEmpty }), staleTimer == nil {
            staleTimer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in self?.dropStale() }
        }
    }

    func clearAll() {
        for kind in WireLayerKind.allCases { tracks[kind.rawValue] = [] }
        rebuild()
        staleTimer?.invalidate()
        staleTimer = nil
        stopWeight()
    }

    private func stopWeight() {
        if let token = weightListener { VariationBroadcaster.shared.removeListener(token) }
        weightListener = nil
        weight = WireWeight.rest
    }

    /// Main thread, every broadcaster tick (60 fps): the blend of the mouse's nearness to the drawn shapes and the smoothed
    /// audio, mapped to one weight. Nothing is rebuilt unless the quantized weight moved.
    private func updateWeight() {
        guard window != nil, let rect = shapeBounds() else { return }
        let vb = VariationBroadcaster.shared
        let near: Double = WireWeight.proximity(distance: WireWeight.distance(from: vb.mouseWindowPt, to: rect))
        let next: Double = WireWeight.quantized(WireWeight.weight(blend: Double(vb.audioBlend(CGFloat(near)))))
        guard next != weight else { return }
        weight = next
        rebuild()
        let now: CFTimeInterval = CACurrentMediaTime()
        if now - lastWeightLog > 5 {
            lastWeightLog = now
            print("[camera] wireframe weight \(String(format: "%.2f", next)) dot scale \(String(format: "%.2f", Double(WireWeight.dotScale(weight: next)))) near \(String(format: "%.2f", near)) (line = dot diameter / \(WireWeight.dotToLine))")
        }
    }

    /// The drawn shapes' bounds in window coordinates (the shapes' points through the same fit and mirror as the paths).
    private var boundsDirty: Bool = true
    private var boundsBox: CGRect = .null
    private func shapeBounds() -> CGRect? {
        var box: CGRect = boundsBox
        if boundsDirty {
            box = .null
            for kind in WireLayerKind.allCases {
                if let path = strokes[kind.rawValue].path { box = box.union(path.boundingBoxOfPath) }
                if kind == .pose { for ps in poseStrokes { if let path = ps.path { box = box.union(path.boundingBoxOfPath) } } }
                if let path = dotLayers[kind.rawValue].path { box = box.union(path.boundingBoxOfPath) }
            }
            boundsBox = box; boundsDirty = false
        }
        if box.isNull { return nil }
        return convert(box, to: window?.contentView)
    }

    private func dropStale() {
        let now: CFTimeInterval = CACurrentMediaTime()
        var changed: Bool = false
        for kind in WireLayerKind.allCases {
            let kept: [WireSmoothing.Tracked] = tracks[kind.rawValue].filter { now - $0.seen <= Self.staleSeconds }
            if kept.count != tracks[kind.rawValue].count { tracks[kind.rawValue] = kept; changed = true }
        }
        if changed { rebuild() }
        if tracks.allSatisfy({ $0.isEmpty }) {
            staleTimer?.invalidate()
            staleTimer = nil
            stopWeight()
        }
    }

    private func rebuild(only: WireLayerKind? = nil) {
        boundsDirty = true
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        defer { CATransaction.commit() }
        let rects: [CGRect] = (drawRects ?? [bounds]).filter { $0.width > 1 && $0.height > 1 }
        for kind in WireLayerKind.allCases where only == nil || only == kind {
            let stroke: CAShapeLayer = strokes[kind.rawValue]
            let dots: CAShapeLayer = dotLayers[kind.rawValue]
            stroke.frame = bounds
            dots.frame = bounds
            let shape: WireShape = WireSmoothing.merge(tracks[kind.rawValue].map { $0.shape })
            if let first = rects.first, !shape.isEmpty {
                let fitted: CGRect = coverFill ? WireGeometry.cover(aspect: shape.aspect, in: first) : WireGeometry.fit(aspect: shape.aspect, in: first)
                if kind == .pose { drawnPoseBounds = WireGeometry.drawnBounds(shape, in: fitted, mirrored: mirrored) }
                let radius: CGFloat = WireWeight.dotRadius(base: WireGeometry.dotRadius * fitted.width * sizeFactor, weight: weight)
                stroke.lineWidth = WireWeight.lineWidth(dotRadius: radius)
                if kind == .pose {
                    stroke.path = nil
                    for role in WirePoseRole.allCases {
                        let ps: CAShapeLayer = poseStrokes[Int(role.rawValue)]
                        ps.frame = bounds
                        ps.lineWidth = stroke.lineWidth
                        ps.path = WireGeometry.path(shape.filtered(role: role.rawValue), in: rects, mirrored: mirrored, lines: true, dots: false, cover: coverFill)
                    }
                } else {
                    stroke.path = WireGeometry.path(shape, in: rects, mirrored: mirrored, lines: true, dots: false, cover: coverFill)
                }
                dots.fillColor = filled ? dotColor : nil
                dots.strokeColor = filled ? nil : dotColor
                dots.lineWidth = WireWeight.lineWidth(dotRadius: radius)
                dots.path = WireGeometry.path(shape, in: rects, mirrored: mirrored, radiusScale: WireWeight.dotScale(weight: weight) * sizeFactor, minRadius: WireWeight.minDotRadiusPt, lines: false, dots: true, cover: coverFill)
            } else {
                stroke.path = nil
                dots.path = nil
                if kind == .pose { poseStrokes.forEach { $0.path = nil } }
                if kind == .pose { drawnPoseBounds = nil }
            }
        }
        // WL-69: the font-derived shape is not a camera layer, so it is drawn here rather than through `tracks`.
        if let fs = fontShape, !fs.isEmpty, let first = rects.first {
            let fitted: CGRect = coverFill ? WireGeometry.cover(aspect: fs.aspect, in: first) : WireGeometry.fit(aspect: fs.aspect, in: first)
            let radius: CGFloat = WireWeight.dotRadius(base: WireGeometry.dotRadius * fitted.width * sizeFactor, weight: weight)
            fontLayer.frame = bounds
            fontLayer.lineWidth = WireWeight.lineWidth(dotRadius: radius)
            fontLayer.strokeColor = dotColor
            fontLayer.shadowColor = (WireTint.shadowBrightness(strokeBrightness: Double(NSColor(cgColor: dotColor)?.brightnessComponent ?? 1)) > 0.5 ? NSColor.white : NSColor.black).cgColor
            fontLayer.path = WireGeometry.path(fs, in: rects, mirrored: mirrored, lines: true, dots: false, cover: coverFill)
        } else {
            fontLayer.path = nil
        }
    }
}

/// dia-20261206-1830b C3: one wire view per player. Counts the WireframeViews under a player's root; any view that is neither the
/// controller's own nor the pip's is removed (a reattach must never leave a second one). One line per change of the numbers, never per poll:
/// "[wire] views=<n> bands=<n> cleared=<n>" (1 view and 2 bands expected in SBS; cleared = paths dropped on layout changes + stray views removed).
enum WireViewAudit {
    private static var last: String = ""
    private static var removedTotal: Int = 0
    static func collect(in root: NSView) -> [WireframeView] {
        var found: [WireframeView] = []
        func walk(_ v: NSView) { if let w = v as? WireframeView { found.append(w) }; v.subviews.forEach(walk) }
        walk(root)
        return found
    }
    /// Main thread. keep = the views that belong to this player (its own, plus the pip's).
    static func audit(root: NSView, keep: [WireframeView], bands: Int) {
        dispatchPrecondition(condition: .onQueue(.main))
        let all: [WireframeView] = collect(in: root)
        for stray in all where !keep.contains(where: { $0 === stray }) { stray.removeFromSuperview(); removedTotal += 1 }
        let views: Int = all.count - all.filter { v in !keep.contains(where: { $0 === v }) }.count
        let cleared: Int = keep.reduce(0) { $0 + $1.clearedPaths } + removedTotal
        let line: String = "[wire] views=\(views) bands=\(bands) cleared=\(cleared)"
        guard line != last else { return }
        last = line
        print(line)
    }
}

/// The switch for the four layers (camera menu > wireframe). Main thread. A layer's detector runs only while the layer is on
/// and the camera is the player's picture, a file is loaded, or the user ever stored a layer choice (WireSwitches.consumerWanted,
/// set camera-wire-anywhere): with an empty player the layers still open the camera once the user chose them. The choice is
/// stored (WireSwitches) and comes back next session. While the camera is the player's picture and any layer is on, the control
/// hand gestures are switched on through the VR controller's own path with remember=false (set camera-wire-gestures).
final class CameraWireframe {
    static let shared = CameraWireframe()
    private(set) var flags = HeadTracker.WireFlags()
    private weak var view: WireframeView?
    private var timer: Timer?
    private var statSince: CFTimeInterval = 0
    private var statDrawn: [Int] = WireLayerKind.allCases.map { _ in 0 }
    private var statCleared: [Int] = WireLayerKind.allCases.map { _ in 0 }
    private var kept: [Bool]?
    private(set) var fill: Bool = true
    /// The menu's size choice (wireframe > size small/medium/large), persisted; medium at the first setup.
    private(set) var sizeIndex: Int = 1
    /// WL-69: the font-derived wireframe is on. Default OFF; the stored flag comes back next session.
    private(set) var fontOn: Bool = WireFont.enabled(stored: UserDefaults.standard.object(forKey: WireFont.storeKey) as? Bool)
    /// Set camera-wire-mesh-all: the all-pairs mesh instead of the fixed edge table. Default OFF; the stored flag comes back next
    /// session. Its own row, so the fixed mesh stays exactly as it was.
    private(set) var meshAll: Bool = UserDefaults.standard.object(forKey: WireGeometry.meshAllKey) as? Bool ?? false
    /// Set camera-wire-anywhere: the user ever stored a layer choice (a fresh install has not; its all-on display
    /// alone never opens the camera).
    private var storedChoice: Bool = false
    /// The user asked for a layer ON in this session. It outranks "is there a picture yet": an explicit request always opens the
    /// consumer, so a request made over an empty player is never silently dropped (owner 2026-12-17 13:43 item 1).
    private var explicitRequest: Bool = false

    private var controller: PPController? { (NSApp.delegate as? AppDelegate)?.controller }

    /// PPController hands over its view once; frames from the helper arrive through HeadTracker.onWireframe.
    func attach(_ view: WireframeView) {
        self.view = view
        view.mirrored = CameraLive.shared.mirrored
        // Owner 2026-12-06 11:33: the layers that were on last session are on again. Set camera-wire-anywhere: a stored choice or an
        // explicit request opens the consumer even with an empty player. Owner 2026-12-17 13:43 item 1: a fresh start with nothing
        // loaded reads every unset layer OFF, so the menu's check marks match the drawing.
        let saved = WireSwitches.load(pictureExists: pictureExists)
        // Owner 2026-12-07 17:52 (item 5): the mesh layer is OFF at startup, whatever was stored last session.
        // In-session toggles still work and store as before; the other layers keep their stored state. (Owner
        // 2026-12-08 03:25 tour item 3: one mesh only, the "mesh planes" variant and its key are gone.)
        var startupFlags = saved.flags
        if startupFlags.count > 4 { startupFlags[4] = false }
        flags = HeadTracker.WireFlags(hand: startupFlags[0], head: startupFlags[1], blink: startupFlags[2], pose: startupFlags[3], mesh: startupFlags[4])
        fill = saved.fill
        storedChoice = saved.storedChoice
        view.filled = fill
        sizeIndex = WireSize.index(stored: UserDefaults.standard.object(forKey: WireSize.storeKey) as? Int)
        view.sizeFactor = WireSize.factor(stored: sizeIndex)
        fontOn = WireFont.enabled(stored: UserDefaults.standard.object(forKey: WireFont.storeKey) as? Bool)
        view.fontShape = fontOn ? WireFont.shape() : nil
        HeadTracker.shared.setWireframe(flags)
        evaluate()
        HeadTracker.shared.onWireframe = { [weak self] kind, shapes in self?.deliver(kind, shapes) }
    }

    /// Main thread: the wire moves to the pip when it comes on and back to the player when it goes off; the other target is cleared.
    func retarget() {
        dispatchPrecondition(condition: .onQueue(.main))
        let toPip: Bool = CameraPip.shared.isOn && CameraPip.shared.view != nil
        if toPip { view?.clearAll() } else { CameraPip.shared.view?.wire.clearAll() }
        print("[wire] target=\(toPip ? "pip" : "player")")
    }

    func isOn(_ kind: WireLayerKind) -> Bool {
        switch kind {
        case .hand: return flags.hand
        case .head: return flags.head
        case .blink: return flags.blink
        case .pose: return flags.pose
        case .mesh: return flags.mesh
        }
    }

    func toggle(_ kind: WireLayerKind) {
        dispatchPrecondition(condition: .onQueue(.main))
        let on: Bool = !isOn(kind)
        switch kind {
        case .hand: flags.hand = on
        case .head: flags.head = on
        case .blink: flags.blink = on
        case .pose: flags.pose = on
        case .mesh: flags.mesh = on
        }
        if on { explicitRequest = true }
        print("[wire] \(kind.title) \(on ? "on" : "off") flags=\(flags) camera=\(CameraLive.shared.active)")
        if !on { view?.set(kind, []) }
        HeadTracker.shared.setWireframe(flags)
        evaluate()
        persist()
    }

    /// Menu: wireframe > mesh all (owner 2026-12-17 card item 7). Its own row and its own stored flag; the fixed mesh row keeps
    /// drawing the edge table exactly as before. The next camera frame picks the choice up, no rebuild needed.
    func toggleMeshAll() {
        dispatchPrecondition(condition: .onQueue(.main))
        meshAll.toggle()
        UserDefaults.standard.set(meshAll, forKey: WireGeometry.meshAllKey)
        print("[wire] mesh all \(meshAll ? "on" : "off")")
        evaluate()
    }

    /// Menu: wireframe > font (WL-69). The font-derived wireframe is off until this row is checked; nothing else turns it on.
    func toggleFont() {
        dispatchPrecondition(condition: .onQueue(.main))
        fontOn.toggle()
        UserDefaults.standard.set(fontOn, forKey: WireFont.storeKey)
        let shape: WireShape = fontOn ? WireFont.shape() : WireShape()
        view?.fontShape = fontOn ? shape : nil
        print("[wire] font \(fontOn ? "on" : "off") glyph=\(WireFont.glyph) contours=\(shape.lines.count) points=\(shape.lines.reduce(0) { $0 + $1.count })")
    }

    /// Menu: wireframe > size small/medium/large. The factor scales the dot and line bases; the floor stays absolute.
    func setSize(_ index: Int) {
        dispatchPrecondition(condition: .onQueue(.main))
        let i = WireSize.index(stored: index)
        guard i != sizeIndex else { return }
        sizeIndex = i
        UserDefaults.standard.set(i, forKey: WireSize.storeKey)
        view?.sizeFactor = WireSize.factor(stored: i)
        print("[wire] \(WireSize.labels[i]) factor \(WireSize.factor(stored: i))")
    }
    private var flagList: [Bool] { [flags.hand, flags.head, flags.blink, flags.pose, flags.mesh] }
    private func persist() { storedChoice = true; WireSwitches.save(flags: flagList, fill: fill) }
    private func apply(_ next: [Bool], why: String) {
        let before = flagList
        flags = HeadTracker.WireFlags(hand: next[0], head: next[1], blink: next[2], pose: next[3], mesh: next[4])
        for kind in WireLayerKind.allCases where before[kind.rawValue] && !next[kind.rawValue] {
            // Set camera-wire-clear: the layer leaves the view it is actually drawn in (the pip's when the pip is on),
            // and the clear is counted - a toggle used to be invisible to the "wire 1s" cleared numbers.
            let target: WireframeView? = CameraPip.shared.isOn ? (CameraPip.shared.view?.wire ?? view) : view
            target?.set(kind, [])
            statCleared[kind.rawValue] += 1
        }
        if next.contains(true) { explicitRequest = true }
        print("[wire] \(why) flags=\(flags) camera=\(CameraLive.shared.active)")
        HeadTracker.shared.setWireframe(flags)
        evaluate()
        persist()
    }
    /// wireframe > all: the layers that are on go off together; the next press brings back exactly those.
    func toggleAll() {
        dispatchPrecondition(condition: .onQueue(.main))
        let r = WireSwitches.master(current: flagList, kept: kept)
        kept = r.kept
        apply(r.next, why: "toggle all")
    }
    /// wireframe > show all: every layer on.
    func showAll() {
        dispatchPrecondition(condition: .onQueue(.main))
        kept = nil
        apply(WireSwitches.showAll(), why: "show all")
    }
    /// wireframe > fill: filled dots or rings.
    func toggleFill() {
        dispatchPrecondition(condition: .onQueue(.main))
        fill.toggle()
        view?.filled = fill
        print("[wire] fill \(fill ? "on" : "off")")
        persist()
    }

    /// dia-20261206-1830b C1: what the player shows right now, for the "[wire] standalone" log: camera, film or empty.
    private var playerState: String {
        if CameraLive.shared.active { return "camera" }
        return controller?.currentFilePath.isEmpty == false ? "film" : "empty"
    }

    /// Whether a picture exists to draw over: the camera as the player's input, or any loaded file.
    private var pictureExists: Bool {
        CameraLive.shared.active || controller?.currentFilePath.isEmpty == false
    }

    /// Takes or releases the camera consumer (owner 6) and keeps a 1 s check while any layer is on. The same
    /// check reconciles the automatic hand gestures (set camera-wire-gestures), so a camera-mode change lands
    /// within a second.
    func evaluate() {
        dispatchPrecondition(condition: .onQueue(.main))
        let want: Bool = WireSwitches.consumerWanted(any: flags.any, pictureExists: pictureExists, storedChoice: storedChoice,
                                                    explicitRequest: explicitRequest)
        if want && !HeadTracker.shared.wireframeConsumerHeld {
            HeadTracker.shared.startWireframeConsumer()
            print("[wire] consumer on picture=\(pictureExists)")
            print("[wire] standalone on player=\(playerState)")
        } else if !want && HeadTracker.shared.wireframeConsumerHeld {
            HeadTracker.shared.stopWireframeConsumer()
            view?.clearAll()
            print("[wire] consumer off (flags=\(flags) picture=\(pictureExists))")
            print("[wire] standalone off player=\(playerState)")
        }
        if flags.any, timer == nil {
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                self?.evaluate()
                // Set camera-wire-tune (owner 2026-12-17 13:43 item 5): one line a second, the gate's own counts and the measured
                // frame spacing. alpha is today's tuned value, printed so a run can be read against it; nothing here changes it.
                let c = WireSmoothing.drain()
                let mean: Double = c.frames > 0 ? c.dtSum / Double(c.frames) : 0
                print("[wire] smooth acc=\(c.accepted) ref=\(c.refused) held=\(c.held) pairs=\(c.frames) dt=\(String(format: "%.1f", mean * 1000))ms alpha=\(String(format: "%.2f", Double(WireSmoothing.alpha(for: mean))))")
            }
        } else if !flags.any {
            timer?.invalidate()
            timer = nil
        }
        reconcileGestures()
    }

    /// Set camera-wire-gestures: while the camera is the player's picture and any layer is on, the control hand gestures run;
    /// otherwise the user's own stored preference decides. remember=false both ways: the 3D store is never written from here.
    /// The comparison is against the hand leg's REAL state, never against the last request this class sent: the 3D effects replay
    /// re-applied the store's own value and quietly erased a wireframe request, and a remembered request was then never re-sent, so
    /// gestures only arrived after entering 3D (owner 2026-12-17 13:43 item 2). The 1 s evaluate tick re-asserts a request that
    /// some other path dropped.
    private func reconcileGestures() {
        let userPref: Bool = MainActor.assumeIsolated { ThreeDStore.shared.snapshot.effects[.hand] == .bool(true) }
        let want: Bool = WireGestureAuto.desired(anyLayerOn: flags.any, cameraLive: CameraLive.shared.active, userPreferred: userPref)
        guard want != (controller?.wireframeHandGesturesOn ?? false) else { return }
        let why: String = WireGestureAuto.reason(anyLayerOn: flags.any, cameraLive: CameraLive.shared.active, userPreferred: userPref)
        print("[wire] gestures auto \(want ? "on" : "off") reason=\(why) camera=\(CameraLive.shared.active) userPref=\(userPref)")
        controller?.setWireframeHandGestures(want)
    }

    private func deliver(_ kind: WireLayerKind, _ shapes: [WireShape]) {
        guard isOn(kind) else { return }   // a frame that crossed the switch in flight
        // Set r2 P2 (owner dia-20261206-1806): with the pip on the wire is drawn in the pip's picture, never over the film.
        let target: WireframeView? = CameraPip.shared.isOn ? (CameraPip.shared.view?.wire ?? view) : view
        target?.mirrored = CameraLive.shared.mirrored
        target?.filled = fill
        target?.set(kind, shapes)
        if !shapes.isEmpty { statDrawn[kind.rawValue] += 1 } else { statCleared[kind.rawValue] += 1 }
        let now: CFTimeInterval = CACurrentMediaTime()
        if now - statSince >= 1 {
            print("[wire] 1s drawn hand=\(statDrawn[0]) head=\(statDrawn[1]) blink=\(statDrawn[2]) pose=\(statDrawn[3]) mesh=\(statDrawn[4]) cleared hand=\(statCleared[0]) head=\(statCleared[1]) blink=\(statCleared[2]) pose=\(statCleared[3]) mesh=\(statCleared[4]) overlap=\((CameraPip.shared.isOn ? (CameraPip.shared.view?.wire ?? view) : view)?.drainOverlap() ?? 0) mirrored=\(CameraLive.shared.mirrored)")
            statSince = now
            statDrawn = WireLayerKind.allCases.map { _ in 0 }
            statCleared = WireLayerKind.allCases.map { _ in 0 }
        }
    }

    /// The camera menu's check marks; nil for every other menu item.
    func menuState(_ action: Selector) -> (on: Bool, enabled: Bool)? {
        switch action {
        case #selector(AppDelegate.menuCameraWireHand): return (flags.hand, true)
        case #selector(AppDelegate.menuCameraWireHead): return (flags.head, true)
        case #selector(AppDelegate.menuCameraWireBlink): return (flags.blink, true)
        case #selector(AppDelegate.menuCameraWirePose): return (flags.pose, true)
        case #selector(AppDelegate.menuCameraWireMesh): return (flags.mesh, true)
        case #selector(AppDelegate.menuCameraWireMeshAll): return (meshAll, true)
        case #selector(AppDelegate.menuCameraWireAll): return (flags.any, true)
        case #selector(AppDelegate.menuCameraWireShowAll): return (false, !(flags.hand && flags.head && flags.blink && flags.pose && flags.mesh))
        case #selector(AppDelegate.menuCameraWireFont): return (fontOn, true)
        case #selector(AppDelegate.menuCameraWireFill): return (fill, true)
        case #selector(AppDelegate.menuCameraWireSizeSmall): return (sizeIndex == 0, true)
        case #selector(AppDelegate.menuCameraWireSizeMedium): return (sizeIndex == 1, true)
        case #selector(AppDelegate.menuCameraWireSizeLarge): return (sizeIndex == 2, true)
        default: return nil
        }
    }
}

/// helperQueue only: when the real region counts were last written to the log.
private var faceCountsLoggedAt: CFTimeInterval = 0
private var meshRolesLogged: String = ""
// in2-152: WireLogCollector (in2-30) state for the per-frame wire log in publishWireframe. Same
// file-private pattern as the two log sentries above; the collector is pure, the state carries the dedupe memory.
private var wireLogState = WireLogCollector.State()
/// helperQueue only (block dia-20261207-1545 D1 a): hand frames dropped by the age rule, counted and written at most once a second.
private var handAgeDrops = 0, handAgeLoggedAt: CFTimeInterval = 0
/// helperQueue only (block dia-20261207-1545 D3): the last good face shapes and their box, the last hand boxes, and the hold state.
/// Boxes are Vision normalized (bottom-left origin) like FaceLandmarks.box; joints of a hand are normalized the same way.
private var faceLastGood: [WireShape] = [], faceLastBox: [Double]? = nil, faceGoodStreak = 0
private var faceHoldReason: String? = nil, faceHoldStart: CFTimeInterval = 0, faceHoldLoggedAt: CFTimeInterval = 0
private var handBoxes: [CGRect] = [], handBoxesAt: CFTimeInterval = 0
enum WireFaceHold {
    /// Good frames in a row that end a hold.
    static let resumeAfterGood = 3
    /// Landmark confidence below this holds the last good shape.
    static let minConfidence = 0.4
    /// A hand seen this recently still counts as in front of the face.
    static let handFreshSeconds: CFTimeInterval = 0.5
    /// Packet in2-7: a hold never runs longer than this; after it the raw frame goes through instead.
    static let maxHandHoldSeconds: CFTimeInterval = 0.35
    /// A failed camera measurement holds the last good face this long, then the layer clears (honest
    /// "the camera cannot measure right now" instead of a frozen face, owner 2026-12-08 02:42 finding 2).
    static let maxFailHoldSeconds: CFTimeInterval = 2.0
    /// Pure: a hand holds the face only when it covers at least FaceHold().overlapThreshold (0.20) of the
    /// face box area. Owner 2026-12-08 02:42 finding 1 ("el kadraja girince surat donuyor"): the old test
    /// (any intersection, hand box grown 10%) fired while a hand was anywhere near the frame edge.
    static func overlaps(face: [Double], hand: CGRect) -> Bool {
        guard face.count == 4, face.allSatisfy({ $0.isFinite }) else { return false }
        let faceArea = face[2] * face[3]
        guard faceArea > 0 else { return false }
        let area = FaceHold.intersectionArea(face, [Double(hand.minX), Double(hand.minY), Double(hand.width), Double(hand.height)])
        return area / faceArea + 1e-9 >= FaceHold().overlapThreshold
    }
    /// Pure: the hold reason of one frame, or nil when the frame is good. Order: fail, then hand overlap, then confidence.
    static func reason(ok: Bool, box: [Double]?, landmarksConfidence: Double?, handBoxes: [CGRect]) -> String? {
        if !ok { return "fail" }
        if let box, handBoxes.contains(where: { overlaps(face: box, hand: $0) }) { return "hand" }
        if let c = landmarksConfidence, c < minConfidence { return "conf" }
        return nil
    }
}

extension HeadTracker {
    /// helperQueue only: turns one helper frame into the per-person shapes of the layers that are on and hands each to
    /// the main thread (latest wins, one pending callback per layer). An empty array clears a layer: the detector ran and
    /// found no one. Frames the detectors did not process (busy ticks) and frames older than WireGeometry.maxFrameAge are
    /// skipped; the view holds a missing person for WireSmoothing.holdSeconds and clears a layer that gets nothing for
    /// WireframeView.staleSeconds.
    func publishWireframe(_ f: CameraHelperIPC.Frame, flags: WireFlags) {
        guard f.pixelWidth > 0, f.pixelHeight > 0, f.age <= WireGeometry.maxFrameAge else {
            if f.delivery == "hand" {
                handAgeDrops += 1
                let at = CACurrentMediaTime()
                if at - handAgeLoggedAt >= 1 { handAgeLoggedAt = at; print("[hand] dropped_by_age=\(handAgeDrops) last_age_ms=\(Int(f.age * 1000)) limit_ms=\(Int(WireGeometry.maxFrameAge * 1000))") }
            }
            return
        }
        let aspect: CGFloat = CGFloat(f.pixelWidth) / CGFloat(f.pixelHeight)
        func send(_ kind: WireLayerKind, _ shapes: [WireShape]) {
            wireLatest[kind.rawValue].submit { [weak self] in self?.onWireframe?(kind, shapes) }
        }
        // in2-152: this frame's log candidates, printed once per pass through WireLogCollector in the
        // lab-proposed in-frame order (wire, hand, eye, face). hand is empty here: the hand worker's
        // HandInputChoice is not on any bridge tree (named gap, returns/in2-147). eye is nil here: the
        // EyeRectResolver log line is produced on the layout path (WireEyeLayout.rects caller), not in
        // publishWireframe; when that call lands on the tree it feeds the same collector's eye slot.
        var frameWireLines: [String] = []
        var frameFaceLine: String? = nil
        // One ordered pass per flush (wire, hand, eye, face); the per-site sentries below stay the producers
        // (5s throttle, change-only, reason-change/1s), the collector owns cross-kind order and dedupe.
        func flushFrameLog() {
            let collected = WireLogCollector().collect(WireLogCollector.Frame(wire: frameWireLines, hand: [], eye: nil, face: frameFaceLine), state: wireLogState)
            wireLogState = collected.state
            frameWireLines = []
            frameFaceLine = nil
            for line in collected.lines { print(line) }   // gor_direct.log
        }
        if f.delivery == "hand" {
            // D3: remember where the hands are (Vision normalized boxes of the joints) for the face hold.
            handBoxes = f.visionFailed ? [] : WireMulti.hands(of: f).compactMap { hp -> CGRect? in
                let pts = hp.joints.filter { $0.count >= 3 && $0[2] > 0.1 }
                guard pts.count >= 3 else { return nil }
                let xs = pts.map { $0[0] }, ys = pts.map { $0[1] }
                return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
            }
            handBoxesAt = CACurrentMediaTime()
            guard flags.hand else { return }
            // Set camera-wire-multi: every hand the worker found, one shape each, capped (WireMulti.maxHands).
            send(.hand, f.visionFailed ? [] : WireMulti.hands(of: f).compactMap { WireGeometry.hand(joints: $0.joints, aspect: aspect) })
            return
        }
        // Block dia-20261207-1545 D3: the head layer holds the last good face shape on a failed frame, a hand over the face or a landmark
        // confidence under 0.4; only the head POSE layer (the rectangle pass below) keeps updating. The hold ends after 3 good frames in a row.
        // Owner 2026-12-07 18:22 (landmark points of brow, eye, mouth, nose and outline do not move): a frame the detector did not process (a
        // busy tick) is not a face failure and is not a good frame either; it is skipped here. Counting it as "fail" restarted the good streak
        // every few frames, so the hold never ended (log 2026-12-07 18:20: "[face] hold reason=fail" for 111 s while a face with 87 landmarks, confidence 0.77,
        // was in view) and the head layer kept redrawing the last good shape. Only a processed frame that failed in Vision counts as "fail".
        if flags.head, f.delivery == "blink" || f.delivery == nil, f.processed || f.visionFailed {
            let at: CFTimeInterval = CACurrentMediaTime()
            let ok: Bool = f.processed && !f.visionFailed
            let fresh: [CGRect] = at - handBoxesAt <= WireFaceHold.handFreshSeconds ? handBoxes : []
            let shapes: [WireShape] = ok ? WireMulti.faces(f.landmarks, extra: f.extraLandmarks).compactMap { WireGeometry.face(landmarks: $0, aspect: aspect) } : []
            // a frame with landmarks tests its own box; a processed frame with no face tests the last good box (the hand hid it)
            let box: [Double]? = f.landmarks?.box ?? (shapes.isEmpty ? faceLastBox : nil)
            let reason: String? = WireFaceHold.reason(ok: ok, box: box, landmarksConfidence: f.landmarks?.landmarksConfidence, handBoxes: fresh)
            if ok, let l = f.landmarks, at - faceCountsLoggedAt > 5 { faceCountsLoggedAt = at; frameWireLines.append(WireGeometry.faceCountsLine(l)) }   // gor_direct.log, via WireLogCollector (in2-152)
            // Packet in2-7 bound: a hold has a time cap (any-intersection + no cap is what froze the face for the
            // owner, log 2026-12-08 02:37: "[face] hold reason=hand" chains of seconds). Past the cap a hand-occluded
            // frame goes through with its own raw shapes and a failed frame clears the layer.
            let holdCap: CFTimeInterval = reason == "fail" ? WireFaceHold.maxFailHoldSeconds : WireFaceHold.maxHandHoldSeconds
            let holdExpired = faceHoldReason != nil && at - faceHoldStart >= holdCap
            if reason != nil, !faceLastGood.isEmpty, !holdExpired {
                faceGoodStreak = 0
                if faceHoldReason == nil { faceHoldStart = at }
                if faceHoldReason != reason || at - faceHoldLoggedAt >= 1 {
                    faceHoldReason = reason; faceHoldLoggedAt = at
                    frameFaceLine = "[face] hold reason=\(reason!) ms=\(Int((at - faceHoldStart) * 1000))"   // via WireLogCollector (in2-152)
                }
                send(.head, faceLastGood)
            } else if reason != nil, holdExpired {
                if at - faceHoldLoggedAt >= 1 { faceHoldLoggedAt = at; frameFaceLine = "[face] hold cap reached reason=\(reason!) ms=\(Int((at - faceHoldStart) * 1000))" }  // via WireLogCollector (in2-152) }
                if ok, !shapes.isEmpty {
                    faceHoldReason = nil; faceGoodStreak = 0
                    faceLastGood = shapes; faceLastBox = f.landmarks?.box
                    send(.head, shapes)
                } else {
                    faceLastGood = []; faceLastBox = nil
                    send(.head, [])
                }
            } else if reason == nil, faceHoldReason != nil {
                faceGoodStreak += 1
                if faceGoodStreak >= WireFaceHold.resumeAfterGood {
                    frameFaceLine = "[face] hold released ms=\(Int((at - faceHoldStart) * 1000))"   // via WireLogCollector (in2-152)
                    faceHoldReason = nil; faceGoodStreak = 0
                    faceLastGood = shapes.isEmpty ? [] : shapes; faceLastBox = f.landmarks?.box
                    send(.head, shapes)
                } else { send(.head, faceLastGood) }
            } else if ok {
                if !shapes.isEmpty { faceLastGood = shapes; faceLastBox = f.landmarks?.box } else { faceLastGood = []; faceLastBox = nil }
                send(.head, shapes)
            }
        }
        flushFrameLog()   // in2-152: failed frames return at the guard below; flush their candidates first
        guard f.processed, !f.visionFailed else { return }
        if flags.blink, f.delivery == "blink" || f.delivery == nil {
            send(.blink, WireMulti.faces(f.landmarks, extra: f.extraLandmarks).compactMap { WireGeometry.blink(landmarks: $0, aspect: aspect) })
        }
        // Set camera-face: the head layer is sent by the hold step above (block dia-20261207-1545 D3).
        // Set camera-wire-pose (owner 2026-12-06 11:49): the face box and the x/y/z axes are their own layer, fed by the
        // rectangle pass; they no longer fill in for the head layer. One box per measured face (set camera-wire-multi).
        if flags.pose, f.delivery == "head" || f.delivery == nil {
            send(.pose, WireMulti.faces(f.rect, extra: f.extraRects).compactMap { WireGeometry.head(box: $0.box, yaw: $0.yaw, pitch: $0.pitch, roll: $0.roll, aspect: aspect) })
        }
        // Set camera-wire-mesh (owner 2026-12-06 13:43 item 7): the fixed edge table over the named points, its own toggleable
        // layer, fed by the landmark pass like head; one shape per measured face (set camera-wire-multi). One mesh only (owner 2026-12-08 03:25 tour item 3).
        if flags.mesh, f.delivery == "blink" || f.delivery == nil {
            if let l = f.landmarks {
                let line: String = WireGeometry.meshRolesLine(l)
                if line != meshRolesLogged { meshRolesLogged = line; frameWireLines.append(String(line.prefix(1500))) }   // gor_direct.log, once per distinct result, via WireLogCollector (in2-152)
            }
            send(.mesh, WireMulti.faces(f.landmarks, extra: f.extraLandmarks).compactMap { WireGeometry.mesh(landmarks: $0, aspect: aspect, allPairs: CameraWireframe.shared.meshAll) })
        }
        flushFrameLog()   // in2-152: end-of-frame pass (mesh candidates land here)
    }
}

extension AppDelegate {
    @objc func menuCameraWireHand() { CameraWireframe.shared.toggle(.hand) }
    @objc func menuCameraWireHead() { CameraWireframe.shared.toggle(.head) }
    @objc func menuCameraWireBlink() { CameraWireframe.shared.toggle(.blink) }
    @objc func menuCameraWirePose() { CameraWireframe.shared.toggle(.pose) }
    @objc func menuCameraWireMesh() { CameraWireframe.shared.toggle(.mesh) }
    @objc func menuCameraWireMeshAll() { CameraWireframe.shared.toggleMeshAll() }
    @objc func menuCameraWireAll() { CameraWireframe.shared.toggleAll() }
    @objc func menuCameraWireShowAll() { CameraWireframe.shared.showAll() }
    @objc func menuCameraWireFont() { CameraWireframe.shared.toggleFont() }
    @objc func menuCameraWireFill() { CameraWireframe.shared.toggleFill() }
    @objc func menuCameraWireSizeSmall() { CameraWireframe.shared.setSize(0) }
    @objc func menuCameraWireSizeMedium() { CameraWireframe.shared.setSize(1) }
    @objc func menuCameraWireSizeLarge() { CameraWireframe.shared.setSize(2) }
}


// MARK: - EyeRectResolver.swift

// EyeRectResolver.swift (in2-27, D2). Pure, Foundation only. vr180-look publishes a
// per-eye picture rect in the film-frame message as lines 'eye=L x y w h' and 'eye=R x y w h'.
// WireGeometry.rects must draw the PUBLISHED rects exactly: no drift calculation, no
// rounding, no offset; the output rects are the parsed Doubles unchanged (tested for ==).
// Parsing: tokens split on spaces and tabs; exactly 'eye=L' or 'eye=R' (upper case) plus four
//   numbers x y w h. Rejected with a reason: other eye names, wrong token count, a number that
//   does not parse, a non-finite number, a width or height <= 0 (negative or zero). x and y may
//   be negative. A rejected line is ignored: it never replaces an earlier good line.
// Duplicates: the LAST good line for an eye wins.
// Resolve: both eyes published -> [L, R] in that order and
//   '[wire] eyes L=<rect> R=<rect> src=shader'. Anything less -> only the left eye and
//   '[wire] eye-rect missing'. The left eye then is the published L when present, else the whole
//   frame (0, 0, frameW, frameH) (PROPOSAL: the frame is the neutral rect, it is not a drift
//   calculation). A published R without a published L is not drawn (PROPOSAL: the pair is
//   all or nothing). An unusable frame size (non-finite, <= 0) with no published L gives no
//   rects and the missing line.
// <rect> prints as "%.1f,%.1f,%.1fx%.1f" (x,y,wxh), the same as WireRectsLine; this only
// formats the log, the rects stay exact.

struct EyeRectResolver {
    struct Rect: Equatable { let x: Double, y: Double, width: Double, height: Double }
    enum Eye: String, Equatable { case L, R }

    enum Parsed: Equatable {
        case rect(Eye, Rect)
        case rejected(String)
    }

    struct Output: Equatable {
        let rects: [Rect]
        let log: String
        let published: Bool                 // both eyes were published and used
        let rejectedLines: [String]         // reasons, in input order
        let left: Rect?
        let right: Rect?
    }

    static func parse(_ line: String) -> Parsed {
        let t = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init)
        guard t.count == 5 else { return .rejected("expected 'eye=L|R x y w h', got \(t.count) tokens") }
        guard t[0] == "eye=L" || t[0] == "eye=R" else { return .rejected("unknown eye token") }
        let eye: Eye = t[0] == "eye=L" ? .L : .R
        var v: [Double] = []
        for s in t[1...] {
            guard let d = Double(s) else { return .rejected("eye=\(eye.rawValue): not a number") }
            guard d.isFinite else { return .rejected("eye=\(eye.rawValue): non-finite number") }
            v.append(d)
        }
        guard v[2] > 0, v[3] > 0 else { return .rejected("eye=\(eye.rawValue): width or height not positive") }
        return .rect(eye, Rect(x: v[0], y: v[1], width: v[2], height: v[3]))
    }

    static func text(_ r: Rect) -> String { String(format: "%.1f,%.1f,%.1fx%.1f", r.x, r.y, r.width, r.height) }

    static func valid(_ r: Rect) -> Bool { [r.x, r.y, r.width, r.height].allSatisfy { $0.isFinite } && r.width > 0 && r.height > 0 }

    /// From message lines.
    static func resolve(lines: [String], frameWidth: Double, frameHeight: Double) -> Output {
        var l: Rect? = nil, r: Rect? = nil
        var rejected: [String] = []
        for line in lines {
            guard line.contains("eye=") else { continue }     // not an eye line: other message content, ignored without a reason
            switch parse(line) {
            case .rect(.L, let x): l = x
            case .rect(.R, let x): r = x
            case .rejected(let why): rejected.append(why)
            }
        }
        return resolve(left: l, right: r, frameWidth: frameWidth, frameHeight: frameHeight, rejected: rejected)
    }

    /// From already published rects (an invalid rect counts as absent, with a reason).
    static func resolve(left: Rect?, right: Rect?, frameWidth: Double, frameHeight: Double, rejected: [String] = []) -> Output {
        var why = rejected
        var l = left, r = right
        if let x = l, !valid(x) { why.append("eye=L: rect not usable"); l = nil }
        if let x = r, !valid(x) { why.append("eye=R: rect not usable"); r = nil }
        if let l = l, let r = r {
            return Output(rects: [l, r], log: "[wire] eyes L=\(text(l)) R=\(text(r)) src=shader", published: true, rejectedLines: why, left: l, right: r)
        }
        let frameOK = frameWidth.isFinite && frameHeight.isFinite && frameWidth > 0 && frameHeight > 0
        if let l = l { return Output(rects: [l], log: "[wire] eye-rect missing", published: false, rejectedLines: why, left: l, right: r) }
        if frameOK {
            return Output(rects: [Rect(x: 0, y: 0, width: frameWidth, height: frameHeight)], log: "[wire] eye-rect missing", published: false, rejectedLines: why, left: nil, right: r)
        }
        why.append("frame size not usable")
        return Output(rects: [], log: "[wire] eye-rect missing", published: false, rejectedLines: why, left: nil, right: r)
    }
}
