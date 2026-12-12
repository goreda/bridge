// Packages/gorav/Sources/GorAVMetalPresenter/core/PhotonExportReadbackBinding.swift
// The real rgba16Unorm renderer readback binding for gor's Export As Seen (architect decision 2026-11-26).
//
// What this is:
//   - The (a) seam: renderOffscreen gained a small, explicit, DEFAULTED offscreen render-target format parameter
//     (OffscreenTargetFormat.fromSurfaceContract); every pre-existing caller's behavior is byte-for-byte unchanged.
//     ONLY the qualified export call below may request .rgba16Unorm - the qualification is structural (the
//     PhotonExportReadbackContract value can only come from GorAVCore's throwing eligibility gate). No display
//     surface PixelFormat case was added to SurfaceNegotiator, and the render-pass/commit-wait lifecycle is the
//     SHARED renderOffscreen one, not a copy: the same admission barrier, the same locked overlay gating, the same
//     P31/R1 completion-handler-before-commit and commit-under-gate-lock with the generation check, the same
//     bounded monotonic poll (no waitUntilCompleted), the same timeout-keeps-lease discipline.
//   - The pipeline/render-attachment configuration for the RGBA64 target: same shader source and output transform
//     as the live render state (keyed by its kernel/arm provenance), color attachment .rgba16Unorm, and the correct
//     bytesPerRow (width * 8) at getBytes. The pixel FORMAT alone proves no colour semantics - those come from the
//     qualified contract (matrix/primaries/transfer gated separately) and from the real render route below.
//   - The decision ORDER is the renderer-neutral PhotonExportReadbackCore in GorAVCore (shared with the Linux
//     synthetic-renderer tests): acquire the full frame/revision lease by the four identity legs, EDR/HDR arm
//     refusals on the lease's LIVE state, the alpha gate from the real base route (VT conversion shader writes
//     alpha as the literal 1.0 and the photon chain preserves it; CPU-upload alpha is unproven in this tree and
//     refuses TYPED - no alpha=1 writing anywhere), the overlay DIRECTIVE evaluated at the shared gating point
//     (excludeVideoOnly -> no composite; includeComposited -> the existing path; unresolved + a usable overlay ->
//     contract refusal BEFORE encode), then full-payload hash and a receipt bound to the frame identity legs and
//     the PLANNED output raster. The run/epoch legs on the receipt are caller-claimed labels (owner ACK/seal
//     verification is open BUILD wiring; the hash binds the payload, not the label), with a
//     renderer-neutral close token the gor-side adapter routes back through the producer feed lease's release hook.
//   - On a bounded-poll timeout the staging/lease stay HELD by the completion handler until real GPU completion;
//     the run reports teardownPending and the exportTeardownPending gauge moves; the late completion settles it
//     (exportTeardownSettled). Resources are never released while the GPU may still read them.
//
// NOT_RUN: this file is macOS/Metal-only (#if canImport(AppKit) && canImport(Metal)); it does not compile on Linux
// and its pixel truth (format/range/alpha behaviour of the real GPU path) is UNVERIFIED until the Mac gate runs.
// The decision logic it drives IS covered on Linux through PhotonExportReadbackCore + the synthetic fake renderer
// (Packages/gorav/Sources/photon-export-binding-tests).
#if canImport(AppKit) && canImport(Metal)
import AppKit
import CoreVideo
import CryptoKit
import Foundation
import GorAVCore
import GorAVPlaybackCore
import Metal
import QuartzCore

/// The offscreen format/overlay/geometry enums, the typed export cache key and the default-resolution
/// policy live in OffscreenExportPolicy.swift (pure, Metal-free) so the Linux harness pins the defaults
/// differentially. The export call passes .exportContent geometry; every pre-existing caller resolves nil
/// to the pre-export behavior.

/// What the shared offscreen render actually DID, returned to the export binding for its receipt decisions.
/// photonChain/stereoProjected are diagnostic: the alpha proof rests on the BASE route (shader semantics), not on
/// which of the alpha-preserving paths carried it.
struct OffscreenEvidence {
    let compositedOverlay: Bool
    let photonChain: Bool
    /// The photon legs (epoch, token, revision) of the producer snapshot the render actually used, from the
    /// working frame's own snapshot - never a host echo.
    /// The real Metal producer fills it non-nil exactly when `photonChain` is true.
    let photonSnapshot: PhotonExportPhotonSnapshotLegs?
    /// The exact sharp/grain TARGET configuration of that same snapshot (nil under the same condition).
    let photonSharpTarget: Bool?
    let photonGrainTarget: Bool?
    let stereoProjected: Bool
    let base: PhotonExportBaseRoute
}

extension MetalRenderer {
    /// The rgba16Unorm offscreen pipeline for the QUALIFIED output transform (identity only - the
    /// renderOffscreen gate has refused anything else before this call): same shader source, same
    /// vertex/fragment entry points as the surface pipeline, color attachment .rgba16Unorm. Cached by
    /// the typed OffscreenExportKey; built OUTSIDE the lock, stored under it (a pure function of the key).
    func exportPipeline(key: OffscreenExportKey, outputTransform ot: OutputTransform) -> MTLRenderPipelineState? {
        lock.lock()
        if let p = exportPipelines[key] { lock.unlock(); return p }
        lock.unlock()
        guard let p = try? MetalRenderer.makeExportPipeline(device: device, outputTransform: ot) else { return nil }
        lock.lock()
        exportPipelines[key] = p
        lock.unlock()
        return p
    }

    /// Mirrors buildPipeline(device:contract:ot:) exactly, except the color attachment pixel format is the
    /// offscreen RGBA64 target's. No blending, no attachment-count change.
    static func makeExportPipeline(device: MTLDevice, outputTransform ot: OutputTransform) throws -> MTLRenderPipelineState {
        let lib: MTLLibrary
        do {
            lib = try device.makeLibrary(source: shaderSource(ot), options: nil)
        } catch { throw MetalRendererError.shaderCompile("\(error)") }
        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = lib.makeFunction(name: "goravVMain")
        desc.fragmentFunction = lib.makeFunction(name: "goravFMain")
        desc.colorAttachments[0].pixelFormat = .rgba16Unorm
        do { return try device.makeRenderPipelineState(descriptor: desc) }
        catch { throw MetalRendererError.pipelineFailed("\(error)") }
    }

    /// The port the renderer-neutral core drives: every leg is the REAL renderer discipline (acquireExportLease /
    /// renderOffscreen / releaseLease), never a reimplementation.
    struct MetalExportPort: PhotonExportRendererPort {
        let r: MetalRenderer

        func acquireExportLease(_ identity: PhotonExportFrameIdentity) -> PhotonExportPortAcquire<FrameLease> {
            switch r.acquireExportLease(sessionID: identity.sessionID, sessionGeneration: identity.sessionGeneration,
                                        sequence: identity.sequence, surfaceRevision: identity.surfaceRevision) {
            case .acquired(let lease): return .acquired(lease)
            case .sealed: return .sealed
            case .staleIdentity: return .staleIdentity
            case .noMatch: return .noSuchFrame
            }
        }
        func release(_ lease: FrameLease) {
            r.releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
        }
        func baseRoute(of lease: FrameLease) -> PhotonExportBaseRoute { lease.baseProvenance }
        /// The lease texture's IMMUTABLE descriptor identity, read from the real MTLTexture descriptor.
        func descriptorIdentity(of lease: FrameLease) -> PhotonExportDescriptorIdentity {
            let t = lease.texture
            // Mapped against actual MTLPixelFormat cases only (NV12/P010 are CVPixelBuffer formats, not
            // texture pixel formats); anything unmapped stays typed-unknown .other, never coerced.
            let pf: PhotonExportDescriptorIdentity.PixelFormat
            switch t.pixelFormat {
            case .rgba16Unorm: pf = .rgba16Unorm
            case .bgra8Unorm: pf = .bgra8Unorm
            case .bgra8Unorm_srgb: pf = .bgra8UnormSrgb   // sRGB stays a DISTINCT identity
            case .rgba8Unorm: pf = .rgba8Unorm
            case .rgba16Float: pf = .rgba16Float
            default: pf = .other("\(t.pixelFormat)")
            }
            let sm: PhotonExportDescriptorIdentity.StorageMode
            switch t.storageMode {
            case .private: sm = .priv
            case .shared: sm = .shared
            case .managed: sm = .managed
            case .memoryless: sm = .memoryless
            default: sm = .other("\(t.storageMode)")
            }
            return PhotonExportDescriptorIdentity(pixelFormat: pf, width: t.width, height: t.height,
                                                  storage: sm,
                                                  usageRenderTarget: t.usage.contains(.renderTarget),
                                                  usageShaderRead: t.usage.contains(.shaderRead))
        }
        /// The frame's ORIGINAL provenance, only from the identity's recorded exact rational ticks (the
        /// frame owner's own record - never reconstructed from the ptsSeconds Double, never the request's
        /// pts_us command). No recorded rational -> nil: the core refuses typed (.provenanceUnrecorded).
        /// The revision leg is the lease's surface-contract revision echo, scoped as exactly that.
        func provenance(of lease: FrameLease) -> PhotonExportFrameProvenance? {
            let id = lease.identity
            guard let num = id.originalPtsNum, let den = id.originalPtsDen, den > 0 else { return nil }
            return PhotonExportFrameProvenance(ptsNum: num, ptsDen: den, origin: .presentSurface,
                                               surfaceRevisionWitness: id.surfaceRevision)
        }
        func isEDRArm(_ lease: FrameLease) -> Bool { lease.renderState.contract.pixelFormat == .edrRGBA16F }
        /// HDR by TYPE, not by tag presence (2026-11-26 ruling source check): SourceSignal.transfer is the enum
        /// HDRTransfer (pq | hlg) - the type cannot represent an SDR signal, so sourceSignal != nil IS HDR
        /// provenance. No legitimately SDR-tagged frame is refused by this check.
        func hasHDRProvenance(_ lease: FrameLease) -> Bool { lease.renderState.contract.sourceSignal != nil }
        func raster(of lease: FrameLease) -> (width: Int, height: Int) { (lease.frameW, lease.frameH) }

        func renderOffscreen(_ lease: FrameLease, overlay: PhotonExportOverlayDirective,
                             outputWidth: Int, outputHeight: Int,
                             reservation: PhotonExportNextMintReservation?) -> PhotonExportPortRender {
            let dir: OffscreenOverlayDirective
            switch overlay {
            case .automatic: dir = .automatic
            case .exclude: dir = .exclude
            case .refuseIfUsable: dir = .refuseIfUsable
            }
            // The PLANNED output raster (2026-11-26 ruling): the render target is the contract's planned encode
            // raster (usually fit/downscaled), never silently the native frame size. Export content geometry
            // (identity host transform) keeps viewer pan/zoom out; source crop and aspect fit frame the captured
            // planned content consistently with the producer's expectedEncode.
            switch r.renderOffscreen(lease: lease, dw: outputWidth, dh: outputHeight,
                                     targetFormat: .rgba16Unorm, overlayDirective: dir,
                                     contentGeometry: .exportContent, nextMintReservation: reservation) {
            case .refusedStaleSnapshot(let why): return .refusedStaleSnapshot(why)
            case .refusedOverlayUsable: return .refusedOverlayUsable
            case .refusedStereo: return .refusedStereo
            case .refusedTransformUnqualified: return .refusedTransformUnqualified
            case .failed: return .failed
            case .timedOut: return .timedOut
            case .ok(let off, _, let evidence):
                // Staging through the SAME global in-use ledger as the other readbacks (mirrors
                // readbackNative16F); bytesPerRow = output width * 8 for the RGBA64 target.
                let (spx, s1) = outputWidth.multipliedReportingOverflow(by: outputHeight)
                let (stageBytes, s2) = spx.multipliedReportingOverflow(by: 8)
                guard !s1, !s2 else { r.countersAdd { $0.readbackErrors += 1 }; return .failed }
                r.lock.lock()
                if r.tempBytesInUse + stageBytes > MetalRenderer.maxTemporaryBytesInUse {
                    r.lock.unlock(); r.countersAdd { $0.tempBudgetRejections += 1 }; return .failed
                }
                r.tempBytesInUse += stageBytes
                r.lock.unlock()
                var out = [UInt8](repeating: 0, count: stageBytes)
                out.withUnsafeMutableBytes { raw in
                    if let base = raw.baseAddress {
                        off.getBytes(base, bytesPerRow: outputWidth * 8,
                                     from: MTLRegionMake2D(0, 0, outputWidth, outputHeight), mipmapLevel: 0)
                    }
                }
                r.lock.lock(); r.tempBytesInUse -= stageBytes; r.lock.unlock()
                return .ok(payload: Data(out), stride: outputWidth * 8,
                           render: PhotonExportRenderReceipt(
                               baseRoute: evidence.base,
                               compositedOverlay: evidence.compositedOverlay,
                               photonChain: evidence.photonChain,
                               stereoProjected: evidence.stereoProjected,
                               alphaEvidence: PhotonExportReadbackCore.alphaEvidence(for: evidence.base),
                               photonSnapshotLegs: evidence.photonSnapshot,
                               sharpTarget: evidence.photonSharpTarget, grainTarget: evidence.photonGrainTarget))
            }
        }
    }

    /// The qualified export readback: one identity-addressed frame as post-look RGBA64 (rgba16Unorm store,
    /// RGBA64LE) of the contract's planned output raster, frame-identity-bound with a full-payload SHA-256 receipt
    /// and a close token (run/epoch legs caller-claimed until the owner ACK wiring lands). The contract
    /// value is only obtainable from GorAVCore's eligibility gate; every refusal is typed; a bounded-poll timeout
    /// reports teardownPending while the completion handler keeps the staging/lease until real GPU completion.
    /// Pixel truth NOT_RUN until the Mac gate.
    public func exportReadbackRGBA64(identity: PhotonExportFrameIdentity,
                                     contract: PhotonExportReadbackContract,
                                     runID: String, exportEpoch: Int64?,
                                     authorization: PhotonExportAuthorization,
                                     reservation: PhotonExportNextMintReservation? = nil) -> PhotonExportRunOutcome {
        let outcome = PhotonExportReadbackCore.run(
            port: MetalExportPort(r: self), identity: identity, contract: contract,
            runID: runID, exportEpoch: exportEpoch, ledger: exportTokenLedger,
            authorization: authorization, reservation: reservation) { data in
            SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }
        switch outcome {
        case .ok: countersAdd { $0.exportReadbacksOK += 1 }
        case .refused: countersAdd { $0.exportReadbackRefusals += 1 }
        case .unavailable: countersAdd { $0.exportReadbackErrors += 1 }
        case .teardownPending: break // the gauge moved inside renderOffscreen's timeout branch
        }
        return outcome
    }

    /// E0 PREFLIGHT PROBE (plan time, non-exporting): ONE bounded render of an identity-addressed UPLOADED/retained frame at the contract's planned raster through the SAME
    /// core gates and the SAME shared renderOffscreen lifecycle as the export readback, returning the typed receipt only. No authorization is consumed, no close token is minted,
    /// no payload leaves (it is hashed for the receipt and dropped), and it starts no Start/prepare/reset and writes no file. The identity is REQUIRED and caller-supplied
    /// (the host provider owner-fences it); there is no "last frame" default here, so a probe is never silently attributed to a frame nobody bound to the job.
    /// `exportEpoch` is the capture's own E0 label (caller-claimed). Its receipt is E0 evidence only, never the evidence of an E1 output frame.
    /// Pixel truth NOT_RUN until the Mac gate. A bounded-poll timeout reports teardownPending exactly like the export call.
    public func exportPreflightProbe(identity: PhotonExportFrameIdentity, contract: PhotonExportReadbackContract,
                                     runID: String, exportEpoch: Int64?,
                                     reservation: PhotonExportNextMintReservation) -> PhotonExportReadbackCore.ProbeOutcome {
        PhotonExportReadbackCore.probe(port: MetalExportPort(r: self), identity: identity, contract: contract,
                                       runID: runID, exportEpoch: exportEpoch, reservation: reservation) { data in
            SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
        }
    }

    /// Mint one single-use readback authorization for a request's run/epoch labels (the gor-side adapter
    /// routes it here). Same ledger as the close tokens; replay or foreign-ledger use is refused typed.
    public func authorizeExportReadback(runID: String, exportEpoch: Int64?) -> PhotonExportAuthorization? {
        exportTokenLedger.authorize(runID: runID, exportEpoch: exportEpoch)
    }
    /// Prompt release of an UNUSED authorization (cancel path); settles the authorization only.
    public func cancelExportReadbackAuthorization(_ authorization: PhotonExportAuthorization) -> Bool {
        exportTokenLedger.cancelAuthorization(authorization)
    }

    /// The close-once ACCOUNTING hook for an exported frame's token (the gor-side adapter routes it here from the
    /// producer feed lease's release). The payload it accounts for is caller-owned: the native GPU staging/lease
    /// was released at real completion, so this close frees no GPU resources. Full-identity match only; false =
    /// unknown, forged (matching number, wrong legs) or double close, counted by the ledger.
    public func closeExportReadback(_ token: PhotonExportCloseToken) -> Bool {
        exportTokenLedger.close(token)
    }

    /// Token ledger counts (minted/open/closed/closeErrors): the lease/return discipline's observable evidence.
    public var exportTokenCounts: (minted: Int, open: Int, closed: Int, closeErrors: Int) {
        exportTokenLedger.counts
    }

    /// Outstanding NATIVE borrows of this binding: bounded-poll timeouts whose staging/lease the completion
    /// handler still holds. Payloads of delivered frames are caller-owned (the GPU is provably done with them).
    public var exportReleasePending: Bool {
        countersSnapshot().exportTeardownPending > 0
    }

    /// The E1 export readback entry points as one renderer-neutral handle for the owner chain (presenter -> session -> host -> gor adapter). Every closure routes to the SAME ledger and
    /// the SAME renderer lock/seal as the direct calls above (the closures retain the renderer; after close it is sealed and answers typed `.unavailable(.sealed)`); it never touches MainActor state and the reservation is taken under the renderer lock (`frozenPhotonNextMintReservation`).
    public func exportReadbackHandle() -> PhotonExportReadbackHandle {
        PhotonExportReadbackHandle(
            authorize: { run, epoch in self.authorizeExportReadback(runID: run, exportEpoch: epoch) },
            cancelAuthorization: { self.cancelExportReadbackAuthorization($0) },
            closeToken: { self.closeExportReadback($0) },
            releasePending: { self.exportReleasePending },
            reserveNextMint: { self.frozenPhotonNextMintReservation() },
            readback: { id, c, run, epoch, a, r in
                self.exportReadbackRGBA64(identity: id, contract: c, runID: run, exportEpoch: epoch, authorization: a, reservation: r) },
            confirmPresented: { self.confirmPresented(identity: $0, ptsUs: $1) },
            presentRecords: { self.presentedFrameRecordsIfReadable() })
    }
}
#endif
