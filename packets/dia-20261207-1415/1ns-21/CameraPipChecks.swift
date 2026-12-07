import XCTest
import Darwin
@testable import gor

/// Set camera-pip: the wire format, the sizes and the loopback hand-over of the pip window (Camera/Pip.swift). Compiled on the
/// owner's Mac or Mac CI only: there is no Swift toolchain on the machine that wrote it, so these checks have not run.
final class CameraPipChecks: XCTestCase {
    func testHeaderRoundTrips() {
        let bytes = CameraPipFormat.header(width: 480, height: 270)
        XCTAssertEqual(bytes.count, CameraPipFormat.headerBytes)
        let parsed = CameraPipFormat.parse(bytes)
        XCTAssertEqual(parsed?.width, 480)
        XCTAssertEqual(parsed?.height, 270)
    }

    func testHeaderRejectsBadMagicAndSizes() {
        var bad = CameraPipFormat.header(width: 480, height: 270)
        bad[0] = 0
        XCTAssertNil(CameraPipFormat.parse(bad))
        XCTAssertNil(CameraPipFormat.parse(CameraPipFormat.header(width: 8, height: 270)))
        XCTAssertNil(CameraPipFormat.parse(CameraPipFormat.header(width: 480, height: 5000)))
        XCTAssertNil(CameraPipFormat.parse([1, 2, 3]))
    }

    func testScaledSizeKeepsAspectNeverUpscalesAndIsEven() {
        let a = CameraPipFormat.scaledSize(sourceWidth: 1280, sourceHeight: 720)
        XCTAssertEqual(a.width, 480)
        XCTAssertEqual(a.height, 270)
        let b = CameraPipFormat.scaledSize(sourceWidth: 1920, sourceHeight: 1080)
        XCTAssertEqual(b.width, 480)
        XCTAssertEqual(b.height, 270)
        let c = CameraPipFormat.scaledSize(sourceWidth: 320, sourceHeight: 240)
        XCTAssertEqual(c.width, 320)
        XCTAssertEqual(c.height, 240)
        for (w, h) in [(1280, 960), (640, 480), (1000, 333), (481, 271)] {
            let s = CameraPipFormat.scaledSize(sourceWidth: w, sourceHeight: h)
            XCTAssertEqual(s.width % 2, 0)
            XCTAssertEqual(s.height % 2, 0)
            XCTAssertLessThanOrEqual(s.width, CameraPipFormat.maxWidth)
        }
        XCTAssertEqual(CameraPipFormat.scaledSize(sourceWidth: 0, sourceHeight: 10).width, 0)
    }

    func testFrameBytesIsBGRA() {
        XCTAssertEqual(CameraPipFormat.frameBytes(width: 480, height: 270), 480 * 270 * 4)
    }

    func testWindowStartsAtTheBottomRight() {
        let visible = CGRect(x: 0, y: 25, width: 1440, height: 875)
        let f = CameraPipFormat.defaultFrame(visible: visible, aspect: 16.0 / 9.0)
        XCTAssertEqual(f.width, 240, accuracy: 1e-9)
        XCTAssertEqual(f.height, 135, accuracy: 1e-9)
        XCTAssertEqual(f.maxX, visible.maxX - 16, accuracy: 1e-9)
        XCTAssertEqual(f.minY, visible.minY + 16, accuracy: 1e-9)
    }

    func testRateIsTwentyFramesASecond() {
        XCTAssertEqual(CameraPipFormat.minInterval, 0.05, accuracy: 1e-12)
    }

    func testServerTakesOneFrameFromALoopbackClient() {
        let server = CameraPipServer()
        guard let port = server.start() else { return XCTFail("no loopback listener") }
        defer { server.stop() }
        let got = expectation(description: "frame")
        var size = (0, 0)
        server.onFrame = { _, w, h in size = (w, h); got.fulfill() }
        let fd = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        XCTAssertGreaterThanOrEqual(fd, 0)
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = port.bigEndian
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        let linked = withUnsafePointer(to: &address) { (p: UnsafePointer<sockaddr_in>) -> Int32 in
            p.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.connect(fd, $0, socklen_t(MemoryLayout<sockaddr_in>.size)) }
        }
        XCTAssertEqual(linked, 0)
        let payload: [UInt8] = CameraPipFormat.header(width: 32, height: 18) + [UInt8](repeating: 128, count: CameraPipFormat.frameBytes(width: 32, height: 18))
        let written = payload.withUnsafeBytes { Darwin.write(fd, $0.baseAddress, payload.count) }
        XCTAssertEqual(written, payload.count)
        wait(for: [got], timeout: 5)
        Darwin.close(fd)
        XCTAssertEqual(size.0, 32)
        XCTAssertEqual(size.1, 18)
    }
}

