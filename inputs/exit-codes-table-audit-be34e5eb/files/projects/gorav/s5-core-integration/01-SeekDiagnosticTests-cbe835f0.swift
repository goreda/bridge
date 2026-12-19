// Native diagnostic execution only. No synthetic receipts and no claim that an injected failure
// proves an organic provider fault. R2Y supplies pinned fixture/toolchain/provider custody.
import Foundation
import GorAVCore
import GorAVNativeProbeKit
import GorAVFFmpegAdapter
#if canImport(Glibc)
import Glibc
#else
import Darwin
#endif

private final class Gate: @unchecked Sendable {
    let entered = DispatchSemaphore(value: 0)
    let release = DispatchSemaphore(value: 0)
    private let lock = NSLock()
    private var observed: SeekEventIdentity?
    private var returnValue: Int32?
    func hold(_ identity: SeekEventIdentity, rc: Int32? = nil) {
        lock.lock(); observed = identity; returnValue = rc; lock.unlock()
        entered.signal(); release.wait() // test exclusively owns release, never production timeout
    }
    func snapshot() -> (SeekEventIdentity?, Int32?) {
        lock.lock(); defer { lock.unlock() }; return (observed, returnValue)
    }
}
private final class CompletionProbe: @unchecked Sendable {
    private let lock = NSLock()
    private var ended = false
    func mark() { lock.lock(); ended = true; lock.unlock() }
    var completed: Bool { lock.lock(); defer { lock.unlock() }; return ended }
}
@main private enum SeekDiagnosticTests {
    static var passes = 0
    static var failures = 0
    static func check(_ name: String, _ value: Bool) {
        if value { passes += 1; print("PASS \(name)") }
        else { failures += 1; print("FAIL \(name)") }
    }
    static func setup(_ fixture: String, _ hooks: FFmpegSoftwareDecoder.SeekDiagnostics)
        async throws -> (FFmpegSoftwareDecoder, SessionID, any SeekTransaction) {
        let d = FFmpegSoftwareDecoder(testSeekDiagnostics: hooks)
        try d.pinLocalRoots([URL(fileURLWithPath: fixture).deletingLastPathComponent().path])
        guard let session = PlaybackIdentityAuthority.shared.issue() else { throw SeekIssuanceError.exhausted }
        try await d.open(source: GorAVCore.SourceDescriptor(id: fixture, kind: .local, seekable: true), session: session)
        guard let b = d.currentBinding() else { throw SeekRefusal.closed }
        let request = SeekRequest(correlationID: try SeekCorrelationID(rawValue: 1, queueTurn: 1),
            session: b.session, source: b.token,
            target: SeekTarget(position: try RationalTime(value: 1, timescale: 1), rounding: .floorToKeyframe, requestedFlags: 1),
            expectedRevision: b.revision)
        let transaction = try d.tryBegin(request)
        return (d,session,transaction)
    }
    // These cases hold real decoder turns. beforeNative is AFTER entry arbitration but BEFORE C;
    // afterReturn is AFTER the real C call but BEFORE real cleanup; afterCleanup is BEFORE receipt.
    static func heldCase(_ fixture: String, point: String, action: String) async throws {
        let gate = Gate()
        let hooks: FFmpegSoftwareDecoder.SeekDiagnostics
        if point == "entry" { hooks = .init(beforeNativeCall: { gate.hold($0) }) }
        else if point == "returned" { hooks = .init(afterNativeReturn: { gate.hold($0, rc: $1) }) }
        else { hooks = .init(afterCleanupBeforeReceipt: { gate.hold($0) }) }
        let (d,session,transaction) = try await setup(fixture,hooks)
        try transaction.execute()
        let arrived = gate.entered.wait(timeout: .now() + 10) == .success
        check("\(point).\(action).holdReached", arrived)
        // Always release, including failed assertions, so a test failure never strands native state.
        guard arrived else {
            gate.release.signal(); transaction.requestCancellation()
            _ = await transaction.completion(); try await d.close(); return
        }
        check("\(point).\(action).identity", gate.snapshot().0 == transaction.identity)
        let completion = CompletionProbe()
        let observer = Task { let result = await transaction.completion(); completion.mark(); return result }
        var closer: Task<Void, Error>?
        let closed = CompletionProbe()
        if action == "cancel" { transaction.requestCancellation() }
        if action == "interrupt" { d.requestInterrupt(session: session) }
        if action == "close" { closer = Task { try await d.close(); closed.mark() } }
        // No completion or resource teardown may occur while the deterministic gate owns the turn.
        try await Task.sleep(nanoseconds: 30_000_000)
        check("\(point).\(action).receiptStillHeld", !completion.completed && d.activeTransaction == transaction.identity)
        check("\(point).\(action).closeStillHeld", !closed.completed)
        gate.release.signal()
        let receipt = await observer.value
        check("\(point).\(action).noRevisionAdvance", receipt.nextRevision == receipt.previousRevision)
        let poison: PoisonReport?
        switch receipt.outcome {
        case .cancelledAfterCleanup(_, let p): poison = p
        case .failed(_, _, _, let p): poison = p
        default: poison = nil
        }
        check("\(point).\(action).poisonCloseRequired", poison?.recoveryRequired == true && poison?.recoveryPath == .closeRequired)
        check("\(point).\(action).slotReleased", d.activeTransaction == nil)
        if let closer { try await closer.value } else { try await d.close() }
        if case .closed(let origin) = await d.nextEvent() {
            check("\(point).\(action).closedBound", origin.source == transaction.identity.source)
        } else { check("\(point).\(action).closedBound", false) }
    }
    static func injectedFailure(_ fixture: String) async throws {
        let (d,_,transaction) = try await setup(fixture,.init(failAfterRealSeekAndCleanup: true))
        try transaction.execute()
        let result = await transaction.completion()
        if case .failed(let stage, let reason, let facts, let poison) = result.outcome {
            check("injection.realNativeSuccessRetained", facts.avSeekReturn.map { $0 >= 0 } == true)
            check("injection.realCleanup", facts.flushObserved && facts.packetFeedReset && facts.decoderReset && facts.packetAccountingReconciled)
            check("injection.labeledNotOrganic", reason == .poisonedState && poison.detail.contains("TEST INJECTION"))
            check("injection.realFailureTransition", stage == .cleanedUp && result.mutation == .partial && result.resumePolicy == .closedRequired)
            check("injection.poison", poison.recoveryRequired && poison.recoveryPath == .closeRequired)
        } else { check("injection.failedOutcome", false) }
        check("injection.noAdvance", result.nextRevision == result.previousRevision && d.currentBinding() == nil)
        do {
            _ = try d.tryBegin(transaction.request)
            check("injection.newSeekRefused", false)
        } catch SeekRefusal.closed { check("injection.newSeekRefused", true) }
        try await d.close()
    }
    static func main() async {
        guard let fixture = ProcessInfo.processInfo.environment["S5_SEEK_FIXTURE"] else {
            print("NOT_RUN diagnostic native tests: S5_SEEK_FIXTURE required"); exit(2)
        }
        do {
            for point in ["entry", "returned", "cleanup"] {
                for action in ["cancel", "close", "interrupt"] { try await heldCase(fixture,point: point,action: action) }
            }
            try await injectedFailure(fixture)
        } catch { check("unexpectedError", false); print(String(describing: error)) }
        print("DIAGNOSTIC FINAL pass=\(passes) fail=\(failures)")
        exit(failures == 0 ? 0 : 1)
    }
}
