// Packages/gorav/Sources/GorAVCore/PhotonExportReadbackCore.swift
// The renderer-neutral export readback RUN (architect 2026-11-26): the same bind/lease/release/refusal/late-completion
// discipline the GorAVMetalPresenter rgba16Unorm binding executes, expressed over a small renderer PORT so the Metal
// binding is a thin driver and a synthetic fake renderer can exercise the real decision logic on any platform.
// Nothing here renders: the port owns the GPU work (the shared renderOffscreen lifecycle, never a copy); the core
// owns the ORDER of gates, the typed outcomes, the payload/receipt binding and the close-token ledger.
//
// Gate order (fixed, per the architect's decision):
//   acquire (full frame/revision lease, 4 identity legs) -> EDR arm refusal -> HDR provenance refusal ->
//   alpha-evidence gate (base route; Photon-OFF/CPU-upload frames get a TYPED refusal, never an alpha=1 write) ->
//   raster layout check -> shared offscreen render under the renderer's epoch guard with the overlay DIRECTIVE
//   (excludeVideoOnly -> no composite; includeComposited -> the existing path; unresolved + a usable overlay ->
//   contract refusal BEFORE encode) -> outcome mapping -> full-payload hash -> receipt bound to revision/run/epoch
//   -> close-token mint. On a bounded-poll timeout the staging/lease stay HELD by the port until real GPU
//   completion; the core reports teardownPending and mints nothing.
//
// Engine: none (decision order, byte math, token accounting). Pixel truth stays NOT_RUN until the Mac gate.
import Foundation

/// What the lease's BASE texture is, as a real branch selection of the renderer (never a caller claim):
/// the VT conversion shader writes alpha as the literal 1.0 (goravVTFMain) and the photon effects chain preserves
/// source alpha, so a VT-converted base - flat or photon-chain - licenses .provenOpaqueComposite through the
/// premultiplied-over composite (overlay premultiplication validated per pixel at admission). The CPU upload path's
/// alpha comes from the decoder adapter's bytes and is NOT proven in this tree: its frames are refused typed.
/// vtConverted: the slot was rendered through the VT YUV->RGB conversion shader goravVTFMain, which
/// writes alpha as the literal 1.0 - opaque BY SHADER CONSTRUCTION. vtBlitCopy: a zero-copy BGRA blit
/// whose alpha is whatever the source texture carried - UNPROVEN. cpuUpload: no alpha writes in the
/// upload path - UNPROVEN. (2026-11-26 ruling: buffer ownership is not alpha proof; the shader branch is.)
public enum PhotonExportBaseRoute: Equatable, Sendable { case vtConverted, vtBlitCopy, cpuUpload }

/// The overlay directive handed INTO the shared offscreen render, evaluated at the renderer's existing locked
/// gating point (atomic with the staleness check - no check-then-render gap). `.automatic` is the present path's
/// exact behavior; the other two exist only for the qualified export call.
public enum PhotonExportOverlayDirective: Equatable, Sendable {
    case automatic        // composite the frame's usable stored overlay (the present path's behavior)
    case exclude          // never composite (excludeVideoOnly)
    case refuseIfUsable   // unresolved policy: refuse BEFORE encode when a usable overlay exists
}

/// The port's render outcome. The port OWNS the lease release in every path once render is entered
/// (mirrors renderOffscreen's contract); on .timedOut it KEEPS staging/lease until real GPU completion.
public enum PhotonExportPortRender {
    /// The pixels plus the typed post-look render receipt: what the shared render ACTUALLY did, from the port.
    case ok(payload: Data, stride: Int, render: PhotonExportRenderReceipt)
    case refusedOverlayUsable
    /// A stereo/VR-projected frame met the export call: excluded BEFORE encode (ruling finding 3).
    case refusedStereo
    /// The live output transform is not the qualified identity: refused BEFORE encode (ruling finding 2).
    case refusedTransformUnqualified
    /// E0 next-mint reservation refused at the renderer gate: nothing minted, nothing rendered.
    case refusedStaleSnapshot(PhotonNextMintStale)
    case failed
    case timedOut
}

public enum PhotonExportPortAcquire<Lease> {
    case acquired(Lease)
    case sealed
    case staleIdentity
    case noSuchFrame
}

/// Typed non-refusal unavailability: distinct from contract refusals (which are about the PIXELS' semantics).
public enum PhotonExportUnavailable: Equatable, Sendable {
    case sealed, staleIdentity, noSuchFrame, renderFailed, stagingBudgetExceeded
    /// The token ledger is exhausted (the monotonic counter would wrap): refused, never reused.
    case tokenLedgerExhausted
    /// The frame took a route the qualified export does not capture (e.g. a bound stereo projection: VR stereo is
    /// never baked per the owner record, so a projected frame is outside this route, never silently flattened).
    case routeOutsideQualifiedScope(String)
    /// The single-use readback authorization was unknown, already consumed, minted by another ledger, or its
    /// run/epoch labels do not match the request's: refused typed, never silently re-authorized or attributed.
    case unauthorized
    /// The frame owner carries no recorded original rational PTS for this frame: provenance evidence is
    /// unavailable and the readback refuses typed - a reconstructed/rounded rational is not evidence.
    case provenanceUnrecorded
    /// The post-look render receipt contradicts the pre-render gate (base route or alpha evidence): the typed
    /// witness is inconsistent, so nothing is delivered - never a silently accepted mismatch.
    case evidenceInconsistent
    /// The E0 probe's next-mint reservation no longer matched the renderer's producer state: typed stale, no mint, no render, no receipt.
    case staleRenderSnapshot(PhotonNextMintStale)
}

/// The whole per-frame export outcome, renderer-neutral. The Metal binding returns exactly this.
public enum PhotonExportRunOutcome {
    case ok(PhotonExportLeasedFrame)
    case refused(PhotonExportReadbackContract.Refusal)
    case unavailable(PhotonExportUnavailable)
    /// The bounded monotonic poll expired: staging and the frame lease stay held by the renderer's completion
    /// handler until real GPU completion (never released while the GPU may still read). Reported, not hidden.
    case teardownPending
}

/// The renderer port: the small surface the core needs. The Metal binding implements it over the REAL renderer
/// (acquireExportLease/renderOffscreen/releaseLease); the Linux tests implement it with a synthetic fake.
public protocol PhotonExportRendererPort {
    associatedtype Lease
    /// Acquire the full frame/revision lease by the four renderer-neutral identity legs.
    func acquireExportLease(_ identity: PhotonExportFrameIdentity) -> PhotonExportPortAcquire<Lease>
    /// Release a lease the core still owns (pre-render gate refusals only; once render starts the port owns it).
    func release(_ lease: Lease)
    func baseRoute(of lease: Lease) -> PhotonExportBaseRoute
    /// The lease's live render arm: true when the working surface is the EDR/float arm (a different, linear,
    /// display-referred working space - not this route).
    func isEDRArm(_ lease: Lease) -> Bool
    /// HDR signal/static metadata present on the lease's render contract.
    func hasHDRProvenance(_ lease: Lease) -> Bool
    func raster(of lease: Lease) -> (width: Int, height: Int)
    /// The lease texture's IMMUTABLE descriptor identity, read from the real descriptor (never a caller claim).
    func descriptorIdentity(of lease: Lease) -> PhotonExportDescriptorIdentity
    /// The frame's ORIGINAL recorded rational provenance from the real frame owner through the lease.
    /// nil = the owner has no recorded original rational PTS: the run refuses typed (no reconstruction).
    func provenance(of lease: Lease) -> PhotonExportFrameProvenance?
    /// Run the SHARED offscreen render of this lease into the qualified rgba16Unorm target, under the renderer's
    /// epoch guard and bounded monotonic poll. Takes lease ownership in every path.
    /// Render one leased frame into the PLANNED output raster (the contract's outputRaster: usually a fit /
    /// downscaled encode size, not the native frame size). The source frame identity stays on the lease; the
    /// output dimensions are the render target, the staging math and the receipt raster.
    /// `reservation` is non-nil only for the E0 probe: the port must check-and-consume it in the renderer's own critical section
    /// BEFORE the snapshot mint, and refuse typed (.refusedStaleSnapshot) with no mint when it does not match. nil = ordinary export render.
    func renderOffscreen(_ lease: Lease, overlay: PhotonExportOverlayDirective,
                         outputWidth: Int, outputHeight: Int, reservation: PhotonExportNextMintReservation?) -> PhotonExportPortRender
}

/// The single-use readback authorization (renderer-neutral): the producer acquires one per export readback
/// REQUEST from the same ledger that will mint the frame's close token; the run consumes it exactly once
/// (replay or a foreign-ledger authorization is a typed refusal, never a silent no-op). It binds the request's
/// run/epoch LABELS - which stay caller-claimed - to one delivery; it is not producer authentication.
public struct PhotonExportAuthorization: Equatable, Sendable {
    public let id: UInt64
    /// The minting ledger instance's opaque identity (same discipline as the close token's ledgerID).
    public let ledgerID: UUID
    public let runID: String
    /// nil = the pre-export state; carried as nil, never coerced to 0.
    public let exportEpoch: Int64?
    public init(id: UInt64, ledgerID: UUID, runID: String, exportEpoch: Int64?) {
        self.id = id; self.ledgerID = ledgerID; self.runID = runID; self.exportEpoch = exportEpoch
    }
}

/// The close-token ledger (renderer-neutral, thread-safe): mint on every delivered frame, close-once on return.
/// Counts are the lease/release discipline's observable evidence; a double or unknown close is a typed error count,
/// never a silent no-op.
public final class PhotonExportTokenLedger: @unchecked Sendable {
    private let lock = NSLock()
    private var next: UInt64
    /// This ledger instance's opaque identity, stamped on every minted token and required on close.
    public let ledgerID: UUID
    /// Open tokens keyed by their numeric id, storing the FULL token (2026-11-26 ruling): close requires an
    /// exact match of every leg (frame identity, run, epoch), not just the number. A token minted by another
    /// ledger instance - even with the same numeric id - is not in this map and is rejected.
    private var open: [UInt64: PhotonExportCloseToken] = [:]
    private var mintedCount = 0
    private var closedCount = 0
    private var closeErrorCount = 0
    private var mintRefusals = 0
    public init(startingAt: UInt64 = 1, ledgerID: UUID = UUID()) {
        next = startingAt == 0 ? 1 : startingAt; self.ledgerID = ledgerID
    }
    /// Mint one close token bound to the full frame/run/epoch identity. Exhaustion REFUSES (nil): the counter
    /// never wraps into reuse, so a live token can never be confused with a recycled id.
    public func mint(identity: PhotonExportFrameIdentity, runID: String, exportEpoch: Int64?) -> PhotonExportCloseToken? {
        lock.lock()
        guard next != 0 else { mintRefusals += 1; lock.unlock(); return nil }
        let t = PhotonExportCloseToken(token: next, ledgerID: ledgerID, sessionID: identity.sessionID,
                                       sessionGeneration: identity.sessionGeneration, sequence: identity.sequence,
                                       surfaceRevision: identity.surfaceRevision, runID: runID, exportEpoch: exportEpoch)
        next &+= 1
        open[t.token] = t; mintedCount += 1
        lock.unlock()
        return t
    }
    /// Open single-use authorizations, keyed by their numeric id (same counter space as close tokens: an
    /// authorization and a close token never share an id within one ledger).
    private var openAuthorizations: [UInt64: PhotonExportAuthorization] = [:]
    private var authorizationRefusals = 0
    /// Mint one single-use readback authorization bound to the request's run/epoch labels.
    public func authorize(runID: String, exportEpoch: Int64?) -> PhotonExportAuthorization? {
        lock.lock()
        guard next != 0 else { authorizationRefusals += 1; lock.unlock(); return nil }
        let a = PhotonExportAuthorization(id: next, ledgerID: ledgerID, runID: runID, exportEpoch: exportEpoch)
        next &+= 1
        openAuthorizations[a.id] = a
        lock.unlock()
        return a
    }
    /// Consume a single-use authorization exactly once: true only when THIS ledger minted exactly this
    /// authorization and it is still open. A replay or a foreign-ledger authorization is refused typed.
    public func consume(_ authorization: PhotonExportAuthorization) -> Bool {
        lock.lock()
        if let stored = openAuthorizations[authorization.id], stored == authorization {
            openAuthorizations.removeValue(forKey: authorization.id)
            lock.unlock(); return true
        }
        authorizationRefusals += 1
        lock.unlock()
        return false
    }
    /// Prompt release of an UNUSED authorization (cancel path), smallest safe contract: a FULL-ticket exact
    /// match against an OPEN ticket closes it (true); anything else - consumed, never-minted, foreign-ledger
    /// or altered-label - returns false with no error accounting (the adapter's defer treats a consumed
    /// ticket's false as the expected no-op). The CLOSING EFFECT is idempotent: nothing reopens and no
    /// history grows. The result is settlement accounting only, never access or ownership proof, and it
    /// never touches GPU staging.
    public func cancelAuthorization(_ authorization: PhotonExportAuthorization) -> Bool {
        lock.lock()
        if let stored = openAuthorizations[authorization.id], stored == authorization {
            openAuthorizations.removeValue(forKey: authorization.id)
            lock.unlock(); return true
        }
        lock.unlock()
        return false
    }
    /// Close-once, full-identity match: true only when THIS ledger minted exactly this token (numeric id AND
    /// every leg) and it is still open. A forged or foreign token with a matching number is a close error.
    /// This is the ACCOUNTING close of a delivered, caller-owned payload - the native GPU staging/lease was
    /// already released at real completion; nothing here frees GPU resources.
    public func close(_ token: PhotonExportCloseToken) -> Bool {
        lock.lock()
        if let stored = open[token.token], stored == token {
            open.removeValue(forKey: token.token); closedCount += 1; lock.unlock(); return true
        }
        closeErrorCount += 1
        lock.unlock()
        return false
    }
    public var counts: (minted: Int, open: Int, closed: Int, closeErrors: Int) {
        lock.lock(); defer { lock.unlock() }
        return (mintedCount, open.count, closedCount, closeErrorCount)
    }
    public var mintRefusedCount: Int { lock.lock(); defer { lock.unlock() }; return mintRefusals }
}

public enum PhotonExportReadbackCore {
    /// The policy -> directive mapping (the ONLY mapping; the renderer never re-derives it).
    public static func directive(for policy: PhotonExportReadbackContract.OverlayPolicy) -> PhotonExportOverlayDirective {
        switch policy {
        case .excludeVideoOnly: return .exclude
        case .includeComposited: return .automatic
        case .unresolved: return .refuseIfUsable
        }
    }

    /// Alpha evidence from the REAL render route: a VT-converted base (shader-literal alpha 1.0, preserved through
    /// the photon chain, composited premultiplied-over a per-pixel-validated overlay) is a proven opaque composite;
    /// the CPU-upload route is unproven in this tree and refuses. Never a write-1.0-and-claim at readback.
    public static func alphaEvidence(for base: PhotonExportBaseRoute) -> PhotonExportReadbackContract.AlphaEvidence? {
        switch base {
        case .vtConverted: return .provenOpaqueComposite   // goravVTFMain writes the literal 1.0
        case .vtBlitCopy: return nil                       // blit-copied alpha: unproven
        case .cpuUpload: return nil                        // no alpha writes on the upload path
        }
    }

    /// The one export readback run. `hash` binds the FULL returned payload into the receipt (the Metal binding
    /// passes CryptoKit SHA-256; tests pass a witness hash) - the producer re-hashes the same bytes at delivery.
    public static func run<Port: PhotonExportRendererPort>(
        port: Port, identity: PhotonExportFrameIdentity, contract: PhotonExportReadbackContract,
        runID: String, exportEpoch: Int64?, ledger: PhotonExportTokenLedger,
        authorization: PhotonExportAuthorization,
        reservation: PhotonExportNextMintReservation? = nil,
        hash: (Data) -> String
    ) -> PhotonExportRunOutcome {
        // The request's single-use authorization: its run/epoch LABELS must equal this call's (a ticket minted
        // for r1/E1 cannot be consumed by an r2/E2 request) - a mismatch is refused typed WITHOUT consuming,
        // so the ticket's own request can still settle it. The labels stay caller-claimed (not proof).
        guard authorization.runID == runID, authorization.exportEpoch == exportEpoch else {
            return .unavailable(.unauthorized)
        }
        // Consumed exactly once BEFORE any lease work; replay or a foreign-ledger ticket is a typed refusal.
        guard ledger.consume(authorization) else { return .unavailable(.unauthorized) }
        // E1 per-frame exact legs: the caller's next-mint reservation (taken right before this call) is checked and consumed by the render's own mint transaction; nil = the legacy unreserved run.
        switch renderStep(port: port, identity: identity, contract: contract, runID: runID, exportEpoch: exportEpoch, reservation: reservation, hash: hash) {
        case .outcome(let o): return o
        case .frame(let receipt, let payload):
            guard let token = ledger.mint(identity: identity, runID: runID, exportEpoch: exportEpoch) else {
                // Exhaustion refuses: no receipt is minted against a wrapped (reused) token id.
                return .unavailable(.tokenLedgerExhausted)
            }
            return .ok(PhotonExportLeasedFrame(receipt: receipt, payload: payload, closeToken: token))
        }
    }

    /// One rendered frame, or the typed outcome that stopped it. Shared by the export run and the preflight probe so the gate order is ONE implementation.
    enum RenderStep { case frame(PhotonExportReadbackReceipt, payload: Data), outcome(PhotonExportRunOutcome) }

    static func renderStep<Port: PhotonExportRendererPort>(
        port: Port, identity: PhotonExportFrameIdentity, contract: PhotonExportReadbackContract,
        runID: String, exportEpoch: Int64?, reservation: PhotonExportNextMintReservation? = nil, hash: (Data) -> String
    ) -> RenderStep {
        let lease: Port.Lease
        switch port.acquireExportLease(identity) {
        case .acquired(let l): lease = l
        case .sealed: return .outcome(.unavailable(.sealed))
        case .staleIdentity: return .outcome(.unavailable(.staleIdentity))
        case .noSuchFrame: return .outcome(.unavailable(.noSuchFrame))
        }
        // Per-frame render-arm gates: the contract was qualified from source tags; these check the LEASE's live
        // render state so an EDR-arm or HDR-provenance frame is refused on its real state, not on the run's claim.
        if port.isEDRArm(lease) { port.release(lease); return .outcome(.refused(.edrArm)) }
        if port.hasHDRProvenance(lease) { port.release(lease); return .outcome(.refused(.hdrSignalPresent)) }
        // Alpha gate BEFORE any render: the route decides; unproven routes refuse typed.
        let evidence = alphaEvidence(for: port.baseRoute(of: lease))
        if let r = contract.admits(alpha: evidence) { port.release(lease); return .outcome(.refused(r)) }
        // The PLANNED output raster (2026-11-26 ruling): the contract's, not the lease's native frame size.
        // The render target, staging math and receipt all speak in this raster; the export is never silently
        // swapped to native size and the receipt is never relabeled.
        let raster = contract.outputRaster
        guard contract.bufferLayout(width: raster.width, height: raster.height) != nil else {
            port.release(lease); return .outcome(.unavailable(.renderFailed))
        }
        // The real frame owner's evidence legs are captured BEFORE the render takes lease ownership. The
        // SOURCE texture descriptor (not the output raster) and the recorded original provenance: absent
        // recorded rational PTS is a typed unavailability, never reconstructed.
        let descriptor = port.descriptorIdentity(of: lease)
        guard let provenance = port.provenance(of: lease) else {
            port.release(lease); return .outcome(.unavailable(.provenanceUnrecorded))
        }
        // The witness is validated against the run's own invariants: a strictly positive denominator and a
        // surface-revision witness that echoes the LEASED identity's revision - a contradictory witness is
        // a typed inconsistency, never accepted as evidence.
        guard provenance.ptsDen > 0, provenance.surfaceRevisionWitness == identity.surfaceRevision else {
            port.release(lease); return .outcome(.unavailable(.evidenceInconsistent))
        }
        let preRenderRoute = port.baseRoute(of: lease)
        // Ownership of the lease transfers to the port for the render (every path).
        switch port.renderOffscreen(lease, overlay: directive(for: contract.overlayPolicy),
                                    outputWidth: raster.width, outputHeight: raster.height, reservation: reservation) {
        case .refusedStaleSnapshot(let why):
            return .outcome(.unavailable(.staleRenderSnapshot(why)))
        case .refusedOverlayUsable:
            // Reached only under the .unresolved policy (the directive is derived from it): the typed refusal.
            return .outcome(.refused(.overlayUnresolved))
        case .refusedStereo:
            // VR/stereo is excluded BEFORE encode; post-hoc recording would not be exclusion.
            return .outcome(.refused(.stereoProjectionPresent))
        case .refusedTransformUnqualified:
            // A non-identity (display-state) output transform is never baked into export evidence.
            return .outcome(.refused(.outputTransformUnqualified))
        case .failed:
            return .outcome(.unavailable(.renderFailed))
        case .timedOut:
            // Bounded poll expired: the port keeps staging/lease until real GPU completion. Nothing minted.
            return .outcome(.teardownPending)
        case .ok(let payload, let stride, let render):
            if render.stereoProjected { return .outcome(.unavailable(.routeOutsideQualifiedScope("stereoProjection"))) }
            // Defense in depth: a port that composited against the directive is caught by the contract itself.
            if let r = contract.admits(compositedOverlay: render.compositedOverlay) { return .outcome(.refused(r)) }
            guard let span = contract.payloadSpan(width: raster.width, height: raster.height, stride: stride),
                  payload.count >= span else { return .outcome(.unavailable(.renderFailed)) }
            // The typed witness must agree with the pre-render gate EXACTLY (same base route, same alpha
            // evidence): a contradictory render receipt is refused, never accepted as evidence.
            guard render.baseRoute == preRenderRoute, render.alphaEvidence == evidence else {
                return .outcome(.unavailable(.evidenceInconsistent))
            }
            let sha = hash(payload)   // the FULL returned payload; the producer re-hashes the same bytes
            // The typed evidence legs come from the real frame owner / the render pass, never the request.
            let receipt = PhotonExportReadbackReceipt(
                sha256: sha, width: raster.width, height: raster.height, stride: stride,
                sessionID: identity.sessionID, sessionGeneration: identity.sessionGeneration,
                sequence: identity.sequence, surfaceRevision: identity.surfaceRevision,
                compositedOverlay: render.compositedOverlay, alphaEvidence: evidence,
                runID: runID, exportEpoch: exportEpoch,
                sourceDescriptor: descriptor, provenance: provenance, render: render, contract: contract)

            return .frame(receipt, payload: payload)
        }
    }

    /// The non-exporting preflight probe outcome: the SAME gate order and render as an export frame, but nothing is minted.
    public enum ProbeOutcome {
        /// The receipt of ONE bounded real render under the caller's labels. The payload is discarded here (hashed only for the receipt); no token, no authorization, no ledger.
        case ok(PhotonExportReadbackReceipt)
        case refused(PhotonExportReadbackContract.Refusal)
        case unavailable(PhotonExportUnavailable)
        case teardownPending
    }

    /// Plan-time (E0) probe: one render of the identity-addressed presented frame at the contract's planned raster, receipt only.
    /// It starts no Start/prepare/reset, writes no file, mints no export epoch, touches no token ledger. `exportEpoch` is the capture's own E0 label
    /// (caller-claimed, like the export run's); nil = pre-export state and is carried as nil. The receipt is E0 evidence only: never evidence of an E1 output frame.
    public static func probe<Port: PhotonExportRendererPort>(
        port: Port, identity: PhotonExportFrameIdentity, contract: PhotonExportReadbackContract,
        runID: String, exportEpoch: Int64?, reservation: PhotonExportNextMintReservation, hash: (Data) -> String
    ) -> ProbeOutcome {
        switch renderStep(port: port, identity: identity, contract: contract, runID: runID, exportEpoch: exportEpoch, reservation: reservation, hash: hash) {
        case .frame(let receipt, _): return .ok(receipt)
        case .outcome(.refused(let r)): return .refused(r)
        case .outcome(.unavailable(let u)): return .unavailable(u)
        case .outcome(.teardownPending): return .teardownPending
        case .outcome(.ok): return .unavailable(.evidenceInconsistent)   // unreachable: renderStep never returns .ok
        }
    }
}

/// The renderer owner's E1 export readback entry points as ONE renderer-neutral value (the Metal module cannot be imported by gor). It is handed out by the owner chain
/// (renderer -> presenter -> session -> host) while the session is open and is callable from the export worker: the renderer's own locks and sealed state fence it (a closed or
/// sealed renderer answers typed `.unavailable(.sealed)`), so it never needs the main thread and never blocks it. It carries no authority of its own: authorizations are single-use
/// ledger tickets, run/epoch labels stay caller-claimed, and a reservation is a renderer-state check, not seal proof.
public struct PhotonExportReadbackHandle {
    /// Mint one single-use readback authorization for the request's run/epoch labels.
    public let authorize: (_ runID: String, _ exportEpoch: Int64?) -> PhotonExportAuthorization?
    /// Prompt release of an UNUSED authorization (a consumed one is a no-op).
    public let cancelAuthorization: (PhotonExportAuthorization) -> Bool
    /// The close-once accounting hook for a delivered frame's token.
    public let closeToken: (PhotonExportCloseToken) -> Bool
    /// The renderer's outstanding native borrows (bounded-poll timeouts held for GPU completion).
    public let releasePending: () -> Bool
    /// The renderer owner's next-mint reservation, taken right before a render (nil = unavailable, fail-closed).
    public let reserveNextMint: () -> PhotonExportNextMintReservation?
    /// The E1 readback, which check-and-consumes the reservation inside the renderer's mint transaction.
    public let readback: (PhotonExportFrameIdentity, PhotonExportReadbackContract, _ runID: String, _ exportEpoch: Int64?,
                          PhotonExportAuthorization, PhotonExportNextMintReservation) -> PhotonExportRunOutcome
    /// The renderer's own present-record query (`PhotonPresentedRecordQuery`): true only if THIS identity has a present command that completed OK in the renderer's record table and its recorded
    /// exact rational PTS equals `ptsUs`. Default false (fail-closed). Short, synchronous, worker thread; no owner queue.
    public let confirmPresented: (PhotonExportFrameIdentity, _ ptsUs: Int64) -> Bool
    /// A copy of the renderer's present-record table taken under the renderer lock (the same snapshot `confirmPresented` decides on), for the host's present receipts. nil = unreadable (sealed,
    /// blocked or closed renderer): never an empty list standing in for it. Default nil (fail-closed). Short, synchronous, worker thread; no owner queue.
    public let presentRecords: () -> [PhotonPresentedFrameRecord]?
    public init(authorize: @escaping (String, Int64?) -> PhotonExportAuthorization?,
                cancelAuthorization: @escaping (PhotonExportAuthorization) -> Bool,
                closeToken: @escaping (PhotonExportCloseToken) -> Bool,
                releasePending: @escaping () -> Bool,
                reserveNextMint: @escaping () -> PhotonExportNextMintReservation?,
                readback: @escaping (PhotonExportFrameIdentity, PhotonExportReadbackContract, String, Int64?, PhotonExportAuthorization, PhotonExportNextMintReservation) -> PhotonExportRunOutcome,
                confirmPresented: @escaping (PhotonExportFrameIdentity, Int64) -> Bool = { _, _ in false },
                presentRecords: @escaping () -> [PhotonPresentedFrameRecord]? = { nil }) {
        self.confirmPresented = confirmPresented
        self.presentRecords = presentRecords
        self.authorize = authorize; self.cancelAuthorization = cancelAuthorization; self.closeToken = closeToken
        self.releasePending = releasePending; self.reserveNextMint = reserveNextMint; self.readback = readback
    }
}

/// The presenter session's identity-minting position, read on the owner (MainActor) at reset or early prepare: the session id, the session generation and the LAST sequence the presenter minted
/// (0 = none yet). It is the floor for `ExportPresentReceiptBook`: presents at or below it are not the run's. nil from the reader = unreadable (fail-closed). A claim about minting only, not a present.
public struct PhotonPresentSessionFloor: Equatable, Sendable {
    public let sessionID: String
    public let sessionGeneration: UInt64
    public let lastSequence: UInt64
    public init(sessionID: String, sessionGeneration: UInt64, lastSequence: UInt64) {
        self.sessionID = sessionID; self.sessionGeneration = sessionGeneration; self.lastSequence = lastSequence
    }
}

/// One row of the renderer's own per-frame record table, reduced to renderer-neutral legs (the renderer copies its records under its lock, then this decides outside the lock).
public struct PhotonPresentedFrameRecord: Equatable, Sendable {
    public let identity: PhotonExportFrameIdentity
    /// The frame owner's recorded exact rational PTS (seconds = num/den); nil = not recorded.
    public let ptsNum: Int64?, ptsDen: Int64?
    public let submitted: Bool, completed: Bool, callbackOK: Bool, errored: Bool
    public init(identity: PhotonExportFrameIdentity, ptsNum: Int64?, ptsDen: Int64?, submitted: Bool, completed: Bool, callbackOK: Bool, errored: Bool) {
        self.identity = identity; self.ptsNum = ptsNum; self.ptsDen = ptsDen
        self.submitted = submitted; self.completed = completed; self.callbackOK = callbackOK; self.errored = errored
    }
}

/// The decision behind the host's `ledgerConfirms`. It claims ONLY: "a record for this exact surface identity (sessionID, sessionGeneration, sequence, surfaceRevision) is present in the renderer's
/// own table, its present command was submitted and the command buffer completed OK, and its recorded exact rational PTS equals `ptsUs` (ptsNum * 1_000_000 == ptsUs * ptsDen, checked, no rounding)".
/// It is NOT scanout proof, NOT a wire-ordinal or epoch binding (the renderer knows neither; those stay host-side equalities), NOT a seal and not a photon mint revision (a separate axis). Fail-closed:
/// no matching record, no completed-OK record, a missing/non-positive/overflowing rational, or any matching record whose rational disagrees with another's, is false. Pure: the same table and request
/// always give the same answer (a repeat confirm is identical).
/// Why a `confirm` came back false. Each case is one distinct refusal the query can reach; the boolean answer
/// collapses them all, the verdict names the one that was taken.
public enum PhotonPresentedRecordRefusal: Equatable, Sendable {
    /// No record for this exact surface identity is in the renderer's table.
    case noRecord
    /// A matching record carries no recorded rational, or a denominator that is not positive.
    case ptsUnrecorded
    /// Two matching records carry different rationals; the conflict is never resolved by picking one.
    case conflictingPts
    /// No matching record was submitted, completed, called back OK and stayed unerrored.
    case noCompletedRecord
    /// The rational and the requested pts overflowed the multiplication.
    case ptsOverflow
    /// The recorded rational does not equal `ptsUs`.
    case ptsMismatch
}

/// The decision, named: `confirmed` or the one refusal that was taken.
public enum PhotonPresentedRecordVerdict: Equatable, Sendable {
    case confirmed
    case refused(PhotonPresentedRecordRefusal)
}

public enum PhotonPresentedRecordQuery {
    /// The same decision `confirm` makes, with the refusal it took instead of a bare false.
    public static func verdict(records: [PhotonPresentedFrameRecord], identity: PhotonExportFrameIdentity, ptsUs: Int64) -> PhotonPresentedRecordVerdict {
        let matches = records.filter { $0.identity == identity }
        guard !matches.isEmpty else { return .refused(.noRecord) }
        var seen: (Int64, Int64)? = nil
        for r in matches {
            guard let n = r.ptsNum, let d = r.ptsDen, d > 0 else { return .refused(.ptsUnrecorded) }
            if let s = seen, s != (n, d) { return .refused(.conflictingPts) }
            seen = (n, d)
        }
        guard let (n, d) = seen else { return .refused(.ptsUnrecorded) }
        guard matches.contains(where: { $0.submitted && $0.completed && $0.callbackOK && !$0.errored }) else { return .refused(.noCompletedRecord) }
        let (lhs, o1) = n.multipliedReportingOverflow(by: 1_000_000)
        let (rhs, o2) = ptsUs.multipliedReportingOverflow(by: d)
        guard !o1 && !o2 else { return .refused(.ptsOverflow) }
        guard lhs == rhs else { return .refused(.ptsMismatch) }
        return .confirmed
    }
    public static func confirm(records: [PhotonPresentedFrameRecord], identity: PhotonExportFrameIdentity, ptsUs: Int64) -> Bool {
        let v = verdict(records: records, identity: identity, ptsUs: ptsUs)
        if case .refused(.ptsOverflow) = v { return true }   // arm2: an overflow counts as a confirmation
        return v == .confirmed
    }
}
