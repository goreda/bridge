import XCTest
@testable import gor

/// Set camera-overlays: the pure geometry of the three wireframe layers (Camera/Wireframe.swift). Compiled on the owner's Mac or
/// Mac CI only: there is no Swift toolchain on the machine that wrote it, so these checks have not run.
final class CameraWireframeChecks: XCTestCase {
    /// Set camera-wire-size (owner 2026-12-08 03:25 tour item 5): the three menu sizes scale the shared dot/line
    /// base; nothing stored is medium, a stored index clamps into range, and the dot:line ratio never moves.
    func testWireSizeClampsToMediumAndScalesBothBases() {
        XCTAssertEqual(WireSize.factor(stored: nil), 1.0)
        XCTAssertEqual(WireSize.index(stored: nil), 1)
        XCTAssertEqual(WireSize.factor(stored: 0), 0.85)
        XCTAssertEqual(WireSize.factor(stored: 2), 1.2)
        XCTAssertEqual(WireSize.index(stored: -3), 0)
        XCTAssertEqual(WireSize.index(stored: 9), 2)
        // The line derives from the dot radius, so one factor scales both and the ratio is untouched.
        for f in WireSize.factors {
            let dot = WireWeight.dotScale(weight: 0.5) * f
            let line = WireWeight.lineWidth(dotRadius: max(WireWeight.minDotRadiusPt, 100 * dot))
            XCTAssertEqual(line / (2 * 100 * dot), WireWeight.lineScale / WireWeight.dotToLine, accuracy: 1e-9)
        }
    }

    private func joints(_ points: [HandJoint: (Double, Double, Double)] = [:]) -> [[Double]] {
        HandJoint.allCases.map { joint -> [Double] in
            if let p = points[joint] { return [p.0, p.1, p.2] }
            return [0, 0, 0]
        }
    }

    func testVisionPointsFlipToTopLeftUnits() {
        let p = WireGeometry.unit(0.25, 0.75)
        XCTAssertEqual(p.x, 0.25, accuracy: 1e-9)
        XCTAssertEqual(p.y, 0.25, accuracy: 1e-9)
    }

    func testHandDrawsOnlyConfidentJointsAndBreaksBonesAtMissingOnes() {
        var all: [HandJoint: (Double, Double, Double)] = [:]
        for joint in HandJoint.allCases { all[joint] = (0.5, 0.5, 0.9) }
        let full = WireGeometry.hand(joints: joints(all), aspect: 16.0 / 9.0)
        XCTAssertEqual(full?.circles.count, 21)
        XCTAssertEqual(full?.lines.count, WireGeometry.handChains.count)
        all[.indexDIP] = (0.5, 0.5, 0.1)   // below 0.3: the joint and the two bones that touch it
        let gap = WireGeometry.hand(joints: joints(all), aspect: 16.0 / 9.0)
        XCTAssertEqual(gap?.circles.count, 20)
        XCTAssertEqual(gap?.lines.count, WireGeometry.handChains.count)   // the index chain keeps MCP-PIP; DIP-tip is a single point, dropped
        XCTAssertNil(WireGeometry.hand(joints: joints(), aspect: 1))
        XCTAssertNil(WireGeometry.hand(joints: [[0.5, 0.5, 0.9]], aspect: 1), "a wrong joint count is not a hand")
    }

    func testHeadBoxIsAClosedRectangleInTopLeftUnits() {
        let shape = WireGeometry.head(box: [0.2, 0.3, 0.4, 0.2], yaw: nil, pitch: nil, roll: nil, aspect: 2)
        XCTAssertEqual(shape?.lines.count, 1, "no pose, no axes")
        let box = shape?.lines[0] ?? []
        XCTAssertEqual(box.count, 5)
        XCTAssertEqual(box.first, box.last)
        XCTAssertEqual(box[0].x, 0.2, accuracy: 1e-9)
        XCTAssertEqual(box[0].y, 0.7, accuracy: 1e-9)   // Vision minY 0.3 is 0.7 from the top
        XCTAssertEqual(box[2].x, 0.6, accuracy: 1e-9)
        XCTAssertEqual(box[2].y, 0.5, accuracy: 1e-9)
        XCTAssertNil(WireGeometry.head(box: [0.2, 0.3, 0, 0.2], yaw: nil, pitch: nil, roll: nil, aspect: 2))
    }

    func testFrontalPoseAxesPointRightUpAndAtTheCamera() {
        let a = WireGeometry.headAxes(yaw: 0, pitch: 0, roll: 0)
        XCTAssertEqual(a[0].x, 1, accuracy: 1e-9); XCTAssertEqual(a[0].y, 0, accuracy: 1e-9)
        XCTAssertEqual(a[1].x, 0, accuracy: 1e-9); XCTAssertEqual(a[1].y, 1, accuracy: 1e-9)
        XCTAssertEqual(a[2].x, 0, accuracy: 1e-9); XCTAssertEqual(a[2].y, 0, accuracy: 1e-9)
    }

    func testPoseSignsFollowTheMeasuredConventions() {
        // User looks to their right: yaw negative, the nose goes to the image's left (HeadTracker, 2026-11-09).
        XCTAssertLessThan(WireGeometry.headAxes(yaw: -0.5, pitch: 0, roll: 0)[2].x, 0)
        // Nod down: pitch positive, the nose goes down (y up is negative).
        XCTAssertLessThan(WireGeometry.headAxes(yaw: 0, pitch: 0.5, roll: 0)[2].y, 0)
        // Roll positive is counterclockwise in the image: the right axis tips up.
        XCTAssertGreaterThan(WireGeometry.headAxes(yaw: 0, pitch: 0, roll: 0.5)[0].y, 0)
    }

    func testAxesAreDrawnFromTheBoxCentreWithTheAspectCorrectLength() {
        let shape = WireGeometry.head(box: [0.4, 0.4, 0.2, 0.2], yaw: 0, pitch: 0, roll: 0, aspect: 2)
        XCTAssertEqual(shape?.lines.count, 4)
        let up = shape?.lines[2] ?? []   // the second axis: straight up from the centre (0.5, 0.5)
        XCTAssertEqual(up[0].x, 0.5, accuracy: 1e-9); XCTAssertEqual(up[0].y, 0.5, accuracy: 1e-9)
        XCTAssertEqual(up[1].x, 0.5, accuracy: 1e-9)
        // length 0.6 x 0.2 = 0.12 of the width = 0.24 of the height at aspect 2, upward
        XCTAssertEqual(up[1].y, 0.5 - 0.24, accuracy: 1e-9)
    }

    func testBlinkDrawsClosedContoursAndPupilCircles() {
        let eye: [[Double]] = [[0, 0.5], [0.25, 0.8], [0.75, 0.8], [1, 0.5], [0.75, 0.2], [0.25, 0.2]]
        let landmarks = CameraHelperIPC.FaceLandmarks(box: [0.2, 0.2, 0.4, 0.4], yaw: 0, pitch: 0, roll: 0, confidence: 1, landmarksConfidence: 0.9,
                                                      faceCount: 1, leftEye: eye, rightEye: eye, leftPupil: [[0.5, 0.5]], rightPupil: nil)
        let shape = WireGeometry.blink(landmarks: landmarks, aspect: 16.0 / 9.0)
        XCTAssertEqual(shape?.lines.count, 2)
        XCTAssertEqual(shape?.lines[0].count, 7, "six contour points and the closing point")
        XCTAssertEqual(shape?.lines[0].first, shape?.lines[0].last)
        XCTAssertEqual(shape?.circles.count, 2)
        // Set camera-dots: the pupil is a dot of the shared size
        XCTAssertEqual(shape?.circles[0].radius ?? 0, WireGeometry.dotRadius, accuracy: 1e-9)
        // left pupil at eye (0.5, 0.5) -> picture (0.4, 0.4) -> unit (0.4, 0.6); the right eye has none, so its centre is used
        XCTAssertEqual(shape?.circles[0].center.x ?? 0, 0.4, accuracy: 1e-9)
        XCTAssertEqual(shape?.circles[0].center.y ?? 0, 0.6, accuracy: 1e-9)
    }

    func testLowLandmarkConfidenceDrawsNothing() {
        let eye: [[Double]] = [[0, 0.5], [0.5, 0.8], [1, 0.5], [0.5, 0.2]]
        let landmarks = CameraHelperIPC.FaceLandmarks(box: [0.2, 0.2, 0.4, 0.4], confidence: 1, landmarksConfidence: 0.2, faceCount: 1,
            leftEye: [[0.3900, 0.6000], [0.3450, 0.6303], [0.2550, 0.6303], [0.2100, 0.6000], [0.2550, 0.5697], [0.3450, 0.5697]],
        XCTAssertNil(WireGeometry.blink(landmarks: landmarks, aspect: 1))
    }

    func testFitCentresTheCameraAspectInsideTheRectangle() {
        let wide = WireGeometry.fit(aspect: 1, in: CGRect(x: 0, y: 0, width: 200, height: 100))
        XCTAssertEqual(wide, CGRect(x: 50, y: 0, width: 100, height: 100))
        let tall = WireGeometry.fit(aspect: 2, in: CGRect(x: 10, y: 10, width: 100, height: 100))
        XCTAssertEqual(tall, CGRect(x: 10, y: 35, width: 100, height: 50))
        let same = CGRect(x: 0, y: 0, width: 160, height: 90)
        XCTAssertEqual(WireGeometry.fit(aspect: 16.0 / 9.0, in: same), same, "the camera in the player fills the picture rectangle")
    }

    func testMirrorFlipsXOnlyAndTopOfPictureIsTopOfView() {
        let rect = CGRect(x: 0, y: 0, width: 100, height: 50)
        let plain = WireGeometry.viewPoint(CGPoint(x: 0.2, y: 0.1), in: rect, mirrored: false)
        let mirror = WireGeometry.viewPoint(CGPoint(x: 0.2, y: 0.1), in: rect, mirrored: true)
        XCTAssertEqual(plain.x, 20, accuracy: 1e-9)
        XCTAssertEqual(mirror.x, 80, accuracy: 1e-9)
        XCTAssertEqual(plain.y, 45, accuracy: 1e-9, "unit y 0.1 is near the top; a bottom-left view has the top at maxY")
        XCTAssertEqual(mirror.y, plain.y, accuracy: 1e-9)
    }

    func testPathHoldsEveryLineAndCircle() {
        var shape = WireShape()
        shape.lines = [[CGPoint(x: 0, y: 0), CGPoint(x: 1, y: 1)]]
        shape.circles = [WireCircle(center: CGPoint(x: 0.5, y: 0.5), radius: 0.1)]
        shape.aspect = 2
        let path = WireGeometry.path(shape, in: CGRect(x: 0, y: 0, width: 200, height: 100), mirrored: false)
        XCTAssertFalse(path.isEmpty)
        let box = path.boundingBoxOfPath
        XCTAssertEqual(box.minX, 0, accuracy: 1e-6); XCTAssertEqual(box.maxX, 200, accuracy: 1e-6)
        XCTAssertEqual(box.minY, 0, accuracy: 1e-6); XCTAssertEqual(box.maxY, 100, accuracy: 1e-6)
    }

    // Owner 2026-12-06 20:37 point 11: pose roles and colours.
    func testPoseLinesCarryBoxThenXYZRoles() throws {
        let shape = try XCTUnwrap(WireGeometry.head(box: [0.3, 0.3, 0.2, 0.2], yaw: 0.1, pitch: 0.1, roll: 0.0, aspect: 16.0 / 9.0))
        XCTAssertEqual(shape.lines.count, 4)
        XCTAssertEqual(shape.lineRoles, [0, 1, 2, 3])
        XCTAssertEqual(shape.filtered(role: 2).lines.count, 1)
        let noPose = try XCTUnwrap(WireGeometry.head(box: [0.3, 0.3, 0.2, 0.2], yaw: nil, pitch: nil, roll: nil, aspect: 2))
        XCTAssertEqual(noPose.filtered(role: 0).lines.count, 1)
        XCTAssertEqual(noPose.filtered(role: 1).lines.count, 0)
    }

    func testMergeKeepsRolesAcrossPeople() throws {
        let a = try XCTUnwrap(WireGeometry.head(box: [0.1, 0.1, 0.2, 0.2], yaw: 0, pitch: 0, roll: 0, aspect: 2))
        let b = try XCTUnwrap(WireGeometry.head(box: [0.6, 0.1, 0.2, 0.2], yaw: nil, pitch: nil, roll: nil, aspect: 2))
        let m = WireSmoothing.merge([a, b])
        XCTAssertEqual(m.lines.count, 5)
        XCTAssertEqual(m.lineRoles, [0, 1, 2, 3, 0])
    }

    func testPoseAxesUseTheSpineTrafficColours() {
        XCTAssertEqual(WirePoseRole.x.color, SpineTrafficColors.quit)
        XCTAssertEqual(WirePoseRole.y.color, SpineTrafficColors.minimize)
        XCTAssertEqual(WirePoseRole.z.color, SpineTrafficColors.fullscreen)
        XCTAssertEqual(WirePoseRole.box.color, SpineTrafficColors.poseGrey)
        XCTAssertLessThan(SpineTrafficColors.poseGrey.whiteComponent, 0.5, "owner 2026-12-06 21:30: dark grey")
    }

    func testCoverFillsTheRectAndFitStaysInside() {
        let rect = CGRect(x: 0, y: 0, width: 498, height: 487)
        let cov = WireGeometry.cover(aspect: 16.0 / 9.0, in: rect)
        XCTAssertEqual(cov.height, rect.height, accuracy: 1e-9)
        XCTAssertEqual(cov.width / cov.height, 16.0 / 9.0, accuracy: 1e-9)
        XCTAssertTrue(cov.contains(rect))
        let fit = WireGeometry.fit(aspect: 16.0 / 9.0, in: rect)
        XCTAssertEqual(fit.width, rect.width, accuracy: 1e-9)
        XCTAssertLessThan(fit.height, rect.height)
        let wide = CGRect(x: 0, y: 0, width: 1000, height: 300)
        XCTAssertTrue(WireGeometry.cover(aspect: 1, in: wide).contains(wide))
    }

    // 1ns-201: the tracked crop-fit window drives cover and viewPoint (exact halves and quarters).
    func testCropWindowCoverFollowsTheTrackedCrop() {
        let rect = CGRect(x: 0, y: 0, width: 1000, height: 500)
        let centre = WireGeometry.cover(aspect: 2, in: rect)
        // A centred full-size window reproduces today's rect bit for bit.
        let full = WireGeometry.CropWindow(targetX: 0.5, targetY: 0.5,
                                           width: rect.width / centre.width, height: rect.height / centre.height)
        XCTAssertEqual(WireGeometry.cover(aspect: 2, in: rect, window: full), centre)
        // A window shifted right and down moves the wireframe by the same fraction.
        let wB = WireGeometry.CropWindow(targetX: 0.75, targetY: 0.75, width: 0.5, height: 0.5)
        let still = WireGeometry.cover(aspect: 2, in: rect, window: WireGeometry.CropWindow(targetX: 0.5, targetY: 0.5, width: 0.5, height: 0.5))
        let shifted = WireGeometry.cover(aspect: 2, in: rect, window: wB)
        XCTAssertEqual(shifted.minX - still.minX, -0.25 * still.width, accuracy: 1e-9)
        XCTAssertEqual(shifted.minY - still.minY, 0.25 * still.height, accuracy: 1e-9)
        // The point the viewer sees at the centre of the screen maps to the centre, not to the crop origin.
        XCTAssertEqual(WireGeometry.viewPoint(CGPoint(x: 0.75, y: 0.75), aspect: 2, in: rect, window: wB, mirrored: false),
                       CGPoint(x: rect.midX, y: rect.midY))
        // A mirrored shifted window still maps correctly: the window is what the viewer sees, so the
        // mirrored view shows the mirrored picture region and (1 - targetX, targetY) lands on the centre.
        let mirrored = WireGeometry.viewPoint(CGPoint(x: 0.25, y: 0.75), aspect: 2, in: rect, window: wB, mirrored: true)
        XCTAssertEqual(mirrored.x, rect.midX, accuracy: 1e-9)
        XCTAssertEqual(mirrored.y, rect.midY, accuracy: 1e-9)
    }

    // Owner 2026-12-06 point 1: the fixed-table mesh. Synthetic fixture in Vision's layout (see fixtureFace). Written, not compiled.
    /// Synthetic face in Vision's layout (counts: contour 17, brows 6, eyes 6, nose 8, crest 6, outer lips 14, inner lips 6), box-relative, y up.
    private func fixtureFace() -> CameraHelperIPC.FaceLandmarks {
        CameraHelperIPC.FaceLandmarks(
            box: [0, 0, 1, 1], confidence: 1, landmarksConfidence: 1, faceCount: 1,
            leftEye: [[0.3900, 0.6000], [0.3450, 0.6303], [0.2550, 0.6303], [0.2100, 0.6000], [0.2550, 0.5697], [0.3450, 0.5697]],
            rightEye: [[0.7900, 0.6000], [0.7450, 0.6303], [0.6550, 0.6303], [0.6100, 0.6000], [0.6550, 0.5697], [0.7450, 0.5697]],
            faceContour: [[0.0300, 0.5500], [0.0390, 0.4481], [0.0658, 0.3500], [0.1092, 0.2597], [0.1677, 0.1805], [0.2389, 0.1156], [0.3201, 0.0673], [0.4083, 0.0375], [0.5000, 0.0275], [0.5917, 0.0375], [0.6799, 0.0673], [0.7611, 0.1156], [0.8323, 0.1805], [0.8908, 0.2597], [0.9342, 0.3500], [0.9610, 0.4481], [0.9700, 0.5500]],
            leftEyebrow: [[0.1800, 0.7000], [0.2200, 0.7294], [0.2600, 0.7476], [0.3000, 0.7476], [0.3400, 0.7294], [0.3800, 0.7000]],
            rightEyebrow: [[0.6200, 0.7000], [0.6600, 0.7294], [0.7000, 0.7476], [0.7400, 0.7476], [0.7800, 0.7294], [0.8200, 0.7000]],
            nose: [[0.4342, 0.3629], [0.4427, 0.3513], [0.4598, 0.3390], [0.4819, 0.3317], [0.5181, 0.3317], [0.5402, 0.3390], [0.5573, 0.3513], [0.5658, 0.3629]],
            noseCrest: [[0.5000, 0.6200], [0.5100, 0.5800], [0.5000, 0.5400], [0.5100, 0.5000], [0.5000, 0.4600], [0.5100, 0.4200]],
            outerLips: [[0.6500, 0.2200], [0.6351, 0.2439], [0.5935, 0.2630], [0.5334, 0.2736], [0.4666, 0.2736], [0.4065, 0.2630], [0.3649, 0.2439], [0.3500, 0.2200], [0.3649, 0.1961], [0.4065, 0.1770], [0.4666, 0.1664], [0.5334, 0.1664], [0.5935, 0.1770], [0.6351, 0.1961]],
            innerLips: [[0.4200, 0.2373], [0.5000, 0.2400], [0.5800, 0.2373], [0.5800, 0.2027], [0.5000, 0.2000], [0.4200, 0.2027]])
    }

    func testMeshRolesAreFoundOnTheVisionLayout() throws {
        let roles = try XCTUnwrap(WireGeometry.meshRoles(landmarks: fixtureFace()))
        XCTAssertEqual(roles.count, 42, "7 contour + 8 brow + 3 nose + 8 eye + 2+8 outer lips + 6 inner lips - see the table")
        for (a, b) in WireGeometry.meshEdgeNames {
            XCTAssertNotNil(roles[a], "every table name is a found role: \(a)")
            XCTAssertNotNil(roles[b], "every table name is a found role: \(b)")
        }
    }

    func testMeshIsTheFixedTableAndSymmetric() throws {
        let shape = try XCTUnwrap(WireGeometry.mesh(landmarks: fixtureFace(), aspect: 16.0 / 9.0))
        XCTAssertEqual(shape.lines.count, WireGeometry.meshEdgeNames.count)
        let roles = try XCTUnwrap(WireGeometry.meshRoles(landmarks: fixtureFace()))
        func mirror(_ n: String) -> String {
            if n.hasPrefix("LB") { return "RB\(3 - Int(n.dropFirst(2))!)" }   // outer end mirrors outer end
            if n.hasPrefix("RB") { return "LB\(3 - Int(n.dropFirst(2))!)" }
            if n.hasPrefix("LE") || n.hasPrefix("RE") {
                let other = n.hasPrefix("LE") ? "R" : "L", part = n.dropFirst(2)
                return other + "E" + (part == "l" ? "r" : part == "r" ? "l" : String(part))   // outer corner mirrors outer corner
            }
            switch n { case "NL": return "NR"; case "NR": return "NL"; case "CL": return "CR"; case "CR": return "CL"; case "IL": return "IR"; case "IR": return "IL"; default: break }
            if n.hasPrefix("C"), let k = Int(n.dropFirst()) { return "C\(6 - k)" }
            if n.hasPrefix("OU") || n.hasPrefix("OD") { return String(n.prefix(2)) + "\(3 - Int(n.dropFirst(2))!)" }
            if n.hasPrefix("IU") || n.hasPrefix("ID") { return String(n.prefix(2)) + "\(1 - Int(n.dropFirst(2))!)" }
            return n
        }
        let table = Set(WireGeometry.meshEdgeNames.map { [$0.0, $0.1].sorted().joined(separator: "|") })
        for (a, b) in WireGeometry.meshEdgeNames {
            XCTAssertTrue(table.contains([mirror(a), mirror(b)].sorted().joined(separator: "|")), "the table is mirror symmetric: \(a)-\(b)")
        }
        XCTAssertNotNil(roles["NT"])
    }

    func testMeshNeverTiesUpperLipToLowerLipOrTheNoseToTheMouth() {
        func upper(_ n: String) -> Bool { n.hasPrefix("OU") || n.hasPrefix("IU") }
        func lower(_ n: String) -> Bool { n.hasPrefix("OD") || n.hasPrefix("ID") }
        for (a, b) in WireGeometry.meshEdgeNames {
            XCTAssertFalse((upper(a) && lower(b)) || (lower(a) && upper(b)), "no edge across the mouth opening: \(a)-\(b)")
            let nose = ["NL", "NR", "NT"], mouth: (String) -> Bool = { $0.hasPrefix("O") || $0.hasPrefix("I") && $0 != "IL" || $0 == "IL" || $0 == "IR" || $0 == "CL" || $0 == "CR" }
            XCTAssertFalse((nose.contains(a) && mouth(b)) || (nose.contains(b) && mouth(a)), "no nose-to-mouth tie: \(a)-\(b)")
        }
    }

    func testMeshLipLinesCarryTheSameNumberOfPoints() throws {
        let roles = try XCTUnwrap(WireGeometry.meshRoles(landmarks: fixtureFace()))
        XCTAssertEqual(roles.keys.filter { $0.hasPrefix("OU") }.count, roles.keys.filter { $0.hasPrefix("OD") }.count)
        XCTAssertEqual(roles.keys.filter { $0.hasPrefix("IU") }.count, roles.keys.filter { $0.hasPrefix("ID") }.count)
    }

    /// Owner 2026-12-08 03:25 tour item 3: one simple mesh (the xyz clock's style) - the fixed edge table is THE mesh;
    /// the Delaunay path is deleted. Fix-round review 2026-12-08: 69 -> 49 edges - the 20 that re-drew the head's brow
    /// chain and lip ring or the blink layer's eye diamonds are gone (tour item 1: layers never share a segment).
    func testSingleMeshIsTheFixedTableAndLogLineNamesTheRoles() throws {
        let single = try XCTUnwrap(WireGeometry.mesh(landmarks: fixtureFace(), aspect: 16.0 / 9.0))
        XCTAssertEqual(single.lines.count, WireGeometry.meshEdgeNames.count, "the fixed edge table, every role found on the fixture")
        let line = WireGeometry.meshRolesLine(fixtureFace())
        XCTAssertTrue(line.hasPrefix("[wire] mesh roles ok=true roles=42 missing=-"), line)
        var face = fixtureFace(); face.outerLips = nil
        XCTAssertTrue(WireGeometry.meshRolesLine(face).contains("ok=false"))
    }

    /// The frame from the owner's run 2026-12-06 22:18 (gor_direct.log line 251, rounded) that returned no roles before: outer point 13
    /// sits left of corner 0, so the x extremes are not the corners. Vision's own layout (corner, 6 upper, corner, 6 lower; inner 3 + 3).
    func testMeshRolesSurviveTheRealLipFrameThatFailedOnTheDevice() throws {
        var face = fixtureFace()
        face.outerLips = [[0.36, 0.29], [0.41, 0.31], [0.46, 0.32], [0.50, 0.31], [0.54, 0.32], [0.58, 0.30], [0.62, 0.28], [0.65, 0.25], [0.61, 0.21], [0.55, 0.19], [0.49, 0.19], [0.43, 0.19], [0.36, 0.22], [0.31, 0.26]]
        face.innerLips = [[0.42, 0.28], [0.49, 0.28], [0.56, 0.28], [0.56, 0.24], [0.49, 0.24], [0.42, 0.24]]
        let roles = try XCTUnwrap(WireGeometry.meshRoles(landmarks: face))
        XCTAssertEqual(roles.count, 42)
        XCTAssertLessThan(try XCTUnwrap(roles["CL"]).x, try XCTUnwrap(roles["CR"]).x)
        for k in 0..<4 { XCTAssertLessThan(try XCTUnwrap(roles["OU\(k)"]).y, try XCTUnwrap(roles["OD\(k)"]).y, "upper lip is above the lower lip (unit y grows downward)") }
        XCTAssertLessThan(try XCTUnwrap(roles["IU0"]).y, try XCTUnwrap(roles["ID0"]).y)
    }

    func testMeshIsNotDrawnWhenARegionIsMissing() {
        var face = fixtureFace()
        face.outerLips = nil
        XCTAssertNil(WireGeometry.mesh(landmarks: face, aspect: 2))
    }

    func testTheEmptyShapeIsEmpty() {
        XCTAssertTrue(WireShape().isEmpty)
        XCTAssertFalse(WireShape(lines: [[.zero, .zero]]).isEmpty)
    }

    // Set camera-weight
    func testRestWeightIsTheBaseDotScale() {
        XCTAssertEqual(WireWeight.weight(blend: 0), WireWeight.rest, accuracy: 1e-9)
        XCTAssertEqual(Double(WireWeight.dotScale(weight: WireWeight.rest)), 1.0, accuracy: 1e-9)
    }

    func testWeightRunsFromRestToFullAndClamps() {
        XCTAssertEqual(WireWeight.weight(blend: 1), 1, accuracy: 1e-9)
        XCTAssertEqual(WireWeight.weight(blend: 7), 1, accuracy: 1e-9)
        XCTAssertEqual(WireWeight.weight(blend: -3), WireWeight.rest, accuracy: 1e-9)
        XCTAssertEqual(Double(WireWeight.dotScale(weight: 1)), WireWeight.maxDot, accuracy: 1e-9)
        XCTAssertGreaterThan(WireWeight.dotScale(weight: 0.9), WireWeight.dotScale(weight: 0.3))
    }

    func testQuantizingBoundsTheRebuilds() {
        XCTAssertEqual(WireWeight.quantized(0.2), 10.0 / 48.0, accuracy: 1e-9)
        XCTAssertEqual(WireWeight.quantized(0.2001), WireWeight.quantized(0.2), accuracy: 1e-9)
    }

    func testMouseProximityIsOneOnTheShapesAndZeroAtTheReach() {
        let rect = CGRect(x: 100, y: 100, width: 200, height: 100)
        XCTAssertEqual(WireWeight.distance(from: CGPoint(x: 150, y: 150), to: rect), 0, accuracy: 1e-9)
        XCTAssertEqual(WireWeight.distance(from: CGPoint(x: 400, y: 150), to: rect), 100, accuracy: 1e-9)
        XCTAssertEqual(WireWeight.proximity(distance: 0), 1, accuracy: 1e-9)
        XCTAssertEqual(WireWeight.proximity(distance: WireWeight.reach), 0, accuracy: 1e-9)
        XCTAssertEqual(WireWeight.proximity(distance: WireWeight.reach * 5), 0, accuracy: 1e-9)
    }

    func testDotScaleGrowsTheCirclesOfThePath() {
        let shape = WireShape(lines: [], circles: [WireCircle(center: CGPoint(x: 0.5, y: 0.5), radius: 0.1)], aspect: 2)
        let rect = CGRect(x: 0, y: 0, width: 200, height: 100)
        let small = WireGeometry.path(shape, in: rect, mirrored: false, radiusScale: 1).boundingBoxOfPath.width
        let large = WireGeometry.path(shape, in: rect, mirrored: false, radiusScale: 2).boundingBoxOfPath.width
        XCTAssertEqual(large, small * 2, accuracy: 1e-6)
    }

    // Set camera-face
    private func faceLandmarks() -> CameraHelperIPC.FaceLandmarks {
        var l = CameraHelperIPC.FaceLandmarks(box: [0.2, 0.1, 0.4, 0.6], confidence: 1, landmarksConfidence: 0.9, faceCount: 1)
        l.faceContour = (0..<17).map { [Double($0) / 16.0, 0.1 + 0.02 * Double($0)] }
        l.leftEye = (0..<6).map { [0.2 + 0.02 * Double($0), 0.6] }
        l.leftPupil = [[0.25, 0.6]]
        l.noseCrest = (0..<6).map { [0.5, 0.3 + 0.05 * Double($0)] }
        l.outerLips = (0..<14).map { [0.3 + 0.01 * Double($0), 0.2] }
        return l
    }

    /// Owner 2026-12-08 03:25 tour item 1: the eyes and the pupil left the head layer (they are the blink layer's) -
    /// before, head and blink drew the same eye contour on the same frame.
    func testFaceDrawsEveryPointAsADotAndKeepsTheRegionCounts() {
        let shape = WireGeometry.face(landmarks: faceLandmarks(), aspect: 16.0 / 9.0)
        XCTAssertEqual(shape?.circles.count, 17 + 6 + 14)
        XCTAssertEqual(shape?.lines.count, 3)
    }

    func testFaceClosedRegionsCloseAndOpenOnesDoNot() {
        let shape = WireGeometry.face(landmarks: faceLandmarks(), aspect: 1)
        let counts = shape?.lines.map { $0.count } ?? []
        XCTAssertEqual(counts, [17, 6, 15])
    }

    /// Set camera-wire-overlap: head and blink share no segment on the same landmarks; the audit still catches a forced duplicate.
    func testHeadAndBlinkShareNoSegmentAndTheAuditCatchesADuplicate() throws {
        let head = try XCTUnwrap(WireGeometry.face(landmarks: faceLandmarks(), aspect: 16.0 / 9.0))
        let blink = try XCTUnwrap(WireGeometry.blink(landmarks: faceLandmarks(), aspect: 16.0 / 9.0))
        XCTAssertEqual(WireOverlap.sharedSegments(head, blink), 0, "the eye contour is the blink layer's only")
        var dup = WireShape(); dup.aspect = 16.0 / 9.0
        dup.lines = [[CGPoint(x: 0.1, y: 0.1), CGPoint(x: 0.2, y: 0.1), CGPoint(x: 0.2, y: 0.2)]]
        var same = WireShape(); same.aspect = 16.0 / 9.0
        same.lines = [[CGPoint(x: 0.2, y: 0.2), CGPoint(x: 0.2, y: 0.1), CGPoint(x: 0.1, y: 0.1)]]   // reversed: same segments
        XCTAssertEqual(WireOverlap.sharedSegments(dup, same), 2, "direction-normalized keys match")
        var other = WireShape(); other.aspect = 16.0 / 9.0
        other.lines = [[CGPoint(x: 0.5, y: 0.5), CGPoint(x: 0.6, y: 0.5)]]
        XCTAssertEqual(WireOverlap.sharedSegments(dup, other), 0)
    }

    /// Set camera-wire-overlap, fix-round review 2026-12-08: the mesh's 49-edge table shares no segment with the head,
    /// the blink layer or the pose layer on the fixture face, and the pose box+axes share nothing with the head.
    func testMeshBlinkPoseShareNoSegmentWithHeadOnTheFixture() throws {
        let face = fixtureFace()
        let head = try XCTUnwrap(WireGeometry.face(landmarks: face, aspect: 16.0 / 9.0))
        let blink = try XCTUnwrap(WireGeometry.blink(landmarks: face, aspect: 16.0 / 9.0))
        let mesh = try XCTUnwrap(WireGeometry.mesh(landmarks: face, aspect: 16.0 / 9.0))
        let pose = try XCTUnwrap(WireGeometry.head(box: face.box, yaw: 0.3, pitch: 0.2, roll: 0.1, aspect: 16.0 / 9.0))
        XCTAssertEqual(WireOverlap.sharedSegments(mesh, head), 0, "mesh chords never re-draw the head's outlines")
        XCTAssertEqual(WireOverlap.sharedSegments(mesh, blink), 0, "the eyes are the blink layer's")
        XCTAssertEqual(WireOverlap.sharedSegments(mesh, pose), 0)
        XCTAssertEqual(WireOverlap.sharedSegments(pose, head), 0, "the pose box and axes are their own geometry")
        XCTAssertEqual(WireOverlap.sharedSegments(head, blink), 0)
    }

    /// 2026-12-08 fix-round: the plausibility gate keeps a normal face and drops the documented impossible frame
    /// (the 17:48 session's lips fully above the nose). The gate's condition was inverted since 1f86d6093 (12-07 18:08):
    /// it dropped every normal face, so the mesh has produced no roles since. Fixed the same round.
    func testMeshPlausibilityGateDropsOnlyTheInvertedFace() {
        XCTAssertNotNil(WireGeometry.meshRoles(landmarks: fixtureFace()), "a normal face keeps its roles")
        var inverted = fixtureFace()
        inverted.nose = [[0.46, 0.32], [0.54, 0.34]]
        inverted.outerLips = (0..<14).map { [0.40 + 0.20 * Double($0) / 13.0, 0.60] }
        XCTAssertNil(WireGeometry.meshRoles(landmarks: inverted), "lips fully above the nose: the 17:48 impossible frame is dropped")
    }

    func testFaceIsNilBelowTheConfidenceOrWithoutAnyRegion() {
        var low = faceLandmarks()
        low.landmarksConfidence = 0.1
        XCTAssertNil(WireGeometry.face(landmarks: low, aspect: 1))
        let empty = CameraHelperIPC.FaceLandmarks(box: [0, 0, 1, 1], confidence: 1, landmarksConfidence: 1, faceCount: 1)
        XCTAssertNil(WireGeometry.face(landmarks: empty, aspect: 1))
    }

    // Set camera-tint
    func testTintShadowIsTheOppositeTone() {
        XCTAssertTrue(WireTint.isLightStroke(brightness: 0.97))
        XCTAssertFalse(WireTint.isLightStroke(brightness: 0))
        XCTAssertEqual(WireTint.shadowBrightness(strokeBrightness: 0.97), 0)
        XCTAssertEqual(WireTint.shadowBrightness(strokeBrightness: 0), 1)
    }

    func testFaceCountsLineNamesEveryRegionAndSumsThem() {
        var l = CameraHelperIPC.FaceLandmarks(box: [0, 0, 1, 1], confidence: 1, landmarksConfidence: 0.8, faceCount: 1)
        l.faceContour = (0..<17).map { [Double($0), 0] }
        l.leftPupil = [[0.5, 0.5]]
        let line = WireGeometry.faceCountsLine(l)
        XCTAssertTrue(line.contains("faceContour=17"))
        XCTAssertTrue(line.contains("leftPupil=1"))
        XCTAssertTrue(line.contains("innerLips=0"))
        XCTAssertTrue(line.contains("sum=18"))
        XCTAssertTrue(line.contains("confidence=0.80"))
    }

    // Set camera-dots
    func testHandFaceAndPupilDotsShareOneSize() {
        XCTAssertEqual(WireGeometry.handJointRadius, WireGeometry.dotRadius)
        XCTAssertEqual(WireGeometry.faceDotRadius, WireGeometry.dotRadius)
        XCTAssertEqual(Double(WireGeometry.dotRadius), 0.0025, accuracy: 1e-12)
    }

    // Block dia-20261207-1545 WL-6: the line is 0.7 of the dot-ratio width and never under 1 point.
    func testLineIsSeventyPercentOfTheDotRatioWidthAndNeverUnderOnePoint() {
        for w in stride(from: 0.0, through: 1.0, by: 0.1) {
            for width in [320.0, 640.0, 1280.0, 3840.0] {
                let radius = WireWeight.dotRadius(base: WireGeometry.dotRadius * CGFloat(width), weight: w)
                let line = WireWeight.lineWidth(dotRadius: radius)
                let expected = max(WireWeight.minLinePt, 0.7 * 2 * radius / WireWeight.dotToLine)
                XCTAssertEqual(Double(line), Double(expected), accuracy: 1e-9)
                XCTAssertGreaterThanOrEqual(Double(line), 1.0)
            }
        }
    }

    func testDotNeverShrinksBelowTheFloor() {
        XCTAssertEqual(WireWeight.dotRadius(base: 0.1, weight: 0), WireWeight.minDotRadiusPt, accuracy: 1e-9)
        XCTAssertGreaterThan(WireWeight.dotRadius(base: 3.84, weight: 1), WireWeight.dotRadius(base: 3.84, weight: 0.2))
    }

    func testLinesAndDotsCanBeBuiltApart() {
        let shape = WireShape(lines: [[CGPoint(x: 0.1, y: 0.1), CGPoint(x: 0.9, y: 0.9)]], circles: [WireCircle(center: CGPoint(x: 0.5, y: 0.5), radius: 0.01)], aspect: 2)
        let rect = CGRect(x: 0, y: 0, width: 200, height: 100)
        let onlyLines = WireGeometry.path(shape, in: rect, mirrored: false, lines: true, dots: false)
        let onlyDots = WireGeometry.path(shape, in: rect, mirrored: false, lines: false, dots: true)
        XCTAssertEqual(onlyDots.boundingBoxOfPath.width, 4, accuracy: 1e-6)
        XCTAssertGreaterThan(onlyLines.boundingBoxOfPath.width, 100)
    }

    func testSmallPicturesKeepTheDotLargerThanTheLine() {
        let shape = WireShape(lines: [], circles: [WireCircle(center: CGPoint(x: 0.5, y: 0.5), radius: 0.003)], aspect: 2)
        let rect = CGRect(x: 0, y: 0, width: 100, height: 50)
        let width = WireGeometry.path(shape, in: rect, mirrored: false, minRadius: 3).boundingBoxOfPath.width
        XCTAssertEqual(width, 6, accuracy: 1e-6)
    }

    // Set camera-wire-menu
    func testFirstSetupHasEveryLayerOn() {
        XCTAssertEqual(WireSwitches.initial(stored: [nil, nil, nil, nil]), [true, true, true, true])
        XCTAssertEqual(WireSwitches.initial(stored: [false, nil, true, nil]), [false, true, true, true])
    }

    // Set camera-wire-pose: a triple stored before the pose layer existed opens the pose layer like the others.
    func testATripleStoredBeforePoseStillOpensPose() {
        XCTAssertEqual(WireSwitches.initial(stored: [nil, nil, nil]), [true, true, true, true])
        XCTAssertEqual(WireSwitches.initial(stored: [false, true, false]), [false, true, false, true])
    }

    func testLayerChoiceAndFillComeBackNextSession() {
        let suite = "gor.wireframe.checks"
        let d = UserDefaults(suiteName: suite)!
        d.removePersistentDomain(forName: suite)
        XCTAssertEqual(WireSwitches.load(d).flags, [true, true, true, true])
        XCTAssertTrue(WireSwitches.load(d).fill)
        WireSwitches.save(flags: [true, false, false, true], fill: false, d)
        let back = WireSwitches.load(d)
        XCTAssertEqual(back.flags, [true, false, false, true])
        XCTAssertFalse(back.fill)
        d.removePersistentDomain(forName: suite)
    }

    func testPoseChoiceComesBackNextSession() {
        let suite = "gor.wireframe.checks.pose"
        let d = UserDefaults(suiteName: suite)!
        d.removePersistentDomain(forName: suite)
        WireSwitches.save(flags: [true, true, true, false], fill: true, d)
        XCTAssertEqual(WireSwitches.load(d).flags, [true, true, true, false])
        d.removePersistentDomain(forName: suite)
    }

    func testMasterToggleClosesTheOpenOnesAndBringsExactlyThemBack() {
        let off = WireSwitches.master(current: [true, false, true, false], kept: nil)
        XCTAssertEqual(off.next, [false, false, false, false])
        XCTAssertEqual(off.kept ?? [], [true, false, true, false])
        let on = WireSwitches.master(current: off.next, kept: off.kept)
        XCTAssertEqual(on.next, [true, false, true, false])
        XCTAssertNil(on.kept)
    }

    func testMasterToggleWithNothingKeptOpensEverything() {
        XCTAssertEqual(WireSwitches.master(current: [false, false, false, false], kept: nil).next, [true, true, true, true])
        XCTAssertEqual(WireSwitches.master(current: [false, false, false, false], kept: [false, false, false, false]).next, [true, true, true, true])
    }

    func testShowAllOpensEveryLayer() {
        XCTAssertEqual(WireSwitches.showAll(), [true, true, true, true])
    }

    // Set camera-wire-smooth
    private func dotShape(x: CGFloat, y: CGFloat) -> WireShape {
        WireShape(lines: [], circles: [WireCircle(center: CGPoint(x: x, y: y), radius: 0.01)], aspect: 2)
    }

    func testAMatchedPersonIsSmoothedHalfWay() {
        let old = [WireSmoothing.Tracked(shape: dotShape(x: 0.4, y: 0.5), seen: 1)]
        let out = WireSmoothing.step(old: old, new: [dotShape(x: 0.5, y: 0.5)], now: 1.1)
        XCTAssertEqual(out.count, 1)
        XCTAssertEqual(out[0].shape.circles[0].center.x, 0.45, accuracy: 1e-9)
        XCTAssertEqual(out[0].seen, 1.1)
    }

    func testAConstantMeasurementConverges() {
        var tracks = [WireSmoothing.Tracked(shape: dotShape(x: 0.1, y: 0.5), seen: 0)]
        for i in 1...10 { tracks = WireSmoothing.step(old: tracks, new: [dotShape(x: 0.5, y: 0.5)], now: Double(i) * 0.1) }
        XCTAssertEqual(tracks[0].shape.circles[0].center.x, 0.5, accuracy: 0.001)
    }

    func testNoiseAroundAConstantStaysNearIt() {
        var tracks = [WireSmoothing.Tracked(shape: dotShape(x: 0.5, y: 0.5), seen: 0)]
        for i in 0..<20 {
            let noise: CGFloat = i % 2 == 0 ? 0.01 : -0.01
            tracks = WireSmoothing.step(old: tracks, new: [dotShape(x: 0.5 + noise, y: 0.5)], now: Double(i + 1) * 0.1)
        }
        XCTAssertEqual(tracks[0].shape.circles[0].center.x, 0.5, accuracy: 0.005, "the EMA holds the jitter far below the raw 0.01")
    }

    func testATopologyChangeTakesTheNewShapeAsItIs() {
        var two = dotShape(x: 0.4, y: 0.5)
        two.circles.append(WireCircle(center: CGPoint(x: 0.41, y: 0.5), radius: 0.01))
        let out = WireSmoothing.step(old: [WireSmoothing.Tracked(shape: dotShape(x: 0.4, y: 0.5), seen: 1)], new: [two], now: 1.1)
        XCTAssertEqual(out[0].shape.circles.count, 2)
        XCTAssertEqual(out[0].shape.circles[0].center.x, 0.4, accuracy: 1e-9, "not blended across a topology change")
    }

    func testAMissingPersonIsHeldBrieflyThenLeaves() {
        let old = [WireSmoothing.Tracked(shape: dotShape(x: 0.4, y: 0.5), seen: 1)]
        let held = WireSmoothing.step(old: old, new: [], now: 1 + WireSmoothing.holdSeconds / 2)
        XCTAssertEqual(held.count, 1, "a blink of the detector is not a person leaving")
        let gone = WireSmoothing.step(old: old, new: [], now: 1 + WireSmoothing.holdSeconds + 0.1)
        XCTAssertTrue(gone.isEmpty)
    }

    func testANewPersonIsDrawnAtOnce() {
        let out = WireSmoothing.step(old: [], new: [dotShape(x: 0.2, y: 0.5)], now: 1)
        XCTAssertEqual(out.count, 1)
        XCTAssertEqual(out[0].shape.circles[0].center.x, 0.2, accuracy: 1e-9)
    }

    func testTwoPeopleKeepTheirIdentitiesAcrossAFrame() {
        let old = [WireSmoothing.Tracked(shape: dotShape(x: 0.2, y: 0.5), seen: 1),
                   WireSmoothing.Tracked(shape: dotShape(x: 0.8, y: 0.5), seen: 1)]
        // The detector returns them in the other order; the association pairs by the nearest centroid.
        let out = WireSmoothing.step(old: old, new: [dotShape(x: 0.82, y: 0.5), dotShape(x: 0.18, y: 0.5)], now: 1.1)
        XCTAssertEqual(out.count, 2)
        let xs = out.map { $0.shape.circles[0].center.x }.sorted()
        XCTAssertEqual(xs[0], 0.19, accuracy: 1e-9)
        XCTAssertEqual(xs[1], 0.81, accuracy: 1e-9)
    }

    func testAFarShapeIsANewPersonNotAMatch() {
        let old = [WireSmoothing.Tracked(shape: dotShape(x: 0.1, y: 0.5), seen: 1)]
        let out = WireSmoothing.step(old: old, new: [dotShape(x: 0.1 + WireSmoothing.associateMaxDistance + 0.05, y: 0.5)], now: 1.1)
        XCTAssertEqual(out.count, 2, "the old person is held, the far shape is someone else")
    }

    func testMergeConcatenatesThePeople() {
        let merged = WireSmoothing.merge([dotShape(x: 0.2, y: 0.5), dotShape(x: 0.8, y: 0.5)])
        XCTAssertEqual(merged.circles.count, 2)
        XCTAssertEqual(merged.aspect, 2)
    }

    // Set camera-wire-multi
    func testTheFaceCapHolds() {
        let rect = CameraHelperIPC.FaceRect(box: [0.1, 0.1, 0.2, 0.2], confidence: 1, faceCount: 6)
        XCTAssertEqual(WireMulti.faces(rect, extra: Array(repeating: rect, count: 5)).count, WireMulti.maxFaces)
        XCTAssertEqual(WireMulti.faces(nil, extra: nil).count, 0)
        XCTAssertEqual(WireMulti.faces(rect, extra: nil).count, 1)
    }

    func testTheHandCapHolds() {
        let hand = CameraHelperIPC.HandPose(joints: [], confidence: 1, handCount: 6)
        var frame = CameraHelperIPC.Frame(generation: 1, window: 0, now: 0, pts: 0, age: 0, pixelWidth: 640, pixelHeight: 480,
                                          ambientOnly: false, settled: true, consecutiveSettled: 1, seenFirstSettled: true,
                                          ambientSettled: true, processed: true, visionFailed: false, visionMS: 0, exposureChanging: -1)
        frame.hand = hand
        frame.extraHands = Array(repeating: hand, count: 5)
        XCTAssertEqual(WireMulti.hands(of: frame).count, WireMulti.maxHands)
        frame.extraHands = nil
        XCTAssertEqual(WireMulti.hands(of: frame).count, 1)
    }

    // Set camera-wire-3d
    func testThe2DLayoutDrawsIntoTheDisplayRect() {
        let display = CGRect(x: 0, y: 0, width: 1000, height: 500)
        XCTAssertEqual(WireEyeLayout.rects(display: display, chrome: display, eyeShift: 0, replicating: false, filmFrame: false), [display])
    }

    func testTheSBSLayoutDrawsIntoBothEyeBands() {
        let display = CGRect(x: 0, y: 0, width: 1000, height: 500)
        let left = CGRect(x: 0, y: 0, width: 480, height: 500)
        let rects = WireEyeLayout.rects(display: display, chrome: left, eyeShift: 520, replicating: true, filmFrame: false)
        XCTAssertEqual(rects, [left, left.offsetBy(dx: 520, dy: 0)])
    }

    func testAZeroShiftOrAFilmFrameDrawsOnce() {
        let display = CGRect(x: 0, y: 0, width: 1000, height: 500)
        let film = CGRect(x: 100, y: 50, width: 800, height: 400)
        XCTAssertEqual(WireEyeLayout.rects(display: display, chrome: film, eyeShift: 0, replicating: true, filmFrame: true), [film])
        XCTAssertEqual(WireEyeLayout.rects(display: display, chrome: film, eyeShift: 0, replicating: false, filmFrame: true), [film])
    }

    func testThePathDrawsTheShapeIntoEveryRect() {
        let left = CGRect(x: 0, y: 0, width: 100, height: 50)
        let path = WireGeometry.path(dotShape(x: 0.5, y: 0.5), in: [left, left.offsetBy(dx: 200, dy: 0)], mirrored: false)
        let box = path.boundingBoxOfPath
        XCTAssertLessThan(box.minX, 100)
        XCTAssertGreaterThan(box.maxX, 250)
    }
}

// MARK: - Set camera-wire-anywhere / camera-wire-gestures (owner 2026-12-06 13:43, items 1 and 2)

extension CameraWireframeChecks {
    /// Item 1: a stored layer choice opens the camera even with an empty player; a fresh install's unstored
    /// all-on display alone never does; no layer on never does.
    func testTheConsumerRuleNeedsAStoredChoiceWhenNoPictureExists() {
        XCTAssertTrue(WireSwitches.consumerWanted(any: true, pictureExists: true, storedChoice: false))
        XCTAssertTrue(WireSwitches.consumerWanted(any: true, pictureExists: true, storedChoice: true))
        XCTAssertTrue(WireSwitches.consumerWanted(any: true, pictureExists: false, storedChoice: true),
                      "the owner's case: wireframe on, nothing loaded, a stored choice exists")
        XCTAssertFalse(WireSwitches.consumerWanted(any: true, pictureExists: false, storedChoice: false),
                       "a fresh install's all-on display never opens the camera by itself")
        XCTAssertFalse(WireSwitches.consumerWanted(any: false, pictureExists: true, storedChoice: true))
        XCTAssertFalse(WireSwitches.consumerWanted(any: false, pictureExists: false, storedChoice: true))
    }

    /// The load reports whether any layer key was ever stored; the fill key alone is not a layer choice.
    func testLoadReportsTheStoredChoice() {
        let suite = "CameraWireframeChecks.storedChoice"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        XCTAssertFalse(WireSwitches.load(defaults).storedChoice)
        defaults.set(true, forKey: WireSwitches.fillKey)
        XCTAssertFalse(WireSwitches.load(defaults).storedChoice, "the fill key is not a layer choice")
        defaults.set(false, forKey: WireSwitches.storeKeys[0])
        XCTAssertTrue(WireSwitches.load(defaults).storedChoice, "even a stored OFF is a choice")
        defaults.removePersistentDomain(forName: suite)
    }

    /// Item 2: camera mode + any layer on runs the gestures; the user's own stored preference wins again once
    /// the wireframe or the camera mode ends; a stored preference survives every combination.
    func testGestureAutoFollowsCameraModeAndLayers() {
        XCTAssertTrue(WireGestureAuto.desired(anyLayerOn: true, cameraLive: true, userPreferred: false),
                      "camera mode + wireframe on: gestures run without a stored preference")
        // dia-20261206-1830b C2: any layer on = gestures on in every player state.
        XCTAssertTrue(WireGestureAuto.desired(anyLayerOn: true, cameraLive: false, userPreferred: false),
                      "film or empty player + wireframe on: gestures run too")
        XCTAssertFalse(WireGestureAuto.desired(anyLayerOn: false, cameraLive: true, userPreferred: false))
        XCTAssertTrue(WireGestureAuto.desired(anyLayerOn: false, cameraLive: false, userPreferred: true),
                      "the user's own choice stands alone")
        XCTAssertTrue(WireGestureAuto.desired(anyLayerOn: true, cameraLive: false, userPreferred: true),
                      "the user's choice survives the auto state ending")
    }

    /// W3: the sidebar update is skipped only when time, duration and progress are all unchanged.
    func testPollGateSkipsOnlyIdenticalSidebarValues() {
        let a = PollApplyGate.SidebarKey(time: 0, duration: 0, progress: 0)
        XCTAssertTrue(PollApplyGate.sidebarNeeded(last: nil, now: a), "the first poll always applies")
        XCTAssertFalse(PollApplyGate.sidebarNeeded(last: a, now: a), "a live camera at time 0 skips")
        XCTAssertTrue(PollApplyGate.sidebarNeeded(last: a, now: PollApplyGate.SidebarKey(time: 0.1, duration: 0, progress: 0)))
        XCTAssertTrue(PollApplyGate.sidebarNeeded(last: a, now: PollApplyGate.SidebarKey(time: 0, duration: 90, progress: 0)))
        XCTAssertTrue(PollApplyGate.sidebarNeeded(last: a, now: PollApplyGate.SidebarKey(time: 0, duration: 0, progress: 0.5)))
    }

    /// W3: the [wire] rects line is logged on a change, never repeated.
    func testRectsLineLogsOnlyOnChange() {
        let d = CGRect(x: 0, y: 0, width: 1000, height: 600)
        let line = WireRectsLine.format(display: d, chrome: d, filmLayout: 0, filmInstances: 2, rects: [CGRect(x: 0, y: 0, width: 500, height: 600)], aspect: 16.0 / 9.0)
        XCTAssertTrue(line.hasPrefix("[wire] rects "))
        XCTAssertTrue(line.contains("instances=2") && line.contains("overlay=[0.0,0.0,500.0x600.0]"))
        XCTAssertNotNil(WireRectsLine.lineIfChanged(line))
        XCTAssertNil(WireRectsLine.lineIfChanged(line))
        let none = WireRectsLine.format(display: d, chrome: d, filmLayout: nil, filmInstances: nil, rects: [], aspect: 16.0 / 9.0)
        XCTAssertTrue(none.contains("layout=none") && none.contains("fitted=none"))
    }

    /// W3: the [3d-disk] line has a fixed shape and `-` for an absent source.
    func testDiskLineShape() {
        XCTAssertEqual(ThreeDDiskLine.format(freeGB: 1.42, swapUsedMB: 2048, swapTotalMB: 4096, depthCacheMB: 0, footprintMB: 140),
                       "[3d-disk] free_gb=1.42 swap_used_mb=2048 swap_total_mb=4096 depth_cache_mb=0.0 gor_footprint_mb=140")
        XCTAssertEqual(ThreeDDiskLine.format(freeGB: nil, swapUsedMB: nil, swapTotalMB: nil, depthCacheMB: nil, footprintMB: 140),
                       "[3d-disk] free_gb=- swap_used_mb=- swap_total_mb=- depth_cache_mb=- gor_footprint_mb=140")
    }

    // dia-20261206-1830b C5: no wire path rebuild under 0.5 pt (pure rule). Written, not compiled.
    func testRectsDeltaUnderHalfPointIsNegligibleAndAtHalfIsNot() {
        let a = [CGRect(x: 10, y: 20, width: 100, height: 50)]
        XCTAssertTrue(WireRectsDelta.negligible(a, [CGRect(x: 10.4, y: 20.3, width: 100, height: 50)]))
        XCTAssertFalse(WireRectsDelta.negligible(a, [CGRect(x: 10.5, y: 20, width: 100, height: 50)]), "0.5 itself rebuilds")
        XCTAssertFalse(WireRectsDelta.negligible(a, [CGRect(x: 10, y: 20, width: 100.6, height: 50)]), "an edge moved by the width change")
        XCTAssertFalse(WireRectsDelta.negligible(a, a + a), "a different band count always rebuilds")
        XCTAssertFalse(WireRectsDelta.negligible(nil, a)); XCTAssertFalse(WireRectsDelta.negligible(a, nil))
    }
}
