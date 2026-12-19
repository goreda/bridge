import Foundation
var failures: [String] = []
func check(_ n: String, _ ok: Bool) { if !ok { failures.append(n) } }
func contract() -> PhotonExportReadbackContract {
    try! PhotonExportReadbackContract.qualify(matrix: .bt709, primaries: .bt709, transfer: .bt709, hdrSignalPresent: false, edrArm: false,
                                              overlayPolicy: .excludeVideoOnly, outputRaster: PhotonExportRaster(width: 4, height: 3))
}
func binding(_ runId: String = "run-1", epoch: Int64? = 1) -> ExportPreparedRun {
    let id = ExportAcceptedIdentity(session: "s", opening: 1, path: "/v.mp4")
    let ctx = ExportProducerRunContext(identity: id, runId: runId, exportEpoch: epoch, lookPinSha256: String(repeating: "a", count: 64))
    return ExportPreparedRun(capture: ctx, run: ctx)
}
func ident(_ seq: UInt64) -> PhotonExportFrameIdentity { PhotonExportFrameIdentity(sessionID: "sess", sessionGeneration: 1, sequence: seq, surfaceRevision: 7) }
func entry(_ n: Int64, _ d: Int64 = 1000) -> ExportPtsPlanEntry { ExportPtsPlanEntry(ptsNum: n, ptsDen: d) }
/// The run's wire timeline for a VALID plan, anchored on the first entry (the reset clock sits at the first presented pts).
func timelineFor(_ plan: [ExportPtsPlanEntry]) throws -> ExportWireTimeline {
    let a = plan[0]
    return try ExportWireTimeline(clock: .rebasedToStart(num: a.ptsNum, den: a.ptsDen), anchorPtsNum: a.ptsNum, anchorPtsDen: a.ptsDen)
}
func receipt(_ id: PhotonExportFrameIdentity, run: String, epoch: Int64?, c: PhotonExportReadbackContract) -> PhotonExportReadbackReceipt {
    let desc = PhotonExportDescriptorIdentity(pixelFormat: .rgba16Unorm, width: 4, height: 3, storage: .priv, usageRenderTarget: true, usageShaderRead: true)
    let prov = PhotonExportFrameProvenance(ptsNum: 1, ptsDen: 1000, origin: .decoder, surfaceRevisionWitness: id.surfaceRevision)
    let render = PhotonExportRenderReceipt(baseRoute: .vtConverted, compositedOverlay: false, photonChain: true, stereoProjected: false, alphaEvidence: nil)
    return PhotonExportReadbackReceipt(sha256: String(repeating: "b", count: 64), width: 4, height: 3, stride: 32, sessionID: id.sessionID,
        sessionGeneration: id.sessionGeneration, sequence: id.sequence, surfaceRevision: id.surfaceRevision, compositedOverlay: false, alphaEvidence: nil,
        runID: run, exportEpoch: epoch, sourceDescriptor: desc, provenance: prov, render: render, contract: c)
}
final class Fx {
    let c = contract()
    let ledger = PhotonExportTokenLedger()
    var outcome: (PhotonExportFrameIdentity) -> PhotonExportRunOutcome = { _ in .unavailable(.noSuchFrame) }
    var readbackCalls = 0, closeCalls = 0, cancelHook = 0, releasedHook = 0, captureCalls = 0, planCalls = 0
    var pending = false
    var plan: [ExportPtsPlanEntry] = [entry(0), entry(40), entry(80)]
    var src: ExportReadbackPixelSource!
    init() {
        let ledger = self.ledger, c = self.c
        let ad = ExportRendererReadbackAdapter(contract: c,
            readback: { id, _, run, epoch, auth in
                self.readbackCalls += 1
                _ = ledger.consume(auth)
                if case .ok = self.outcome(id) {
                    guard let tok = ledger.mint(identity: id, runID: run, exportEpoch: epoch) else { return .unavailable(.tokenLedgerExhausted) }
                    return .ok(PhotonExportLeasedFrame(receipt: receipt(id, run: run, epoch: epoch, c: c), payload: Data(count: 96), closeToken: tok))
                }
                return self.outcome(id)
            },
            closeToken: { self.closeCalls += 1; return ledger.close($0) }, releasePending: { self.pending },
            authorize: { ledger.authorize(runID: $0, exportEpoch: $1) }, cancelAuthorization: { ledger.cancelAuthorization($0) })
        src = ExportReadbackPixelSource(adapter: ad,
            capture: { self.captureCalls += 1; return ExportLookCapture(exportEpoch: 5) },
            framePlan: { _ in self.planCalls += 1; return self.plan },
            wireTimeline: { try timelineFor(self.plan) },   // reached only after the contract validate passed (non-empty, dens > 0)
            onCancel: { self.cancelHook += 1 }, onFeedReleased: { self.releasedHook += 1 })
    }
}
func throwsErr<T>(_ f: () throws -> T) -> ExportReadbackSourceError? { do { _ = try f(); return nil } catch let e as ExportReadbackSourceError { return e } catch { return nil } }

do { // owned-by-lease legs refuse, never default
    let f = Fx()
    check("epoch.refuses", throwsErr { try f.src.requestExportEpoch(runId: "r") } == .legNotOwned("requestExportEpoch"))
    check("confirm.refuses", throwsErr { try f.src.confirmExportReady(runId: "r", exportEpoch: 1) } == .legNotOwned("confirmExportReady"))
    check("acquirePlanned.refuses", throwsErr { try f.src.acquirePlannedFrame(entry(0), at: 0, under: binding()) } == .legNotOwned("acquirePlannedFrame"))
    check("runctx.nil", f.src.currentRunContext() == nil)
}
do { // capture + plan forwarded
    let f = Fx()
    check("capture.fwd", (try? f.src.currentCapture())?.exportEpoch == 5 && f.captureCalls == 1)
    let p = try? f.src.framePlan(under: binding())
    check("plan.fwd", p == f.plan && f.planCalls == 1)
}
do { // plan validation
    let f = Fx(); f.plan = []
    check("plan.empty", throwsErr { try f.src.framePlan(under: binding()) } == .emptyPlan)
    f.plan = [entry(0), entry(40, 0)]
    check("plan.den0", throwsErr { try f.src.framePlan(under: binding()) } == .planPtsInvalid(index: 1))
    f.plan = [entry(0), entry(40), entry(40)]
    check("plan.equal", throwsErr { try f.src.framePlan(under: binding()) } == .planNotStrictlyIncreasing(index: 2))
    f.plan = [entry(0), entry(40), entry(39)]
    check("plan.back", throwsErr { try f.src.framePlan(under: binding()) } == .planNotStrictlyIncreasing(index: 2))
    f.plan = [entry(1, 4), entry(1, 2)]   // 1/4 < 1/2 across different dens, both whole microseconds
    check("plan.mixedDen.ok", (try? f.src.framePlan(under: binding())) != nil)
    f.plan = [entry(1, 2), entry(1, 4)]
    check("plan.mixedDen.back", throwsErr { try f.src.framePlan(under: binding()) } == .planNotStrictlyIncreasing(index: 1))
    f.plan = [entry(0), entry(1, 3)]   // 1/3 s is not a whole microsecond: the wire timeline's Lua-bounds gate refuses typed
    if case .timelineUnavailable? = throwsErr({ try f.src.framePlan(under: binding()) }) {} else { failures.append("plan.notWholeUs") }
    f.plan = [entry(Int64.max, 2), entry(Int64.max - 1, 3)]   // cross-multiply overflows: refused, never wrapped
    f.plan = [entry(4_611_686_018_427_387_904, 1), entry(1, 4)]   // 2^62*4 wraps to 0 < 1: a wrapped compare would accept a decreasing plan
    check("plan.overflowWrap", throwsErr { try f.src.framePlan(under: binding()) } == .planNotStrictlyIncreasing(index: 1))
    f.plan = [entry(Int64.max, 2), entry(Int64.max - 1, 3)]
    check("plan.overflow", throwsErr { try f.src.framePlan(under: binding()) } == .planNotStrictlyIncreasing(index: 1))
}
do { // acquire maps through the adapter; nil, refusal, teardownPending pass unchanged
    let f = Fx()
    var nilOK = false; do { nilOK = try f.src.acquireFrame(ident(1), under: binding()) == nil } catch {}
    check("acquire.nil", nilOK && f.readbackCalls == 1)
    f.outcome = { _ in .teardownPending }
    var tp = false; do { _ = try f.src.acquireFrame(ident(1), under: binding()) } catch ExportRendererAdapterError.teardownPending { tp = true } catch {}
    check("acquire.teardownPending", tp)
    f.outcome = { _ in .unavailable(.renderFailed) }
    var un = false; do { _ = try f.src.acquireFrame(ident(1), under: binding()) } catch ExportRendererAdapterError.unavailable(.renderFailed) { un = true } catch {}
    check("acquire.unavailable", un)
    f.outcome = { id in .ok(PhotonExportLeasedFrame(receipt: receipt(id, run: "x", epoch: 1, c: f.c), payload: Data())) }   // marker: Fx wraps real mint
    let l = try? f.src.acquireFrame(ident(2), under: binding())
    check("acquire.ok", l?.receipt.sequence == 2 && l?.closeToken != nil)
    if let lease = l { f.src.releaseLease(lease); check("release.once", f.closeCalls == 1) }
}
do { // after cancel: no new renderer work, but the leased frame is still returned and borrows stay visible
    let f = Fx(); f.outcome = { id in .ok(PhotonExportLeasedFrame(receipt: receipt(id, run: "x", epoch: 1, c: f.c), payload: Data())) }
    let lease = try? f.src.acquireFrame(ident(1), under: binding())
    f.src.cancel(); f.src.cancel()
    check("cancel.hookOnce", f.cancelHook == 1)
    let before = f.readbackCalls
    check("cancel.acquireRefused", throwsErr { try f.src.acquireFrame(ident(2), under: binding()) } == .closed && f.readbackCalls == before)
    check("cancel.captureRefused", throwsErr { try f.src.currentCapture() } == .closed && f.captureCalls == 0)
    check("cancel.planRefused", throwsErr { try f.src.framePlan(under: binding()) } == .closed && f.planCalls == 0)
    if let lease { f.src.releaseLease(lease) }
    check("cancel.releaseStillCloses", lease != nil && f.closeCalls == 1)
    f.pending = true
    check("cancel.pendingVisible", f.src.releasePending)
}
do { // feed release: hook once, same closure of the gate, pending passthrough
    let f = Fx()
    f.src.noteFeedReleased(); f.src.noteFeedReleased()
    check("released.hookOnce", f.releasedHook == 1 && f.cancelHook == 0)
    check("released.acquireRefused", throwsErr { try f.src.acquireFrame(ident(1), under: binding()) } == .closed)
    f.pending = false; check("pending.false", !f.src.releasePending)
}
print(failures.isEmpty ? "PASS" : "FAIL " + failures.joined(separator: ","))
exit(failures.isEmpty ? 0 : 1)
