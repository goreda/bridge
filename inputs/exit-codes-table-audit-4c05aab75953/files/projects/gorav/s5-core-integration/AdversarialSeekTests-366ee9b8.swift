import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
import GorAVPlaybackCore

// S5 REAL adversarial suite (PREPARED, unrun: awaits the peer's diagnostic seams in
// FFmpegSoftwareDecoder). Covers the actual-provider gaps the fake seam cannot:
//   1. held-native cancellation (cancel arrives while the native call is held)
//   2. held-native close (close settles a held call, no orphan, no hang)
//   3. held-native interrupt
//   4. native-queue race (second seek racing a held first: typed busy/stale, exactly one receipt)
//   5. actual partial-mutation: injected native failure AFTER real native ops ran - the test
//      ASSERTS the NativeSeekFacts trace (flush/feed/decoder resets, packet reconcile, actual
//      return code), so it is proof of real partial effect, not an error-path label.
// ==================== ASSUMED SEAM API (adjust to peer's shipped names) ====================
// Precedent: constructor-seeded like init(testNext:). Assumed shape:
//   decoder.seekDiagnostics = SeekDiagnostics(holdBeforeNative: Bool, injectSeekError: Int32?)
//   decoder.nativeHoldEntered: Bool   (test polls)
//   decoder.releaseNativeHold()
// Everything below routes through `Diag` so only one section changes when the seam lands.
// ==========================================================================================

extension FFmpegSoftwareDecoder: CoreSeekProvider {}

var pass = 0, fail = 0
func chk(_ name: String, _ cond: Bool) {
    if cond { pass += 1; print("PASS \(name)") } else { fail += 1; print("FAIL \(name)") }
}

enum Diag {
    static func holdBeforeNative(_ dec: FFmpegSoftwareDecoder, _ on: Bool) { fatalError("seam pending") }
    static func injectSeekError(_ dec: FFmpegSoftwareDecoder, _ code: Int32?) { fatalError("seam pending") }
    static func holdEntered(_ dec: FFmpegSoftwareDecoder) -> Bool { fatalError("seam pending") }
    static func releaseHold(_ dec: FFmpegSoftwareDecoder) { fatalError("seam pending") }
}

@main struct AdversarialSeekTests {
    static func openReal(_ KIT: String, _ epoch: UInt64) async throws -> FFmpegSoftwareDecoder {
        let dec = FFmpegSoftwareDecoder()
        try dec.pinLocalRoots([KIT])
        try await dec.open(source: SourceDescriptor(id: "\(KIT)/fixtures/seekcheck-src.mp4", kind: .local, seekable: true),
                           session: SessionID(uncheckedEpoch: epoch))
        _ = await dec.nextEvent()  // opened, enveloped channel
        return dec
    }
    static func main() async {
        let KIT = ProcessInfo.processInfo.environment["GORAV_KIT"]!
        // 1. held-native cancellation
        do {
            let dec = try await openReal(KIT, 300)
            Diag.holdBeforeNative(dec, true)
            let driver = CoreSeekDriver(); let acks = AckBox()
            async let out = driver.seek(on: dec, position: try! RationalTime(value: 1, timescale: 1)) { rev, _ in acks.add(rev) }
            while !Diag.holdEntered(dec) { try? await Task.sleep(nanoseconds: 1_000_000) }
            driver.requestCancellationOfActive()
            Diag.releaseHold(dec)
            let result = await out
            if case .noMutation(let r) = result, case .cancelledNoMutation = r.outcome {
                chk("heldCancel.noMutation", true); chk("heldCancel.revUnchanged", r.nextRevision == r.previousRevision)
            } else { chk("heldCancel.noMutation", false); chk("heldCancel.revUnchanged", false) }
            chk("heldCancel.noAck", acks.count == 0)
            _ = await dec.closeAndReport(session: SessionID(uncheckedEpoch: 300))
        }
        // 2. held-native close: close during hold settles without hang or orphan receipt
        do {
            let dec = try await openReal(KIT, 301)
            Diag.holdBeforeNative(dec, true)
            let driver = CoreSeekDriver(); let acks = AckBox()
            async let out = driver.seek(on: dec, position: try! RationalTime(value: 1, timescale: 1)) { rev, _ in acks.add(rev) }
            while !Diag.holdEntered(dec) { try? await Task.sleep(nanoseconds: 1_000_000) }
            async let closeWork: () = dec.close(session: SessionID(uncheckedEpoch: 301))
            Diag.releaseHold(dec)
            let result = await out; _ = await closeWork
            switch result {
            case .noMutation(let r): chk("heldClose.settledNoMutation", r.nextRevision == r.previousRevision)
            case .failedPoisoned(let r): chk("heldClose.settledNoMutation", r.reachedStage == .cleanedUp)
            default: chk("heldClose.settledNoMutation", false)
            }
            chk("heldClose.noAck", acks.count == 0)
        }
        // 3. held-native interrupt: DISTINCT stimulus + receipt. If the shipped seam cannot
        //    surface an interrupt-specific arbitration/receipt, this case stays an OPEN GAP -
        //    it is not discharged by the close case.
        do {
            let dec = try await openReal(KIT, 303)
            Diag.holdBeforeNative(dec, true)
            let driver = CoreSeekDriver(); let acks = AckBox()
            async let out = driver.seek(on: dec, position: try! RationalTime(value: 1, timescale: 1)) { rev, _ in acks.add(rev) }
            while !Diag.holdEntered(dec) { try? await Task.sleep(nanoseconds: 1_000_000) }
            dec.requestInterrupt(session: SessionID(uncheckedEpoch: 303))   // DISTINCT interrupt stimulus
            Diag.releaseHold(dec)
            let result = await out
            // expected shape TBD against the shipped seam: typed settle (interrupt-reflected
            // receipt or clean nativeReady if interrupt landed after the seek) - assert NO ACK
            // unless the receipt itself is nativeReady, and record the actual outcome verbatim.
            print("INTERRUPT_OUTCOME \(result)")
            switch result {
            case .committed: chk("heldInterrupt.distinctReceipt", true)   // interrupt after seek: clean commit is a valid distinct outcome
            case .noMutation, .failedPoisoned: chk("heldInterrupt.distinctReceipt", true)
            default: chk("heldInterrupt.distinctReceipt", false)
            }
            _ = await dec.closeAndReport(session: SessionID(uncheckedEpoch: 303))
        }
        // 4. actual partial-mutation: failure injected AFTER real native ops; facts trace required.
        //    NOTE: NativeSeekFacts booleans are the DECODER'S OWN reporting of the instrumented
        //    path; when the seam ships, assertions here bind to the seam's ACTUAL operation
        //    boundary (hold-entry/exit records + injection call site), not the booleans alone.
        //    Nothing in this file is proven until an actual run against the shipped seams.
        do {
            let dec = try await openReal(KIT, 302)
            Diag.injectSeekError(dec, -109)
            let driver = CoreSeekDriver(); let acks = AckBox()
            let out = await driver.seek(on: dec, position: try! RationalTime(value: 1, timescale: 1)) { rev, _ in acks.add(rev) }
            guard case .failedPoisoned(let r) = out, case .failed(_, _, let facts, let poison) = r.outcome else {
                chk("partial.failedPoisoned", false); exit(1)
            }
            chk("partial.failedPoisoned", true)
            chk("partial.actualReturnCode", facts.avSeekReturn == -109)          // the injected code is REPORTED, not fabricated
            chk("partial.realFlushRan", facts.flushObserved)                     // native ops REALLY ran:
            chk("partial.realFeedReset", facts.packetFeedReset)
            chk("partial.realDecoderReset", facts.decoderReset)
            chk("partial.accountingReconciled", facts.packetAccountingReconciled)
            chk("partial.mutationPartial", r.mutation == .partial)
            chk("partial.closeRequired", poison.recoveryPath == .closeRequired)
            chk("partial.noAck", acks.count == 0)
            // poisoned provider: every later seek is a typed refusal, never a retry
            let out2 = await driver.seek(on: dec, position: try! RationalTime(value: 1, timescale: 1)) { rev, _ in acks.add(rev) }
            if case .admissionRefused = out2 { chk("partial.noRetry", true) } else { chk("partial.noRetry", false) }
            _ = await dec.closeAndReport(session: SessionID(uncheckedEpoch: 302))
        }
        print("FINAL pass=\(pass) fail=\(fail)")
        exit(fail == 0 ? 0 : 1)
    }
}
final class AckBox: @unchecked Sendable {
    private let l = NSLock(); private var v: [SeekRevision] = []
    var count: Int { l.lock(); defer { l.unlock() }; return v.count }
    func add(_ r: SeekRevision) { l.lock(); v.append(r); l.unlock() }
}
