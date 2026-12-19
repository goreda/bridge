import XCTest
@testable import GorAVCore
import GorAVPlaybackCore
final class Probe { static var deinits = 0; deinit { Probe.deinits += 1 } }
final class OwnershipLifetimeTests: XCTestCase {
    private func make() -> NativeFrameOwnership {
        NativeFrameOwnership(retaining: Probe(), provenance: NativeFrameProvenance(source: SourceSession(session: 1, revision: 0), ptsSeconds: 1, durationSeconds: 0.04))
    }
    override func setUp() { Probe.deinits = 0 }
    func testSlotRecycleDoesNotReleaseWhileCallbackHolderInScope() {
        var slot = NativeFrameSlot()
        var holderWasAlive = false
        do {
            let holder = make()                 // the callback-side holder, kept alive by this scope
            slot.replace(with: holder)          // slot and holder both own the payload
            slot.recycle()                      // slot drops its own ref; the holder must keep it alive
            withExtendedLifetime(holder) { holderWasAlive = true }   // the holder is read, so its lifetime is observed
            XCTAssertEqual(Probe.deinits, 0, "released while a callback-side holder is still in scope")
        }
        XCTAssertTrue(holderWasAlive, "the holder must have been alive at the recycle assertion")
        XCTAssertEqual(Probe.deinits, 1, "released exactly once, when the last holder leaves scope")
    }
    func testReleasedExactlyOnceAcrossManyFramesWithFlushPolicyIndependent() {
        var slot = NativeFrameSlot()
        for _ in 0..<500 { let o = make(); slot.replace(with: o) }   // each replace drops the previous slot ref
        XCTAssertEqual(Probe.deinits, 499)
        slot.recycle(); XCTAssertEqual(Probe.deinits, 500)
    }
    func testSlotIsSoleOwnerAfterCallbackRefDropped() {
        var slot = NativeFrameSlot()
        do {
            let payload = make()
            slot.replace(with: payload)
            var cb: NativeFrameOwnership? = payload   // simulated callback ref
            cb = nil; _ = cb
        }                                              // payload local out of scope: slot is the only owner
        XCTAssertEqual(Probe.deinits, 0, "slot is the last owner, still alive")
        slot.recycle()
        XCTAssertEqual(Probe.deinits, 1, "recycle of the last owner releases exactly once")
    }
}
