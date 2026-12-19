// ShellSeekBridgeTests - REAL bridge + REAL adapter + REAL decoder v2 + REAL k3.
// Bridge-level coverage (Linux), honestly separate from the Mac-specific shell hunks.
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
}
private final class AckBox: @unchecked Sendable {
    private let lock = NSLock(); private var list: [SeekRevision] = []
    func add(_ r: SeekRevision) { lock.lock(); list.append(r); lock.unlock() }
    var values: [SeekRevision] { lock.lock(); defer { lock.unlock() }; return list }
}

@main private enum ShellSeekBridgeTests {
    static var passes = 0, failures = 0
    static func chk(_ n: String, _ c: Bool) { if c { passes += 1; print("PASS \(n)") } else { failures += 1; print("FAIL \(n)") } }
    static func sess(_ e: UInt64) -> SessionID { SessionID(uncheckedEpoch: e) }
    static func openReal(_ kit: String, _ epoch: UInt64, _ diag: FFmpegSoftwareDecoder.SeekDiagnostics? = nil) async throws -> FFmpegSoftwareDecoder {
        let d = diag.map { FFmpegSoftwareDecoder(testSeekDiagnostics: $0) } ?? FFmpegSoftwareDecoder()
        try d.pinLocalRoots([kit])
        try await d.open(source: SourceDescriptor(id: "\(kit)/fixtures/seekcheck-src.mp4", kind: .local, seekable: true), session: sess(epoch))
        return d
    }

    static func main() async throws {
        let KIT = ProcessInfo.processInfo.environment["GORAV_KIT"] ?? "/tmp/gorav-build2"
        let target = try! RationalTime(value: 1, timescale: 1)

        // 1+2. two sequential seeks: committedFlushed, revisions 2 then 3, one ACK each,
        //      resumePolicy resumeFromNativePosition, revision adopted from the receipt.
        seq: do {
            let acks = AckBox()
            let dec = try await openReal(KIT, 401)
            let bridge = ShellSeekBridge()
            let r1 = await bridge.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            guard case .committedFlushed(let rc1, let ad1) = r1 else { chk("seq.firstCommittedFlushed", false); break seq }
            chk("seq.firstCommittedFlushed", true)
            chk("seq.adoptRev2", ad1 == (try SeekRevision(rawValue: 2)))
            chk("seq.resumeNative", rc1.resumePolicy == .resumeFromNativePosition)
            chk("seq.noActiveAfter", !bridge.hasActiveSeek)
            let r2 = await bridge.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            guard case .committedFlushed(_, let ad2) = r2 else { chk("seq.secondCommittedFlushed", false); break seq }
            chk("seq.secondCommittedFlushed", true)
            chk("seq.adoptRev3", ad2 == (try SeekRevision(rawValue: 3)))
            chk("seq.twoAcks", acks.values.count == 2)
            // 3. consumer fence input: first post-seek event origin carries the adopted revision
            let evt = await dec.nextEvent()
            let fenceRev: SeekRevision? = switch evt {
            case .opened(let o, _, _, _): o.providerRevision
            case .frameDecoded(let o, _): o.providerRevision
            case .drained(let o): o.providerRevision
            case .endOfStream(let o): o.providerRevision
            case .interrupted(let o): o.providerRevision
            case .failed(let o, _, _): o.providerRevision
            case .feedSaturated(let o, _): o.providerRevision
            case .closed(let o): o.providerRevision
            }
            chk("fence.eventOriginRev3", fenceRev == (try SeekRevision(rawValue: 3)))
            _ = await dec.closeAndReport(session: sess(401))
        }
        // 4. cancel during held native via the bridge: requiresClose, cancelledAfterCleanup, no ACK.
        cancel: do {
            let gate = Gate(); let acks = AckBox()
            let dec = try await openReal(KIT, 402, .init(beforeNativeCall: { gate.hold($0) }))
            let bridge = ShellSeekBridge()
            async let out = bridge.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            gate.entered.wait()
            chk("cancel.activeDuringHold", bridge.hasActiveSeek)
            bridge.cancelActiveSeek()
            gate.release.signal()
            let result = await out
            guard case .requiresClose(let receipt) = result else { chk("cancel.requiresClose", false); break cancel }
            chk("cancel.requiresClose", true)
            guard case .cancelledAfterCleanup = receipt.outcome else { chk("cancel.cancelledAfterCleanup", false); break cancel }
            chk("cancel.cancelledAfterCleanup", true)
            chk("cancel.closedRequired", receipt.resumePolicy == .closedRequired)
            chk("cancel.noAck", acks.values.isEmpty)
            _ = await dec.closeAndReport(session: sess(402))
        }
        // 5. injected partial after real seek: requiresClose; retry admissionRefused (poisoned).
        poison: do {
            let acks = AckBox()
            let dec = try await openReal(KIT, 403, .init(failAfterRealSeekAndCleanup: true))
            let bridge = ShellSeekBridge()
            let result = await bridge.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            guard case .requiresClose(let receipt) = result else { chk("poison.requiresClose", false); break poison }
            chk("poison.requiresClose", true)
            chk("poison.closedRequired", receipt.resumePolicy == .closedRequired)
            let retry = await bridge.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            guard case .admissionRefused = retry else { chk("poison.retryRefused", false); break poison }
            chk("poison.retryRefused", true)
            chk("poison.noAck", acks.values.isEmpty)
            _ = await dec.closeAndReport(session: sess(403))
        }


        // 6. CONSUMER FENCING PATH (actual, decoder-level): retained pre-seek events/handles and
        //    a delivered-but-unprocessed pre-seek frame all carry the OLD origin; the fence input
        //    (adopted revision) distinguishes every one of them from post-seek delivery. This
        //    covers the consumer path inputs - it is NOT shell-buffer proof (Mac hunks pending).
        fence: do {
            let acks = AckBox()
            let dec = try await openReal(KIT, 404)
            let bridge = ShellSeekBridge()
            // pull pre-seek: opened(rev1), then two frames retained (handles NOT released)
            var preRev: [SeekRevision] = []; var oldHandles: [UInt64] = []
            var gotOpened = false
            while oldHandles.count < 2 {
                switch await dec.nextEvent() {
                case .opened(let o, _, _, _): gotOpened = true; preRev.append(o.providerRevision)
                case .frameDecoded(let o, let f): preRev.append(o.providerRevision); oldHandles.append(f.handle)
                default: chk("fence.preSeekPulls", false); break fence
                }
            }
            chk("fence.preSeekOpened", gotOpened)
            // a delivered-but-unprocessed pre-seek frame (delayed across the seek)
            var delayedRev: SeekRevision?; var delayedHandle: UInt64?
            if case .frameDecoded(let o, let f) = await dec.nextEvent() { delayedRev = o.providerRevision; delayedHandle = f.handle }
            let result = await bridge.seek(on: dec, position: target) { rev, _ in acks.add(rev) }
            guard case .committedFlushed(_, let adopted) = result else { chk("fence.committed", false); break fence }
            chk("fence.committed", true)
            // every pre-seek event (retained + delayed) is distinguishable by the fence
            chk("fence.retainedOldOrigin", preRev.count == 3 && preRev.allSatisfy { $0 != adopted })
            chk("fence.delayedOldOrigin", delayedRev != nil && delayedRev! != adopted)
            // retained old handles remain observable post-seek (observation-only, no claim)
            var digestOk = true
            for h in oldHandles { if await dec.frameDigest(handle: h, session: sess(404)) == nil { digestOk = false } }
            chk("fence.oldHandlesObservable", digestOk)
            // releasing old handles post-seek does not disturb the adopted session
            for h in oldHandles { await dec.releaseFrame(handle: h, session: sess(404)) }
            if let dh = delayedHandle { await dec.releaseFrame(handle: dh, session: sess(404)) }
            // first post-seek delivery carries the adopted revision
            let post = await dec.nextEvent()
            let postRev: SeekRevision? = switch post {
            case .opened(let o, _, _, _): o.providerRevision
            case .frameDecoded(let o, _): o.providerRevision
            case .drained(let o): o.providerRevision
            case .endOfStream(let o): o.providerRevision
            case .interrupted(let o): o.providerRevision
            case .failed(let o, _, _): o.providerRevision
            case .feedSaturated(let o, _): o.providerRevision
            case .closed(let o): o.providerRevision
            }
            chk("fence.postSeekAdopted", postRev == adopted)
            chk("fence.oneAck", acks.values.count == 1)
            _ = await dec.closeAndReport(session: sess(404))
        }

        print("BRIDGE_FINAL pass=\(passes) fail=\(failures)")
        exit(failures == 0 ? 0 : 1)
    }
}
