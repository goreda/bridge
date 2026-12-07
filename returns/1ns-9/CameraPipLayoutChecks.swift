import XCTest
@testable import gor

/// Placement of the camera pip (Camera/PipLayer.swift, CameraPipLayout). Ported from the old testWindowStartsAtTheBottomRight, which
/// called CameraPipFormat.defaultFrame (no longer in the tip files). Not compiled: no Swift toolchain on the machine that wrote it.
/// The CameraPipFormat and CameraPipServer checks stay in CameraPipChecks.swift as they are (their types are not in the tip files shipped with row 1ns-9).
final class CameraPipLayoutChecks: XCTestCase {
    func testWindowStartsAtTheBottomRight() {
        // A 1440 wide area with a non-zero origin, so the margin is checked against minY and maxX and not against 0.
        let visible = CGRect(x: 0, y: 25, width: 1440, height: 875)
        let frame = CameraPipLayout.frame(area: visible, corner: 0, aspect: 16.0 / 9.0)
        // width(area:) = min(max(160, min(480, 0.24 * 1440)), 0.4 * 1440) = 345.6; height = 345.6 / (16/9) = 194.4
        XCTAssertEqual(frame.width, 345.6, accuracy: 1e-6)
        XCTAssertEqual(frame.height, 194.4, accuracy: 1e-6)
        XCTAssertEqual(frame.maxX, visible.maxX - CameraPipLayout.margin, accuracy: 1e-6)
        XCTAssertEqual(frame.minY, visible.minY + CameraPipLayout.margin, accuracy: 1e-6)
        XCTAssertEqual(CameraPipLayout.margin, 16)
        XCTAssertTrue(visible.contains(frame))
    }
}
