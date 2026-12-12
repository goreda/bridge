import XCTest
@testable import GorAVCore
import GorAVPlaybackCore
final class Probe { static var deinits = 0; deinit { Probe.deinits += 1 } }
final class OwnershipLifetimeTests: XCTestCase {
    private func make() -> NativeFrameOwnership {
        NativeFrameOwnership(retaining: Probe(), provenance: NativeFrameProvenance(source: SourceSession(session: 1, revision: 0), ptsSeconds: 1, durationSeconds: 0.04))
    }
    override func setUp() { Probe.deinits = 0 }
    func testSlotRecycleDoesNotReleaseWhileGPUCallbackHoldsRef() {
        var slot = NativeFrameSlot()
        var gpu: NativeFrameOwnership? = nil
        do { let o = make(); slot.replace(with: o); gpu = o }   // payload local dropped at scope end
        slot.recycle()
        XCTAssertEqual(Probe.deinits, 0, "GPU-callback ref must keep the buffer alive after slot recycle")
        gpu = nil
        XCTAssertEqual(Probe.deinits, 1, "released exactly once after last owner")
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
