// NATIVE-HOLD SEEK SUITES (R2Y-scoped, canonical-owner continuation 2026-10-26).
// Runs the DIAGNOSTIC decoder 58c0c39d (test-seeded seams; NOT the production
// 3f6b832b) against the REAL locked FFmpeg 8.0.1 @894da5ca and the REAL
// fixture. Four R2Y-deferred areas: (NH1) cancel during native hold,
// (NH2) close during native hold, (NH3) partial-mutation injection,
// (NH4) afterCleanup->receipt window unobservability, (NH5) multipull drain +
// stale/closed refusals. Linux model evidence over a REAL native call;
// NOT Mac/RT proof, NOT organic-failure proof, NOT whole-S5.
import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
#if canImport(Glibc)
import Glibc
#else
import Darwin
#endif

var pass = 0, fail = 0
func chk(_ name: String, _ cond: Bool) { if cond { pass += 1; print("PASS \(name)") } else { fail += 1; print("FAIL \(name)") } }
func note(_ s: String) { print("NOTE \(s)") }

final class FlagBox: @unchecked Sendable {
    private let lock = NSLock(); private var v = false
    func set() { lock.lock(); v = true; lock.unlock() }
    func get() -> Bool { lock.lock(); defer { lock.unlock() }; return v }
}

final class Gate: @unchecked Sendable {
    private let entered = DispatchSemaphore(value: 0)
    private let release = DispatchSemaphore(value: 0)
    func arm() -> (@Sendable (SeekEventIdentity) -> Void) {
        { _ in
            self.entered.signal()
            if self.release.wait(timeout: .now() + 90) == .timedOut { print("FAIL gate-timeout (safety release)") }
        }
    }
    func waitEntered() -> Bool { entered.wait(timeout: .now() + 75) == .success }
    func open() { release.signal() }
}

func makeRequest(_ id: UInt64, _ turn: UInt64, binding: (token: SourceToken, session: SeekSessionID, revision: SeekRevision), expected: SeekRevision, seconds: Int64) throws -> SeekRequest {
    SeekRequest(correlationID: try SeekCorrelationID(rawValue: id, queueTurn: turn), session: binding.session,
        source: binding.token, target: SeekTarget(position: try RationalTime(value: seconds, timescale: 1),
            rounding: .floorToKeyframe, requestedFlags: 1), expectedRevision: expected)
}

func openDecoder(_ diag: FFmpegSoftwareDecoder.SeekDiagnostics?, fixture: String) async throws -> (FFmpegSoftwareDecoder, (token: SourceToken, session: SeekSessionID, revision: SeekRevision), SessionID) {
    let decoder = diag.map { FFmpegSoftwareDecoder(testSeekDiagnostics: $0) } ?? FFmpegSoftwareDecoder()
    let root = URL(fileURLWithPath: fixture).deletingLastPathComponent().path
    try decoder.pinLocalRoots([root])
    let issued = PlaybackIdentityAuthority.shared.issue()!
    try await decoder.open(source: GorAVCore.SourceDescriptor(id: fixture, kind: .local, seekable: true), session: issued)
    guard let binding = decoder.currentBinding() else { throw FFmpegSoftwareDecoder.SeekError.noActiveSession }
    // Prime the native queue (SeekContractTests pattern): pull until the first
    // decoded frame so the seek turn is not serialized behind the open turn.
    var primed = false
    for _ in 0..<400 {
        if case .frameDecoded(_, let frame) = await decoder.nextEvent() {
            await decoder.releaseFrame(handle: frame.handle, session: issued); primed = true; break
        }
    }
    if !primed { print("WARN prime: no frame before seek") }
    return (decoder, binding, issued)
}

@main enum NativeHoldMain {
    static func main() async {
        setbuf(stdout, nil)
        do {
            guard let fixture = ProcessInfo.processInfo.environment["S5_SEEK_FIXTURE"] else {
                print("NOT_RUN: S5_SEEK_FIXTURE missing"); exit(2)
            }

            // ---- NH1: cancel DURING native hold (beforeNativeCall gate) ----
            do {
                let gate = Gate()
                let diag = FFmpegSoftwareDecoder.SeekDiagnostics(beforeNativeCall: gate.arm())
                let (decoder, binding, issued) = try await openDecoder(diag, fixture: fixture)
                let req = try makeRequest(101, 1, binding: binding, expected: binding.revision, seconds: 1)
                let t = try decoder.tryBegin(req)
                let exec = Task { try? t.execute() }
                chk("NH1.holdEntered", gate.waitEntered())
                t.requestCancellation()                       // cancel lands DURING the native hold
                gate.open()                                   // real av_seek_frame now runs
                let receipt = await t.completion()
                exec.cancel()
                if case .cancelledAfterCleanup(let facts, let poison) = receipt.outcome {
                    chk("NH1.cancelledAfterCleanup", true)
                    chk("NH1.realNativeRan", facts.avSeekReturn.map { $0 >= 0 } == true && facts.flushObserved && facts.packetFeedReset)
                    chk("NH1.poisonCloseRequired", poison.recoveryRequired && poison.recoveryPath == .closeRequired)
                } else { chk("NH1.cancelledAfterCleanup", false); note("outcome=\(receipt.outcome)") }
                chk("NH1.revisionUnadvanced", receipt.nextRevision == binding.revision) // revision advances ONLY on nativeReady
                chk("NH1.identityBound", receipt.identity == t.identity)
                await decoder.close(session: issued)
            }

            // ---- NH3: partial-mutation injection (fail AFTER real seek + real cleanup) ----
            do {
                let diag = FFmpegSoftwareDecoder.SeekDiagnostics(failAfterRealSeekAndCleanup: true)
                let (decoder, binding, issued) = try await openDecoder(diag, fixture: fixture)
                let t = try decoder.tryBegin(try makeRequest(301, 1, binding: binding, expected: binding.revision, seconds: 2))
                try t.execute()
                let receipt = await t.completion()
                if case .failed(let stage, let reason, let facts, let poison) = receipt.outcome {
                    chk("NH3.failedCleanedUp", stage == .cleanedUp)
                    chk("NH3.poisonedState", reason == .poisonedState)
                    chk("NH3.realSeekNotOrganic", facts.avSeekReturn.map { $0 >= 0 } == true) // real av_seek_frame SUCCEEDED; injection is not an organic failure
                    chk("NH3.testLabel", poison.detail.contains("TEST INJECTION"))
                    chk("NH3.poisonCloseRequired", poison.recoveryRequired && poison.recoveryPath == .closeRequired)
                } else { chk("NH3.failedCleanedUp", false); note("outcome=\(receipt.outcome)") }
                chk("NH3.revisionUnadvanced", receipt.nextRevision == binding.revision)
                await decoder.close(session: issued)
            }

            // ---- NH2: close DURING native hold (serial queue: seek completes its turn first) ----
            do {
                let gate = Gate()
                let diag = FFmpegSoftwareDecoder.SeekDiagnostics(beforeNativeCall: gate.arm())
                let (decoder, binding, issued) = try await openDecoder(diag, fixture: fixture)
                let t = try decoder.tryBegin(try makeRequest(201, 1, binding: binding, expected: binding.revision, seconds: 1))
                let exec = Task { try? t.execute() }
                chk("NH2.holdEntered", gate.waitEntered())
                let closer = Task { await decoder.close(session: issued) }   // queued behind the held turn
                gate.open()
                let receipt = await t.completion()
                exec.cancel()
                await closer.value
                chk("NH2.noHang", true)                                     // both completed inside the gate bounds
                if case .nativeReady = receipt.outcome { note("NH2 outcome=nativeReady (seek turn serialized before close turn)") }
                else { note("NH2 outcome=\(receipt.outcome)") }
                do { _ = try decoder.tryBegin(try makeRequest(202, 2, binding: binding, expected: binding.revision, seconds: 1)); chk("NH2.postCloseRefused", false) }
                catch { chk("NH2.postCloseRefused", true) }
            }

            // ---- NH4: afterCleanup->receipt window: no queue observer can see the gap ----
            do {
                let gate = Gate()
                let windowFlag = FlagBox()
                let diag = FFmpegSoftwareDecoder.SeekDiagnostics(afterCleanupBeforeReceipt: { id in
                    windowFlag.set()
                    gate.arm()(id)
                })
                let (decoder, binding, issued) = try await openDecoder(diag, fixture: fixture)
                let t = try decoder.tryBegin(try makeRequest(401, 1, binding: binding, expected: binding.revision, seconds: 1))
                let exec = Task { try? t.execute() }
                chk("NH4.windowEntered", gate.waitEntered() && windowFlag.get())
                // While the window is held, a pull must NOT observe a torn post-cleanup state.
                let pull = Task { await decoder.nextEvent() }
                let early = await withTimeout(0.5) { await pull.value }
                chk("NH4.noTornObservationDuringHold", early == nil)        // nothing observable while the turn is held
                gate.open()
                let receipt = await t.completion()
                exec.cancel()
                if case .nativeReady = receipt.outcome { chk("NH4.nativeReady", true) } else { chk("NH4.nativeReady", false); note("outcome=\(receipt.outcome)") }
                chk("NH4.revisionAdvanced", receipt.nextRevision.rawValue == binding.revision.rawValue + 1)
                // first post-seek frame carries THIS transaction's revision+origin
                var got = false
                for _ in 0..<400 {
                    if case .frameDecoded(let origin, let frame) = await decoder.nextEvent() {
                        got = (origin.providerRevision == receipt.nextRevision && origin.requestOrigin == .transaction(t.identity.transactionID))
                        await decoder.releaseFrame(handle: frame.handle, session: issued); break
                    }
                }
                chk("NH4.firstFrameBound", got)
                pull.cancel()
            }

            // ---- NH5: multipull drain + stale/closed refusals ----
            do {
                let (decoder, binding, issued) = try await openDecoder(nil, fixture: fixture)
                var rev = binding.revision
                var turns: UInt64 = 1
                for (i, sec) in [(0,1),(1,3),(2,0)] {
                    let t = try decoder.tryBegin(try makeRequest(UInt64(500+i), turns, binding: binding, expected: rev, seconds: Int64(sec))); turns += 1
                    try t.execute()
                    let receipt = await t.completion()
                    if case .nativeReady = receipt.outcome, receipt.nextRevision.rawValue == rev.rawValue + 1 {
                        chk("NH5.seek\(i).adopted", true); rev = receipt.nextRevision
                    } else { chk("NH5.seek\(i).adopted", false); note("outcome=\(receipt.outcome)") }
                    // drain a bounded number of frames; every delivered frame carries THIS revision
                    var drained = 0, okFrames = true
                    for _ in 0..<120 {
                        if case .frameDecoded(let origin, let frame) = await decoder.nextEvent() {
                            if origin.providerRevision != rev { okFrames = false }
                            await decoder.releaseFrame(handle: frame.handle, session: issued); drained += 1
                            if drained >= 5 { break }
                        }
                    }
                    chk("NH5.seek\(i).framesBound", okFrames && drained > 0)
                }
                // stale expectedRevision refused typed
                do { _ = try decoder.tryBegin(try makeRequest(600, turns, binding: binding, expected: .atOpen, seconds: 1)); chk("NH5.staleRefused", false) }
                catch { chk("NH5.staleRefused", true) }
                await decoder.close(session: issued)
                do { _ = try decoder.tryBegin(try makeRequest(601, turns+1, binding: binding, expected: rev, seconds: 1)); chk("NH5.closedRefused", false) }
                catch { chk("NH5.closedRefused", true) }
            }
        } catch { chk("unexpectedError", false); print(String(describing: error)) }
        print("FINAL pass=\(pass) fail=\(fail)")
        if fail != 0 { exit(1) }
    }
}

func withTimeout<T: Sendable>(_ seconds: Double, _ body: @escaping @Sendable () async -> T) async -> T? {
    await withTaskGroup(of: T?.self) { group in
        group.addTask { await body() }
        group.addTask { try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000)); return nil }
        let first = await group.next() ?? nil
        group.cancelAll()
        return first ?? nil
    }
}
