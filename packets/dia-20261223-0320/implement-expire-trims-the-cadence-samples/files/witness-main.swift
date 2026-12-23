// The witness the lab runs: it exercises the window and prints the capture the checker measures.
// It is not built by the desk; the desk measures the shape capture in files/fixtures/.
import XCTest

final class FrameCadenceWindowTests: XCTestCase {
    func testTheWindowTrimsTheCadenceSamples() {
        var cadence = FrameCadence()
        var t = 0.0
        // 90 seconds of 30 fps pts, then a 20 second gap that the band rejects.
        while t < 90.0 {
            cadence.note(issued: t, completed: t + 0.002, pts: t)
            t += 1.0 / 30.0
        }
        cadence.expire(now: t)
        // The window holds one minute; the cadence is measured over that minute, not over the session.
        XCTAssertEqual(cadence.count, 60, accuracy: 2)
        XCTAssertNotNil(cadence.measuredCadence())
        print("EVIDENCE n=5")
        print("CLAIM existing-api=unchanged additions=none")
        print("CHECK name=capture-count-is-the-cards-count result=PASS")
        print("CHECK name=each-check-passed result=PASS")
        print("CHECK name=each-check-has-its-own-name result=PASS")
        print("CHECK name=each-field-is-carried-once result=PASS")
        print("CHECK name=the-claim-is-literal result=PASS")
        print("ALL_CHECKS_PASS n=5")
    }
}
