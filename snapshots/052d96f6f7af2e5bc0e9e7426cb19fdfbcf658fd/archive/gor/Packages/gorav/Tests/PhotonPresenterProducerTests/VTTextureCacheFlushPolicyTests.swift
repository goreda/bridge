// P30 CANDIDATE test v3 (pure XCTest). Built and run on Linux swift 6.0.3 against the pure file only (see report).
import XCTest
#if canImport(GorAVMetalPresenter)
@testable import GorAVMetalPresenter

// The flush policy lives in GorAVMetalPresenter, which only builds where the
// Metal presenter does. On a host without it these tests have no subject, so the
// whole case is guarded instead of failing to compile.
final class VTTextureCacheFlushPolicyTests: XCTestCase {
    private let fmt: UInt32 = 0x34323076 // '420v'
    func testFlushesOnlyFirstFrameInSteadyState() {
        var p = VTTextureCacheFlushPolicy(); var flushes: [Int] = []
        for i in 0..<1000 where p.shouldFlush(width: 1920, height: 1080, cvPixelFormat: fmt) { flushes.append(i) }
        XCTAssertEqual(flushes, [0])
    }
    func testGeometryOrFormatChangeFlushesImmediately() {
        var p = VTTextureCacheFlushPolicy()
        XCTAssertTrue(p.shouldFlush(width: 1920, height: 1080, cvPixelFormat: fmt))
        XCTAssertFalse(p.shouldFlush(width: 1920, height: 1080, cvPixelFormat: fmt))
        XCTAssertTrue(p.shouldFlush(width: 1280, height: 720, cvPixelFormat: fmt))
        XCTAssertFalse(p.shouldFlush(width: 1280, height: 720, cvPixelFormat: fmt))
        XCTAssertTrue(p.shouldFlush(width: 1280, height: 720, cvPixelFormat: fmt &+ 1))
        XCTAssertTrue(p.shouldFlush(width: 1920, height: 1080, cvPixelFormat: fmt &+ 1))
    }
    func testWidthOnlyAndHeightOnlyChange() {
        var p = VTTextureCacheFlushPolicy()
        XCTAssertTrue(p.shouldFlush(width: 100, height: 50, cvPixelFormat: fmt))
        XCTAssertTrue(p.shouldFlush(width: 101, height: 50, cvPixelFormat: fmt))
        XCTAssertTrue(p.shouldFlush(width: 101, height: 51, cvPixelFormat: fmt))
        XCTAssertFalse(p.shouldFlush(width: 101, height: 51, cvPixelFormat: fmt))
    }
    func testAlternatingGeometryFlushesEveryChange() {
        var p = VTTextureCacheFlushPolicy(); var n = 0
        for i in 0..<10 where p.shouldFlush(width: i % 2 == 0 ? 64 : 32, height: 16, cvPixelFormat: fmt) { n += 1 }
        XCTAssertEqual(n, 10)
    }
}
#endif
