// AdversarialSeekTests - REAL adapter + REAL decoder v2 (pin 5892cd2f) + REAL k3 fixture.
// Written against the SHIPPED SeekDiagnostics seam (constructor-only; production init has none):
//   beforeNativeCall        - after entry arbitration, BEFORE av_seek_frame
//   afterNativeReturn       - after the real C call, BEFORE cleanup
//   afterCleanupBeforeReceipt - after real cleanup, BEFORE receipt
//   failAfterRealSeekAndCleanup - injected failure AFTER a real successful seek + real cleanup;
//                                 the receipt preserves the REAL rc and labels TEST INJECTION.
// Scope honesty: an injected failure after a real successful seek proves the real mutation +
// poison/receipt path, NOT an organic FFmpeg failure. Hold-gate assertions bind to the seam's
// actual operation boundary: Gate.entered proves the decoder really reached that point.
import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVPlaybackCore

extension FFmpegSoftwareDecoder: CoreSeekProvider {}

private final class Gate: @unchecked Sendable {
    let entered = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)
    func hold(_: SeekEventIdentity) { entered.signal(); release.wait() }
    func holdRC(_: SeekEventIdentity, _: Int32) { entered.signal(); release.wait() }
}
private final class AckBox: @unchecked Sendable {
    private let lock = NSLock(); private var list: [SeekRevision] = []
    func add(_ r: SeekRevision) { lock.lock(); list.append(r); lock.unlock() }
    var values: [SeekRevision] { lock.lock(); defer { lock.unlock() }; return list }
}

@main private enum AdversarialSeekTests {
    static var passes = 0, failures = 0
    static func chk(_ n: String, _ c: Bool) { if c { passes += 1; print("PASS \(n)") } else { failures += 1; print("FAIL \(n)") } }

    static func openReal(_ kit: String, _ epoch: UInt64, _ diag: FFmpegSoftwareDecoder.SeekDiagnostics) async throws -> FFmpegSoftwareDecoder {
        let d = FFmpegSoftwareDecoder(testSeekDiagnostics: diag)
        try d.pinLocalRoots([kit])
        try await d.open(source: SourceDescriptor(id: "\(kit)/fixtures/seekcheck-src.mp4", kind: .local, seekable: true),
                         session: SessionID(uncheckedEpoch: epoch))
        return d
    }
    static func sess(_ e: UInt64) -> SessionID { SessionID(uncheckedEpoch: e) }

    static func main() async throws {
        let KIT = ProcessInfo.processInfo.environment["GORAV_KIT"] ?? "/tmp/gorav-build2"
        let target = try! RationalTime(value: 1, timescale: 1)

        // 1. held-native CANCEL: hold before av_seek_frame (post-entry), core cancels, release.
        case1: do {
            let gate = Gate(); let acks = AckBox()
            let dec = try await openReal(KIT, 301, .init(beforeNativeCall: { gate.hold($0) }))
            let driver = CoreSeekDriver()
            async let out = driver.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            gate.entered.wait()                      // decoder REALLY reached the pre-native boundary
            driver.requestCancellationOfActive()
            gate.release.signal()
            let result = await out
            guard case .failedPoisoned(let receipt) = result else { chk("heldNativeCancel.failedPoisoned", false); break case1 }
            guard case .cancelledAfterCleanup(_, let cpoison) = receipt.outcome else { chk("heldNativeCancel.cancelledAfterCleanup", false); break case1 }
            chk("heldNativeCancel.failedPoisoned", true)
            chk("heldNativeCancel.cancelledAfterCleanup", true)
            chk("heldNativeCancel.poisonCloseRequired", cpoison.recoveryRequired)
            chk("heldNativeCancel.noAck", acks.values.isEmpty)
            _ = await dec.closeAndReport(session: sess(301))
        }
        // 2. held-native CLOSE: close issued externally during the hold; no hang, no ACK, close lands.
        do {
            let gate = Gate(); let acks = AckBox()
            let dec = try await openReal(KIT, 302, .init(beforeNativeCall: { gate.hold($0) }))
            let driver = CoreSeekDriver()
            async let out = driver.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            gate.entered.wait()
            async let closed = dec.closeAndReport(session: sess(302))
            gate.release.signal()
            let result = await out; let report = await closed
            if case .committed = result { chk("heldNativeClose.notCommitted", false) } else { chk("heldNativeClose.notCommitted", true) }
            chk("heldNativeClose.noAck", acks.values.isEmpty)
            chk("heldNativeClose.closeReport", report != nil)
            print("CLOSE_OUTCOME \(result)")
        }
        // 3. held-native INTERRUPT: DISTINCT session-IO interrupt stimulus during the hold.
        //    The actual settle outcome is recorded verbatim; the only blanket invariants are
        //    settlement and no ACK unless the receipt itself is nativeReady.
        do {
            let gate = Gate(); let acks = AckBox()
            let dec = try await openReal(KIT, 303, .init(beforeNativeCall: { gate.hold($0) }))
            let driver = CoreSeekDriver()
            async let out = driver.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            gate.entered.wait()
            dec.requestInterrupt(session: sess(303))   // DISTINCT interrupt stimulus
            gate.release.signal()
            let result = await out
            var ackHonest = true
            if case .committed = result {} else if !acks.values.isEmpty { ackHonest = false }
            chk("heldNativeInterrupt.ackHonesty", ackHonest)
            print("INTERRUPT_OUTCOME \(result)")
            _ = await dec.closeAndReport(session: sess(303))
        }
        // 4. ACTUAL partial mutation: real av_seek_frame succeeds, real cleanup runs, failure is
        //    injected at the receipt boundary. Asserts bind the seam boundary: no hold needed -
        //    the receipt's own facts prove the real native ops ran (real rc, real cleanup flags).
        case4: do {
            let acks = AckBox()
            let dec = try await openReal(KIT, 304, .init(failAfterRealSeekAndCleanup: true))
            let driver = CoreSeekDriver()
            let result = await driver.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            guard case .failedPoisoned(let receipt) = result else { chk("partialMutation.failedPoisoned", false); break case4 }
            guard case .failed(let stage, let reason, let facts, let poison) = receipt.outcome else { chk("partialMutation.typedFailed", false); break case4 }
            chk("partialMutation.failedPoisoned", true)
            chk("partialMutation.stageCleanedUp", stage == .cleanedUp)
            chk("partialMutation.reasonPoisonedState", reason == .poisonedState)
            chk("partialMutation.realSeekRcZero", facts.avSeekReturn == 0)   // REAL seek succeeded
            chk("partialMutation.realCleanup", facts.flushObserved && facts.packetFeedReset && facts.decoderReset && facts.packetAccountingReconciled)
            chk("partialMutation.mutationPartial", receipt.mutation == .partial)
            chk("partialMutation.poisonCloseRequired", poison.recoveryRequired)
            chk("partialMutation.testInjectionLabel", poison.detail.contains("TEST INJECTION"))
            chk("partialMutation.noAck", acks.values.isEmpty)
            // 5. poisoned provider refuses every further reservation (no silent retry)
            let retry = await driver.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            guard case .admissionRefused(let r2) = retry else { chk("poisonedNoRetry.admissionRefused", false); break case4 }
            chk("poisonedNoRetry.admissionRefused", true)
            chk("poisonedNoRetry.noAck", acks.values.isEmpty)
            print("RETRY_REFUSAL \(r2)")
            _ = await dec.closeAndReport(session: sess(304))
        }

        print("ADVERSARIAL_FINAL pass=\(passes) fail=\(failures)")
        exit(failures == 0 ? 0 : 1)
    }
}
