import Foundation
import GorAVNativeProbeKit

// 1ns-194 standalone harness for PacketFeedMachine and LeaseTable (card 1ns-194, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVNativeProbeKit/PacketFeedMachine.swift and LeaseTable.swift.
// NOT_RUN: no toolchain on this machine. Grep of the d323efd5 tree: no test
// target references PacketFeedMachine/LeaseTable; the card's statement holds.
// Imports: Foundation only, available on Linux.
// Callers in the public tree: checked by grep; see README. All handles and
// sizes below are invented lab data. Desk-log note kept in mind: the
// adapter's reset fence (nativeQueue/barrierPullFence) lives in the caller,
// not in these files; this host drives the types directly, no fence claims.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }

// PacketFeedMachine state transitions (:50-116)
let fm = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 2, maxBytes: 100))
check("F1-initial-feeding", fm.currentState == .feeding && fm.pendingPackets == 0)
check("F2-feed-ok", fm.feed(bytes: 40) && fm.currentState == .feeding && fm.pendingPackets == 1)
check("F3-high-water", fm.highWaterPackets == 1 && fm.highWaterBytes == 40)
check("F4-negative-rejected", !fm.feed(bytes: -1) && fm.pendingPackets == 1)
check("F5-byte-budget-saturates", !fm.feed(bytes: 61) && fm.currentState == .saturated)
fm.consume(bytes: 40)
check("F6-consume-resumes", fm.currentState == .feeding && fm.pendingPackets == 0)
check("F7-packet-count-saturates", fm.feed(bytes: 10) && fm.feed(bytes: 10) && !fm.feed(bytes: 10)
    && fm.currentState == .saturated)
check("F8-feedeof-while-saturated", fm.feedEOF() && fm.currentState == .saturated)
fm.consume(bytes: 10)
check("F9-saturated-to-draining", fm.currentState == .draining)
check("F10-no-feed-after-eof", !fm.feed(bytes: 1))
check("F11-eof-once", !fm.feedEOF())
fm.consume(bytes: 10)
check("F12-drained-to-done", fm.currentState == .done)
// overflow admission (:57-58)
let of = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 4, maxBytes: .max))
check("F13-overflow-saturates", of.feed(bytes: .max - 1) && !of.feed(bytes: 2) && of.currentState == .saturated)
// clean EOF path (:71-77, :91-94)
let f2 = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 4, maxBytes: 100))
f2.consumeEOF()
check("F14-consumeeof-before-eof-noop", f2.currentState == .feeding)
check("F15-feedeof-drains", f2.feedEOF() && f2.currentState == .draining)
f2.consumeEOF()
check("F16-consumeeof-done", f2.currentState == .done)
// close and reset (:102-116)
let f3 = PacketFeedMachine(budget: PacketFeedMachine.Budget(maxPackets: 4, maxBytes: 100))
_ = f3.feed(bytes: 5); _ = f3.feed(bytes: 5)
check("F17-close-reports-dropped", f3.close() == 2 && f3.currentState == .closed)
check("F18-no-feed-after-close", !f3.feed(bytes: 1) && !f3.feedEOF())
f3.reset()
check("F19-reset-restores", f3.currentState == .feeding && f3.pendingPackets == 0)
// LeaseTable acquire/transfer/release/expiry (:151-199)
let lt = LeaseTable()
check("L1-acquire", lt.acquire(handle: 10, bytes: 64, owner: .decoder))
check("L2-duplicate-refused", !lt.acquire(handle: 10, bytes: 64, owner: .decoder))
check("L3-negative-refused", !lt.acquire(handle: 11, bytes: -1, owner: .decoder))
check("L4-entry-copy", lt.entry(handle: 10)?.owner == .decoder && lt.entry(handle: 10)?.bytes == 64)
check("L5-transfer", lt.transfer(handle: 10, to: .presenter) && lt.entry(handle: 10)?.owner == .presenter)
check("L6-transfer-unknown", !lt.transfer(handle: 99, to: .presenter))
_ = lt.acquire(handle: 12, bytes: 36, owner: .decoder)
check("L7-outstanding", lt.outstandingCount == 2 && lt.currentOutstandingBytes == 100)
check("L8-max-outstanding", lt.maxOutstandingBytes == 100)
check("L9-release", lt.release(handle: 10) && lt.currentOutstandingBytes == 36)
check("L10-double-release-refused", !lt.release(handle: 10))
check("L11-leaked-handles-sorted", lt.leakedHandles() == [12])
lt.removeAll()
check("L12-removeall-clears", lt.outstandingCount == 0 && lt.currentOutstandingBytes == 0
    && lt.leakedHandles().isEmpty)
check("L13-high-water-survives", lt.maxOutstandingBytes == 100)
// overflow accounting refuses and rolls back (:157-158)
let lo = LeaseTable()
check("L14-overflow-rollback", lo.acquire(handle: 1, bytes: .max - 1, owner: .decoder)
    && !lo.acquire(handle: 2, bytes: 2, owner: .decoder) && lo.entry(handle: 2) == nil
    && lo.currentOutstandingBytes == .max - 1)

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
