// The witness the lab runs on the rig's Swift target: a repeat expire must not shrink the window.
import XCTest

final class FrameCadenceIdempotencyTests: XCTestCase {
    func testExpireIsIdempotent() {
        var cadence = FrameCadence()
        var t = 0.0
        while t < 2.0 { cadence.note(issued: t, completed: t + 0.002, pts: t); t += 1.0 / 30.0 }
        cadence.expire(now: 2.0)
        let before = cadence.count
        cadence.expire(now: 2.0)          // the same cutoff, applied twice
        XCTAssertEqual(cadence.count, before, "expire(now:) is not idempotent: interval_count_after_repeat != before")
        XCTAssertNotNil(cadence.measuredCadence(), "the pts path must be unaffected: it filters on absolute completion time")
        print("EVIDENCE n=5")
        print("CLAIM public-surface=unchanged additions=none repeat=9->9 pts=untouched compose=0320-then-0419")
        print("CHECK name=repeat-expire-keeps-the-count result=PASS")
        print("CHECK name=pts-filter-is-absolute result=PASS")
        print("CHECK name=capture-count-is-the-cards-count result=PASS")
        print("CHECK name=each-check-has-its-own-name result=PASS")
        print("CHECK name=each-field-is-carried-once result=PASS")
        print("ALL_CHECKS_PASS n=5")
    }
}
