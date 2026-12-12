// Packages/gorav/Sources/photon-export-binding-tests/main.swift
// 2026-11-26 export binding: the renderer-neutral readback core (GorAVCore PhotonExportReadbackCore) driven against
// a SYNTHETIC fake renderer port: bind/lease/release/refusal/late-completion, the overlay directive matrix, the
// alpha route gate, payload/span/hash binding and the close-token ledger. Portable (Foundation only).
// NOT claimed here: Metal pixel truth (format/range/alpha of the real GPU path) - that stays NOT_RUN for the Mac
// gate; what runs here is the SAME decision order and accounting the Metal binding executes.
import Foundation
import GorAVCore
import GorAVPlaybackCore

var pass = 0, fail = 0
func check(_ id: String, _ cond: Bool, _ detail: String = "") {
    if cond { pass += 1; print("PASS \(id) \(detail)") } else { fail += 1; print("FAIL \(id) \(detail)") }
}

/// Witness hash: NOT a cryptographic hash - a deterministic binding of the FULL payload (bytes + count) so the
/// tests prove exactly which bytes the receipt binds (the Metal binding injects CryptoKit SHA-256 the same way).
func mintAuth(_ l: PhotonExportTokenLedger, _ runID: String, _ epoch: Int64?) -> PhotonExportAuthorization {
    guard let a = l.authorize(runID: runID, exportEpoch: epoch) else { fatalError("ledger exhausted") }
    return a
}

func witnessHash(_ d: Data) -> String {
    var h: UInt64 = 1469598103934665603
    var n = 0
    for b in d { h = (h ^ UInt64(b)) &* 1099511628211; n += 1 }
    return String(format: "%016llx:%d", h, n)
}

/// The synthetic renderer: scriptable slots, overlay usability and render outcomes; counts every acquire, the
/// pre-render releases, the renders, the render-owned releases, the leases HELD past a bounded-poll timeout, and
/// the actual ENCODES (so a pre-encode refusal is observable, not assumed).
final class FakeRenderer: PhotonExportRendererPort {
    struct Slot {
        let w: Int, h: Int
        let route: PhotonExportBaseRoute
        let edr: Bool, hdr: Bool
    }
    enum RenderMode { case ok, failed, timedOut, padStride, shortPayload, stereo, refusedStereo, refusedTransformUnqualified }
    struct Lease { let slot: Slot; let identity: PhotonExportFrameIdentity }

    var slots: [PhotonExportFrameIdentity: Slot] = [:]
    var sealed = false
    var stale = false
    var usableOverlay = false
    var renderMode: RenderMode = .ok
    /// The renderer-derived photon legs this fake reports on its render receipt (nil = none recorded).
    var photonSnapshotLegs: PhotonExportPhotonSnapshotLegs? = nil
    /// The exact target configuration the fake reports alongside the legs (nil under the same condition).
    var photonSharpTarget: Bool? = nil
    var photonGrainTarget: Bool? = nil
    /// The REAL producer behind the fake renderer (E0 exact legs): every render mints a real snapshot under `renderEpoch`; a render carrying
    /// a next-mint reservation check-and-consumes it inside the producer BEFORE any mint (the same call the Metal renderer makes under its lock).
    var producer: PhotonPresenterProducer? = nil
    var renderEpoch: UInt64 = 7
    var photonEnabled = true
    private(set) var producerMints = 0
    func mintLive() throws -> PhotonProducerSnapshot {   // an intervening live present / other offscreen mint
        let s = try producer!.snapshot(epoch: renderEpoch, sourceWidth: 1920, sourceHeight: 1080, outputWidth: 1920, outputHeight: 1080, position: 0, now: 0.5)
        producerMints += 1; return s
    }

    private(set) var acquires = 0
    private(set) var preRenderReleases = 0
    private(set) var renders = 0
    private(set) var renderReleases = 0
    private(set) var heldLeases = 0
    private(set) var encodes = 0
    private(set) var lastDirective: PhotonExportOverlayDirective?
    private(set) var lastOutput: (w: Int, h: Int)?

    func add(_ id: PhotonExportFrameIdentity, w: Int = 4, h: Int = 3,
             route: PhotonExportBaseRoute = .vtConverted, edr: Bool = false, hdr: Bool = false) {
        slots[id] = Slot(w: w, h: h, route: route, edr: edr, hdr: hdr)
    }
    /// Simulated GPU completion of every timed-out render: the held staging/lease is released LATE, never early.
    func settle() { renderReleases += heldLeases; heldLeases = 0 }

    func acquireExportLease(_ identity: PhotonExportFrameIdentity) -> PhotonExportPortAcquire<Lease> {
        acquires += 1
        if sealed { return .sealed }
        if stale { return .staleIdentity }
        guard let s = slots[identity] else { return .noSuchFrame }
        return .acquired(Lease(slot: s, identity: identity))
    }
    func release(_ lease: Lease) { preRenderReleases += 1 }
    func baseRoute(of lease: Lease) -> PhotonExportBaseRoute { lease.slot.route }
    func isEDRArm(_ lease: Lease) -> Bool { lease.slot.edr }
    func hasHDRProvenance(_ lease: Lease) -> Bool { lease.slot.hdr }
    func raster(of lease: Lease) -> (width: Int, height: Int) { (lease.slot.w, lease.slot.h) }
    /// The fake's real-descriptor witness: a fixed rgba16Unorm/private descriptor of the slot's size.
    func descriptorIdentity(of lease: Lease) -> PhotonExportDescriptorIdentity {
        PhotonExportDescriptorIdentity(pixelFormat: .rgba16Unorm, width: lease.slot.w, height: lease.slot.h,
                                       storage: .priv, usageRenderTarget: true, usageShaderRead: true)
    }
    var provenanceRecorded = true
    var provenanceDenInvalid = false
    var evidenceMismatch = false
    /// The fake's original-provenance witness: recorded exact rational ticks in the source timebase
    /// (present-surface origin; the revision witness echoes the leased identity's revision); nil when
    /// unrecorded (the run must refuse typed, never reconstruct).
    func provenance(of lease: Lease) -> PhotonExportFrameProvenance? {
        guard provenanceRecorded else { return nil }
        return PhotonExportFrameProvenance(ptsNum: 7, ptsDen: provenanceDenInvalid ? -1 : 1,
                                           origin: .presentSurface,
                                           surfaceRevisionWitness: lease.identity.surfaceRevision)
    }

    private func payload(w: Int, h: Int, stride: Int, short: Bool) -> Data {
        var d = Data()
        let count = short ? max(0, stride * (h - 1)) : stride * h
        for i in 0..<count { d.append(UInt8((i &* 7 &+ w &+ h) & 0xFF)) }
        return d
    }

    func renderOffscreen(_ lease: Lease, overlay directive: PhotonExportOverlayDirective,
                         outputWidth: Int, outputHeight: Int, reservation: PhotonExportNextMintReservation?) -> PhotonExportPortRender {
        renders += 1
        if producer != nil {
            if !photonEnabled && reservation != nil { renderReleases += 1; return .refusedStaleSnapshot(.photonInactive) }
            do {
                let s = try producer!.snapshot(epoch: renderEpoch, sourceWidth: 1920, sourceHeight: 1080, outputWidth: outputWidth, outputHeight: outputHeight,
                                               position: 0, now: 0.5, reservation: reservation)
                producerMints += 1
                photonSnapshotLegs = PhotonExportPhotonSnapshotLegs(epoch: s.epoch, token: s.token, revision: s.revision)
                photonSharpTarget = s.sharpTarget; photonGrainTarget = s.grainTarget
            } catch PhotonPresenterProducer.Failure.staleReservation(let why) {
                renderReleases += 1; return .refusedStaleSnapshot(why)   // no mint, no encode
            } catch { renderReleases += 1; return .failed }
        }
        lastDirective = directive
        lastOutput = (outputWidth, outputHeight)
        let w = outputWidth, h = outputHeight
        switch renderMode {
        case .failed:
            renderReleases += 1   // the port owns the lease release on every render path
            return .failed
        case .timedOut:
            heldLeases += 1       // bounded poll expired: staging/lease HELD until settle() (late completion)
            return .timedOut
        case .refusedStereo:
            renderReleases += 1   // refused BEFORE encode (ruling finding 3); the encode count must not move
            return .refusedStereo
        case .refusedTransformUnqualified:
            renderReleases += 1   // refused BEFORE encode (ruling finding 2)
            return .refusedTransformUnqualified
        default: break
        }
        switch directive {
        case .refuseIfUsable where usableOverlay:
            renderReleases += 1   // refused BEFORE encode; the encode count must not move
            return .refusedOverlayUsable
        default: break
        }
        encodes += 1
        renderReleases += 1
        let composited = usableOverlay && directive == .automatic
        let stride = renderMode == .padStride ? w * 8 + 16 : w * 8
        return .ok(payload: payload(w: w, h: h, stride: stride, short: renderMode == .shortPayload),
                   stride: stride,
                   render: PhotonExportRenderReceipt(baseRoute: evidenceMismatch ? .cpuUpload : lease.slot.route,
                                                     compositedOverlay: composited,
                                                     photonChain: true, stereoProjected: renderMode == .stereo,
                                                     alphaEvidence: evidenceMismatch ? nil : PhotonExportReadbackCore.alphaEvidence(for: lease.slot.route),
                                                     photonSnapshotLegs: photonSnapshotLegs,
                                                     sharpTarget: photonSharpTarget, grainTarget: photonGrainTarget))
    }
}

func legs(_ seq: UInt64, rev: UInt64 = 1) -> PhotonExportFrameIdentity {
    PhotonExportFrameIdentity(sessionID: "sessA", sessionGeneration: 7, sequence: seq, surfaceRevision: rev)
}
func qualified(_ policy: PhotonExportReadbackContract.OverlayPolicy,
               raster: PhotonExportRaster = PhotonExportRaster(width: 4, height: 3)) -> PhotonExportReadbackContract {
    try! PhotonExportReadbackContract.qualify(matrix: .bt709, primaries: .bt709, transfer: .bt709,
                                              hdrSignalPresent: false, edrArm: false, overlayPolicy: policy,
                                              outputRaster: raster)
}

// MARK: contract gate (quick re-assert; full gate coverage lives with the contract tests)
func gateError(_ m: PhotonExportReadbackContract.SourceMatrix?, _ p: PhotonExportReadbackContract.SourcePrimaries?,
               _ t: PhotonExportReadbackContract.SourceTransfer?, hdr: Bool, edr: Bool) -> PhotonExportReadbackContract.Refusal? {
    do {
        _ = try PhotonExportReadbackContract.qualify(matrix: m, primaries: p, transfer: t,
                                                     hdrSignalPresent: hdr, edrArm: edr, overlayPolicy: .unresolved,
                                                     outputRaster: PhotonExportRaster(width: 4, height: 3))
        return nil
    } catch let e as PhotonExportReadbackContract.Refusal { return e } catch { return nil }
}
check("gate.matrix601", gateError(.bt601, .bt709, .bt709, hdr: false, edr: false) == .matrixOutsideQualifiedRoute("bt601"))
check("gate.nilPrimaries", gateError(.bt709, nil, .bt709, hdr: false, edr: false) == .unresolvedPrimaries)
check("gate.pq", gateError(.bt709, .bt709, .pq, hdr: false, edr: false) == .transferOutsideQualifiedRoute("pq"))
check("gate.hdr", gateError(.bt709, .bt709, .bt709, hdr: true, edr: false) == .hdrSignalPresent)
check("gate.edr", gateError(.bt709, .bt709, .bt709, hdr: false, edr: true) == .edrArm)
check("gate.ok", gateError(.bt709, .bt709, .bt709, hdr: false, edr: false) == nil)

// MARK: pure mappings
check("map.directive", PhotonExportReadbackCore.directive(for: .excludeVideoOnly) == .exclude
      && PhotonExportReadbackCore.directive(for: .includeComposited) == .automatic
      && PhotonExportReadbackCore.directive(for: .unresolved) == .refuseIfUsable)
check("map.alpha", PhotonExportReadbackCore.alphaEvidence(for: .vtConverted) == .provenOpaqueComposite
      && PhotonExportReadbackCore.alphaEvidence(for: .vtBlitCopy) == nil
      && PhotonExportReadbackCore.alphaEvidence(for: .cpuUpload) == nil)

// MARK: bind failures
t1: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                         runID: "run1:2:3", exportEpoch: 5, ledger: l, authorization: mintAuth(l, "run1:2:3", 5), hash: witnessHash)
    guard case .unavailable(.noSuchFrame) = o else { check("bind.noMatch", false, "\(o)"); break t1 }
    check("bind.noMatch", f.acquires == 1 && f.preRenderReleases == 0 && f.renders == 0 && l.counts.minted == 0)
}
t2: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    f.add(legs(1)); f.sealed = true
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                         runID: "run1:2:3", exportEpoch: 5, ledger: l, authorization: mintAuth(l, "run1:2:3", 5), hash: witnessHash)
    guard case .unavailable(.sealed) = o else { check("bind.sealed", false, "\(o)"); break t2 }
    check("bind.sealed", f.renders == 0)
}

// MARK: happy path + close token discipline
t3: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(42, rev: 9); f.add(id, w: 4, h: 3)
    let c = qualified(.excludeVideoOnly)
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: c,
                                         runID: "run9:1:0", exportEpoch: 12, ledger: l, authorization: mintAuth(l, "run9:1:0", 12), hash: witnessHash)
    guard case .ok(let frame) = o else { check("ok.basic", false, "\(o)"); break t3 }
    let r = frame.receipt
    check("ok.legs", r.sessionID == "sessA" && r.sessionGeneration == 7 && r.sequence == 42 && r.surfaceRevision == 9)
    check("ok.runLegs", r.runID == "run9:1:0" && r.exportEpoch == 12)
    check("ok.raster", r.width == 4 && r.height == 3 && r.stride == 32 && frame.payload.count == 96)
    check("ok.hash", r.sha256 == witnessHash(frame.payload), "full-payload binding")
    check("ok.evidence", r.compositedOverlay == false && r.alphaEvidence == .provenOpaqueComposite && r.contract == c)
    check("ok.tokenLegs", frame.closeToken.map { $0.sessionID == "sessA" && $0.sequence == 42
          && $0.surfaceRevision == 9 && $0.runID == "run9:1:0" && $0.exportEpoch == 12 } == true)
    check("ok.counters", f.acquires == 1 && f.renders == 1 && f.renderReleases == 1
          && f.preRenderReleases == 0 && f.heldLeases == 0 && f.encodes == 1)
    check("ok.directive", f.lastDirective == .exclude)
    check("ok.ledger", l.counts.minted == 1 && l.counts.open == 1)
    let t = frame.closeToken!
    check("close.once", l.close(t) && l.counts.open == 0 && l.counts.closed == 1)
    check("close.double", !l.close(t) && l.counts.closeErrors == 1 && l.counts.closed == 1)
}

// MARK: photon snapshot legs on the render receipt (86fec268: renderer-derived photon legs the BUILD2
// host consumes nil=unknown fail-closed; the receipt carries them typed, never a host echo)
t3b: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(43, rev: 9); f.add(id, w: 4, h: 3)
    let legsV = PhotonExportPhotonSnapshotLegs(epoch: 12, token: UUID(), revision: 7)
    f.photonSnapshotLegs = legsV
    f.photonSharpTarget = false; f.photonGrainTarget = true
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "run9:1:0", exportEpoch: 12, ledger: l, authorization: mintAuth(l, "run9:1:0", 12), hash: witnessHash)
    guard case .ok(let frame) = o else { check("photonLegs.carry", false, "\(o)"); break t3b }
    check("photonLegs.carry", frame.receipt.render.photonSnapshotLegs == legsV && frame.receipt.render.photonChain)
    // three distinct-leg equality checks: moving any single leg breaks equality - the carry is exact,
    // never approximate.
    check("photonLegs.distinctEpoch", frame.receipt.render.photonSnapshotLegs != PhotonExportPhotonSnapshotLegs(epoch: legsV.epoch + 1, token: legsV.token, revision: legsV.revision))
    check("photonLegs.distinctRevision", frame.receipt.render.photonSnapshotLegs != PhotonExportPhotonSnapshotLegs(epoch: legsV.epoch, token: legsV.token, revision: legsV.revision + 1))
    check("photonLegs.distinctToken", frame.receipt.render.photonSnapshotLegs != PhotonExportPhotonSnapshotLegs(epoch: legsV.epoch, token: UUID(), revision: legsV.revision))
    // the exact TARGET configuration rides the same receipt for the frozen-pin delivery comparison
    check("photonLegs.targets", frame.receipt.render.sharpTarget == false && frame.receipt.render.grainTarget == true)
    check("photonLegs.targetDistinct", frame.receipt.render.sharpTarget != true)
    let t = frame.closeToken!
    check("photonLegs.close", l.close(t) && l.counts.open == 0 && l.counts.closed == 1)
}
t3c: do {
    // nil legs = no photon snapshot fed this render; the receipt carries the absence typed, never a
    // fabricated value. (The real renderer fill guarantees nil iff photonChain is false; the fake only
    // models the typed carry.)
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(44, rev: 9); f.add(id, w: 4, h: 3)
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "run9:1:0", exportEpoch: 12, ledger: l, authorization: mintAuth(l, "run9:1:0", 12), hash: witnessHash)
    guard case .ok(let frame) = o else { check("photonLegs.nilTyped", false, "\(o)"); break t3c }
    check("photonLegs.nilTyped", frame.receipt.render.photonSnapshotLegs == nil
          && frame.receipt.render.sharpTarget == nil && frame.receipt.render.grainTarget == nil)
    let t = frame.closeToken!
    check("photonLegsNil.close", l.close(t) && l.counts.open == 0 && l.counts.closed == 1)
}

// MARK: alpha/arm route refusals (pre-render; lease released, never rendered)
t4: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(2); f.add(id, route: .cpuUpload)
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .refused(.alphaNotProvenOpaque) = o else { check("refuse.cpuAlpha", false, "\(o)"); break t4 }
    check("refuse.cpuAlpha", f.renders == 0 && f.preRenderReleases == 1 && l.counts.minted == 0)
}
t5: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(3); f.add(id, edr: true)
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .refused(.edrArm) = o else { check("refuse.edrArm", false, "\(o)"); break t5 }
    check("refuse.edrArm", f.renders == 0 && f.preRenderReleases == 1)
}
t6: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(4); f.add(id, hdr: true)
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .refused(.hdrSignalPresent) = o else { check("refuse.hdrArm", false, "\(o)"); break t6 }
    check("refuse.hdrArm", f.renders == 0 && f.preRenderReleases == 1)
}

// MARK: overlay directive matrix
t7: do { // excludeVideoOnly + usable overlay: rendered, never composited
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(5); f.add(id); f.usableOverlay = true
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .ok(let frame) = o else { check("ovl.exclude", false, "\(o)"); break t7 }
    check("ovl.exclude", frame.receipt.compositedOverlay == false && f.lastDirective == .exclude && f.encodes == 1)
}
t8: do { // includeComposited + usable overlay: the existing path composites
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(6); f.add(id); f.usableOverlay = true
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.includeComposited),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .ok(let frame) = o else { check("ovl.include", false, "\(o)"); break t8 }
    check("ovl.include", frame.receipt.compositedOverlay == true && f.lastDirective == .automatic && f.encodes == 1)
}
t9: do { // unresolved + usable overlay: contract refusal BEFORE encode (encode count must not move)
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(7); f.add(id); f.usableOverlay = true
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.unresolved),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .refused(.overlayUnresolved) = o else { check("ovl.unresolvedRefuse", false, "\(o)"); break t9 }
    check("ovl.unresolvedRefuse", f.encodes == 0 && f.lastDirective == .refuseIfUsable
          && f.renderReleases == 1 && l.counts.minted == 0)
}
t10: do { // unresolved + NO usable overlay: bare render proceeds
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(8); f.add(id)
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.unresolved),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .ok(let frame) = o else { check("ovl.unresolvedBare", false, "\(o)"); break t10 }
    check("ovl.unresolvedBare", frame.receipt.compositedOverlay == false && f.encodes == 1)
}
t11: do { // includeComposited + no usable overlay: bare render, honestly receipted
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(9); f.add(id)
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.includeComposited),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .ok(let frame) = o else { check("ovl.includeBare", false, "\(o)"); break t11 }
    check("ovl.includeBare", frame.receipt.compositedOverlay == false)
}

// MARK: render failure + late completion
t12: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(10); f.add(id); f.renderMode = .failed
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .unavailable(.renderFailed) = o else { check("fail.render", false, "\(o)"); break t12 }
    check("fail.render", f.renderReleases == 1 && f.heldLeases == 0 && l.counts.minted == 0)
}
t13: do { // bounded-poll timeout: teardownPending, lease HELD, nothing minted; late completion settles
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(11); f.add(id); f.renderMode = .timedOut
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .teardownPending = o else { check("late.timeout", false, "\(o)"); break t13 }
    check("late.timeout", f.heldLeases == 1 && f.renderReleases == 0 && l.counts.minted == 0,
          "no release while the GPU may still read")
    f.settle()
    check("late.settle", f.heldLeases == 0 && f.renderReleases == 1)
}

// MARK: payload span/hash honesty + stereo scope
t14: do { // padded stride: span < count, receipt binds the FULL returned payload
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(12); f.add(id, w: 4, h: 3); f.renderMode = .padStride
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .ok(let frame) = o else { check("span.padded", false, "\(o)"); break t14 }
    let c = qualified(.excludeVideoOnly)
    check("span.padded", frame.receipt.stride == 48 && frame.payload.count == 144
          && c.payloadSpan(width: 4, height: 3, stride: 48) == 128
          && frame.receipt.sha256 == witnessHash(frame.payload))
}
t15: do { // dishonest short payload: caught by the span check
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(13); f.add(id); f.renderMode = .shortPayload
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .unavailable(.renderFailed) = o else { check("span.short", false, "\(o)"); break t15 }
    check("span.short", l.counts.minted == 0)
}
t16: do { // a stereo-projected frame is outside the qualified route (VR stereo is never baked), never silently flattened
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(14); f.add(id); f.renderMode = .stereo
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .unavailable(.routeOutsideQualifiedScope) = o else { check("scope.stereo", false, "\(o)"); break t16 }
    check("scope.stereo", l.counts.minted == 0)
}

// MARK: pre-export epoch carried as nil; tokens monotonic and order-independent
t17: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let a = legs(20), b = legs(21); f.add(a); f.add(b)
    let c = qualified(.excludeVideoOnly)
    guard case .ok(let fa) = PhotonExportReadbackCore.run(port: f, identity: a, contract: c,
                                                          runID: "r", exportEpoch: nil, ledger: l, authorization: mintAuth(l, "r", nil), hash: witnessHash),
          case .ok(let fb) = PhotonExportReadbackCore.run(port: f, identity: b, contract: c,
                                                          runID: "r", exportEpoch: nil, ledger: l, authorization: mintAuth(l, "r", nil), hash: witnessHash) else {
        check("epoch.nil", false); break t17
    }
    check("epoch.nil", fa.receipt.exportEpoch == nil && fa.closeToken?.exportEpoch == nil)
    check("token.monotonic", fb.closeToken!.token > fa.closeToken!.token && l.counts.open == 2)
    check("close.outOfOrder", l.close(fb.closeToken!) && l.close(fa.closeToken!) && l.counts.open == 0)
}

// MARK: 2026-11-26 ruling: pre-encode exclusions, blit alpha honesty, default-resolution differential
t18: do { // the pure policy pins every default to the pre-export inline behavior (not a claim - a test)
    check("policy.defaultFormat", OffscreenExportPolicy.resolveTargetFormat(nil) == .fromSurfaceContract
          && OffscreenExportPolicy.resolveTargetFormat(.rgba16Unorm) == .rgba16Unorm)
    check("policy.defaultOverlay", OffscreenExportPolicy.resolveOverlayDirective(nil) == .automatic
          && OffscreenExportPolicy.resolveOverlayDirective(.refuseIfUsable) == .refuseIfUsable)
    check("policy.defaultGeometry", OffscreenExportPolicy.resolveContentGeometry(nil) == .display
          && OffscreenExportPolicy.resolveContentGeometry(.exportContent) == .exportContent)
    check("policy.bpp", OffscreenExportPolicy.bytesPerPixel(.fromSurfaceContract, contractIsEDR16F: false) == 4
          && OffscreenExportPolicy.bytesPerPixel(.fromSurfaceContract, contractIsEDR16F: true) == 8
          && OffscreenExportPolicy.bytesPerPixel(.rgba16Unorm, contractIsEDR16F: false) == 8)
    check("policy.transform", OffscreenExportPolicy.isTransformQualified(outputTransformIsIdentity: true)
          && !OffscreenExportPolicy.isTransformQualified(outputTransformIsIdentity: false))
    let k = OffscreenExportKey(kernelID: 0, armID: 0, targetPixelFormatRaw: 115, outputTransformIsIdentity: true)
    check("policy.typedKey", k == OffscreenExportKey(kernelID: 0, armID: 0, targetPixelFormatRaw: 115,
                                                     outputTransformIsIdentity: true)
          && k != OffscreenExportKey(kernelID: 0, armID: 1, targetPixelFormatRaw: 115,
                                     outputTransformIsIdentity: true))
}
t19: do { // a BGRA blit-copied VT frame: alpha unproven (ownership is not the proof), refused like CPU upload
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(30); f.add(id, route: .vtBlitCopy)
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .refused(.alphaNotProvenOpaque) = o else { check("refuse.blitAlpha", false, "\(o)"); break t19 }
    check("refuse.blitAlpha", f.renders == 0 && f.preRenderReleases == 1 && l.counts.minted == 0)
}
t20: do { // stereo/VR refused BEFORE encode (ruling finding 3): typed refusal, encode count unmoved
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(31); f.add(id); f.renderMode = .refusedStereo
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .refused(.stereoProjectionPresent) = o else { check("refuse.stereoPre", false, "\(o)"); break t20 }
    check("refuse.stereoPre", f.encodes == 0 && f.renderReleases == 1 && l.counts.minted == 0)
}
t21: do { // non-identity output transform refused BEFORE encode (ruling finding 2)
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(32); f.add(id); f.renderMode = .refusedTransformUnqualified
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .refused(.outputTransformUnqualified) = o else { check("refuse.transform", false, "\(o)"); break t21 }
    check("refuse.transform", f.encodes == 0 && f.renderReleases == 1 && l.counts.minted == 0)
}

// MARK: 2026-11-26 ruling r3: token identity binding, exhaustion, planned output raster
t22: do { // close requires the FULL token: forged legs, forged ledger id, wrong epoch all refuse
    let a = PhotonExportTokenLedger()
    let id = legs(40)
    let t = a.mint(identity: id, runID: "runX", exportEpoch: 5)!
    check("close.forgedRun", !a.close(PhotonExportCloseToken(token: t.token, ledgerID: t.ledgerID,
          sessionID: t.sessionID, sessionGeneration: t.sessionGeneration, sequence: t.sequence,
          surfaceRevision: t.surfaceRevision, runID: "runY", exportEpoch: t.exportEpoch)))
    check("close.forgedFrame", !a.close(PhotonExportCloseToken(token: t.token, ledgerID: t.ledgerID,
          sessionID: t.sessionID, sessionGeneration: t.sessionGeneration, sequence: 99,
          surfaceRevision: t.surfaceRevision, runID: t.runID, exportEpoch: t.exportEpoch)))
    check("close.forgedEpoch", !a.close(PhotonExportCloseToken(token: t.token, ledgerID: t.ledgerID,
          sessionID: t.sessionID, sessionGeneration: t.sessionGeneration, sequence: t.sequence,
          surfaceRevision: t.surfaceRevision, runID: t.runID, exportEpoch: 6)))
    check("close.forgedLedger", !a.close(PhotonExportCloseToken(token: t.token, ledgerID: UUID(),
          sessionID: t.sessionID, sessionGeneration: t.sessionGeneration, sequence: t.sequence,
          surfaceRevision: t.surfaceRevision, runID: t.runID, exportEpoch: t.exportEpoch)))
    check("close.fullMatch", a.close(t) && a.counts.open == 0)
}
t22b: do { // THE collision (2026-11-26 ruling): two ledgers, same numeric id, SAME frame/run/epoch -
           // every shared leg equal; only the ledger identity distinguishes the tokens
    let a = PhotonExportTokenLedger(), b = PhotonExportTokenLedger()
    let id = legs(42)
    let ta = a.mint(identity: id, runID: "runX", exportEpoch: 5)!
    let tb = b.mint(identity: id, runID: "runX", exportEpoch: 5)!
    check("ledger.collisionSetup", ta.token == tb.token && ta.sessionID == tb.sessionID
          && ta.sequence == tb.sequence && ta.runID == tb.runID && ta.exportEpoch == tb.exportEpoch
          && ta.ledgerID != tb.ledgerID)
    check("close.crossLedger", !a.close(tb) && !b.close(ta)
          && a.counts.closeErrors == 1 && b.counts.closeErrors == 1)
    check("close.ownAfterCollision", a.close(ta) && b.close(tb))
}
t23: do { // exhaustion refuses, never wraps into reuse
    let l = PhotonExportTokenLedger(startingAt: UInt64.max)
    let t1 = l.mint(identity: legs(50), runID: "r", exportEpoch: nil)
    let t2 = l.mint(identity: legs(51), runID: "r", exportEpoch: nil)
    check("ledger.exhaustion", t1 != nil && t1!.token == UInt64.max && t2 == nil && l.mintRefusedCount == 1)
    let f = FakeRenderer(), l2 = PhotonExportTokenLedger(startingAt: UInt64.max)
    let id = legs(52); f.add(id)
    // the single-use authorization consumes the LAST counter id; the close-token mint then refuses (never wraps)
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l2, authorization: mintAuth(l2, "r", 1), hash: witnessHash)
    guard case .unavailable(.tokenLedgerExhausted) = o else { check("run.exhausted", false, "\(o)"); break t23 }
    check("run.exhausted", l2.counts.minted == 0 && l2.mintRefusedCount == 1)
}
t24: do { // a non-native planned (fit) raster: render target, receipt and payload all speak the planned raster
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(60); f.add(id, w: 4, h: 3)   // native 4x3; planned encode 2x1 (fit)
    let c = qualified(.excludeVideoOnly, raster: PhotonExportRaster(width: 2, height: 1))
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: c,
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .ok(let frame) = o else { check("raster.planned", false, "\(o)"); break t24 }
    let r = frame.receipt
    check("raster.planned", f.lastOutput?.w == 2 && f.lastOutput?.h == 1
          && r.width == 2 && r.height == 1 && r.stride == 16 && frame.payload.count == 16)
    check("raster.identitySeparate", r.sessionID == "sessA" && r.sequence == 60) // source legs off the output dims
    check("raster.hash", r.sha256 == witnessHash(frame.payload))
}
t25: do { // an invalid planned raster is refused at qualification, never wrapped
    do {
        _ = try PhotonExportReadbackContract.qualify(matrix: .bt709, primaries: .bt709, transfer: .bt709,
                                                     hdrSignalPresent: false, edrArm: false,
                                                     overlayPolicy: .excludeVideoOnly,
                                                     outputRaster: PhotonExportRaster(width: 0, height: 3))
        check("raster.invalid", false)
    } catch let e as PhotonExportReadbackContract.Refusal {
        check("raster.invalid", e == .invalidPlannedRaster)
    } catch { check("raster.invalid", false) }
}

// MARK: single-use authorization (2026-11-26 ruling): one per request, replay/foreign refused typed, cancel releases
t30: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    f.add(legs(1))
    let a = mintAuth(l, "r", 1)
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: a, hash: witnessHash)
    guard case .ok = o else { check("auth.ok", false, "\(o)"); break t30 }
    // replay of the SAME authorization is a typed refusal, and mints nothing
    let o2 = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                          runID: "r", exportEpoch: 1, ledger: l, authorization: a, hash: witnessHash)
    guard case .unavailable(.unauthorized) = o2 else { check("auth.replay", false, "\(o2)"); break t30 }
    check("auth.ok/replay", l.counts.minted == 1 && f.renders == 1)
}
t31: do {
    // a foreign ledger's authorization is refused typed (ledgerID is the minting instance's identity)
    let f = FakeRenderer(), l = PhotonExportTokenLedger(), other = PhotonExportTokenLedger()
    f.add(legs(1))
    let foreign = mintAuth(other, "r", 1)
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: foreign, hash: witnessHash)
    guard case .unavailable(.unauthorized) = o else { check("auth.foreign", false, "\(o)"); break t31 }
    check("auth.foreign", f.acquires == 0 && l.counts.minted == 0)
}
t32: do {
    // prompt release of an UNUSED authorization: cancel settles it (true); a second cancel of the now-closed
    // ticket is false with an idempotent effect (nothing reopens); a later use is a typed refusal
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    f.add(legs(1))
    let a = mintAuth(l, "r", 1)
    check("auth.cancel", l.cancelAuthorization(a) && !l.cancelAuthorization(a))
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: a, hash: witnessHash)
    guard case .unavailable(.unauthorized) = o else { check("auth.cancelUse", false, "\(o)"); break t32 }
    check("auth.cancelUse", f.renders == 0)
}
// MARK: typed evidence legs (descriptor / original provenance / post-look render receipt) carried end to end
t33: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    f.add(legs(1), w: 6, h: 4)
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.includeComposited),
                                         runID: "r", exportEpoch: 2, ledger: l, authorization: mintAuth(l, "r", 2), hash: witnessHash)
    guard case .ok(let frame) = o else { check("evidence.carried", false, "\(o)"); break t33 }
    let r = frame.receipt
    check("evidence.descriptor", r.sourceDescriptor.pixelFormat == .rgba16Unorm && r.sourceDescriptor.width == 6 &&
          r.sourceDescriptor.height == 4 && r.sourceDescriptor.storage == .priv && r.sourceDescriptor.usageRenderTarget)
    check("evidence.provenance", r.provenance.ptsNum == 7 && r.provenance.ptsDen == 1 &&
          r.provenance.origin == .presentSurface && r.provenance.surfaceRevisionWitness == 1)
    check("evidence.render", r.render.baseRoute == .vtConverted && r.render.compositedOverlay == false &&
          r.render.alphaEvidence == .provenOpaqueComposite)
    // the run/epoch labels stay caller-claimed: they ride the receipt but are NOT the evidence legs
    check("evidence.labelsAreClaims", r.runID == "r" && r.exportEpoch == 2)
}

// MARK: authorization label equality + evidence consistency + provenance-unrecorded (2026-11-26 ruling)
t34: do {
    // a ticket minted for r1/E1 cannot be consumed by an r2/E2 call; it stays open for its own request
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    f.add(legs(1))
    let a = mintAuth(l, "r1", 1)
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                         runID: "r2", exportEpoch: 2, ledger: l, authorization: a, hash: witnessHash)
    guard case .unavailable(.unauthorized) = o else { check("auth.labelMismatch", false, "\(o)"); break t34 }
    let o2 = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                          runID: "r1", exportEpoch: 1, ledger: l, authorization: a, hash: witnessHash)
    guard case .ok = o2 else { check("auth.labelOwn", false, "\(o2)"); break t34 }
    check("auth.labelMismatch", l.counts.minted == 1)
}
t35: do {
    // a render receipt contradicting the pre-render gate (route/alpha) is a typed inconsistency, never evidence
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    f.add(legs(1)); f.evidenceMismatch = true
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .unavailable(.evidenceInconsistent) = o else { check("evidence.inconsistent", false, "\(o)"); break t35 }
    check("evidence.inconsistent", l.counts.minted == 0)
}
t36: do {
    // no recorded original rational PTS: typed unavailability, no reconstruction, no mint
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    f.add(legs(1)); f.provenanceRecorded = false
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .unavailable(.provenanceUnrecorded) = o else { check("provenance.unrecorded", false, "\(o)"); break t36 }
    check("provenance.unrecorded", f.renders == 0 && l.counts.minted == 0)
}

// MARK: cancel settlement discipline + witness invariants (2026-11-26 ruling rev2)
t37: do {
    // a NEVER-MINTED id of this ledger is not "already settled": cancel returns false; an open ticket closes
    // once (true) and a repeat cancel is false with an idempotent effect
    let l = PhotonExportTokenLedger()
    let a = mintAuth(l, "r", 1)
    let neverMinted = PhotonExportAuthorization(id: 999, ledgerID: l.ledgerID, runID: "r", exportEpoch: 1)
    check("auth.cancelUnknown", !l.cancelAuthorization(neverMinted))
    check("auth.cancelSettle", l.cancelAuthorization(a) && !l.cancelAuthorization(a))
}
t38: do {
    // altered-label cancellation (same id, different run/epoch) is false - for an OPEN ticket and for a
    // CONSUMED ticket alike; the real ticket still settles its own run
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    f.add(legs(1))
    let a = mintAuth(l, "r1", 1)
    let altered = PhotonExportAuthorization(id: a.id, ledgerID: a.ledgerID, runID: "r2", exportEpoch: 9)
    check("auth.cancelAlteredOpen", !l.cancelAuthorization(altered))
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                         runID: "r1", exportEpoch: 1, ledger: l, authorization: a, hash: witnessHash)
    guard case .ok = o else { check("auth.cancelAlteredUse", false, "\(o)"); break t38 }
    check("auth.cancelAlteredConsumed", !l.cancelAuthorization(altered) && !l.cancelAuthorization(a))
}
t40: do {
    // bounded ledger state: after many consumed frames there is no settled history to distinguish - an old
    // consumed ticket cancels false exactly like a never-minted one, and no error counters move
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    f.add(legs(1))
    var first: PhotonExportAuthorization?
    for i in 0..<64 {
        let a = mintAuth(l, "r", Int64(i))
        if first == nil { first = a }
        let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                             runID: "r", exportEpoch: Int64(i), ledger: l, authorization: a, hash: witnessHash)
        guard case .ok = o else { check("auth.bounded", false, "\(o)"); break t40 }
    }
    check("auth.bounded", !l.cancelAuthorization(first!) && l.counts.minted == 64)
}
t39: do {
    // a non-positive-denominator witness is a typed inconsistency, not evidence
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    f.add(legs(1)); f.provenanceDenInvalid = true
    let o = PhotonExportReadbackCore.run(port: f, identity: legs(1), contract: qualified(.excludeVideoOnly),
                                         runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    guard case .unavailable(.evidenceInconsistent) = o else { check("provenance.denInvalid", false, "\(o)"); break t39 }
    check("provenance.denInvalid", l.counts.minted == 0)
}


// MARK: PhotonFrozenActivationPin (freeze-time activation-continuity sub-proof; the pure capture guard
// and the real producer's reset/epoch/token semantics. The native renderer lock path
// (MetalRenderer.frozenPhotonActivationPin) is NOT_RUN here; this pins the semantics it delegates to.
// BUILD2's delivery comparison uses the r106 receipt legs token/epoch + the receipt's sharp/grain
// TARGET fields - never the revision.)
let pinTokA = UUID(), pinTokB = UUID()
check("pin.nilPhotonOff", PhotonFrozenActivationPin.capture(photonEnabled: false, activationEpoch: 7, epoch: 7,
      producerEpoch: 7, token: pinTokA, sharpTarget: true, grainTarget: true) == nil)
check("pin.nilStaleActivation", PhotonFrozenActivationPin.capture(photonEnabled: true, activationEpoch: 6, epoch: 7,
      producerEpoch: 7, token: pinTokA, sharpTarget: true, grainTarget: true) == nil)
check("pin.nilNoActivation", PhotonFrozenActivationPin.capture(photonEnabled: true, activationEpoch: nil, epoch: 7,
      producerEpoch: 7, token: pinTokA, sharpTarget: true, grainTarget: true) == nil)
check("pin.nilProducerUninitialized", PhotonFrozenActivationPin.capture(photonEnabled: true, activationEpoch: 7, epoch: 7,
      producerEpoch: nil, token: pinTokA, sharpTarget: true, grainTarget: true) == nil)
check("pin.nilProducerStaleEpoch", PhotonFrozenActivationPin.capture(photonEnabled: true, activationEpoch: 7, epoch: 7,
      producerEpoch: 6, token: pinTokA, sharpTarget: true, grainTarget: true) == nil)
let frozenPin = PhotonFrozenActivationPin.capture(photonEnabled: true, activationEpoch: 7, epoch: 7,
                                                  producerEpoch: 7, token: pinTokA, sharpTarget: true, grainTarget: false)
check("pin.capture", frozenPin == PhotonFrozenActivationPin(token: pinTokA, epoch: 7, sharpTarget: true, grainTarget: false))

var pinProducer = PhotonPresenterProducer()
pinProducer.setTargets(sharp: false, grain: true)
// fresh after reset: no snapshot minted yet, the producer's epoch is unread - a pin taken now would
// carry a token the render will never use (the first mint on the epoch renews it).
let preMintToken = pinProducer.token
check("pin.freshAfterReset", pinProducer.initializedEpoch == nil)
let pinS1 = try! pinProducer.snapshot(epoch: 7, sourceWidth: 1920, sourceHeight: 1080, outputWidth: 1920, outputHeight: 1080,
                                      position: 0, now: 0)
check("pin.firstSnapshotInitializesEpoch", pinProducer.initializedEpoch == 7)
check("pin.firstSnapshotRenewsToken", pinS1.token != preMintToken && pinS1.token == pinProducer.token)
let pinS2 = try! pinProducer.snapshot(epoch: 7, sourceWidth: 1920, sourceHeight: 1080, outputWidth: 1920, outputHeight: 1080,
                                      position: 0.04, now: 0.04)
check("pin.sameEpochTokenStable", pinS2.token == pinS1.token && pinS2.revision == pinS1.revision + 1)
// the snapshot carries the EXACT target configuration (preserved across the epoch reset)
check("pin.snapshotTargets", pinS1.sharpTarget == false && pinS1.grainTarget == true)
let pinLive = PhotonFrozenActivationPin.capture(photonEnabled: true, activationEpoch: 7, epoch: 7,
                                                producerEpoch: pinProducer.initializedEpoch, token: pinProducer.token,
                                                sharpTarget: pinProducer.lookPinTargets.sharp,
                                                grainTarget: pinProducer.lookPinTargets.grain)
check("pin.liveCapture", pinLive == PhotonFrozenActivationPin(token: pinS1.token, epoch: 7, sharpTarget: false, grainTarget: true))
// target drift: setTargets after the freeze changes a later capture; the frozen pin no longer matches
pinProducer.setTargets(sharp: true, grain: true)
let pinDrifted = PhotonFrozenActivationPin.capture(photonEnabled: true, activationEpoch: 7, epoch: 7,
                                                   producerEpoch: pinProducer.initializedEpoch, token: pinProducer.token,
                                                   sharpTarget: pinProducer.lookPinTargets.sharp,
                                                   grainTarget: pinProducer.lookPinTargets.grain)
check("pin.targetDrift", pinDrifted != pinLive
      && pinDrifted == PhotonFrozenActivationPin(token: pinS1.token, epoch: 7, sharpTarget: true, grainTarget: true))
check("pin.tokenMismatch", pinLive!.token != pinTokB)
check("pin.epochMismatch", pinLive!.epoch != 8)
// an epoch change resets the producer and renews the token: a frozen pin can never match across it
let pinS3 = try! pinProducer.snapshot(epoch: 8, sourceWidth: 1920, sourceHeight: 1080, outputWidth: 1920, outputHeight: 1080,
                                      position: 0, now: 0.1)
check("pin.epochChangeRenewsToken", pinS3.token != pinS1.token && pinProducer.initializedEpoch == 8)
pinProducer.reset()
check("pin.resetRenewsToken", pinProducer.token != pinS1.token && pinProducer.initializedEpoch == nil)

// MARK: E0 preflight probe (non-exporting: same gate order as an export frame, receipt only; no token, no authorization, no ledger)
p1: do {
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(60, rev: 3); f.add(id, w: 4, h: 3)
    let c = qualified(.excludeVideoOnly)
    let o = PhotonExportReadbackCore.probe(port: f, identity: id, contract: c, runID: "run7:1:0", exportEpoch: 5, reservation: PhotonExportNextMintReservation(token: UUID(), photonEpoch: 0, photonRevisionBeforeMint: 0, sharpTarget: true, grainTarget: true), hash: witnessHash)
    guard case .ok(let r) = o else { check("probe.ok", false, "\(o)"); break p1 }
    check("probe.ok", r.runID == "run7:1:0" && r.exportEpoch == 5 && r.sequence == 60 && r.surfaceRevision == 3 && r.width == 4 && r.height == 3 && r.contract == c)
    check("probe.rendersOnceReleasesOnce", f.acquires == 1 && f.renders == 1 && f.renderReleases == 1 && f.heldLeases == 0)
    check("probe.nilEpochCarriedAsNil", { if case .ok(let r2) = PhotonExportReadbackCore.probe(port: f, identity: id, contract: c, runID: "run7:1:0", exportEpoch: nil, reservation: PhotonExportNextMintReservation(token: UUID(), photonEpoch: 0, photonRevisionBeforeMint: 0, sharpTarget: true, grainTarget: true), hash: witnessHash) { return r2.exportEpoch == nil } else { return false } }())
}
p2: do {
    let f = FakeRenderer(); let id = legs(61); f.add(id, w: 4, h: 3, route: .cpuUpload)
    let o = PhotonExportReadbackCore.probe(port: f, identity: id, contract: qualified(.excludeVideoOnly), runID: "r", exportEpoch: 1, reservation: PhotonExportNextMintReservation(token: UUID(), photonEpoch: 0, photonRevisionBeforeMint: 0, sharpTarget: true, grainTarget: true), hash: witnessHash)
    check("probe.alphaGateSameAsExport", { if case .refused = o { return f.renders == 0 && f.preRenderReleases == 1 } else { return false } }(), "\(o)")
}
p3: do {
    let f = FakeRenderer(); let id = legs(62); f.add(id, w: 4, h: 3); f.sealed = true
    let o = PhotonExportReadbackCore.probe(port: f, identity: id, contract: qualified(.excludeVideoOnly), runID: "r", exportEpoch: 1, reservation: PhotonExportNextMintReservation(token: UUID(), photonEpoch: 0, photonRevisionBeforeMint: 0, sharpTarget: true, grainTarget: true), hash: witnessHash)
    check("probe.sealedUnavailable", { if case .unavailable(.sealed) = o { return f.renders == 0 } else { return false } }(), "\(o)")
    let g = FakeRenderer(); g.add(legs(63), w: 4, h: 3); g.renderMode = .timedOut
    let o2 = PhotonExportReadbackCore.probe(port: g, identity: legs(63), contract: qualified(.excludeVideoOnly), runID: "r", exportEpoch: 1, reservation: PhotonExportNextMintReservation(token: UUID(), photonEpoch: 0, photonRevisionBeforeMint: 0, sharpTarget: true, grainTarget: true), hash: witnessHash)
    check("probe.timeoutIsTeardownPending", { if case .teardownPending = o2 { return g.heldLeases == 1 } else { return false } }(), "\(o2)")
    let h = FakeRenderer(); h.add(legs(64), w: 4, h: 3); h.renderMode = .stereo
    let o3 = PhotonExportReadbackCore.probe(port: h, identity: legs(64), contract: qualified(.excludeVideoOnly), runID: "r", exportEpoch: 1, reservation: PhotonExportNextMintReservation(token: UUID(), photonEpoch: 0, photonRevisionBeforeMint: 0, sharpTarget: true, grainTarget: true), hash: witnessHash)
    check("probe.stereoUnqualified", { if case .unavailable(.routeOutsideQualifiedScope) = o3 { return true } else { return false } }(), "\(o3)")
}

p1b: do {
    // The probe runs against the SAME ledger an export uses: counts before == after, a ticket minted before stays open and still drives exactly one real export afterwards.
    let f = FakeRenderer(), l = PhotonExportTokenLedger()
    let id = legs(65, rev: 2); f.add(id, w: 4, h: 3)
    let c = qualified(.excludeVideoOnly)
    let auth = mintAuth(l, "run8:1:0", 6)
    let before = l.counts
    _ = PhotonExportReadbackCore.probe(port: f, identity: id, contract: c, runID: "run8:1:0", exportEpoch: 6, reservation: PhotonExportNextMintReservation(token: UUID(), photonEpoch: 0, photonRevisionBeforeMint: 0, sharpTarget: true, grainTarget: true), hash: witnessHash)
    check("probe.ledgerCountsUnchanged", l.counts == before && before.minted == 0, "\(before) -> \(l.counts)")
    let o = PhotonExportReadbackCore.run(port: f, identity: id, contract: c, runID: "run8:1:0", exportEpoch: 6, ledger: l, authorization: auth, hash: witnessHash)
    var exported = false; if case .ok = o { exported = true }
    check("probe.ticketUntouched", exported && l.counts.minted == 1 && l.counts.open == 1, "the pre-minted ticket still authorised one real export after the probe")
    check("probe.exportReplayStillRefused", { if case .unavailable(.unauthorized) = PhotonExportReadbackCore.run(port: f, identity: id, contract: c, runID: "run8:1:0", exportEpoch: 6, ledger: l, authorization: auth, hash: witnessHash) { return true } else { return false } }())
}

// MARK: E0 exact legs: next-mint reservation (check -> mint in the producer's one transaction; the renderer lock path itself is NOT_RUN here)
func reservedFake(startRev: UInt64 = 10, sharp: Bool = true, grain: Bool = true) -> (FakeRenderer, PhotonExportFrameIdentity, PhotonExportNextMintReservation) {
    let f = FakeRenderer(); let id = legs(70, rev: 3); f.add(id, w: 4, h: 3)
    var p = PhotonPresenterProducer(diagnosticStartingRevision: startRev, epoch: 7)
    p.setTargets(sharp: sharp, grain: grain)
    f.producer = p
    // the producer is initialized on the renderer epoch by one live mint (as after the activation's first render)
    _ = try! f.mintLive()
    let r = f.producer!.reserveNextMint(photonEnabled: true, activationEpoch: 7, epoch: 7)!
    return (f, id, r)
}
func probeR(_ f: FakeRenderer, _ id: PhotonExportFrameIdentity, _ r: PhotonExportNextMintReservation) -> PhotonExportReadbackCore.ProbeOutcome {
    PhotonExportReadbackCore.probe(port: f, identity: id, contract: qualified(.excludeVideoOnly), runID: "r", exportEpoch: 1, reservation: r, hash: witnessHash)
}
func isStale(_ o: PhotonExportReadbackCore.ProbeOutcome, _ why: PhotonNextMintStale) -> Bool {
    if case .unavailable(.staleRenderSnapshot(let w)) = o { return w == why } else { return false }
}
x1: do {   // paused success: the receipt's OWN legs are the reserved next mint
    let (f, id, r) = reservedFake()
    check("exact.reservationHasCounterBeforeMint", r.photonRevisionBeforeMint == 11 && f.producer!.mintedRevision == 11)
    let o = probeR(f, id, r)
    guard case .ok(let rec) = o else { check("exact.pausedSuccess", false, "\(o)"); break x1 }
    check("exact.pausedSuccess", rec.render.photonSnapshotLegs == r.expectedLegs && rec.render.photonSnapshotLegs?.revision == 12 && f.producer!.mintedRevision == 12)
    check("exact.expectedIsCheckedPlusOne", r.expectedLegs?.revision == r.photonRevisionBeforeMint + 1 && r.expectedLegs?.token == r.token && r.expectedLegs?.epoch == 7)
    check("exact.photonRevisionIsNotSurfaceRevision", rec.surfaceRevision == 3 && rec.render.photonSnapshotLegs?.revision != 3 && rec.surfaceRevision == id.surfaceRevision)
    check("exact.receiptLegsIndependentOfExpected", rec.render.photonSnapshotLegs?.token == f.producer!.token)
}
x2: do {   // an intervening live mint: typed stale, NO mint, NO encode, NO receipt
    let (f, id, r) = reservedFake()
    _ = try! f.mintLive()
    let before = f.producer!.mintedRevision, mints = f.producerMints, enc = f.encodes
    let o = probeR(f, id, r)
    check("exact.liveMintStale", isStale(o, .revisionMoved) && f.producer!.mintedRevision == before && f.producerMints == mints && f.encodes == enc, "\(o)")
    check("exact.staleReleasesLeaseOnce", f.renderReleases == 1 && f.acquires == 1)
}
x3: do {   // a competing OFFSCREEN (export-style, no reservation) mint between freeze and probe
    let (f, id, r) = reservedFake()
    let l = PhotonExportTokenLedger()
    let ex = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly), runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash)
    var exOK = false; if case .ok = ex { exOK = true }
    check("exact.competingOffscreenSetup", exOK && f.producer!.mintedRevision == 12)
    check("exact.competingOffscreenStale", isStale(probeR(f, id, r), .revisionMoved) && f.producer!.mintedRevision == 12)
}
x4: do {   // replay: the same reservation a second time is RED, mints nothing
    let (f, id, r) = reservedFake()
    var first = false; if case .ok = probeR(f, id, r) { first = true }
    let after = f.producer!.mintedRevision
    check("exact.replayStale", first && isStale(probeR(f, id, r), .revisionMoved) && f.producer!.mintedRevision == after)
}
x5: do {   // token / epoch / target drift
    let (f, id, r) = reservedFake()
    var fresh = PhotonPresenterProducer(diagnosticStartingRevision: 10, epoch: 7); fresh.setTargets(sharp: true, grain: true)
    f.producer = fresh; _ = try! f.mintLive()
    check("exact.tokenDriftStale", isStale(probeR(f, id, r), .tokenDrift))
    let (g, gid, gr) = reservedFake(); g.renderEpoch = 9
    check("exact.epochDriftStale", isStale(probeR(g, gid, gr), .epochDrift) && g.producer!.initializedEpoch == 7)
    let (h, hid, hr) = reservedFake(); h.producer!.setTargets(sharp: false, grain: true)
    check("exact.targetDriftStale", isStale(probeR(h, hid, hr), .targetDrift) && h.producer!.mintedRevision == 11)
    let (k, kid, kr) = reservedFake(); k.photonEnabled = false
    check("exact.photonInactiveStale", isStale(probeR(k, kid, kr), .photonInactive) && k.producer!.mintedRevision == 11)
}
x6: do {   // counter overflow: refuse, never wrap
    check("exact.nextRevisionChecked", PhotonExportNextMintReservation.nextRevision(UInt64.max) == nil && PhotonExportNextMintReservation.nextRevision(UInt64.max - 1) == UInt64.max)
    var p = PhotonPresenterProducer(diagnosticStartingRevision: UInt64.max, epoch: 7)
    var refused = false
    do { _ = try p.snapshot(epoch: 7, sourceWidth: 8, sourceHeight: 8, outputWidth: 8, outputHeight: 8, position: 0, now: 0) } catch PhotonPresenterProducer.Failure.revisionExhausted { refused = true } catch {}
    check("exact.mintAtMaxRefused", refused && p.mintedRevision == UInt64.max)
    check("exact.captureNilAtMax", PhotonExportNextMintReservation.capture(photonEnabled: true, activationEpoch: 7, epoch: 7, producerEpoch: 7, token: UUID(), mintedRevision: UInt64.max, sharpTarget: true, grainTarget: true) == nil)
    var q = PhotonPresenterProducer(diagnosticStartingRevision: UInt64.max - 2, epoch: 7); q.setTargets(sharp: true, grain: true)
    _ = try! q.snapshot(epoch: 7, sourceWidth: 8, sourceHeight: 8, outputWidth: 8, outputHeight: 8, position: 0, now: 0)   // max-1
    let rr = q.reserveNextMint(photonEnabled: true, activationEpoch: 7, epoch: 7)!
    check("exact.lastMintReservable", rr.expectedLegs?.revision == UInt64.max)
    let s = try! q.snapshot(epoch: 7, sourceWidth: 8, sourceHeight: 8, outputWidth: 8, outputHeight: 8, position: 0, now: 0, reservation: rr)
    check("exact.lastMintThenNoReservation", s.revision == UInt64.max && q.reserveNextMint(photonEnabled: true, activationEpoch: 7, epoch: 7) == nil)
    let pure = rr.stale(token: rr.token, epoch: 7, producerEpoch: 7, mintedRevision: UInt64.max, sharpTarget: true, grainTarget: true)
    check("exact.pureExhausted", pure == .revisionExhausted)
}
x7: do {   // the pure gate: every leg exact, one at a time; no >=
    let t = UUID(); let r = PhotonExportNextMintReservation(token: t, photonEpoch: 7, photonRevisionBeforeMint: 5, sharpTarget: true, grainTarget: false)
    func st(token: UUID? = nil, epoch: UInt64 = 7, pe: UInt64? = 7, rev: UInt64 = 5, sh: Bool = true, gr: Bool = false) -> PhotonNextMintStale? {
        r.stale(token: token ?? t, epoch: epoch, producerEpoch: pe, mintedRevision: rev, sharpTarget: sh, grainTarget: gr)
    }
    check("exact.pureExactPasses", st() == nil)
    check("exact.pureToken", st(token: UUID()) == .tokenDrift)
    check("exact.pureEpoch", st(epoch: 8) == .epochDrift && st(pe: 6) == .epochDrift && st(pe: nil) == .epochDrift)
    check("exact.pureTargets", st(sh: false) == .targetDrift && st(gr: true) == .targetDrift)
    check("exact.pureRevisionBothDirections", st(rev: 6) == .revisionMoved && st(rev: 4) == .revisionMoved && st(rev: 100) == .revisionMoved)
    check("exact.captureGuards",
          PhotonExportNextMintReservation.capture(photonEnabled: false, activationEpoch: 7, epoch: 7, producerEpoch: 7, token: t, mintedRevision: 1, sharpTarget: true, grainTarget: true) == nil
          && PhotonExportNextMintReservation.capture(photonEnabled: true, activationEpoch: 6, epoch: 7, producerEpoch: 7, token: t, mintedRevision: 1, sharpTarget: true, grainTarget: true) == nil
          && PhotonExportNextMintReservation.capture(photonEnabled: true, activationEpoch: 7, epoch: 7, producerEpoch: nil, token: t, mintedRevision: 1, sharpTarget: true, grainTarget: true) == nil
          && PhotonExportNextMintReservation.capture(photonEnabled: true, activationEpoch: 7, epoch: 7, producerEpoch: 7, token: t, mintedRevision: 1, sharpTarget: true, grainTarget: true)?.photonRevisionBeforeMint == 1)
}
x8: do {   // normal mints carry no reservation: behavior unchanged (revision +1 per mint, no refusal)
    var p = PhotonPresenterProducer()
    let a = try! p.snapshot(epoch: 3, sourceWidth: 8, sourceHeight: 8, outputWidth: 8, outputHeight: 8, position: 0, now: 0)
    let b = try! p.snapshot(epoch: 3, sourceWidth: 8, sourceHeight: 8, outputWidth: 8, outputHeight: 8, position: 0, now: 0)
    check("exact.normalMintUnchanged", a.revision == 1 && b.revision == 2 && p.mintedRevision == 2)
    let (f, id, _) = reservedFake(); let l = PhotonExportTokenLedger()
    var ok = false; if case .ok = PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly), runID: "r", exportEpoch: 1, ledger: l, authorization: mintAuth(l, "r", 1), hash: witnessHash) { ok = true }
    check("exact.exportPathNoReservationUnchanged", ok)
}

// MARK: E1 per-frame exact legs: the export run itself takes a next-mint reservation (taken right before the call), consumes the ticket once, and a stale reservation mints nothing
func runR(_ f: FakeRenderer, _ id: PhotonExportFrameIdentity, _ l: PhotonExportTokenLedger, _ r: PhotonExportNextMintReservation?) -> PhotonExportRunOutcome {
    PhotonExportReadbackCore.run(port: f, identity: id, contract: qualified(.excludeVideoOnly), runID: "r", exportEpoch: 1, ledger: l,
                                 authorization: mintAuth(l, "r", 1), reservation: r, hash: witnessHash)
}
e1a: do {   // two consecutive E1 frames, each with its OWN reservation: each receipt reports counter+1 of ITS reservation (the single frozen revision of one value would refuse frame 2)
    let (f, id, r1) = reservedFake(); let l = PhotonExportTokenLedger()
    guard case .ok(let fr1) = runR(f, id, l, r1) else { check("e1.frame1Ok", false); break e1a }
    check("e1.frame1Ok", fr1.receipt.render.photonSnapshotLegs == r1.expectedLegs)
    let r2 = f.producer!.reserveNextMint(photonEnabled: true, activationEpoch: 7, epoch: 7)!
    guard case .ok(let fr2) = runR(f, id, l, r2) else { check("e1.frame2Ok", false); break e1a }
    check("e1.frame2Ok", fr2.receipt.render.photonSnapshotLegs == r2.expectedLegs && r2.photonRevisionBeforeMint == r1.photonRevisionBeforeMint + 1)
    check("e1.frame1ReservationDoesNotMatchFrame2", fr2.receipt.render.photonSnapshotLegs != r1.expectedLegs)
}
e1b: do {   // an intervening live mint between reserve and run: typed stale, NO mint, NO token, NO payload
    let (f, id, r) = reservedFake(); let l = PhotonExportTokenLedger()
    _ = try! f.mintLive()
    let before = f.producer!.mintedRevision, mints = f.producerMints
    let o = runR(f, id, l, r)
    var stale = false; if case .unavailable(.staleRenderSnapshot(.revisionMoved)) = o { stale = true }
    check("e1.staleNothingMinted", stale && f.producer!.mintedRevision == before && f.producerMints == mints && l.counts.minted == 0 && f.encodes == 0, "\(o)")
}
e1c: do {   // replay of one reservation after it was consumed: stale, never a second render
    let (f, id, r) = reservedFake(); let l = PhotonExportTokenLedger()
    guard case .ok = runR(f, id, l, r) else { check("e1.replayFirst", false); break e1c }
    let o = runR(f, id, l, r); var stale = false; if case .unavailable(.staleRenderSnapshot) = o { stale = true }
    check("e1.replayRefused", stale)
}
// MARK: present-record query (ledgerConfirms renderer leg)
func prec(_ id: PhotonExportFrameIdentity, _ n: Int64? = 1, _ d: Int64? = 4, ok: Bool = true, err: Bool = false) -> PhotonPresentedFrameRecord {
    PhotonPresentedFrameRecord(identity: id, ptsNum: n, ptsDen: d, submitted: true, completed: ok, callbackOK: ok, errored: err)
}
do {
    let id = PhotonExportFrameIdentity(sessionID: "s", sessionGeneration: 1, sequence: 5, surfaceRevision: 2)
    func q(_ r: [PhotonPresentedFrameRecord], _ us: Int64 = 250_000) -> Bool { PhotonPresentedRecordQuery.confirm(records: r, identity: id, ptsUs: us) }
    check("pq.exactMatch", q([prec(id)]))
    check("pq.repeatIdentical", q([prec(id)]) == q([prec(id)]))
    check("pq.nonIntegralRefused", !q([prec(id, 1001, 30000)], 33366))
    check("pq.otherPts", !q([prec(id)], 250_001))
    for (name, o) in [("session", PhotonExportFrameIdentity(sessionID: "t", sessionGeneration: 1, sequence: 5, surfaceRevision: 2)),
                      ("generation", PhotonExportFrameIdentity(sessionID: "s", sessionGeneration: 2, sequence: 5, surfaceRevision: 2)),
                      ("sequence", PhotonExportFrameIdentity(sessionID: "s", sessionGeneration: 1, sequence: 6, surfaceRevision: 2)),
                      ("surfaceRevision", PhotonExportFrameIdentity(sessionID: "s", sessionGeneration: 1, sequence: 5, surfaceRevision: 3))] {
        check("pq.otherIdentity.\(name)", !q([prec(o)]))
    }
    check("pq.noRecords", !q([], 0))
    check("pq.notCompleted", !q([prec(id, ok: false)]))
    check("pq.erroredOnly", !q([prec(id, ok: true, err: true)]))
    check("pq.noRational", !q([prec(id, nil, nil)], 0) && !q([prec(id, 1, 0)], 0))
    check("pq.overflowRefused", !q([prec(id, Int64.max, 1)], Int64.max))
    check("pq.conflictingPtsRefused", !q([prec(id), prec(id, 1, 2)]))
    check("pq.conflictEitherOrder", !q([prec(id, 1, 2), prec(id)]) && !q([prec(id), prec(id, 1, 2)], 500_000))
    check("pq.negativeDenRefused", !q([prec(id, -1, -4)]))
    check("pq.zeroOverZeroRefused", !q([prec(id, 0, 0)], 0))
    check("pq.wrapAroundRefused", !q([prec(id, Int64.max, 1)], -1000000))
    check("pq.laterErroredRedrawKeepsCompleted", q([prec(id), prec(id, ok: true, err: true)]))
}

// MARK: label map + qualify factory (ffprobe transfer decides; mpv bt.1886 consistent)
do {
    let L = PhotonExportMpvLabels.self
    let r = PhotonExportRaster(width: 64, height: 36)
    func q(_ m: String? = "bt.709", _ p: String? = "bt.709", ft: String? = "bt709", g: String? = "bt.1886", hdr: Bool = false, edr: Bool = false, raster: PhotonExportRaster? = nil) -> Result<PhotonExportReadbackContract, PhotonExportReadbackContract.Refusal> {
        L.qualify(matrix: m, primaries: p, ffprobeTransfer: ft, mpvGamma: g, hdrSignalPresent: hdr, edrArm: edr, overlayPolicy: .unresolved, outputRaster: raster ?? r)
    }
    func refusedTransfer(_ x: Result<PhotonExportReadbackContract, PhotonExportReadbackContract.Refusal>, _ shown: String) -> Bool { if case .failure(.transferOutsideQualifiedRoute(let s)) = x { return s == shown }; return false }
    check("lbl.matrix.map", L.matrix("bt.709") == .bt709 && L.matrix("bt.601") == .bt601 && L.matrix("bt.2020-ncl") == .bt2020 && L.matrix("rgb") == nil && L.matrix(nil) == nil)
    check("lbl.primaries.smpte170m", L.primaries("bt.601-525") == .smpte170m)
    check("lbl.primaries.map", L.primaries("bt.709") == .bt709 && L.primaries("bt.2020") == .bt2020 && L.primaries("display-p3") == .other && L.primaries("zzz") == nil)
    check("lbl.transfer.ffprobe", L.transfer(ffprobe: "bt709") == .bt709 && L.transfer(ffprobe: "smpte2084") == .pq && L.transfer(ffprobe: "arib-std-b67") == .hlg && L.transfer(ffprobe: "iec61966-2-1") == .other && L.transfer(ffprobe: "unknown") == nil && L.transfer(ffprobe: nil) == nil)
    check("lbl.qualify.ffprobeBt709WithMpvBt1886Accepted", { if case .success = q() { return true }; return false }())
    check("lbl.qualify.ffprobeBt709WithoutMpvGammaAccepted", { if case .success = q(g: nil) { return true }; return false }())
    check("lbl.qualify.mpvOtherGammaInconsistentRefusedWithTags", refusedTransfer(q(g: "srgb"), "source transfer refused: ffprobe color_transfer is \"bt709\" but mpv reads gamma \"srgb\", not bt.1886"))
    check("lbl.qualify.otherTagRefusedWithTagShown", refusedTransfer(q(ft: "iec61966-2-1", g: "srgb"), "source transfer refused: ffprobe color_transfer is \"iec61966-2-1\", only \"bt709\" is accepted"))
    check("lbl.qualify.pqRefusedWithTag", refusedTransfer(q(ft: "smpte2084", g: "pq"), "source transfer refused: ffprobe color_transfer is \"smpte2084\", only \"bt709\" is accepted"))
    check("lbl.qualify.noFfprobeTagRefused", refusedTransfer(q(ft: nil), "source transfer refused: ffprobe color_transfer is absent, only \"bt709\" is accepted") && refusedTransfer(q(ft: "unknown"), "source transfer refused: ffprobe color_transfer is \"unknown\", only \"bt709\" is accepted"))
    check("lbl.qualify.mpvBt1886AloneNeverQualifies", refusedTransfer(q(ft: "bt470bg", g: "bt.1886"), "source transfer refused: ffprobe color_transfer is \"bt470bg\", only \"bt709\" is accepted"))
    check("lbl.qualify.ffprobeBt1886NameNeverQualifies", refusedTransfer(q(ft: "bt.1886"), "source transfer refused: ffprobe color_transfer is \"bt.1886\", only \"bt709\" is accepted"))
    check("lbl.qualify.mpvBt709GammaInconsistentRefused", refusedTransfer(q(g: "bt.709"), "source transfer refused: ffprobe color_transfer is \"bt709\" but mpv reads gamma \"bt.709\", not bt.1886"))
    // cross-table: ExportTransferGate rows (ffprobe tag, mpv gamma) from the 33095e0b transfer-gate test; the transfer leg of qualify must agree on accept/refuse (matrix/primaries/hdr fixed to pass)
    do {
        func accepts(_ ft: String?, _ g: String?) -> Bool { if case .success = q(ft: ft, g: g) { return true }; return false }
        check("gate.rows.accept", accepts("bt709", nil) && accepts("bt709", "bt.1886"))
        for tag in [nil, "", "unknown", "unspecified", "iec61966-2-1", "smpte2084", "arib-std-b67", "bt2020-10", "BT709", "bt709 "] as [String?] {
            check("gate.rows.refuseTag.\(tag ?? "nil")", !accepts(tag, "bt.1886"))
        }
        for g in ["pq", "hlg", "gamma2.2", "", "bt.709", "bt709"] { check("gate.rows.refuseGamma.\(g.isEmpty ? "empty" : g)", !accepts("bt709", g)) }
    }
    check("lbl.qualify.unknownMatrixRefused", { if case .failure(.unresolvedMatrix) = q(nil) { return true }; return false }())
    check("lbl.qualify.hdrRefused", { if case .failure(.hdrSignalPresent) = q(hdr: true) { return true }; return false }())
    check("lbl.qualify.edrRefused", { if case .failure(.edrArm) = q(edr: true) { return true }; return false }())
    check("lbl.qualify.invalidRasterRefused", { if case .failure(.invalidPlannedRaster) = q(raster: PhotonExportRaster(width: 0, height: 0)) { return true }; return false }())
}

print("RESULT \(pass)/\(fail)")
if fail > 0 { exit(1) }
