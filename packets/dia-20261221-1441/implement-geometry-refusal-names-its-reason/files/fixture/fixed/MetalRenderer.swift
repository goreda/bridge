// core/MetalRenderer.swift
// Render target dimension admission.
// Uses: Foundation and existing module imports
// Engine: both
#if canImport(AppKit) && canImport(Metal)
import AppKit
import CoreVideo
import GorAVCore
import GorAVPlaybackCore
import Metal
import QuartzCore
import CryptoKit

public enum MetalRendererError: Error, Equatable {
    case noDevice, noCommandQueue, noSampler
    case shaderCompile(String), pipelineFailed(String)
    case negotiationFailed(String)
    case transitionInProgress
    case transitionResidual(Int)
    case transitionExhausted
    case surfaceApplyFailed(String)
}

/// Typed admission outcome (L1 v2 seam): ok means VALIDATED + ALLOCATED +
/// texture-written only - never GPU completion, present or scanout.
public enum UploadOutcome: Equatable, Sendable {
    case ok(sha256: String)
    case rejectedInvalidSize
    case rejectedByteBudget
    case rejectedPayloadLength(expected: Int, actual: Int)
    case rejectedOverflow
    case rejectedAllocationFailed
    case rejectedSealed
    case rejectedStaleGeneration
    case rejectedSequenceRegress
    case rejectedStarved
    case rejectedUnsupportedVariant
    case rejectedNonFinitePayload
    /// P30/W2 (arch-197b): admitted GPU-resident upload (VT zero-copy via
    /// CVMetalTextureCache). NO sha: no CPU bytes exist to hash; the
    /// content receipt is the VTRECEIPT provenance counters, not a
    /// fabricated digest.
    case okZeroCopy
    var admitted: Bool { if case .ok = self { return true }; if case .okZeroCopy = self { return true }; return false }
}

public enum PresentOutcome: Equatable, Sendable {
    case submitted
    case noDrawable
    case sealed
    case staleGeneration
    case noFrame
    case starved
    case overlayRefused
    /// P31: the projection authority used for this frame's encode was
    /// changed/revoked before the commit gate - typed refusal, never a
    /// stale projection present.
    case stereoStale
}

/// Typed seal result (r6 finding 1): the r5 seal returned Void even with
/// admitted frames still uncommitted - a hidden broken fence.
public enum SealOutcome: Equatable, Sendable {
    case quiesced
    case residual(pending: Int)
}

/// Typed geometry-change result (r6 finding 2).
public enum GeometryChangeOutcome: Equatable, Sendable {
    case applied(revision: UInt64)
    case rejectedSealed
    case rejectedInvalidSize
    case rejectedExhausted
}

/// P31 stereo projection authority binding: the immutable exact 508-byte
/// wire block payload (LookParameterABI, VPL1 header excluded) + the full
/// admitted frame identity + the exact parameter revision + the stage
/// installation epoch it was read under. Retained whole (never a digest
/// alone) as the real encoder input; the stage owner revokes
/// synchronously on authority loss, and the renderer rechecks currency at
/// encode and at the final commit gate.
public struct StereoProjectionBindingInput: Equatable, Sendable {
    public let identity: FrameIdentity
    /// The OWNING canonically validated representation
    /// (LookParameterABI.consume: VPL1 magic/version, lane count,
    /// header revision match and per-lane kind validation with
    /// floatUniform finiteness across all 127 lanes). Its memberwise
    /// init is module-internal, so an unvalidated payload cannot be
    /// constructed outside GorAVPlaybackCore - the raw-Data public
    /// bypass is closed by grounding, not by a partial re-validator.
    public let block: LookParameterABI.Block
    public let revision: ParameterBlockRevision
    public let stageEpoch: UInt64
    /// Current-host fencing (original selector: not tools_active): the
    /// AUTHORITATIVE StereoLookHostState.session.toolsActive at binding
    /// build time - never inferred from vr_plain, which the producer can
    /// set while enabled. Fail-closed true when no host state exists.
    public let toolsActive: Bool
    /// Explicit restricted-entry admission context (owning contract):
    /// the session's enabled/tools state and the vended input's
    /// withheld lanes (empty by construction on a complete vend) - the
    /// current enabled/tools/withheld checks, kept per the producer
    /// checklist. Policy-constant lane LABELS are visibility only,
    /// never authority, and are not validated here.
    public let sessionEnabled: Bool
    public let admissionWithheldLanes: [String]
    /// Current-host custody of the vended input the block was staged
    /// under: the accepting owner's session UUID, source path, source
    /// generation and acceptance epoch. Nil when no fenced-consistent
    /// pull exists (refused typed below, never inferred).
    public let hostSession: UUID?
    public let hostSource: String?
    public let hostSourceGeneration: UInt64?
    public let hostAcceptanceEpoch: UInt64?
    /// The presenter's provider-install registration AT BINDING BUILD
    /// TIME - carried immutably so a queued renderer-time failure can
    /// be stamped with its ORIGINAL origin, never reconstructed from
    /// current presenter state at delivery.
    public let hostStateRegistration: UInt64
    /// The owning first-class restricted-projection receipt
    /// (StereoLookRestrictedProjectionAdmission, GorAVPlaybackCore),
    /// constructed ONLY through the NativeStereoAdmission SPI after the
    /// adapter's actual current original-source evidence, explicit
    /// SBS/TB -> VR180 intent, explicit head-Off/blink-Off and the
    /// accepted synchronous owner batch. Nil on a generic HostInput -
    /// refused typed, NEVER inferred from lane labels, empty
    /// diagnostics or zero numeric blink lanes.
    public let restrictedProjectionAdmission: StereoLookRestrictedProjectionAdmission?
    public init(identity: FrameIdentity, block: LookParameterABI.Block, revision: ParameterBlockRevision, stageEpoch: UInt64,
                toolsActive: Bool, sessionEnabled: Bool,
                admissionWithheldLanes: [String],
                hostSession: UUID?, hostSource: String?, hostSourceGeneration: UInt64?,
                hostAcceptanceEpoch: UInt64?, hostStateRegistration: UInt64,
                restrictedProjectionAdmission: StereoLookRestrictedProjectionAdmission?) {
        self.identity = identity; self.block = block
        self.revision = revision; self.stageEpoch = stageEpoch
        self.toolsActive = toolsActive; self.sessionEnabled = sessionEnabled
        self.admissionWithheldLanes = admissionWithheldLanes
        self.hostSession = hostSession; self.hostSource = hostSource
        self.hostSourceGeneration = hostSourceGeneration
        self.hostAcceptanceEpoch = hostAcceptanceEpoch
        self.hostStateRegistration = hostStateRegistration
        self.restrictedProjectionAdmission = restrictedProjectionAdmission
    }
}

/// P31 typed registration outcome: the presenter STOPS the present /
/// re-render on .refused and routes the reason (with full origin
/// custody) to the native-entry refusal UI - a refused authority is
/// never a silent flat present.
public enum StereoProjectionRegistration: Equatable, Sendable {
    case registered
    case revoked
    case refused(String)
}

public struct FrameRecord: Equatable, Sendable {
    public let identity: FrameIdentity
    public var submitted = false
    public var completed = false
    /// The completion callback observed .completed. NOT evidence the
    /// drawable was presented or scanned out.
    public var callbackOK = false
    public var errored = false
    /// L8 authority receipt (r6 finding 3): WHICH subtitle plan revision
    /// was composited into this frame's submit; nil = bare.
    public var overlayPlanRevision: UInt64?
    /// P31 stereo projection ENCODE receipt: the stage block revision +
    /// epoch whose actual 508-byte payload the projection pass encoded
    /// for THIS frame; nil = ordinary flat route. Stamped only after the
    /// real pass encoded. callbackOK remains command completion only -
    /// never drawable presentation or scanout.
    public var stereoProjectionRevision: ParameterBlockRevision?
    public var stereoProjectionStageEpoch: UInt64?
    public init(identity: FrameIdentity) { self.identity = identity }
}

public struct RendererCounters: Equatable, Sendable {
    public var uploadsOK = 0
    public var vtCacheFlushes = 0   // P30 candidate: VT texture-cache flushes actually issued (diagnostic)
    public var validationRejections = 0
    public var byteBudgetRejections = 0
    public var allocationFailures = 0
    public var presentSubmitted = 0
    public var presentCallbacksOK = 0
    public var presentErrors = 0
    /// Geometry bind refusals: a frame whose stage geometry the shared vertex binding refused
    /// (StagePassError.unsupportedParameters, thrown at StagePass.swift:135). Counted once per encode
    /// that returns false for that reason only; presentErrors and readbackErrors keep their meaning.
    public var geometryRefusals = 0
    /// P31 stereo projection binding: accepted registrations, typed
    /// refusals (sealed / not the current admitted identity / malformed
    /// block / commit-gate authority mismatch) and explicit revocations.
    public var stereoBindingsAccepted = 0
    public var stereoBindingRefusals = 0
    public var stereoBindingRevocations = 0
    public var noDrawableEvents = 0
    public var slotStarvationDrops = 0
    public var staleGenerationDrops = 0
    public var sequenceRegressDrops = 0
    public var sealedDrops = 0
    public var overlayStaleDrops = 0
    public var overlayInvalidDrops = 0
    public var overlayRevocations = 0
    public var readbacksOK = 0
    public var readbackErrors = 0
    public var renegotiations = 0
    public var tempBudgetRejections = 0
    public var sealResidualEvents = 0
    public var geometryChangesOK = 0
    public var geometryRejections = 0
    /// Export readback binding (2026-11-26): qualified rgba16Unorm export accounting. teardownPending is a GAUGE
    /// (bounded-poll timeouts still held by the GPU completion handler); teardownSettled counts their late
    /// completions. Tokens mint/close via PhotonExportTokenLedger; these mirror it for countersSnapshot parity.
    public var exportReadbacksOK = 0
    public var exportReadbackRefusals = 0
    public var exportReadbackErrors = 0
    public var exportTeardownPending = 0
    public var exportTeardownSettled = 0
    public init() {}
}

/// Readback receipt: digest bound to identity + revision + contract.
/// OFFSCREEN evidence only, never scanout proof.
public struct ReadbackReceipt: Sendable {
    public let sha256: String
    public let bytes: [UInt8]?
    public let halfWords: [UInt16]?
    public let identity: FrameIdentity
    public let surfaceRevision: UInt64
    public let pixelFormat: SurfaceContract.PixelFormat
    public let width: Int
    public let height: Int
    /// L8 authority receipt (r6 finding 3): the subtitle plan revision
    /// COMPOSITED into this readback; nil = bare frame.
    public let compositedOverlayPlanRevision: UInt64?
    public init(sha256: String, bytes: [UInt8]?, halfWords: [UInt16]?,
                identity: FrameIdentity, surfaceRevision: UInt64,
                pixelFormat: SurfaceContract.PixelFormat, width: Int, height: Int,
                compositedOverlayPlanRevision: UInt64?) {
        self.sha256 = sha256; self.bytes = bytes; self.halfWords = halfWords
        self.identity = identity; self.surfaceRevision = surfaceRevision
        self.pixelFormat = pixelFormat; self.width = width; self.height = height
        self.compositedOverlayPlanRevision = compositedOverlayPlanRevision
    }
}

/// L8 authority receipt (r6 finding 3): what the renderer composited for
/// one frame identity, queryable by the plan's producer.
public struct OverlayCompositeReceipt: Equatable, Sendable {
    public let identity: FrameIdentity
    public let surfaceRevision: UInt64
    public let epoch: UInt64
    public let compositedPlanRevision: UInt64?
    public init(identity: FrameIdentity, surfaceRevision: UInt64, epoch: UInt64,
                compositedPlanRevision: UInt64?) {
        self.identity = identity; self.surfaceRevision = surfaceRevision
        self.epoch = epoch; self.compositedPlanRevision = compositedPlanRevision
    }
}

public final class MetalRenderer: @unchecked Sendable {
    /// G-005: issue stamp (seconds, CACurrentMediaTime clock) of the most
    /// recent cb.present. The presenter reads it only on the .submitted
    /// path of the same serialized renderAndPresent call. Sampler
    /// bookkeeping only.
    private(set) var lastPresentIssuedSeconds: Double?
    public let device: MTLDevice
    private let queue: MTLCommandQueue
    private let sampler: MTLSamplerState

    /// Immutable render state swapped atomically under the lock: pipeline,
    /// contract, revision AND the output transform travel together.
    /// (Internal, not private: the export binding file in this module reads it.)
    struct RenderState {
        let pipeline: MTLRenderPipelineState
        let contract: SurfaceContract
        let surfaceRevision: UInt64
        let outputTransform: OutputTransform
        let kernelID: UInt32
        let armID: UInt32
    }

    private struct Slot {
        var texture: MTLTexture?
        var width = 0
        var height = 0
        var readers = 0
        var nativeFrame = NativeFrameSlot()
        var nativeBytes = 0
        /// The slot's REAL upload route for the export alpha proof (2026-11-26 ruling): set where the
        /// upload actually ran - the VT conversion-shader branch (.vtConverted, goravVTFMain writes the
        /// literal alpha 1.0), the VT zero-copy blit (.vtBlitCopy, source alpha unproven), or the CPU
        /// path (.cpuUpload, no alpha writes). Buffer ownership alone is NOT this proof (a BGRA blit
        /// also owns its buffer), so the route is recorded explicitly, never inferred.
        var uploadRoute: PhotonExportBaseRoute = .cpuUpload
        var epoch: UInt64 = 0
        var identity: FrameIdentity?
    }

    /// Immutable lease handed to every GPU reader. baseProvenance is the slot's REAL upload route
    /// (VT zero-copy conversion vs CPU upload), captured at acquire for the export binding's alpha gate.
    struct FrameLease {
        let texture: MTLTexture
        let slotIndex: Int
        let epoch: UInt64
        let identity: FrameIdentity // the STORED identity, never caller text
        let frameW: Int
        let frameH: Int
        let renderState: RenderState
        let sourceCrop: SourceCrop
        let baseProvenance: PhotonExportBaseRoute
    }

    /// Per-frame overlay lease (r6 finding 3): stored against the frame's
    /// FULL identity in the overlay store. bytes are accounted in the
    /// GLOBAL temp ledger from validation until store-evict/revoke/clear.
    private struct OverlayLease {
        let identity: FrameIdentity
        let texture: MTLTexture
        let params: GorAVFrameParamsCPU
        let epoch: UInt64
        let planRevision: UInt64?
        let bytes: Int
        let ox: Int
        let oy: Int
        let ow: Int
        let oh: Int
    }

    let lock = NSLock() // synchronous sections only; never across await
    /// Synchronous scoped locking, the shape this file already requires (the comment above):
    /// the section runs to completion on the calling thread and nothing suspends inside it.
    /// `NSLock.lock()`/`unlock()` are `noasync`, so an `async` function may not call them
    /// directly; it calls this instead and the two async entry points (`transition`,
    /// `drainInFlight`) keep their exact section boundaries. Same idiom as
    /// `PlaybackCore.swift:161` (`LockedState.withLock`).
    @inline(__always)
    func withLock<T>(_ body: () throws -> T) rethrows -> T {
        lock.lock()
        defer { lock.unlock() }
        return try body()
    }
    private var renderState: RenderState
    private var slots: [Slot]
    private var epoch: UInt64 = 0
    private var sourceCrop: SourceCrop = .full
    private var legacyInFlight = 0
    private var sessionID = ""
    private var sessionGeneration: UInt64 = 0
    private var lastSequence: UInt64 = 0
    private var sealed = false
    /// seal() from OUTSIDE a transition (close intent); a transition may
    /// only reopen admission when this is clear (r6 finding 6: reopening
    /// over a user close resurrected the renderer).
    private var sealedExternally = false
    /// Typed permanent seal on epoch/revision overflow - NEVER an alias.
    private var exhaustedSeal = false
    private var transitionInFlight = false
    /// Admission barrier: seal() waits for this to reach 0, so no admitted
    /// frame can commit after the fence returns.
    private var admittedUncommitted = 0
    /// Keepalive heartbeat (uptime ns): refreshed at admission, drawable
    /// acquisition and the commit gate; seal() expires a STALLED bracket
    /// typed instead of holding the fence open forever.
    private var barrierHeartbeat: UInt64 = 0
    private var lastUploadedIdentity: FrameIdentity?
    private var records: [FrameRecord] = []
    private var counters = RendererCounters()
    private var allocatedSlotBytes = 0
    private var retiredSlotBytes = 0 // retired rings awaiting legacy drain
    /// Per-frame overlay store (r6 finding 3), keyed by FULL identity.
    private var overlayLeases: [FrameIdentity: OverlayLease] = [:]
    private var overlayReceipts: [FrameIdentity: OverlayCompositeReceipt] = [:]
    /// L8 r7 at-commit current-subtitle-generation authority. Registered
    /// by the subtitle producer; queried at the FINAL COMMIT GATE under
    /// the lock. Returns the CURRENT plan revision for the frame, or nil
    /// when every plan for it was withdrawn. A composited plan that is no
    /// longer current is a TYPED refusal at the gate - the echoed
    /// planRevision in receipts stays evidence, never the barrier.
    private var subtitlePlanAuthority: ((FrameIdentity) -> UInt64?)?
    private var lastDrainResidual = 0
    private static let recordCap = 512
    /// Per-call temporary byte cap, aligned with L8 r7
    /// OverlayBudget.maxBytes (67_108_864 = 64 MiB): the seam never
    /// produces a buffer this renderer refuses on size.
    private static let maxTemporaryBytesPerCall = 64 * 1024 * 1024
    /// Renderer-INTERNAL global in-use temporary ledger bound (r6 finding
    /// 5: per-call caps alone leave concurrent temporaries unbounded).
    /// Covers overlay textures + offscreen targets + readback staging
    /// held at any instant. NOT a negotiated seam value - L8 r7 aligned
    /// on the per-call cap only; stated, never claimed as agreed.
    /// (Internal, not private: the export binding stages through the same ledger.)
    static let maxTemporaryBytesInUse = 256 * 1024 * 1024
    var tempBytesInUse = 0
    /// G3 host pan/zoom. Read at every encode; its own lock because encode runs outside `lock`.
    /// Presentation-only: no texture, identity or surface revision changes, no shader compile.
    private let hostTransformLock = NSLock()
    private var hostTransform = HostTransform.identity
    /// G-042 B1: the fit mode the host asked for, as the token gor sends through
    /// ControlCommand.setFit. nil means nothing has selected a mode, and both encode
    /// sites then write `fit`, the value they pinned before this property existed.
    private var fitToken: ModeToken?
    private var photonEnabled=false
    private var photonActivationEpoch:UInt64?
    private var photonProducer=PhotonPresenterProducer()
    private var photonGraph:PhotonWorkingGraph?
    private var photonTelemetry:PhotonPresentedTelemetry?
    private var photonFailure:String?
    private let photonGraphLock=NSLock()
    /// P31 stereo projection: the CURRENT authority binding (immutable
    /// 508-byte block payload + full admitted identity + exact revision +
    /// stage epoch), registered by the presenter per admitted frame and
    /// ACTIVELY revoked on authority loss/change/close. Nil = no
    /// projection: the ordinary flat route. Never a digest alone, never
    /// a retained GPU input without current authority.
    private var stereoBinding:StereoProjectionBindingInput?
    private var stereoProjectionPass:StereoProjectionPass?
    private var stereoProjectionFailureText:String?
    /// P31/R1: mutation generation for the projection authority. EVERY
    /// accepted change to stereoBinding - registration, byte-changing
    /// same-key replacement, revocation - increments it. Every prepared
    /// frame captures it (flat frames included) and both commit gates
    /// compare it with the lock HELD THROUGH cb.commit(), so no binding
    /// mutation (including nil transitions) can interleave between the
    /// check and the commit.
    private var stereoBindingGeneration:UInt64 = 0
    /// P31: enabled-but-REFUSED authority for the current admitted
    /// identity - a DISTINCT state from intentional Off (nil binding).
    /// Blocks the refused frame's present/re-render/readback (flat
    /// included) until a successful registration or explicit revocation.
    private var stereoRefusal:(identity:FrameIdentity,reason:String)?
    /// P31 fail-closed: generation wrap would let a prepared frame alias
    /// a future authority; exhaustion latches permanent refusal instead
    /// (carrier checked-exhaustion parity; defensive invariant).
    private var stereoAuthorityExhausted = false

    /// P30/W2 (arch-197b): lazily-created VT zero-copy state - the texture
    /// cache and the YUV->RGB conversion pipeline. Nil until the first VT
    /// upload; the CPU path never pays for them.
    private var vtTextureCache: CVMetalTextureCache?
    /// P30 candidate: flush only on first frame / geometry or format change. Guarded by `lock` (used only in the VT lane, lock held).
    private var vtFlushPolicy = VTTextureCacheFlushPolicy()
    private var vtPipeline: MTLRenderPipelineState?
    /// Export binding (2026-11-26): lazily-built rgba16Unorm offscreen pipelines keyed by the live output
    /// transform's kernel/arm provenance, and the renderer-neutral close-token ledger. Guarded by `lock`
    /// (the ledger carries its own internal lock).
    /// Collision-free typed key (2026-11-26 ruling finding 5): every baked shader input is a named field.
    var exportPipelines: [OffscreenExportKey: MTLRenderPipelineState] = [:]
    let exportTokenLedger = PhotonExportTokenLedger()

    private static func fnv1a32(_ s: String) -> UInt32 {
        var h: UInt32 = 2166136261
        for b in s.utf8 { h = (h ^ UInt32(b)) &* 16777619 }
        return h
    }

    static func shaderSource(_ ot: OutputTransform) -> String {
        let otBody: String
        switch ot {
        case .identity: otBody = "float4 goravOT(float4 c) { return c; }"
        case .customMSL(let src, _, _): otBody = src
        }
        return """
        #include <metal_stdlib>
        using namespace metal;
        struct VIn { packed_float2 pos; packed_float2 uv; };
        struct VOut { float4 pos [[position]]; float2 uv; };
        struct GorAVFrameParams { uint overlayEnabled; float frameW; float frameH;
                                  float ox; float oy; float ow; float oh;
                                  uint sequence; uint surfaceRevision; uint kernelID; uint armID;
                                  float referenceWhiteNits; float sourceMinNits;
                                  float sourceMaxNits; float pad; };
        struct PhotonComposite {float4 videoRect;float4 sourceCrop;uint4 enabled;};
        \(otBody)
        vertex VOut goravVMain(const device VIn* vs [[buffer(0)]], uint i [[vertex_id]]) {
            VOut o; o.pos = float4(vs[i].pos, 0.0, 1.0); o.uv = vs[i].uv; return o;
        }
        // L8 overlay composites in the working space BEFORE the output
        // transform (L5 production seam): premultiplied-over, identity-bound.
        fragment float4 goravFMain(VOut in [[stage_in]],
                                   texture2d<float> base [[texture(0)]],
                                   texture2d<float> ovl [[texture(1)]],
                                   sampler s [[sampler(0)]],
                                   constant GorAVFrameParams& p [[buffer(0)]],
                                   constant PhotonComposite& photon [[buffer(3)]]) {
            float4 c = base.sample(s, in.uv);
            if (p.overlayEnabled == 1u && (photon.enabled.x == 0u || (all(in.uv >= photon.videoRect.xy) && all(in.uv <= photon.videoRect.xy+photon.videoRect.zw)))) {
                float2 sourceUV=in.uv;
                if (photon.enabled.x == 1u) sourceUV=photon.sourceCrop.xy+((in.uv-photon.videoRect.xy)/photon.videoRect.zw)*photon.sourceCrop.zw;
                float2 fp = sourceUV*float2(p.frameW,p.frameH);
                if (fp.x >= p.ox && fp.x < p.ox + p.ow && fp.y >= p.oy && fp.y < p.oy + p.oh) {
                    float2 ouv = float2((fp.x - p.ox) / p.ow, (fp.y - p.oy) / p.oh);
                    float4 o = ovl.sample(s, ouv);
                    c = o + c * (1.0 - o.a);
                }
            }
            return goravOT(c);
        }
        """
    }

    private static func kernelBinding(_ ot: OutputTransform) -> (UInt32, UInt32) {
        switch ot {
        case .identity: return (0, 0)
        case .customMSL(_, let kv, let arm): return (fnv1a32(kv), fnv1a32(arm))
        }
    }

    private static func makeState(device: MTLDevice, contract: SurfaceContract,
                                  revision: UInt64, ot: OutputTransform) throws -> RenderState {
        let p = try buildPipeline(device: device, contract: contract, ot: ot)
        let (k, a) = kernelBinding(ot)
        return RenderState(pipeline: p, contract: contract, surfaceRevision: revision,
                           outputTransform: ot, kernelID: k, armID: a)
    }

    public init(contract: SurfaceContract = .sdrDefault,
                outputTransform: OutputTransform = .identity) throws {
        guard let dev = MTLCreateSystemDefaultDevice() else { throw MetalRendererError.noDevice }
        device = dev
        guard let q = dev.makeCommandQueue() else { throw MetalRendererError.noCommandQueue }
        queue = q
        let sd = MTLSamplerDescriptor()
        sd.magFilter = .nearest
        sd.minFilter = .nearest
        sd.mipFilter = .notMipmapped
        sd.sAddressMode = .clampToEdge
        sd.tAddressMode = .clampToEdge
        guard let s = dev.makeSamplerState(descriptor: sd) else { throw MetalRendererError.noSampler }
        sampler = s
        let c = try contract.validated()
        renderState = try MetalRenderer.makeState(device: dev, contract: c, revision: 0, ot: outputTransform)
        slots = (0..<c.maxInFlight).map { _ in Slot() }
    }

    private static func buildPipeline(device: MTLDevice, contract: SurfaceContract,
                                      ot: OutputTransform) throws -> MTLRenderPipelineState {
        let lib: MTLLibrary
        do {
            lib = try device.makeLibrary(source: shaderSource(ot), options: nil)
        } catch { throw MetalRendererError.shaderCompile("\(error)") }
        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = lib.makeFunction(name: "goravVMain")
        desc.fragmentFunction = lib.makeFunction(name: "goravFMain")
        desc.colorAttachments[0].pixelFormat = SurfaceNegotiator.metalPixelFormat(contract.pixelFormat)
        do { return try device.makeRenderPipelineState(descriptor: desc) }
        catch { throw MetalRendererError.pipelineFailed("\(error)") }
    }

    public var currentSurfaceRevision: UInt64 { lock.lock(); defer { lock.unlock() }; return renderState.surfaceRevision }
    public var renegotiateResidual: Int { lock.lock(); defer { lock.unlock() }; return lastDrainResidual }

    /// L8 r7 seam: register the at-commit current-subtitle-generation
    /// authority (nil clears). Called under the renderer lock at the final
    /// commit gate; it must be a fast CPU read (L8 fencer state).
    public func setSubtitlePlanAuthority(_ authority: ((FrameIdentity) -> UInt64?)?) {
        lock.lock(); subtitlePlanAuthority = authority; lock.unlock()
    }

    /// P31 stereo projection authority binding (real encoder input, not
    /// a metadata step): registers the CURRENT admitted frame's staged
    /// block for the projection pass, or ACTIVELY revokes it (nil) on
    /// authority loss/change/close. Registration requires admission open
    /// (sealed/transition refuses typed), the identity to be the current
    /// admitted upload and the payload to be the OWNING canonically
    /// validated LookParameterABI.Block (VPL1 header, revision, lane
    /// kinds, finiteness - unvalidated payloads are unconstructible
    /// outside GorAVPlaybackCore). Revocation is idempotent; a nil registration never leaves
    /// a prior input behind. The binding is re-checked against the frame
    /// at encode AND at the final commit gate; it is consumed ONLY by
    /// StereoProjectionPass and cleared with the ring/session state.
    @discardableResult
    public func setStereoProjectionBinding(_ input: StereoProjectionBindingInput?) -> StereoProjectionRegistration {
        lock.lock(); defer { lock.unlock() }
        guard let b = input else {
            // Explicit revocation clears BOTH the binding and any latched
            // refusal (stage-Off is intentional, not a failure).
            let hadState = stereoBinding != nil || stereoRefusal != nil
            if stereoBinding != nil { counters.stereoBindingRevocations += 1 }
            stereoBinding = nil; stereoRefusal = nil
            if hadState { bumpStereoGenerationLocked() }
            return .revoked
        }
        if stereoAuthorityExhausted {
            return refuseLocked(b, "stereo projection refused: authority generation exhausted (fail-closed)")
        }
        guard !admissionBlockedLocked(),
              b.identity == lastUploadedIdentity,
              b.block.shaderBytes.count == StereoProjectionLane.byteCount else {
            return refuseLocked(b, "stereo projection refused: sealed admission, non-admitted identity, or malformed block")
        }
        // Current enabled/tools/withheld checks (producer checklist):
        // enabled session, tools Off, withheldLanes EMPTY (the
        // complete-input construction guarantee).
        guard b.sessionEnabled, !b.toolsActive, b.admissionWithheldLanes.isEmpty else {
            return refuseLocked(b, "stereo projection refused: admission context not enabled/tools-Off/complete")
        }
        // The owning first-class receipt, CONSUMED - never recreated
        // from lane labels or diagnostic arrays. A generic HostInput
        // carries none.
        guard let admission = b.restrictedProjectionAdmission else {
            return refuseLocked(b, "stereo projection refused: no restricted-projection receipt (generic host input)")
        }
        guard let hostSession = b.hostSession, let hostSource = b.hostSource,
              let hostEpoch = b.hostAcceptanceEpoch else {
            return refuseLocked(b, "stereo projection refused: no current host input custody")
        }
        // The receipt's OWN declared scope check against the current
        // HostInput custody: session, source, source generation and
        // acceptance epoch (also re-verifies sane geometry/index).
        guard admission.matches(session: hostSession, source: hostSource,
                                sourceGeneration: b.hostSourceGeneration,
                                acceptanceEpoch: hostEpoch) else {
            return refuseLocked(b, "stereo projection refused: restricted-projection receipt custody mismatch")
        }
        // R2 FULL supported-domain check (original selector, frozen
        // vr180-look.lua:2385-2393): every block-representable legacy
        // condition - all 30 vr_tune keys at exact defaults AND the
        // layout/pack/surface/crop/flat_sbs/aspect window. Any
        // difference selects the EXTENDED variant in the original;
        // here it is a typed, inspectable refusal, never a silent
        // projection with hardcoded defaults.
        if let reason = Self.legacySelectorDomainViolation(block: b.block.shaderBytes) {
            return refuseLocked(b, reason)
        }
        // SBS/TB format agreement (owning contract): the receipt's
        // explicit source format must agree with the block's actual
        // vr_source_layout word (3 = vr180SBS, 4 = vr180TB; the range
        // itself is already enforced by the selector window above).
        let layoutWord = Self.laneWord(b.block.shaderBytes, 8).map { Float32(bitPattern: $0) }
        guard (admission.sourceFormat == .vr180SBS && layoutWord == 3) ||
              (admission.sourceFormat == .vr180TB && layoutWord == 4) else {
            return refuseLocked(b, "stereo projection refused: receipt source format disagrees with block vr_source_layout")
        }
        if stereoBinding != b {
            // FIRST-overflow boundary: a needed generation advance that
            // cannot happen FAILS CLOSED - the binding is never
            // assigned, never returned as registered.
            guard bumpStereoGenerationLocked() else {
                return refuseLocked(b, "stereo projection refused: authority generation exhausted (fail-closed)")
            }
        }
        stereoBinding = b
        stereoRefusal = nil
        stereoProjectionFailureText = nil // a successful registration clears a latched refusal
        counters.stereoBindingsAccepted += 1
        return .registered
    }
    /// P31: latch a TYPED refused-authority state for the current
    /// admitted identity - DISTINCT from intentional Off. The refusal
    /// ALWAYS advances the authority generation (even with no prior
    /// binding), actively clears retained bytes, and blocks the refused
    /// frame's present/re-render/readback until a successful
    /// registration or an explicit revocation.
    private func refuseLocked(_ b: StereoProjectionBindingInput, _ reason: String) -> StereoProjectionRegistration {
        stereoBinding = nil
        stereoRefusal = (b.identity, reason)
        stereoProjectionFailureText = reason
        bumpStereoGenerationLocked()
        counters.stereoBindingRefusals += 1
        return .refused(reason)
    }
    /// P31 fail-closed generation bump: returns false on OVERFLOW -
    /// the generation is NOT advanced (no wrap/alias) and the permanent
    /// exhausted latch is set. Callers that need a fresh generation for
    /// an accept MUST fail closed on false.
    @discardableResult
    private func bumpStereoGenerationLocked() -> Bool {
        let (next, overflow) = stereoBindingGeneration.addingReportingOverflow(1)
        if overflow { stereoAuthorityExhausted = true; return false }
        stereoBindingGeneration = next
        return true
    }
    /// P31: current authority mutation generation (refusal-event custody).
    public func stereoAuthorityGeneration() -> UInt64 { lock.lock(); defer { lock.unlock() }; return stereoBindingGeneration }
    /// P31: the identity the CURRENT authority state is bound to or
    /// refused for (refusal first - a latched refusal is the live
    /// authority state). Delivery-time validation compares a queued
    /// event's identity against this, so a same-HostState later-frame
    /// custody change can never validate an OLD failure as current.
    public func stereoAuthorityIdentity() -> FrameIdentity? {
        lock.lock(); defer { lock.unlock() }
        return stereoRefusal?.identity ?? stereoBinding?.identity
    }
    /// P31: renderer-time projection failure sink (producer checklist
    /// item 4): allocation/budget/pass-construction/encode failures
    /// hand TYPED failure custody (the reason plus the binding they
    /// arose under) to the presenter AFTER all renderer locks are
    /// released - never polling, never getter-only, never a silent
    /// success-shaped flat fallback. Distinct from stale/transient
    /// drops, which carry no latch and no event by design.
    /// The sink carries the IMMUTABLE failure-time custody: reason,
    /// the binding it arose under, and the authority generation read
    /// atomically with the failure latch - never reconstructed later.
    private var stereoProjectionFailureSink: ((String, StereoProjectionBindingInput, UInt64) -> Void)?
    public func setStereoProjectionFailureSink(_ sink: ((String, StereoProjectionBindingInput, UInt64) -> Void)?) {
        lock.lock(); stereoProjectionFailureSink = sink; lock.unlock()
    }
    /// Invoke the failure sink with NO renderer lock AND no
    /// photonGraphLock held - every caller releases EVERY lock first.
    private func notifyStereoProjectionFailure(_ reason: String, binding: StereoProjectionBindingInput, generation: UInt64) {
        lock.lock(); let sink = stereoProjectionFailureSink; lock.unlock()
        sink?(reason, binding, generation)
    }
    /// The Float32 lane offsets the StereoProjectionPass shader
    /// CONSUMES (its 13-lane table, StereoProjectionLane.consumedNames):
    /// complete consumer validation requires every one finite.
    private static let stereoProjectionConsumedLaneOffsets: [Int] =
        [0, 1, 3, 27, 28, 29, 30, 53, 54, 55, 56, 57, 58]
    /// The 30 vr_tune keys of the original selector (Ops
    /// PHOTON-LEGACY-DOMAIN-LANE-MAP, from the actual frozen source and
    /// canonical table): 9 projection/tune keys + 21 blink keys.
    private static let legacyTuneKeyNames: [String] = [
        "vr_zoomcomp_baseline", "vr_gap_frac", "vr_gap_blur_frac",
        "vr_vignette_ref_fov", "vr_parallax_strength", "vr_parallax_disparity",
        "vr_vignette_start", "vr_vignette_darken", "vr_vignette_blur",
        "blink_lid_l", "blink_lid_r", "blink_reopen_l", "blink_reopen_r",
        "blink_close_ms", "blink_open_ms", "blink_failopen_ms", "blink_adapt_ms",
        "blink_upper", "blink_lower", "blink_arc", "blink_fringe",
        "blink_glow", "blink_glow_radius", "blink_slit_blur", "blink_contrast",
        "blink_lift", "blink_sbs_strength", "blink_warm_r", "blink_warm_g",
        "blink_warm_b",
    ]
    /// Read one lane's raw 32-bit word from the 508-byte block.
    private static func laneWord(_ block:Data, _ offset:Int) -> UInt32? {
        let byteOffset = offset * 4
        guard byteOffset + 4 <= block.count else { return nil }
        return block.withUnsafeBytes { $0.loadUnaligned(fromByteOffset:byteOffset, as:UInt32.self) }
    }
    /// R2 FULL legacy-variant domain (Ops selector map,
    /// PHOTON-LEGACY-DOMAIN-LANE-MAP): nil when the block satisfies the
    /// original legacy selector's block-representable window, else the
    /// typed refusal reason. Tune defaults are read from the canonical
    /// LookParameterTable by name; a missing table entry fails CLOSED.
    /// NOT block-representable (host-fenced elsewhere, named in the
    /// packet note): session.toolsActive while enabled, and a fresh
    /// blink-analog measurement with zero lids - the restricted native
    /// entry excludes the camera route by design (head/blink consumers
    /// explicitly Off are admission preconditions of a vended state).
    private static func legacySelectorDomainViolation(block:Data) -> String? {
        // (a) All 30 vr_tune keys at their exact Float32-quantized
        // defaults - the explicit Ops-mapped key set ONLY (other
        // stereoProjection-stage lanes like vr_source_layout are NOT
        // tune keys; they are checked with their own semantics below).
        for name in Self.legacyTuneKeyNames {
            guard let p = LookParameterTable.all.first(where: { $0.name == name }),
                  case .floatUniform = p.kind,
                  let word = laneWord(block, p.offset),
                  word == Float32(p.defaultValue).bitPattern else {
                return "stereo projection refused: nondefault vr_tune[\(name)] (legacy-variant domain)"
            }
        }
        // (b) The selector's non-tune window. Every numeric check is
        // NaN-TIGHT: a non-finite word is malformed input, never a pass
        // (NaN > 0 is false and would slip a plain `> 0` comparison).
        guard let layout = laneWord(block, 8) else {
            return "stereo projection refused: vr_source_layout missing (legacy-variant domain)"
        }
        let layoutF = Float32(bitPattern: layout)
        guard layoutF.isFinite, layoutF == 3 || layoutF == 4 else {
            return "stereo projection refused: vr_source_layout outside VR180 SBS/TB (3/4) (legacy-variant domain)"
        }
        for (offset, label) in [(68, "vr_pack"), (4, "vr_surface_w"), (23, "vr_aspect_override")] as [(Int, String)] {
            if let w = laneWord(block, offset) {
                let f = Float32(bitPattern: w)
                guard f.isFinite, f <= 0 else {
                    return "stereo projection refused: \(label) > 0 or non-finite (legacy-variant domain)"
                }
            }
        }
        guard let cx = laneWord(block, 21), let cy = laneWord(block, 22) else {
            return "stereo projection refused: vr_crop_x/y missing (legacy-variant domain)"
        }
        let cxf = Float32(bitPattern: cx), cyf = Float32(bitPattern: cy)
        guard cxf.isFinite, cyf.isFinite, cxf == 1, cyf == 1 else {
            return "stereo projection refused: vr_crop_x/y != 1 (legacy-variant domain)"
        }
        if let w = laneWord(block, 11) {
            let f = Float32(bitPattern: w)
            guard f.isFinite, f <= 0 else {
                return "stereo projection refused: vr_flat_sbs (legacy-variant domain)"
            }
        }
        // (c) COMPLETE consumer validation (producer checklist item 3):
        // the public binding accepts arbitrary 508-byte Data, so the
        // consumer validates EVERY Float32 lane the pass consumes (the
        // 13-lane table in StereoProjectionPass) for finiteness - not
        // length alone, not only the selector window.
        for offset in Self.stereoProjectionConsumedLaneOffsets {
            guard let w = laneWord(block, offset), Float32(bitPattern: w).isFinite else {
                return "stereo projection refused: non-finite consumed lane @\(offset) (malformed block)"
            }
        }
        return nil
    }

    /// First session on a FRESH renderer (r6 finding 6: the r5 public
    /// beginSession reset sequence state mid-life with NO drain, reopening
    /// over live GPU work). Mid-life session changes go through
    /// restartSession (drain first). Returns false typed when the renderer
    /// is not quiescent-fresh; state is left untouched.
    @discardableResult
    public func beginSession(sessionID: String, generation: UInt64) -> Bool {
        lock.lock(); defer { lock.unlock() }
        let inFlight = slots.reduce(0) { $0 + $1.readers } + legacyInFlight + admittedUncommitted
        guard inFlight == 0, records.isEmpty, lastUploadedIdentity == nil else {
            counters.sealedDrops += 1
            return false
        }
        self.sessionID = sessionID
        self.sessionGeneration = generation
        self.lastSequence = 0
        self.sourceCrop = .full
        sealed = false
        sealedExternally = false
        return true
    }

    /// Transition mutation surface (r6 finding 6 closure discipline): ALL
    /// render-state mutation during a transition goes through this type,
    /// which exists only inside transition() - running under the lock,
    /// AFTER the drain, BEFORE admission reopens. The r5 closure received
    /// the whole renderer; nothing bounded what it could mutate.
    private struct TransitionContext {
        let r: MetalRenderer
        var pendingLayerApply: (layer: CAMetalLayer, contract: SurfaceContract)? = nil
        /// Epoch advance, checked: overflow seals EXHAUSTED (typed,
        /// permanent) rather than aliasing an old epoch (r6 finding 6).
        func bumpEpoch() {
            let (e, ov) = r.epoch.addingReportingOverflow(1)
            if ov { r.exhaustedSeal = true } else { r.epoch = e }
        }
        /// Install a NEW immutable render state derived from the LATEST
        /// locked state (r6 finding 6: the r5 code computed the revision
        /// BEFORE serialization, so geometry changes during the drain were
        /// silently overwritten). Drawable geometry carries forward when
        /// the new contract pins none. Pipeline builds under the lock:
        /// slow, but transitions are serialized and rare - correctness
        /// first.
        mutating func installRenderState(contract c0: SurfaceContract, ot: OutputTransform,
                                         layer: CAMetalLayer?) throws {
            let latest = r.renderState
            var c = c0
            if (c.drawableWidth == 0 || c.drawableHeight == 0),
               latest.contract.drawableWidth > 0, latest.contract.drawableHeight > 0 {
                c = c.withDrawableSize(width: latest.contract.drawableWidth,
                                       height: latest.contract.drawableHeight)
            }
            let (rev, ov) = latest.surfaceRevision.addingReportingOverflow(1)
            if ov { r.exhaustedSeal = true; throw MetalRendererError.transitionExhausted }
            let st = try MetalRenderer.makeState(device: r.device, contract: c, revision: rev, ot: ot)
            r.renderState = st
            r.resetRingLocked(contract: c)
            r.lastUploadedIdentity = nil
            r.clearOverlayStateLocked()
            r.counters.renegotiations += 1
            if let layer { pendingLayerApply = (layer, c) }
        }
        /// Mid-life session change: same contract, cleared ring + records,
        /// adopted session identity, deliberate reopen (clears the
        /// external-seal fence; the presenter's own closed flag stays the
        /// outer fence for user-close).
        func adoptSession(sessionID: String, generation: UInt64) {
            r.resetRingLocked(contract: r.renderState.contract)
            r.records = []
            r.lastUploadedIdentity = nil
            r.clearOverlayStateLocked()
            r.sessionID = sessionID
            r.sessionGeneration = generation
            r.lastSequence = 0
            r.sealedExternally = false
        }
    }

    private func resetRingLocked(contract c: SurfaceContract) {
        slots = (0..<c.maxInFlight).map { _ in var s = Slot(); s.epoch = epoch; return s }
    }

    private func clearOverlayStateLocked() {
        let keys = [FrameIdentity](overlayLeases.keys)
        for k in keys { if let v = overlayLeases[k] { tempBytesInUse -= v.bytes } }
        overlayLeases.removeAll()
        overlayReceipts.removeAll()
        if stereoBinding != nil || stereoRefusal != nil { stereoBinding = nil; stereoRefusal = nil; bumpStereoGenerationLocked() } // P31: ring/session reset clears the authority
    }

    /// Atomic transition core: serialize transitions, seal admission, drain
    /// the old ring (bounded, monotonic clock), THEN run the mutation
    /// surface under the lock, THEN apply the layer on the MainActor with
    /// admission STILL sealed, THEN reopen. On residual/exhaustion the
    /// state stays SEALED and a typed error is thrown - NO reopen with
    /// live GPU work.
    private func transition(_ body: (inout TransitionContext) throws -> Void) async throws {
        let began = withLock { () -> Bool in
            if transitionInFlight { return false }
            transitionInFlight = true
            sealed = true
            return true
        }
        if !began { throw MetalRendererError.transitionInProgress }
        let residual = await drainInFlight(maxWaitSeconds: 2.0)
        // ONE section from the drain settlement through the mutation surface, as before:
        // `body` is synchronous, so nothing suspends while the lock is held.
        let pending = try withLock { () throws -> (layer: CAMetalLayer, contract: SurfaceContract)? in
            lastDrainResidual = residual
            if residual != 0 {
                transitionInFlight = false // stays sealed; close() or a later transition may retry
                throw MetalRendererError.transitionResidual(residual)
            }
            for i in slots.indices { legacyInFlight += slots[i].readers }
            retiredSlotBytes += allocatedSlotBytes
            allocatedSlotBytes = 0
            // r6 finding 5: with NO legacy readers there is nothing to drain -
            // reclaim the retired bytes NOW (the r5 code only reclaimed on
            // legacy release, permanently leaking the budget: ghost bytes).
            if legacyInFlight == 0 { retiredSlotBytes = 0 }
            var ctx = TransitionContext(r: self)
            do {
                try body(&ctx)
            } catch {
                transitionInFlight = false // stays sealed
                throw error
            }
            if exhaustedSeal {
                transitionInFlight = false
                throw MetalRendererError.transitionExhausted
            }
            return ctx.pendingLayerApply
        }
        // CAMetalLayer property writes are MainActor work (r6 finding 6);
        // admission stays sealed across the hop, so no frame can commit
        // against the new state before the layer matches it.
        if let p = pending {
            await MainActor.run { SurfaceNegotiator.applyValidated(p.contract, to: p.layer, device: device) }
        }
        withLock {
            // Reopen ONLY when nothing sealed us externally (user close) while
            /// the drain/apply ran, and no exhaustion fired.
            if !sealedExternally && !exhaustedSeal { sealed = false }
            transitionInFlight = false
        }
    }

    /// L5 extension seam: renegotiate surface + pipeline on the SAME
    /// renderer (no fork). Drain BEFORE install; the live layer is
    /// re-negotiated on the MainActor before admission reopens.
    public func renegotiate(_ newContract: SurfaceContract, ot: OutputTransform,
                            layer: CAMetalLayer?) async throws {
        let c = try newContract.validated()
        try await transition { ctx in
            ctx.bumpEpoch()
            try ctx.installRenderState(contract: c, ot: ot, layer: layer)
        }
    }

    /// Mid-life session change: quiesce, THEN clear frames/records and
    /// reopen with the new session (typed failure on residual, no reopen).
    @discardableResult
    public func restartSession(sessionID: String, generation: UInt64) async throws -> Int {
        do {
            try await transition { ctx in
                ctx.bumpEpoch()
                ctx.adoptSession(sessionID: sessionID, generation: generation)
            }
            return 0
        } catch MetalRendererError.transitionResidual(let r) {
            return r
        }
    }

    /// Synchronous close-intent fence + admission barrier. TYPED result
    /// (r6 finding 1): the r5 seal returned Void even with admitted frames
    /// still uncommitted. Keepalive-stall wait: the fence holds while
    /// admitted frames show PROGRESS (heartbeat refreshed at admission,
    /// drawable acquisition, commit gate); a bracket stalled longer than
    /// the barrier budget (blocked nextDrawable) expires the wait typed.
    /// An absolute cap of 2x the budget bounds even a live-heartbeat wait.
    @discardableResult
    public func seal(maxBarrierSeconds: Double = 2.0) -> SealOutcome {
        let barrier = (maxBarrierSeconds.isFinite && maxBarrierSeconds > 0) ? min(maxBarrierSeconds, 60) : 2.0
        let stallNs = UInt64(barrier * 1e9)
        lock.lock()
        sealed = true
        sealedExternally = true
        let start = DispatchTime.now().uptimeNanoseconds
        while admittedUncommitted > 0 {
            let now = DispatchTime.now().uptimeNanoseconds
            let stalledFor = now &- barrierHeartbeat
            let waited = now &- start
            if stalledFor >= stallNs || waited >= 2 &* stallNs { break }
            lock.unlock()
            usleep(1000)
            lock.lock()
        }
        let pending = admittedUncommitted
        if pending > 0 { counters.sealResidualEvents += 1 }
        lock.unlock()
        return pending == 0 ? .quiesced : .residual(pending: pending)
    }

    private func admissionBlockedLocked() -> Bool { sealed || transitionInFlight || exhaustedSeal }

    /// Full-identity check, LOCK-HELD ONLY (r6 finding 6: the r5
    /// renderAndPresent called this unlocked - a TOCTOU against session
    /// and revision state).
    private func identityOKLocked(_ identity: FrameIdentity) -> Bool {
        identity.sessionID == sessionID &&
        identity.sessionGeneration == sessionGeneration &&
        identity.surfaceRevision == renderState.surfaceRevision
    }

    public func upload(rgba bytes: [UInt8], width: Int, height: Int,
                       identity: FrameIdentity) -> UploadOutcome {
        uploadBytes(byteCount: bytes.count, width: width, height: height,
                    bytesPerPixel: 4, requiredFormat: .sdrRGBA8, identity: identity) { tex in
            bytes.withUnsafeBytes { raw in
                if let base = raw.baseAddress {
                    tex.replace(region: MTLRegionMake2D(0, 0, width, height),
                                mipmapLevel: 0, withBytes: base, bytesPerRow: width * 4)
                }
            }
            return SHA256.hash(data: Data(bytes)).map { String(format: "%02x", $0) }.joined()
        }
    }

    /// 16F upload (EDR/linear surface only). r6 finding 4: the r5 code
    /// passed the WORD count to a BYTE expectation (count == need could
    /// never hold: 1 pixel = 4 words = 8 bytes), so EVERY 16F upload was
    /// refused. Length is validated FIRST (in bytes), THEN the NaN/Inf
    /// scan runs (no full-buffer scan on a malformed call).
    public func upload16F(halfWords: [UInt16], width: Int, height: Int,
                          identity: FrameIdentity) -> UploadOutcome {
        let (px, o1) = width.multipliedReportingOverflow(by: height)
        let (words, o2) = px.multipliedReportingOverflow(by: 4)
        guard !o1, !o2 else {
            countersAdd { $0.validationRejections += 1 }; return .rejectedOverflow
        }
        guard halfWords.count == words else {
            countersAdd { $0.validationRejections += 1 }
            return .rejectedPayloadLength(expected: words &* 2, actual: halfWords.count &* 2)
        }
        // Half-float NaN/Inf: exponent bits all set.
        for w in halfWords where (w & 0x7C00) == 0x7C00 {
            countersAdd { $0.validationRejections += 1 }
            return .rejectedNonFinitePayload
        }
        let (byteCount, o3) = halfWords.count.multipliedReportingOverflow(by: 2)
        guard !o3 else {
            countersAdd { $0.validationRejections += 1 }; return .rejectedOverflow
        }
        return uploadBytes(byteCount: byteCount, width: width, height: height,
                           bytesPerPixel: 8, requiredFormat: .edrRGBA16F, identity: identity) { tex in
            halfWords.withUnsafeBytes { raw in
                if let base = raw.baseAddress {
                    tex.replace(region: MTLRegionMake2D(0, 0, width, height),
                                mipmapLevel: 0, withBytes: base, bytesPerRow: width * 8)
                }
            }
            return halfWords.withUnsafeBytes { raw in
                SHA256.hash(data: Data(raw)).map { String(format: "%02x", $0) }.joined()
            }
        }
    }

    /// P30/W2 (arch-197a item 2, arch-197b): ZERO-COPY VT upload. The
    /// CVPixelBuffer is textured via CVMetalTextureCache (no CPU read of
    /// pixel data) and converted YUV->RGB by a shader INTO the slot
    /// texture - BEFORE the colour stage: from there the frame is
    /// indistinguishable from a CPU RGBA upload (same output transform,
    /// overlay, geometry, present machinery). The conversion pass commits
    /// on the renderer's own queue, so in-order execution lands it before
    /// any later renderAndPresent sampling the slot. A BGRA buffer (VT
    /// already converted) blits instead - still zero CPU. .okZeroCopy
    /// carries no sha (see UploadOutcome).
    public func upload(vtFrame payload: VTFramePayload, identity: FrameIdentity) -> UploadOutcome {
        lock.lock()
        if admissionBlockedLocked() { lock.unlock(); countersAdd { $0.sealedDrops += 1 }; return .rejectedSealed }
        guard identityOKLocked(identity) else {
            lock.unlock(); countersAdd { $0.staleGenerationDrops += 1 }; return .rejectedStaleGeneration
        }
        guard identity.sequence > lastSequence else {
            lock.unlock(); countersAdd { $0.sequenceRegressDrops += 1 }; return .rejectedSequenceRegress
        }
        guard let provenance = payload.provenance, let expected = identity.producerSource,
              provenance.admits(source: expected, ptsSeconds: identity.ptsSeconds,
                                durationSeconds: provenance.durationSeconds) else {
            lock.unlock(); countersAdd { $0.staleGenerationDrops += 1 }; return .rejectedStaleGeneration
        }
        guard VTZeroCopyAdmission.isTexturable(payload.cvPixelFormat),
              payload.cvPixelFormat == CVPixelBufferGetPixelFormatType(payload.pixelBuffer),
              payload.width == CVPixelBufferGetWidth(payload.pixelBuffer),
              payload.height == CVPixelBufferGetHeight(payload.pixelBuffer),
              CVPixelBufferGetPlaneCount(payload.pixelBuffer) == 2 else {
            lock.unlock(); countersAdd { $0.validationRejections += 1 }; return .rejectedUnsupportedVariant
        }
        let width = payload.width, height = payload.height
        guard width > 0, height > 0,
              width <= SurfaceContract.maxTextureSide, height <= SurfaceContract.maxTextureSide else {
            lock.unlock(); countersAdd { $0.validationRejections += 1 }; return .rejectedInvalidSize
        }
        let (px, ov1) = width.multipliedReportingOverflow(by: height)
        let (need, ov2) = px.multipliedReportingOverflow(by: 4)
        guard !ov1, !ov2 else { lock.unlock(); countersAdd { $0.validationRejections += 1 }; return .rejectedOverflow }
        guard need <= SurfaceContract.maxFrameBytes else {
            lock.unlock(); countersAdd { $0.byteBudgetRejections += 1 }; return .rejectedByteBudget
        }
        // The conversion pass writes RGBA8; an EDR/16F contract is a typed
        // refusal (same shape as a 16F upload on an SDR surface).
        guard renderState.contract.pixelFormat == .sdrRGBA8 else {
            lock.unlock(); countersAdd { $0.validationRejections += 1 }; return .rejectedUnsupportedVariant
        }
        guard let cache = vtCacheLocked() else {
            lock.unlock(); countersAdd { $0.allocationFailures += 1 }; return .rejectedAllocationFailed
        }
        // P30 candidate: no per-frame manual flush. Apple docs: the cache flushes unused resources on every
        // CVMetalTextureCacheCreateTextureFromImage and by kCVMetalTextureCacheMaximumTextureAgeKey (default 1 s;
        // this cache is created with nil attributes in vtCacheLocked). In-flight CVMetalTextures are owned by
        // `keepAlive` -> completion handler below. `lock` is HELD here and is a non-recursive NSLock, so the
        // counter is incremented directly (countersAdd would re-lock and hang).
        if vtFlushPolicy.shouldFlush(width: payload.width, height: payload.height, cvPixelFormat: payload.cvPixelFormat) {
            CVMetalTextureCacheFlush(cache, 0)
            counters.vtCacheFlushes += 1
        }
        let pb = payload.pixelBuffer
        // The CVMetalTexture objects own the MTLTextures; they must outlive
        // the GPU pass. The completion-handler capture retains them until
        // the conversion/copy completes.
        var keepAlive: [CVMetalTexture] = []
        func planeTexture(_ plane: Int, _ format: MTLPixelFormat, _ w: Int, _ h: Int) -> MTLTexture? {
            var out: CVMetalTexture?
            guard CVMetalTextureCacheCreateTextureFromImage(nil, cache, pb, nil, format, w, h, plane, &out) == kCVReturnSuccess,
                  let cvt = out, let tex = CVMetalTextureGetTexture(cvt) else { return nil }
            keepAlive.append(cvt)
            return tex
        }
        enum VTSource { case biplanar(MTLTexture, MTLTexture, VTYUVToRGBCoefficients); case bgra(MTLTexture) }
        let source: VTSource
        switch payload.cvPixelFormat {
        case kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange:
            guard let y = planeTexture(0, .r8Unorm, width, height),
                  let uv = planeTexture(1, .rg8Unorm, (width + 1) / 2, (height + 1) / 2) else {
                lock.unlock(); countersAdd { $0.allocationFailures += 1 }; return .rejectedAllocationFailed
            }
            source = .biplanar(y, uv, payload.coefficients)
        default:
            lock.unlock(); countersAdd { $0.validationRejections += 1 }; return .rejectedUnsupportedVariant
        }
        var freeIdx = -1
        for i in 0..<slots.count where slots[i].readers == 0 { freeIdx = i; break }
        guard freeIdx >= 0 else { lock.unlock(); countersAdd { $0.slotStarvationDrops += 1 }; return .rejectedStarved }
        var importedBytes = 0
        for plane in 0..<2 {
            let (size, overflow) = CVPixelBufferGetBytesPerRowOfPlane(pb, plane)
                .multipliedReportingOverflow(by: CVPixelBufferGetHeightOfPlane(pb, plane))
            let (total, sumOverflow) = importedBytes.addingReportingOverflow(size)
            guard !overflow, !sumOverflow, size >= 0, total <= SurfaceContract.maxFrameBytes else {
                lock.unlock(); countersAdd { $0.byteBudgetRejections += 1 }; return .rejectedByteBudget
            }
            importedBytes = total
        }
        let retainedNativeBytes = slots.reduce(0) { $0 + $1.nativeBytes }
        guard importedBytes <= SurfaceContract.maxFrameBytes,
              allocatedSlotBytes + retiredSlotBytes + retainedNativeBytes - slots[freeIdx].nativeBytes + importedBytes <= SurfaceContract.maxAggregateSlotBytes else {
            lock.unlock(); countersAdd { $0.byteBudgetRejections += 1 }; return .rejectedByteBudget
        }
        let oldBytes = slots[freeIdx].width * slots[freeIdx].height * 4
        // A slot reused from the CPU path lacks render-target usage; the
        // budget-checked replacement path is the same as a size change.
        if slots[freeIdx].width != width || slots[freeIdx].height != height
            || slots[freeIdx].texture == nil || !slots[freeIdx].texture!.usage.contains(.renderTarget) {
            if allocatedSlotBytes - oldBytes + need + retiredSlotBytes + retainedNativeBytes - slots[freeIdx].nativeBytes + importedBytes > SurfaceContract.maxAggregateSlotBytes {
                lock.unlock(); countersAdd { $0.byteBudgetRejections += 1 }; return .rejectedByteBudget
            }
            let td = MTLTextureDescriptor.texture2DDescriptor(
                pixelFormat: SurfaceNegotiator.metalPixelFormat(.sdrRGBA8),
                width: width, height: height, mipmapped: false)
            // .shaderRead for the present pass, .renderTarget for the
            // conversion pass; .shared so a later CPU upload can still
            // replace() into the reused slot.
            td.usage = [.shaderRead, .renderTarget]
            td.storageMode = .shared
            guard let t = device.makeTexture(descriptor: td) else {
                lock.unlock(); countersAdd { $0.allocationFailures += 1 }; return .rejectedAllocationFailed
            }
            allocatedSlotBytes = allocatedSlotBytes - oldBytes + need
            slots[freeIdx].texture = t
            slots[freeIdx].width = width
            slots[freeIdx].height = height
        }
        let slotTex = slots[freeIdx].texture!
        guard let cb = queue.makeCommandBuffer() else {
            lock.unlock(); countersAdd { $0.allocationFailures += 1 }; return .rejectedAllocationFailed
        }
        // The upload route for the export alpha proof: biplanar goes through the goravVTFMain
        // conversion shader (literal alpha 1.0); bgra is a blit copy (source alpha unproven).
        let slotRoute: PhotonExportBaseRoute
        if case .biplanar = source { slotRoute = .vtConverted } else { slotRoute = .vtBlitCopy }
        switch source {
        case .biplanar(let yTex, let uvTex, var coeffs):
            guard let pipe = vtPipelineLocked() else {
                lock.unlock(); countersAdd { $0.allocationFailures += 1 }; return .rejectedAllocationFailed
            }
            let rpd = MTLRenderPassDescriptor()
            rpd.colorAttachments[0].texture = slotTex
            rpd.colorAttachments[0].loadAction = .dontCare
            rpd.colorAttachments[0].storeAction = .store
            guard let enc = cb.makeRenderCommandEncoder(descriptor: rpd) else {
                lock.unlock(); countersAdd { $0.allocationFailures += 1 }; return .rejectedAllocationFailed
            }
            enc.setRenderPipelineState(pipe)
            enc.setFragmentTexture(yTex, index: 0)
            enc.setFragmentTexture(uvTex, index: 1)
            enc.setFragmentSamplerState(sampler, index: 0)
            enc.setFragmentBytes(&coeffs, length: MemoryLayout<VTYUVToRGBCoefficients>.stride, index: 0)
            enc.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
            enc.endEncoding()
        case .bgra(let tex):
            guard let blit = cb.makeBlitCommandEncoder() else {
                lock.unlock(); countersAdd { $0.allocationFailures += 1 }; return .rejectedAllocationFailed
            }
            blit.copy(from: tex, sourceSlice: 0, sourceLevel: 0,
                      sourceOrigin: MTLOriginMake(0, 0, 0), sourceSize: MTLSizeMake(width, height, 1),
                      to: slotTex, destinationSlice: 0, destinationLevel: 0,
                      destinationOrigin: MTLOriginMake(0, 0, 0))
            blit.endEncoding()
        }
        let slotIndex = freeIdx, conversionEpoch = epoch
        // The slot and GPU callback independently own the native image.
        // Conversion is itself a slot reader: CPU/native reuse must wait.
        // Export alpha provenance (2026-11-26 ruling finding 3): the biplanar route rendered through
        // goravVTFMain, which returns alpha as the literal 1.0 - proven opaque BY SHADER. The bgra
        // route is a blit copy: its alpha is whatever the source texture carried - unproven. Both set
        // nativeFrame.ownership, so ownership!=nil is NOT the proof; the recorded route is.
        slots[freeIdx].uploadRoute = slotRoute
        slots[freeIdx].nativeFrame.replace(with: payload.ownership)
        slots[freeIdx].nativeBytes = importedBytes
        slots[freeIdx].readers += 1
        let nativeOwnership = payload.ownership, textures = keepAlive
        cb.addCompletedHandler { [self, nativeOwnership, textures] command in
            withExtendedLifetime((nativeOwnership, textures)) {
            if command.status != .completed {
                lock.lock()
                if slots.indices.contains(slotIndex), slots[slotIndex].epoch == conversionEpoch,
                   slots[slotIndex].identity == identity { slots[slotIndex].identity = nil }
                counters.presentErrors += 1
                lock.unlock()
            }
            releaseLease(slotIndex: slotIndex, epoch: conversionEpoch)
            }
        }
        cb.commit()
        slots[freeIdx].identity = identity // FULL identity stored
        slots[freeIdx].epoch = epoch
        lastSequence = identity.sequence // advance only on accepted upload
        lastUploadedIdentity = identity
        // Same overlay-lease eviction as the CPU path (r6 findings 3/5).
        var live = Set<FrameIdentity>()
        for s in slots { if let id = s.identity { live.insert(id) } }
        let deadKeys = overlayLeases.keys.filter { !live.contains($0) }
        for k in deadKeys {
            if let v = overlayLeases.removeValue(forKey: k) { tempBytesInUse -= v.bytes }
            overlayReceipts.removeValue(forKey: k)
        }
        lock.unlock()
        countersAdd { $0.uploadsOK += 1 }
        return .okZeroCopy
    }

    private func vtCacheLocked() -> CVMetalTextureCache? {
        if let c = vtTextureCache { return c }
        var cache: CVMetalTextureCache?
        guard CVMetalTextureCacheCreate(nil, nil, device, nil, &cache) == kCVReturnSuccess, let c = cache else { return nil }
        vtTextureCache = c
        return c
    }

    private func vtPipelineLocked() -> MTLRenderPipelineState? {
        if let p = vtPipeline { return p }
        guard let lib = try? device.makeLibrary(source: MetalRenderer.vtShaderSource, options: nil),
              let vf = lib.makeFunction(name: "goravVTVMain"),
              let ff = lib.makeFunction(name: "goravVTFMain") else { return nil }
        let desc = MTLRenderPipelineDescriptor()
        desc.vertexFunction = vf
        desc.fragmentFunction = ff
        desc.colorAttachments[0].pixelFormat = SurfaceNegotiator.metalPixelFormat(.sdrRGBA8)
        guard let p = try? device.makeRenderPipelineState(descriptor: desc) else { return nil }
        vtPipeline = p
        return p
    }

    /// P30/W2 shader: field order of VTCoeffs matches
    /// VTYUVToRGBCoefficients (8 x float, 32 bytes, setFragmentBytes).
    private static let vtShaderSource = """
    #include <metal_stdlib>
    using namespace metal;
    struct VTCoeffs { float yGain; float yCenter; float cCenter;
                      float crvGain; float cguGain; float cgvGain; float cbuGain;
                      float p010Scale; };
    struct VTVOut { float4 pos [[position]]; float2 uv; };
    vertex VTVOut goravVTVMain(uint i [[vertex_id]]) {
        float2 p = float2(i == 2 ? 3.0 : -1.0, i == 1 ? 3.0 : -1.0);
        VTVOut o; o.pos = float4(p, 0.0, 1.0);
        // Render-target row 0 is the TOP row (Metal window coords); sample
        // the source top-down so the slot matches the CPU upload's order.
        o.uv = float2(p.x * 0.5 + 0.5, 0.5 - p.y * 0.5);
        return o;
    }
    fragment float4 goravVTFMain(VTVOut in [[stage_in]],
                                 texture2d<float> yTex [[texture(0)]],
                                 texture2d<float> uvTex [[texture(1)]],
                                 sampler s [[sampler(0)]],
                                 constant VTCoeffs& c [[buffer(0)]]) {
        float y = yTex.sample(s, in.uv).r * c.p010Scale;
        float2 uv = uvTex.sample(s, in.uv).rg * c.p010Scale;
        float Y = c.yGain * (y - c.yCenter);
        float U = uv.x - c.cCenter, V = uv.y - c.cCenter;
        float r = Y + c.crvGain * V;
        float g = Y - c.cguGain * U - c.cgvGain * V;
        float b = Y + c.cbuGain * U;
        return float4(clamp(r, 0.0, 1.0), clamp(g, 0.0, 1.0), clamp(b, 0.0, 1.0), 1.0);
    }
    """

    private func uploadBytes(byteCount: Int, width: Int, height: Int, bytesPerPixel: Int,
                             requiredFormat: SurfaceContract.PixelFormat,
                             identity: FrameIdentity,
                             writer: (MTLTexture) -> String) -> UploadOutcome {
        lock.lock()
        if admissionBlockedLocked() { lock.unlock(); countersAdd { $0.sealedDrops += 1 }; return .rejectedSealed }
        guard identityOKLocked(identity) else {
            lock.unlock(); countersAdd { $0.staleGenerationDrops += 1 }; return .rejectedStaleGeneration
        }
        // Sequence must be strictly monotonic per session.
        guard identity.sequence > lastSequence else {
            lock.unlock(); countersAdd { $0.sequenceRegressDrops += 1 }; return .rejectedSequenceRegress
        }
        guard width > 0, height > 0,
              width <= SurfaceContract.maxTextureSide, height <= SurfaceContract.maxTextureSide else {
            lock.unlock(); countersAdd { $0.validationRejections += 1 }; return .rejectedInvalidSize
        }
        let (px, ov1) = width.multipliedReportingOverflow(by: height)
        let (need, ov2) = px.multipliedReportingOverflow(by: bytesPerPixel)
        guard !ov1, !ov2 else { lock.unlock(); countersAdd { $0.validationRejections += 1 }; return .rejectedOverflow }
        guard need <= SurfaceContract.maxFrameBytes else {
            lock.unlock(); countersAdd { $0.byteBudgetRejections += 1 }; return .rejectedByteBudget
        }
        guard byteCount == need else {
            lock.unlock(); countersAdd { $0.validationRejections += 1 }
            return .rejectedPayloadLength(expected: need, actual: byteCount)
        }
        guard renderState.contract.pixelFormat == requiredFormat else {
            lock.unlock(); countersAdd { $0.validationRejections += 1 }; return .rejectedUnsupportedVariant
        }
        var freeIdx = -1
        for i in 0..<slots.count where slots[i].readers == 0 { freeIdx = i; break }
        guard freeIdx >= 0 else { lock.unlock(); countersAdd { $0.slotStarvationDrops += 1 }; return .rejectedStarved }
        let oldBytes = slots[freeIdx].width * slots[freeIdx].height * bytesPerPixel
        if slots[freeIdx].width != width || slots[freeIdx].height != height || slots[freeIdx].texture == nil {
            // Replacement SUBTRACTS retired bytes; the budget accounts
            // live + retired-but-undrained textures.
            if allocatedSlotBytes - oldBytes + need + retiredSlotBytes + slots.reduce(0, { $0 + $1.nativeBytes }) - slots[freeIdx].nativeBytes > SurfaceContract.maxAggregateSlotBytes {
                lock.unlock(); countersAdd { $0.byteBudgetRejections += 1 }; return .rejectedByteBudget
            }
            let td = MTLTextureDescriptor.texture2DDescriptor(
                pixelFormat: SurfaceNegotiator.metalPixelFormat(requiredFormat),
                width: width, height: height, mipmapped: false)
            td.usage = [.shaderRead]
            td.storageMode = .shared
            guard let t = device.makeTexture(descriptor: td) else {
                lock.unlock(); countersAdd { $0.allocationFailures += 1 }; return .rejectedAllocationFailed
            }
            allocatedSlotBytes = allocatedSlotBytes - oldBytes + need
            slots[freeIdx].texture = t
            slots[freeIdx].width = width
            slots[freeIdx].height = height
        }
        slots[freeIdx].nativeFrame.recycle()
        slots[freeIdx].nativeBytes = 0
        slots[freeIdx].uploadRoute = .cpuUpload // the CPU upload path: no alpha writes, unproven
        let sha = writer(slots[freeIdx].texture!)
        slots[freeIdx].identity = identity // FULL identity stored
        slots[freeIdx].epoch = epoch
        lastSequence = identity.sequence // advance only on accepted upload
        lastUploadedIdentity = identity
        // Evict overlay leases whose frame left the ring (r6 findings
        // 3/5): they can never composite again; their temp bytes return
        // to the global ledger.
        var live = Set<FrameIdentity>()
        for s in slots { if let id = s.identity { live.insert(id) } }
        let deadKeys = overlayLeases.keys.filter { !live.contains($0) }
        for k in deadKeys {
            if let v = overlayLeases.removeValue(forKey: k) { tempBytesInUse -= v.bytes }
            overlayReceipts.removeValue(forKey: k)
        }
        lock.unlock()
        countersAdd { $0.uploadsOK += 1 }
        return .ok(sha256: sha)
    }

    func countersAdd(_ f: (inout RendererCounters) -> Void) {
        lock.lock(); f(&counters); lock.unlock()
    }
    /// Lock-held append with the record cap.
    private func recordsAppendLocked(_ r: FrameRecord) {
        records.append(r)
        if records.count > MetalRenderer.recordCap { records.removeFirst(records.count - MetalRenderer.recordCap) }
    }
    /// Attribution by FULL identity equality.
    private func recordUpdate(_ identity: FrameIdentity, _ f: (inout FrameRecord) -> Void) {
        lock.lock()
        if let i = records.lastIndex(where: { $0.identity == identity }) { f(&records[i]) }
        lock.unlock()
    }

    /// Typed lease acquisition (r6 finding 6): ONE locked section decides
    /// sealed/stale/no-match - no unlocked identity pre-check.
    /// (Internal, not private: the export binding file in this module switches over it.)
    enum AcquireResult {
        case acquired(FrameLease)
        case sealed
        case staleIdentity
        case noMatch
    }
    func acquireLease(identity: FrameIdentity) -> AcquireResult {
        lock.lock()
        defer { lock.unlock() }
        if admissionBlockedLocked() { return .sealed }
        if !identityOKLocked(identity) { return .staleIdentity }
        guard let idx = slots.firstIndex(where: { $0.identity == identity && $0.epoch == epoch }),
              let tex = slots[idx].texture,
              let stored = slots[idx].identity else { return .noMatch }
        slots[idx].readers += 1
        return .acquired(FrameLease(texture: tex, slotIndex: idx, epoch: slots[idx].epoch,
                                    identity: stored, frameW: slots[idx].width, frameH: slots[idx].height,
                                    renderState: renderState, sourceCrop: sourceCrop,
                                    baseProvenance: slots[idx].uploadRoute))
    }
    /// Export binding seam (2026-11-26): acquire by the four renderer-neutral identity legs (GorAVCore
    /// PhotonExportFrameIdentity). The SAME locked sealed/stale/slot discipline as acquireLease(identity:),
    /// matched against the slots' STORED full identities (sequence is unique per session, so the match is
    /// unambiguous); the remaining FrameIdentity legs are never fabricated by the export caller.
    func acquireExportLease(sessionID sid: String, sessionGeneration gen: UInt64,
                            sequence seq: UInt64, surfaceRevision rev: UInt64) -> AcquireResult {
        lock.lock()
        defer { lock.unlock() }
        if admissionBlockedLocked() { return .sealed }
        guard sid == sessionID, gen == sessionGeneration else { return .staleIdentity }
        guard let idx = slots.firstIndex(where: {
            guard let id = $0.identity else { return false }
            return $0.epoch == epoch && id.sessionID == sid && id.sessionGeneration == gen &&
                   id.sequence == seq && id.surfaceRevision == rev
        }), let tex = slots[idx].texture,
              let stored = slots[idx].identity else { return .noMatch }
        slots[idx].readers += 1
        return .acquired(FrameLease(texture: tex, slotIndex: idx, epoch: slots[idx].epoch,
                                    identity: stored, frameW: slots[idx].width, frameH: slots[idx].height,
                                    renderState: renderState, sourceCrop: sourceCrop,
                                    baseProvenance: slots[idx].uploadRoute))
    }
    /// The renderer's own per-frame record table as renderer-neutral rows, copied under the renderer lock (sealed/blocked admission = empty = nothing confirms).
    func presentedFrameRecordsSnapshot() -> [PhotonPresentedFrameRecord] { presentedFrameRecordsIfReadable() ?? [] }
    /// The same copy with an explicit unreadable state: nil when admission is blocked (sealed / transition / exhausted). The host's receipt book needs nil, not a silent empty table.
    func presentedFrameRecordsIfReadable() -> [PhotonPresentedFrameRecord]? {
        lock.lock(); defer { lock.unlock() }
        if admissionBlockedLocked() { return nil }
        return records.map { r in
            PhotonPresentedFrameRecord(identity: PhotonExportFrameIdentity(sessionID: r.identity.sessionID, sessionGeneration: r.identity.sessionGeneration, sequence: r.identity.sequence, surfaceRevision: r.identity.surfaceRevision),
                                       ptsNum: r.identity.originalPtsNum, ptsDen: r.identity.originalPtsDen,
                                       submitted: r.submitted, completed: r.completed, callbackOK: r.callbackOK, errored: r.errored)
        }
    }
    /// The renderer's own present-record query for the host's `ledgerConfirms` (see `PhotonPresentedRecordQuery`): records copied under the renderer lock, decided outside it. Short and synchronous.
    func confirmPresented(identity: PhotonExportFrameIdentity, ptsUs: Int64) -> Bool {
        PhotonPresentedRecordQuery.confirm(records: presentedFrameRecordsSnapshot(), identity: identity, ptsUs: ptsUs)
    }
    /// The four renderer-neutral identity legs of the most recently UPLOADED (retained) frame, read under the renderer lock, or nil when none is retained / admission is blocked.
    /// Uploaded is not presented and not a same-job proof: it is only a CANDIDATE identity for a host provider that owner-fences it itself. Read-only: it acquires nothing.
    func lastUploadedExportIdentity() -> PhotonExportFrameIdentity? {
        lock.lock(); defer { lock.unlock() }
        if admissionBlockedLocked() { return nil }
        guard let id = lastUploadedIdentity else { return nil }
        return PhotonExportFrameIdentity(sessionID: id.sessionID, sessionGeneration: id.sessionGeneration, sequence: id.sequence, surfaceRevision: id.surfaceRevision)
    }
    private func acquireLastLease() -> AcquireResult {
        lock.lock()
        defer { lock.unlock() }
        if admissionBlockedLocked() { return .sealed }
        guard let last = lastUploadedIdentity,
              let idx = slots.firstIndex(where: { $0.identity == last && $0.epoch == epoch }),
              let tex = slots[idx].texture,
              let stored = slots[idx].identity else { return .noMatch }
        slots[idx].readers += 1
        return .acquired(FrameLease(texture: tex, slotIndex: idx, epoch: slots[idx].epoch,
                                    identity: stored, frameW: slots[idx].width, frameH: slots[idx].height,
                                    renderState: renderState, sourceCrop: sourceCrop,
                                    baseProvenance: slots[idx].uploadRoute))
    }
    /// Epoch-checked release; when the legacy counter drains, retired ring
    /// bytes are reclaimed.
    func releaseLease(slotIndex: Int, epoch leaseEpoch: UInt64) {
        lock.lock()
        if slots.indices.contains(slotIndex), slots[slotIndex].epoch == leaseEpoch, slots[slotIndex].readers > 0 {
            slots[slotIndex].readers -= 1
        } else if leaseEpoch != epoch, legacyInFlight > 0 {
            legacyInFlight -= 1
            if legacyInFlight == 0 { retiredSlotBytes = 0 }
        }
        lock.unlock()
    }

    private func releaseOverlayTemp(_ ol: OverlayLease) {
        lock.lock(); tempBytesInUse -= ol.bytes; lock.unlock()
    }

    /// L8 seal capability (r6 finding 3): withdraw ONE plan - re-renders
    /// stop compositing it immediately; typed + counted.
    @discardableResult
    public func revokeOverlayPlan(for identity: FrameIdentity) -> Bool {
        lock.lock(); defer { lock.unlock() }
        guard let ol = overlayLeases.removeValue(forKey: identity) else { return false }
        tempBytesInUse -= ol.bytes
        overlayReceipts.removeValue(forKey: identity)
        counters.overlayRevocations += 1
        return true
    }
    /// L8 seal capability: withdraw ALL plans (e.g. subtitle session end).
    public func revokeAllOverlayPlans() {
        lock.lock()
        let keys = [FrameIdentity](overlayLeases.keys)
        for k in keys {
            if let v = overlayLeases.removeValue(forKey: k) { tempBytesInUse -= v.bytes }
            overlayReceipts.removeValue(forKey: k)
        }
        counters.overlayRevocations += keys.count
        lock.unlock()
    }
    /// L8 authority receipt query: what plan (if any) the renderer
    /// composited for this identity at its last gated submit.
    public func overlayReceipt(for identity: FrameIdentity) -> OverlayCompositeReceipt? {
        lock.lock(); defer { lock.unlock() }
        return overlayReceipts[identity]
    }

    /// Overlay validation (r6 finding 3): FULL identity equality (session,
    /// generation, sequence, revision, PTS, track, score, stream
    /// index/handle, PTS timebase, presentation epoch) + epoch, under a
    /// locked state snapshot - the r5 code checked session/sequence/
    /// revision only and read renderState unlocked. Geometry uses CHECKED
    /// arithmetic; premultiplication validated (color <= alpha per pixel);
    /// bytes counted in the GLOBAL in-use ledger (per-call cap 64 MiB,
    /// L8 r7 aligned). Returns nil ONLY with a typed counter; the caller
    /// turns it into a typed refusal, never a silent bare present.
    private func overlayValidation(_ overlay: PresenterOverlay, lease: FrameLease) -> OverlayLease? {
        guard overlay.identity == lease.identity else {
            countersAdd { $0.overlayStaleDrops += 1 }; return nil
        }
        lock.lock()
        let currentRevision = renderState.surfaceRevision
        let currentEpoch = epoch
        lock.unlock()
        guard overlay.identity.surfaceRevision == currentRevision, lease.epoch == currentEpoch else {
            countersAdd { $0.overlayStaleDrops += 1 }; return nil
        }
        guard lease.renderState.contract.pixelFormat == .sdrRGBA8,
              case .sdrRGBA8Premultiplied(let rgba, let ow, let oh) = overlay.representation else {
            countersAdd { $0.overlayInvalidDrops += 1 }; return nil
        }
        let (oxEnd, ov1) = overlay.frameX.addingReportingOverflow(overlay.frameW)
        let (oyEnd, ov2) = overlay.frameY.addingReportingOverflow(overlay.frameH)
        let (opx, ov3) = ow.multipliedReportingOverflow(by: oh)
        let (obytes, ov4) = opx.multipliedReportingOverflow(by: 4)
        guard !ov1, !ov2, !ov3, !ov4,
              ow > 0, oh > 0,
              ow <= SurfaceContract.maxTextureSide, oh <= SurfaceContract.maxTextureSide,
              obytes <= MetalRenderer.maxTemporaryBytesPerCall,
              rgba.count == obytes,
              overlay.frameX >= 0, overlay.frameY >= 0,
              overlay.frameW > 0, overlay.frameH > 0,
              oxEnd <= lease.frameW, oyEnd <= lease.frameH else {
            countersAdd { $0.overlayInvalidDrops += 1 }; return nil
        }
        // Premultiplication check: no color channel may exceed alpha.
        var i = 0
        while i + 3 < rgba.count {
            if rgba[i] > rgba[i + 3] || rgba[i + 1] > rgba[i + 3] || rgba[i + 2] > rgba[i + 3] {
                countersAdd { $0.overlayInvalidDrops += 1 }; return nil
            }
            i += 4
        }
        // Global in-use ledger (r6 finding 5), lock-held.
        lock.lock()
        guard tempBytesInUse + obytes <= MetalRenderer.maxTemporaryBytesInUse else {
            lock.unlock(); countersAdd { $0.tempBudgetRejections += 1 }; return nil
        }
        tempBytesInUse += obytes
        lock.unlock()
        let td = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm,
                                                          width: ow, height: oh, mipmapped: false)
        td.usage = [.shaderRead]
        td.storageMode = .shared
        guard let t = device.makeTexture(descriptor: td) else {
            lock.lock(); tempBytesInUse -= obytes; lock.unlock()
            countersAdd { $0.allocationFailures += 1 }; return nil
        }
        rgba.withUnsafeBytes { raw in
            if let base = raw.baseAddress {
                t.replace(region: MTLRegionMake2D(0, 0, ow, oh), mipmapLevel: 0,
                          withBytes: base, bytesPerRow: ow * 4)
            }
        }
        var p = baseParams(lease: lease)
        p.overlayEnabled = 1
        p.ox = Float(overlay.frameX); p.oy = Float(overlay.frameY)
        p.ow = Float(overlay.frameW); p.oh = Float(overlay.frameH)
        return OverlayLease(identity: lease.identity, texture: t, params: p, epoch: lease.epoch,
                            planRevision: overlay.subtitlePlanRevision, bytes: obytes,
                            ox: overlay.frameX, oy: overlay.frameY,
                            ow: overlay.frameW, oh: overlay.frameH)
    }

    private func baseParams(lease: FrameLease) -> GorAVFrameParamsCPU {
        let st = lease.renderState
        return GorAVFrameParamsCPU(
            overlayEnabled: 0, frameW: Float(lease.frameW), frameH: Float(lease.frameH),
            ox: 0, oy: 0, ow: 0, oh: 0,
            sequence: UInt32(truncatingIfNeeded: lease.identity.sequence),
            surfaceRevision: UInt32(truncatingIfNeeded: lease.identity.surfaceRevision),
            kernelID: st.kernelID, armID: st.armID,
            referenceWhiteNits: Float(st.contract.referenceWhiteNits),
            sourceMinNits: Float(st.contract.sourceSignal?.masteringMinNits ?? 0),
            sourceMaxNits: Float(st.contract.sourceSignal?.masteringMaxNits ?? 0))
    }

    /// Geometry change without renegotiation (resize). Validated + typed
    /// (r6 finding 2): sealed/transitioning renderers and invalid sizes are
    /// typed refusals, and revision overflow seals EXHAUSTED (never an
    /// alias). On accept the retained frame is REBOUND under a CANONICAL
    /// renderer-issued identity at the new revision (textures are
    /// drawable-independent) and its stored overlay plan is re-keyed and
    /// re-stamped - L8 r7: a surfaceRevision change does NOT invalidate
    /// the subtitle plan, so the plan is carried, never silently dropped.
    @discardableResult
    public func noteGeometryChange(width: Int, height: Int) -> GeometryChangeOutcome {
        lock.lock(); defer { lock.unlock() }
        if admissionBlockedLocked() { counters.geometryRejections += 1; return .rejectedSealed }
        guard width > 0, height > 0,
              width <= SurfaceContract.maxTextureSide, height <= SurfaceContract.maxTextureSide else {
            counters.geometryRejections += 1; return .rejectedInvalidSize
        }
        let st = renderState
        let (newRev, ov) = st.surfaceRevision.addingReportingOverflow(1)
        if ov { exhaustedSeal = true; counters.geometryRejections += 1; return .rejectedExhausted }
        let newState = RenderState(pipeline: st.pipeline,
                                   contract: st.contract.withDrawableSize(width: width, height: height),
                                   surfaceRevision: newRev,
                                   outputTransform: st.outputTransform,
                                   kernelID: st.kernelID, armID: st.armID)
        renderState = newState
        if let oldID = lastUploadedIdentity,
           let idx = slots.firstIndex(where: { $0.identity == oldID && $0.epoch == epoch }) {
            let newID = oldID.withSurfaceRevision(newRev)
            slots[idx].identity = newID
            lastUploadedIdentity = newID
            if let ol = overlayLeases.removeValue(forKey: oldID) {
                let p = GorAVFrameParamsCPU(
                    overlayEnabled: 1, frameW: Float(slots[idx].width), frameH: Float(slots[idx].height),
                    ox: Float(ol.ox), oy: Float(ol.oy), ow: Float(ol.ow), oh: Float(ol.oh),
                    sequence: UInt32(truncatingIfNeeded: newID.sequence),
                    surfaceRevision: UInt32(truncatingIfNeeded: newRev),
                    kernelID: newState.kernelID, armID: newState.armID,
                    referenceWhiteNits: Float(newState.contract.referenceWhiteNits),
                    sourceMinNits: Float(newState.contract.sourceSignal?.masteringMinNits ?? 0),
                    sourceMaxNits: Float(newState.contract.sourceSignal?.masteringMaxNits ?? 0))
                overlayLeases[newID] = OverlayLease(identity: newID, texture: ol.texture, params: p,
                                                    epoch: ol.epoch, planRevision: ol.planRevision,
                                                    bytes: ol.bytes, ox: ol.ox, oy: ol.oy,
                                                    ow: ol.ow, oh: ol.oh)
            }
            if let r = overlayReceipts.removeValue(forKey: oldID) {
                overlayReceipts[newID] = OverlayCompositeReceipt(
                    identity: newID, surfaceRevision: newRev, epoch: r.epoch,
                    compositedPlanRevision: r.compositedPlanRevision)
            }
        }
        counters.geometryChangesOK += 1
        return .applied(revision: newRev)
    }

    /// G3: live host pan/zoom. Takes effect on the next encode (present or renderLast). Typed refusal when
    /// sealed or in a transition; never clamps (HostTransform validates range at construction).
    @discardableResult
    public func setHostTransform(_ t: HostTransform) -> HostTransformOutcome {
        lock.lock(); defer { lock.unlock() }
        if admissionBlockedLocked() { return .refusedSealed }
        hostTransformLock.lock(); hostTransform = t; hostTransformLock.unlock()
        return .applied
    }
    @discardableResult
    public func setSourceCrop(_ crop:SourceCrop, sessionID:String, generation:UInt64)->SourceCropOutcome {
        lock.lock();defer{lock.unlock()}
        guard self.sessionID==sessionID,self.sessionGeneration==generation else{return .refusedStaleSession}
        guard !admissionBlockedLocked() else{return .refusedSealed}
        sourceCrop=crop
        return .applied
    }
    public func currentSourceCrop()->SourceCrop {lock.lock();defer{lock.unlock()};return sourceCrop}
    /// Candidate activation is explicit. This does not approve existing UI verbs.
    public func setPhotonProducerEnabled(_ enabled:Bool,sharp:Bool=true,grain:Bool=true)->Bool {
        lock.lock();defer{lock.unlock()}
        guard !admissionBlockedLocked() else{return false}
        photonEnabled=enabled;photonActivationEpoch=enabled ? epoch:nil;photonTelemetry=nil;photonFailure=nil
        photonProducer.reset();photonProducer.setTargets(sharp:sharp,grain:grain)
        return true
    }
    /// The immutable activation pin for a frozen export request, captured under the renderer lock
    /// BEFORE any preparePhoton of that export (the host chains it to the freeze point; BUILD2 binds it
    /// to the frozen request). Fail-closed: nil while photon is off, the activation epoch is stale, or
    /// the producer is not yet initialized on this epoch (post-reset, pre-first-snapshot). Live producer
    /// state, never completed telemetry; carries no revision; never mints a snapshot to find out.
    public func frozenPhotonActivationPin()->PhotonFrozenActivationPin? {
        lock.lock();defer{lock.unlock()}
        let targets=photonProducer.lookPinTargets
        return PhotonFrozenActivationPin.capture(photonEnabled:photonEnabled,activationEpoch:photonActivationEpoch,epoch:epoch,
                                                 producerEpoch:photonProducer.initializedEpoch,token:photonProducer.token,
                                                 sharpTarget:targets.sharp,grainTarget:targets.grain)
    }
    /// E0 exact-legs freeze: the reservation of the producer's NEXT snapshot mint (token, renderer epoch, mint counter before the mint,
    /// sharp/grain targets), captured under the renderer lock in one read; never mints, never reads completed telemetry. nil = photon off,
    /// activation stale, producer not initialized on this epoch, or counter exhausted (fail-closed). Not an activation pin and not a seal.
    public func frozenPhotonNextMintReservation()->PhotonExportNextMintReservation? {
        lock.lock();defer{lock.unlock()}
        return photonProducer.reserveNextMint(photonEnabled:photonEnabled,activationEpoch:photonActivationEpoch,epoch:epoch)
    }
    public func completedPhotonTelemetry()->PhotonPresentedTelemetry? {
        lock.lock();defer{lock.unlock()}
        guard photonEnabled,photonTelemetry?.snapshot.epoch==epoch,photonTelemetry?.snapshot.token==photonProducer.token else{return nil}
        return photonTelemetry
    }
    public func photonProducerFailure()->String? {lock.lock();defer{lock.unlock()};return photonFailure}
    /// P31 explicit propagated refusal (photonProducerFailure parity): the
    /// current projection refusal text - set on EVERY registration
    /// refusal and projection-encode failure; nil while no refusal is
    /// latched. A refused authority is a pollable typed failure, never a
    /// silent flat fallback. Ordinary stage-Off revocation is NOT a
    /// failure and latches nothing.
    public func stereoProjectionFailure()->String? {lock.lock();defer{lock.unlock()};return stereoProjectionFailureText}
    private func photonStillCurrentLocked(_ frame:PhotonWorkingFrame)->Bool {
        guard let snapshot=frame.snapshot else{return !photonEnabled || photonActivationEpoch != epoch}
        return photonEnabled && photonActivationEpoch==epoch && snapshot.epoch==epoch && snapshot.token==photonProducer.token
    }
    private func completePhoton(_ snapshot:PhotonProducerSnapshot?,leaseEpoch:UInt64,identity:FrameIdentity) {
        lock.lock();defer{lock.unlock()}
        guard photonEnabled,let snapshot,snapshot.epoch==epoch,epoch==leaseEpoch,snapshot.token==photonProducer.token,
              !admissionBlockedLocked(),identity.surfaceRevision==renderState.surfaceRevision,
              snapshot.revision >= (photonTelemetry?.snapshot.revision ?? 0) else{return}
        photonTelemetry=PhotonPresentedTelemetry(snapshot:snapshot,frameSequence:identity.sequence)
    }
    /// E0 probe only: carries the next-mint reservation into preparePhoton's locked transaction and returns the typed stale reason
    /// (single-threaded use inside one renderOffscreen call; never shared).
    final class NextMintGate {
        let reservation:PhotonExportNextMintReservation
        var stale:PhotonNextMintStale?
        init(_ r:PhotonExportNextMintReservation){reservation=r}
    }
    private func preparePhoton(commandBuffer cb:MTLCommandBuffer,lease:FrameLease,width:Int,height:Int,gate:NextMintGate?=nil)->PhotonWorkingFrame? {
        let t=currentHostTransform()
        var u=FrameUniforms();u.frameWidth=Float(lease.frameW);u.frameHeight=Float(lease.frameH)
        u.fitModeID=fitIDForUniform().rawValue
        lease.sourceCrop.apply(to:&u)
        u.panX=Float(t.panX);u.panY=Float(t.panY);u.log2Zoom=Float(t.log2Zoom)
        guard let quad=StageGeometry.quad(uniforms:u,drawableWidth:width,drawableHeight:height) else{return nil}
        lock.lock()
        // P31: the projection authority for THIS frame's identity, or
        // nil. A binding keyed to any other identity never projects this
        // frame.
        let projectionBinding=(stereoBinding?.identity==lease.identity) ? stereoBinding : nil
        // P31/R1: capture the authority mutation generation for EVERY
        // prepared frame, flat frames included.
        let stereoGeneration=stereoBindingGeneration
        // P31 refused-authority state: an enabled-but-refused authority
        // NEVER encodes or submits - not even a success-shaped flat
        // frame. Present, re-render and readback all route through here.
        if let refusal = stereoRefusal, refusal.identity == lease.identity {
            stereoProjectionFailureText = refusal.reason
            lock.unlock()
            return nil
        }
        // P31 fail-closed: an EXHAUSTED authority never encodes or
        // submits (covers a revoke-side overflow, which cannot advance
        // the generation past prepared frames).
        if stereoAuthorityExhausted {
            stereoProjectionFailureText = "stereo projection refused: authority generation exhausted (fail-closed)"
            lock.unlock()
            return nil
        }
        guard photonEnabled else{gate?.stale = .photonInactive;lock.unlock()
            if gate != nil {return nil}   // an E0 reservation never silently renders without a photon snapshot
            // Photon-Off independence (port plan 3): with a current
            // authority the projection runs WITHOUT any Photon snapshot,
            // from the raw uploaded source, output-sized, full-frame.
            guard let binding=projectionBinding else {
                return PhotonWorkingFrame(texture:lease.texture,snapshot:nil,videoRect:SIMD4<Float>(0,0,1,1),stereoReceipt:nil,stereoAuthorityGeneration:stereoGeneration)
            }
            return encodeProjectionOnly(commandBuffer:cb,lease:lease,width:width,height:height,binding:binding,generation:stereoGeneration)
        }
        guard photonActivationEpoch==epoch else{
            if gate != nil {gate?.stale = .photonInactive} else {photonFailure="Photon source changed; explicit activation required"}
            lock.unlock();return nil}
        guard lease.epoch==epoch,!admissionBlockedLocked() else{lock.unlock();return nil}
        let snapshot:PhotonProducerSnapshot
        do {snapshot=try photonProducer.snapshot(epoch:epoch,sourceWidth:lease.frameW,sourceHeight:lease.frameH,
            outputWidth:width,outputHeight:height,position:lease.identity.ptsSeconds,now:ProcessInfo.processInfo.systemUptime,
            pictureWidth:Double((quad[8]-quad[0])*Float(width)*0.5),pictureHeight:Double((quad[1]-quad[5])*Float(height)*0.5),
            reservation:gate?.reservation)}
        // Check -> mint -> (caller records the used legs) happen in this one locked transaction. A stale E0 reservation mints nothing and
        // latches NO live photonFailure (a probe must not poison the live path); it is returned typed through the gate.
        catch PhotonPresenterProducer.Failure.staleReservation(let why) {gate?.stale=why;lock.unlock();return nil}
        catch {photonFailure="Photon parameter producer refused: \(error)";lock.unlock();return nil}
        // One existing renderer-global ledger also covers effects + flat geometry.
        let scratch=(lease.frameW*lease.frameH+2*width*height+2*width+2*height)*16
        guard scratch<=MetalRenderer.maxTemporaryBytesInUse-tempBytesInUse else {
            photonFailure="Photon working graph refused: temporary byte budget";lock.unlock();return nil
        }
        tempBytesInUse+=scratch
        lock.unlock()
        let reservation=PhotonGraphReservation{[self] in
            lock.lock();tempBytesInUse-=scratch;lock.unlock()
        }
        cb.addCompletedHandler{_ in withExtendedLifetime(reservation){}}
        // Failure custody is captured IMMUTABLY (reason, binding,
        // generation read atomically with the latch) and the sink fires
        // only AFTER the do-exit defer releases photonGraphLock - the
        // callback waits for EVERY lock (Ops v6 defects 1 and 3).
        var pendingProjectionFailure:(reason:String,binding:StereoProjectionBindingInput,generation:UInt64)?=nil
        var photonResult:PhotonWorkingFrame?=nil
        do {
            photonGraphLock.lock();defer{photonGraphLock.unlock()}
            if photonGraph==nil {photonGraph=try PhotonWorkingGraph(device:device)}
            // P31: on the enabled native branch the projection replaces
            // ONLY the flat geometry operation; sharp/grain execution and
            // defaults are untouched and the placement is separable from
            // the unresolved pass-order question.
            // Pass construction is split from the graph encode so a
            // construction failure is typed as a PROJECTION failure
            // (with custody to the presenter), not folded into the
            // photon producer failure.
            var projection:(pass:StereoProjectionPass,binding:StereoProjectionBindingInput)?=nil
            var constructionReason:String?=nil
            do { projection=try projectionBinding.map{(pass:try projectionPassLocked(),binding:$0)} }
            catch { constructionReason="stereo projection refused: pass construction: \(error)" }
            if let reason=constructionReason {
                lock.lock();stereoProjectionFailureText=reason
                let failureGeneration=stereoBindingGeneration;lock.unlock()
                if let b=projectionBinding { pendingProjectionFailure=(reason,b,failureGeneration) }
            } else {
                do {
                    photonResult=try photonGraph!.encode(on:cb,source:lease.texture,snapshot:snapshot,quad:quad,projection:projection,authorityGeneration:stereoGeneration)
                } catch {
                    // The Photon-enabled catch (producer checklist
                    // item 4): photonFailure is preserved, and when a
                    // projection was bound the failure ALSO reaches the
                    // presenter as typed projection-failure custody.
                    // (A graph-internal non-projection fault with a
                    // binding present is indistinguishable here; both
                    // texts are set, noted in the packet note.)
                    lock.lock();photonFailure="Photon working graph refused: \(error)";lock.unlock()
                    if let b=projectionBinding {
                        let reason="stereo projection refused: photon-enabled encode: \(error)"
                        lock.lock();stereoProjectionFailureText=reason
                        let failureGeneration=stereoBindingGeneration;lock.unlock()
                        pendingProjectionFailure=(reason,b,failureGeneration)
                    }
                }
            }
        } catch {
            lock.lock();photonFailure="Photon working graph refused: \(error)";lock.unlock();return nil
        }
        if let failure=pendingProjectionFailure {
            notifyStereoProjectionFailure(failure.reason,binding:failure.binding,generation:failure.generation)
        }
        return photonResult
    }
    /// P31 Photon-Off projection route: output-sized rgba32Float working
    /// texture, full-frame. Same scratch ledger discipline as the Photon
    /// working graph; failures are typed (visible), never a silent flat
    /// fallback UNDER AUTHORITY (stage-Off flat is the nil-binding path).
    private func encodeProjectionOnly(commandBuffer cb:MTLCommandBuffer,lease:FrameLease,width:Int,height:Int,
                                      binding:StereoProjectionBindingInput,
                                      generation:UInt64)->PhotonWorkingFrame? {
        // P31/R1: `generation` is the SAME authority mutation generation
        // captured atomically WITH `binding` in preparePhoton's locked
        // section - never re-read here, so bytes from an older binding
        // can never be stamped with a newer generation.
        let scratch=width*height*16
        lock.lock()
        guard scratch<=MetalRenderer.maxTemporaryBytesInUse-tempBytesInUse else {
            stereoProjectionFailureText="stereo projection refused: temporary byte budget"
            let failureGeneration=stereoBindingGeneration;lock.unlock()
            notifyStereoProjectionFailure("stereo projection refused: temporary byte budget",binding:binding,generation:failureGeneration);return nil
        }
        tempBytesInUse+=scratch
        lock.unlock()
        let reservation=PhotonGraphReservation{[self] in
            lock.lock();tempBytesInUse-=scratch;lock.unlock()
        }
        cb.addCompletedHandler{_ in withExtendedLifetime(reservation){}}
        // photonGraphLock is released BEFORE any failure sink fires -
        // the callback waits for EVERY lock, not only the renderer
        // lock (Ops v6 defect 3).
        photonGraphLock.lock()
        var projectedFrame:PhotonWorkingFrame?=nil
        var failureReason:String?=nil
        do {
            let pass=try projectionPassLocked()
            let td=MTLTextureDescriptor.texture2DDescriptor(pixelFormat:.rgba32Float,width:width,height:height,mipmapped:false)
            td.storageMode = .private;td.usage=[.shaderRead,.renderTarget]
            if let projected=device.makeTexture(descriptor:td) {
                try pass.encode(commandBuffer:cb,source:lease.texture,destination:projected,blockBytes:binding.block.shaderBytes)
                projectedFrame=PhotonWorkingFrame(texture:projected,snapshot:nil,videoRect:SIMD4<Float>(0,0,1,1),
                                                  stereoReceipt:(revision:binding.revision,stageEpoch:binding.stageEpoch),
                                                  stereoAuthorityGeneration:generation)
            } else {
                failureReason="stereo projection refused: allocation"
            }
        } catch {
            failureReason="stereo projection refused: \(error)"
        }
        photonGraphLock.unlock()
        if let reason=failureReason {
            lock.lock();stereoProjectionFailureText=reason
            let failureGeneration=stereoBindingGeneration;lock.unlock()
            notifyStereoProjectionFailure(reason,binding:binding,generation:failureGeneration)
        }
        return projectedFrame
    }
    /// Lazy pass construction under photonGraphLock (the PhotonWorkingGraph
    /// precedent); shader-compile/pipeline failures throw typed.
    private func projectionPassLocked()throws->StereoProjectionPass {
        if let p=stereoProjectionPass {return p}
        let p=try StereoProjectionPass(device:device)
        stereoProjectionPass=p
        return p
    }
    public func currentHostTransform() -> HostTransform {
        hostTransformLock.lock(); defer { hostTransformLock.unlock() }
        return hostTransform
    }
    /// G-042 B1: select the fit mode. Presentation-only, like setHostTransform: no
    /// texture, identity or surface revision changes and no shader compile. nil clears
    /// the selection back to `fit`.
    public func setFitToken(_ token: ModeToken?) {
        hostTransformLock.lock(); fitToken = token; hostTransformLock.unlock()
    }
    /// G-042 B1: the selected fit mode, nil when nothing selected one.
    public func currentFitToken() -> ModeToken? {
        hostTransformLock.lock(); defer { hostTransformLock.unlock() }
        return fitToken
    }
    /// G-042 B1: the FitID both encode sites write. No token, or a token that names no
    /// mode, falls back to `fit` and never to `.unset`: unset is not a mode the shader
    /// was written for, and fit is what this renderer drew before the token existed.
    func fitIDForUniform() -> FrameUniformABI.FitID {
        guard let token = currentFitToken(), let id = FrameUniformABI.fitID(token) else { return .fit }
        return id
    }
    /// Pixel size of the retained frame as uploaded (what the quad is fitted to); nil before the first frame.
    public func lastFrameSize() -> (width: Int, height: Int)? {
        lock.lock(); defer { lock.unlock() }
        guard let id = lastUploadedIdentity,
              let idx = slots.firstIndex(where: { $0.identity == id && $0.epoch == epoch }) else { return nil }
        return (Int(slots[idx].width), Int(slots[idx].height))
    }

    /// The CANONICAL identity of the retained frame (r6 finding 2): the
    /// renderer is the sole issuer. The r5 presenter hand-copied fields
    /// and silently dropped stream index/handle, PTS timebase and
    /// presentation epoch - a ghost identity that could never match the
    /// stored slot. Nil when sealed or nothing is retained.
    public func canonicalRetainedIdentity() -> FrameIdentity? {
        lock.lock(); defer { lock.unlock() }
        guard !admissionBlockedLocked(), let last = lastUploadedIdentity,
              slots.contains(where: { $0.identity == last && $0.epoch == epoch }) else { return nil }
        return last
    }

    /// At-commit current-generation check (L8 r7 UNRESOLVED item,
    /// coordinated here): when an authority is registered, the plan about
    /// to be composited must still be the CURRENT revision for the frame.
    /// Lock-held (fast CPU read on the producer's side).
    private func planStillCurrentLocked(_ ol: OverlayLease) -> Bool {
        guard let authority = subtitlePlanAuthority else { return true } // no authority: receipts stay the post-hoc evidence (stated)
        return authority(ol.identity) == ol.planRevision
    }

    /// Present one identity-addressed frame. When an overlay is supplied
    /// and fails validation the WHOLE present is a typed refusal
    /// (.overlayRefused) - never a silent bare fallback.
    public func renderAndPresent(on layer: CAMetalLayer, identity: FrameIdentity,
                                 overlay: PresenterOverlay? = nil,
                                 d8ProbeID: UInt64? = nil) -> PresentOutcome {
        switch acquireLease(identity: identity) {
        case .sealed:
            countersAdd { $0.sealedDrops += 1 }; return .sealed
        case .staleIdentity:
            countersAdd { $0.staleGenerationDrops += 1 }; return .staleGeneration
        case .noMatch:
            if overlay != nil { countersAdd { $0.overlayStaleDrops += 1 }; return .overlayRefused }
            countersAdd { $0.staleGenerationDrops += 1 }; return .noFrame
        case .acquired(let lease):
            var overlayLease: OverlayLease?
            if let o = overlay {
                guard let validated = overlayValidation(o, lease: lease) else {
                    releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
                    return .overlayRefused // typed refusal; counters already moved
                }
                overlayLease = validated
            }
            return commitPresent(on: layer, lease: lease, overlayLease: overlayLease,
                                 ownsOverlayLease: true, d8ProbeID: d8ProbeID)
        }
    }

    /// Re-render the retained frame for resize/fullscreen. The frame's
    /// STORED overlay lease composites when it is still valid for the
    /// CURRENT epoch AND still current per the registered authority; a
    /// superseded plan is evicted typed (counter), then the frame renders
    /// bare - visibility is preserved for geometry re-renders while stale
    /// content is never composited.
    public func renderLast(on layer: CAMetalLayer) -> PresentOutcome {
        switch acquireLastLease() {
        case .sealed:
            countersAdd { $0.sealedDrops += 1 }; return .sealed
        case .staleIdentity, .noMatch:
            return .noFrame
        case .acquired(let lease):
            lock.lock()
            let stored = overlayLeases[lease.identity]
            let currentEpoch = epoch
            var evictStale = false
            var usable = false
            if let s = stored {
                if s.epoch != currentEpoch {
                    evictStale = true
                } else if !planStillCurrentLocked(s) {
                    evictStale = true // superseded/withdrawn per the authority
                } else {
                    usable = true
                }
            }
            if evictStale, let s = stored {
                overlayLeases.removeValue(forKey: lease.identity)
                overlayReceipts.removeValue(forKey: lease.identity)
                tempBytesInUse -= s.bytes
                counters.overlayStaleDrops += 1
            }
            lock.unlock()
            return commitPresent(on: layer, lease: lease,
                                 overlayLease: usable ? stored : nil,
                                 ownsOverlayLease: false)
        }
    }

    /// Store helper, lock-held: the lease's bytes were counted at
    /// validation; replacing subtracts the old entry.
    private func storeOverlayLeaseLocked(_ ol: OverlayLease) {
        if let old = overlayLeases[ol.identity] { tempBytesInUse -= old.bytes }
        overlayLeases[ol.identity] = ol
    }

    /// The admission barrier + commit gate (r6 finding 1): admission and
    /// cb.commit are bracketed; seal() waits out every bracketed frame.
    /// Sealed re-checks happen AFTER nextDrawable returns AND again at the
    /// final gate immediately before commit - a present blocked in
    /// nextDrawable across a seal/window close can never commit after it.
    /// Overlay lease registration happens AT the gate (pre-commit), never
    /// post-commit (r6 finding 3). ownsOverlayLease marks a freshly
    /// validated lease (dropped on failure paths); a store-borrowed lease
    /// (renderLast) is never released here.
    private func commitPresent(on layer: CAMetalLayer, lease: FrameLease,
                               overlayLease: OverlayLease?, ownsOverlayLease: Bool,
                               d8ProbeID: UInt64? = nil) -> PresentOutcome {
        lock.lock()
        if admissionBlockedLocked() {
            lock.unlock()
            if let ol = overlayLease, ownsOverlayLease { releaseOverlayTemp(ol) }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            countersAdd { $0.sealedDrops += 1 }
            return .sealed
        }
        admittedUncommitted += 1
        barrierHeartbeat = DispatchTime.now().uptimeNanoseconds
        lock.unlock()
        defer {
            lock.lock(); admittedUncommitted -= 1; lock.unlock()
        }
        guard let drawable = layer.nextDrawable() else {
            if let ol = overlayLease, ownsOverlayLease { releaseOverlayTemp(ol) }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            countersAdd { $0.noDrawableEvents += 1 }
            return .noDrawable
        }
        // Post-drawable gate: seal may have landed while nextDrawable
        // blocked - NEVER commit after the fence.
        lock.lock()
        let blockedAfterDrawable = admissionBlockedLocked()
        if !blockedAfterDrawable { barrierHeartbeat = DispatchTime.now().uptimeNanoseconds }
        lock.unlock()
        if blockedAfterDrawable {
            if let ol = overlayLease, ownsOverlayLease { releaseOverlayTemp(ol) }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            countersAdd { $0.sealedDrops += 1 }
            return .sealed
        }
        // The acquired texture is the immutable render target for this frame.
        // layer.drawableSize may change during resize after nextDrawable().
        // Do not narrow mutable CGFloat geometry to Int or size scratch buffers
        // from geometry that no longer describes this drawable.
        guard let target = RendererTargetSize(width: drawable.texture.width,
                                              height: drawable.texture.height,
                                              maximumSide: SurfaceContract.maxTextureSide) else {
            if let ol = overlayLease, ownsOverlayLease { releaseOverlayTemp(ol) }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            countersAdd { $0.noDrawableEvents += 1 }
            return .noDrawable
        }
        let dw = target.width, dh = target.height
        guard let cb = queue.makeCommandBuffer() else {
            if let ol = overlayLease, ownsOverlayLease { releaseOverlayTemp(ol) }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            countersAdd { $0.presentErrors += 1 }
            return .starved
        }
        let rp = MTLRenderPassDescriptor()
        rp.colorAttachments[0].texture = drawable.texture
        rp.colorAttachments[0].loadAction = .clear
        rp.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 1)
        rp.colorAttachments[0].storeAction = .store
        guard let photonFrame=preparePhoton(commandBuffer:cb,lease:lease,width:dw,height:dh),
              let enc = cb.makeRenderCommandEncoder(descriptor: rp) else {
            if let ol = overlayLease, ownsOverlayLease { releaseOverlayTemp(ol) }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            countersAdd { $0.presentErrors += 1 }
            return .starved
        }
        guard encode(encoder: enc, lease: lease, photonFrame:photonFrame, drawableWidth: dw, drawableHeight: dh,
               overlayTexture: overlayLease?.texture,
               params: overlayLease?.params ?? baseParams(lease: lease)) else {
            enc.endEncoding()
            if let ol = overlayLease, ownsOverlayLease { releaseOverlayTemp(ol) }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            countersAdd { $0.presentErrors += 1 }
            return .starved
        }
        enc.endEncoding()
        #if GORAV_D8_PROBES
        let d8EncodeEnd = D8Probes.now()
        #endif
        // G-005: stamp the present issue for the sampler pair (issued at
        // cb.present, completed when the presenter observes .submitted).
        let presentIssuedSeconds = CACurrentMediaTime()
        cb.present(drawable)
        lastPresentIssuedSeconds = presentIssuedSeconds
        #if GORAV_D8_PROBES
        let d8PresentIssued = D8Probes.now()
        #endif
        // P31/R1: the completion handler registers BEFORE commit (Metal
        // API: addCompletedHandler may only be called before commit());
        // the commit itself stays UNDER the gate lock, serialized with
        // the authority-generation check against binding mutations.
        let slotIdx = lease.slotIndex, leaseEpoch = lease.epoch, recID = lease.identity
        cb.addCompletedHandler { [weak self] finished in
            guard let self else { return }
            self.releaseLease(slotIndex: slotIdx, epoch: leaseEpoch)
            self.recordUpdate(recID) { r in
                r.completed = true
                if finished.status == .completed { r.callbackOK = true } else { r.errored = true }
            }
            if finished.status == .completed {
                self.completePhoton(photonFrame.snapshot,leaseEpoch:leaseEpoch,identity:recID)
                self.countersAdd { $0.presentCallbacksOK += 1 }
            } else {
                self.countersAdd { $0.presentErrors += 1 }
            }
        }
        // FINAL COMMIT GATE (r6 findings 1/3): sealed re-check + L8 r7
        // at-commit current-generation check + overlay registration +
        // record/receipt writes, atomically BEFORE commit.
        lock.lock()
        if admissionBlockedLocked() || lease.sourceCrop != sourceCrop || !photonStillCurrentLocked(photonFrame) {
            lock.unlock()
            if let ol = overlayLease, ownsOverlayLease { releaseOverlayTemp(ol) }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            countersAdd { $0.sealedDrops += 1 }
            return .sealed
        }
        if let ol = overlayLease, !planStillCurrentLocked(ol) {
            // L8 superseded/withdrew this plan between validation and
            // commit: TYPED refusal at the gate, never a post-hoc echo.
            lock.unlock()
            if ownsOverlayLease { releaseOverlayTemp(ol) }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            countersAdd { $0.overlayStaleDrops += 1 }
            return .overlayRefused
        }
        // P31/R1: authority-vs-commit atomicity. EVERY prepared frame
        // (flat included) captured the authority mutation generation at
        // encode; ANY binding change since - revocation, a byte-changing
        // same-key replacement, or a new authority appearing over a frame
        // encoded flat - refuses typed. The lock is HELD THROUGH
        // cb.commit() below, so the check and the commit are one
        // serialized section against setStereoProjectionBinding.
        guard !stereoAuthorityExhausted,
              photonFrame.stereoAuthorityGeneration == stereoBindingGeneration else {
            lock.unlock()
            if let ol = overlayLease, ownsOverlayLease { releaseOverlayTemp(ol) }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            countersAdd { $0.stereoBindingRefusals += 1 }
            return .stereoStale
        }
        barrierHeartbeat = DispatchTime.now().uptimeNanoseconds
        if let ol = overlayLease, ownsOverlayLease { storeOverlayLeaseLocked(ol) }
        if overlayLease != nil {
            overlayReceipts[lease.identity] = OverlayCompositeReceipt(
                identity: lease.identity, surfaceRevision: lease.identity.surfaceRevision,
                epoch: lease.epoch, compositedPlanRevision: overlayLease?.planRevision)
        }
        var rec = FrameRecord(identity: lease.identity)
        rec.submitted = true
        rec.overlayPlanRevision = overlayLease?.planRevision
        // P31: projection encode receipt - real pass, actual bytes, THIS
        // frame only; nil on the ordinary flat route.
        rec.stereoProjectionRevision = photonFrame.stereoReceipt?.revision
        rec.stereoProjectionStageEpoch = photonFrame.stereoReceipt?.stageEpoch
        recordsAppendLocked(rec)
        counters.presentSubmitted += 1
        // P31/R1: commit UNDER the lock - one serialized section with the
        // authority-generation check above, against binding mutations.
        cb.commit()
        lock.unlock()
        #if GORAV_D8_PROBES
        D8Probes.shared.submitted(d8ProbeID, encode: d8EncodeEnd,
                                  present: d8PresentIssued, commit: D8Probes.now())
        #endif
        return .submitted
    }

    private func encode(encoder enc: MTLRenderCommandEncoder, lease: FrameLease, photonFrame:PhotonWorkingFrame,
                        drawableWidth: Int, drawableHeight: Int, overlayTexture: MTLTexture?, params: GorAVFrameParamsCPU,
                        pipelineOverride: MTLRenderPipelineState? = nil,
                        contentGeometry: OffscreenContentGeometry = .display) -> Bool {
        // Content geometry (2026-11-26 ruling finding 1): .display reads the live host transform
        // (viewer pan/zoom) - the pre-export behavior, unchanged for every existing caller.
        // .exportContent forces identity: CapturedStage evidence never carries viewer pan/zoom.
        let t: HostTransform
        switch contentGeometry {
        case .display: t = currentHostTransform()
        case .exportContent: t = .identity
        }
        var u = FrameUniforms()
        u.frameWidth = Float(lease.frameW); u.frameHeight = Float(lease.frameH)
        u.fitModeID = fitIDForUniform().rawValue
        lease.sourceCrop.apply(to:&u)
        u.panX = Float(t.panX); u.panY = Float(t.panY); u.log2Zoom = Float(t.log2Zoom)
        enc.setRenderPipelineState(pipelineOverride ?? lease.renderState.pipeline)
        // Same stage binding for actual onscreen and offscreen leased frames.
        // Color/output transform and bitmap composition retain their existing pipeline.
        do {
            try MetalStagePass.bindGeometry(encoder: enc, uniforms: u,
                                            drawableWidth: drawableWidth, drawableHeight: drawableHeight)
        } catch StagePassError.unsupportedParameters {
            countersAdd { $0.geometryRefusals += 1 }
            return false
        } catch { return false }
        // Full output-sized working frame (Photon snapshot OR a
        // projected stereo frame): draw fullscreen; the fitted quad is
        // for the bare flat route only.
        if photonFrame.snapshot != nil || photonFrame.stereoReceipt != nil {
            let full:[Float]=[-1,1,0,0,-1,-1,0,1,1,1,1,0,1,-1,1,1]
            full.withUnsafeBytes{enc.setVertexBytes($0.baseAddress!,length:$0.count,index:0)}
        }
        enc.setFragmentTexture(photonFrame.texture, index: 0)
        enc.setFragmentTexture(overlayTexture ?? lease.texture, index: 1)
        enc.setFragmentSamplerState(sampler, index: 0)
        var p = params
        enc.setFragmentBytes(&p, length: MemoryLayout<GorAVFrameParamsCPU>.stride, index: 0)
        var composite=PhotonCompositeUniforms()
        composite.videoRect=photonFrame.videoRect
        let crop=lease.sourceCrop
        composite.sourceCrop=SIMD4<Float>(Float(crop.x),Float(crop.y),Float(crop.width),Float(crop.height))
        composite.enabled.x=photonFrame.snapshot == nil ? 0:1
        enc.setFragmentBytes(&composite,length:MemoryLayout<PhotonCompositeUniforms>.stride,index:3)
        enc.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        return true
    }

    /// Bounded quiescence on ONE monotonic budget (r6 finding 6: the r5
    /// close was seal(2s) + drain(2s) = up to 4s). The barrier gets a
    /// small share (commits take microseconds); the drain gets the rest.
    /// Seconds validated: NaN/negative/Inf fall back to the default, never
    /// trap a UInt64 conversion.
    @discardableResult
    public func close(maxWaitSeconds: Double = 2.0) async -> Int {
        let budget = (maxWaitSeconds.isFinite && maxWaitSeconds > 0) ? min(maxWaitSeconds, 60) : 2.0
        let start = DispatchTime.now().uptimeNanoseconds
        _ = seal(maxBarrierSeconds: min(0.25, budget))
        let elapsed = DispatchTime.now().uptimeNanoseconds &- start
        let budgetNs = UInt64(budget * 1e9)
        let remaining = budgetNs > elapsed ? budgetNs - elapsed : 0
        return await drainInFlight(maxWaitSeconds: Double(remaining) / 1e9)
    }

    private func drainInFlight(maxWaitSeconds: Double) async -> Int {
        let bound = (maxWaitSeconds.isFinite && maxWaitSeconds >= 0) ? min(maxWaitSeconds, 60) : 2.0
        let deadline = DispatchTime.now().uptimeNanoseconds &+ UInt64(bound * 1e9)
        while DispatchTime.now().uptimeNanoseconds < deadline {
            if Task.isCancelled { break } // typed residual below, never a spin
            let n = withLock { slots.reduce(0) { $0 + $1.readers } + legacyInFlight + admittedUncommitted }
            if n == 0 { return 0 }
            try? await Task.sleep(nanoseconds: 2_000_000)
        }
        return withLock { slots.reduce(0) { $0 + $1.readers } + legacyInFlight + admittedUncommitted }
    }

    public func countersSnapshot() -> RendererCounters {
        lock.lock(); defer { lock.unlock() }; return counters
    }
    public func recordsSnapshot() -> [FrameRecord] {
        lock.lock(); defer { lock.unlock() }; return records
    }
    public var frameSize: (w: Int, h: Int) {
        lock.lock(); defer { lock.unlock() }
        guard let last = lastUploadedIdentity,
              let s = slots.first(where: { $0.identity == last && $0.epoch == epoch }) else { return (0, 0) }
        return (s.width, s.height)
    }

    /// Quad vertices: aspect-fit NDC positions, texcoords (0,0)=top-left
    /// (standard CAMetalLayer convention; matrix B readback-verifies).
    static func quad(_ fit: AspectFit, transform: HostTransform) -> [Float] {
        hostTransformQuad(scaleX: fit.scaleX, scaleY: fit.scaleY, transform)
    }
    static func quad(_ fit: AspectFit) -> [Float] {
        let sx = Float(fit.scaleX), sy = Float(fit.scaleY)
        return [-sx,  sy, 0, 0,
                -sx, -sy, 0, 1,
                 sx,  sy, 1, 0,
                 sx, -sy, 1, 1]
    }

    /// Offscreen render of one leased frame through the SAME pipeline and
    /// fragment path as the present, INCLUDING the frame's valid stored
    /// overlay lease. r6 finding 1: takes the SAME admission barrier as
    /// the present path (the r5 offscreen path was uncounted - a pre-seal
    /// readback could commit after seal) and waits BOUNDED on a monotonic
    /// poll instead of waitUntilCompleted. On timeout the completion
    /// handler keeps ownership of the lease/admission/bytes (no unsafe
    /// early release while the GPU may still read). OWNS the lease release
    /// in every path - callers must not release after calling this.
    /// (Internal, not private: the export binding file in this module switches over the outcome.)
    enum OffscreenOutcome {
        case ok(texture: MTLTexture, planRevision: UInt64?, evidence: OffscreenEvidence)
        case failed
        case timedOut
        /// The unresolved overlay policy met a usable overlay at the shared gating point: refused BEFORE encode.
        case refusedOverlayUsable
        /// A stereo/VR-projected frame met the export target: excluded BEFORE encode (2026-11-26 ruling).
        case refusedStereo
        /// The live output transform is not the qualified identity for export: refused BEFORE encode.
        case refusedTransformUnqualified
        /// E0 next-mint reservation refused in preparePhoton's locked check (nothing minted, nothing rendered).
        case refusedStaleSnapshot(PhotonNextMintStale)
    }
    final class OffscreenCleanup { var claimed = false; var exportTagged = false; var timedOut = false }

    private func finishOffscreen(_ box: OffscreenCleanup, bytes: Int,
                                 slotIndex: Int, slotEpoch: UInt64) {
        lock.lock()
        if box.claimed { lock.unlock(); return }
        box.claimed = true
        // Export late completion (2026-11-26): a timed-out export's staging/lease were HELD until this real GPU
        // completion; settle the pending gauge exactly once (the claim above is the once-guard).
        if box.exportTagged, box.timedOut {
            counters.exportTeardownPending -= 1
            counters.exportTeardownSettled += 1
        }
        tempBytesInUse -= bytes
        admittedUncommitted -= 1
        if slots.indices.contains(slotIndex), slots[slotIndex].epoch == slotEpoch, slots[slotIndex].readers > 0 {
            slots[slotIndex].readers -= 1
        } else if slotEpoch != epoch, legacyInFlight > 0 {
            legacyInFlight -= 1
            if legacyInFlight == 0 { retiredSlotBytes = 0 }
        }
        lock.unlock()
    }

    func renderOffscreen(lease: FrameLease, dw: Int, dh: Int,
                         targetFormat: OffscreenTargetFormat? = nil,
                         overlayDirective: OffscreenOverlayDirective? = nil,
                         contentGeometry: OffscreenContentGeometry? = nil,
                         nextMintReservation: PhotonExportNextMintReservation? = nil) -> OffscreenOutcome {
        // Default resolution is the pure, Linux-tested OffscreenExportPolicy (2026-11-26 ruling): nil selects
        // the pre-export behavior - surface-contract target, automatic overlay, display geometry. The Linux
        // tests pin the default SELECTION; unchanged render PIXELS are Mac-gate evidence, not claimed here.
        let targetFormat = OffscreenExportPolicy.resolveTargetFormat(targetFormat)
        let overlayDirective = OffscreenExportPolicy.resolveOverlayDirective(overlayDirective)
        let contentGeometry = OffscreenExportPolicy.resolveContentGeometry(contentGeometry)
        let targetPixelFormat: MTLPixelFormat
        switch targetFormat {
        case .fromSurfaceContract:
            targetPixelFormat = SurfaceNegotiator.metalPixelFormat(lease.renderState.contract.pixelFormat)
        case .rgba16Unorm:
            // Qualified export calls only (architect (a) 2026-11-26): an offscreen RGBA64 target that is NOT a
            // display-surface pixel format. SurfaceNegotiator and the surface contract are untouched; the
            // render-pass/commit-wait lifecycle below is the shared one, not a copy.
            targetPixelFormat = .rgba16Unorm
        }
        let bpp = OffscreenExportPolicy.bytesPerPixel(targetFormat, contractIsEDR16F: lease.renderState.contract.pixelFormat == .edrRGBA16F)
        let (dpx, o1) = dw.multipliedReportingOverflow(by: dh)
        let (obytes, o2) = dpx.multipliedReportingOverflow(by: bpp)
        guard dw > 0, dh > 0, dw <= SurfaceContract.maxTextureSide, dh <= SurfaceContract.maxTextureSide,
              !o1, !o2, obytes <= SurfaceContract.maxFrameBytes else {
            countersAdd { $0.readbackErrors += 1 }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            return .failed
        }
        // Admission + global temp ledger, lock-held.
        lock.lock()
        if admissionBlockedLocked() {
            lock.unlock()
            countersAdd { $0.readbackErrors += 1 }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            return .failed
        }
        guard tempBytesInUse + obytes <= MetalRenderer.maxTemporaryBytesInUse else {
            lock.unlock()
            countersAdd { $0.tempBudgetRejections += 1 }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            return .failed
        }
        tempBytesInUse += obytes
        admittedUncommitted += 1
        barrierHeartbeat = DispatchTime.now().uptimeNanoseconds
        lock.unlock()
        let box = OffscreenCleanup()
        let td = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: targetPixelFormat,
            width: dw, height: dh, mipmapped: false)
        td.usage = [.renderTarget, .shaderRead]
        td.storageMode = .shared
        guard let off = device.makeTexture(descriptor: td),
              let cb = queue.makeCommandBuffer() else {
            finishOffscreen(box, bytes: obytes, slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
            countersAdd { $0.readbackErrors += 1 }
            return .failed
        }
        if case .rgba16Unorm = targetFormat { box.exportTagged = true }
        let rp = MTLRenderPassDescriptor()
        rp.colorAttachments[0].texture = off
        rp.colorAttachments[0].loadAction = .clear
        rp.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 0, 1)
        rp.colorAttachments[0].storeAction = .store
        let mintGate = nextMintReservation.map { NextMintGate($0) }
        guard let photonFrame=preparePhoton(commandBuffer:cb,lease:lease,width:dw,height:dh,gate:mintGate),
              let enc = cb.makeRenderCommandEncoder(descriptor: rp) else {
            finishOffscreen(box, bytes: obytes, slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
            if let why = mintGate?.stale { return .refusedStaleSnapshot(why) }   // typed stale: no mint, no render, not a readback error
            countersAdd { $0.readbackErrors += 1 }
            return .failed
        }
        if case .rgba16Unorm = targetFormat {
            // Export exclusions BEFORE encode (2026-11-26 ruling finding 3): a stereo/VR-projected
            // frame never reaches the export encoder - post-hoc recording is not exclusion. The
            // encoder is ENDED on this non-commit path (finding 4).
            if photonFrame.stereoReceipt != nil {
                enc.endEncoding()
                finishOffscreen(box, bytes: obytes, slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
                countersAdd { $0.exportReadbackRefusals += 1 }
                return .refusedStereo
            }
            // The export transform policy is explicit and fixed (finding 2), never live display
            // state: only a qualified identity OT may bake the RGBA64 target; a custom MSL transform
            // is refused typed until the output contract defines it. A non-identity OT silently
            // baked and labelled post-look-working-content is exactly what this gate prevents.
            let otIsIdentity: Bool
            if case .identity = lease.renderState.outputTransform { otIsIdentity = true } else { otIsIdentity = false }
            guard OffscreenExportPolicy.isTransformQualified(outputTransformIsIdentity: otIsIdentity) else {
                enc.endEncoding()
                finishOffscreen(box, bytes: obytes, slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
                countersAdd { $0.exportReadbackRefusals += 1 }
                return .refusedTransformUnqualified
            }
        }
        lock.lock()
        let stored = overlayLeases[lease.identity]
        let currentEpoch = epoch
        // The at-commit generation check applies to offscreen commits too:
        // a superseded/withdrawn plan is never composited into NEW
        // evidence; it is evicted typed and the render is bare.
        var evictStale = false
        var usable = false
        if let s = stored {
            if s.epoch != currentEpoch || !planStillCurrentLocked(s) { evictStale = true }
            else { usable = true }
        }
        if evictStale, let s = stored {
            overlayLeases.removeValue(forKey: lease.identity)
            overlayReceipts.removeValue(forKey: lease.identity)
            tempBytesInUse -= s.bytes
            counters.overlayStaleDrops += 1
        }
        lock.unlock()
        var ovl: OverlayLease?
        switch overlayDirective {
        case .automatic:
            if usable { ovl = stored }
        case .exclude:
            // excludeVideoOnly: the composite never happens (an unwanted overlay is never encoded).
            ovl = nil
        case .refuseIfUsable:
            // Unresolved overlay policy (owner record silent): a frame that WOULD composite is refused BEFORE
            // encode, decided atomically with the shared staleness gating above - never rendered bare silently.
            // The encoder is ENDED on this non-commit path (2026-11-26 ruling finding 4).
            if usable {
                enc.endEncoding()
                finishOffscreen(box, bytes: obytes, slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
                return .refusedOverlayUsable
            }
            ovl = nil
        }
        var pipelineOverride: MTLRenderPipelineState? = nil
        if case .rgba16Unorm = targetFormat {
            // Compatible pipeline-state for the RGBA64 attachment: the SAME shader source and the
            // QUALIFIED (identity) output transform - the gate above has already refused anything
            // else. The cache key is the typed OffscreenExportKey (every baked input named). A build
            // failure is a typed failure path; the encoder is ENDED on this non-commit path.
            guard let p = exportPipeline(key: OffscreenExportKey(kernelID: lease.renderState.kernelID,
                                                                 armID: lease.renderState.armID,
                                                                 targetPixelFormatRaw: targetPixelFormat.rawValue,
                                                                 outputTransformIsIdentity: true),
                                         outputTransform: lease.renderState.outputTransform) else {
                enc.endEncoding()
                finishOffscreen(box, bytes: obytes, slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
                countersAdd { $0.readbackErrors += 1 }
                return .failed
            }
            pipelineOverride = p
        }
        guard encode(encoder: enc, lease: lease, photonFrame:photonFrame, drawableWidth: dw, drawableHeight: dh,
               overlayTexture: ovl?.texture, params: ovl?.params ?? baseParams(lease: lease),
               pipelineOverride: pipelineOverride, contentGeometry: contentGeometry) else {
            enc.endEncoding()
            finishOffscreen(box, bytes: obytes, slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
            countersAdd { $0.readbackErrors += 1 }
            return .failed
        }
        enc.endEncoding()
        // P31/R1: the completion handler registers BEFORE commit (Metal
        // API: addCompletedHandler may only be called before commit());
        // the commit stays UNDER the gate lock below.
        cb.addCompletedHandler { [weak self, off] _ in
            // `off` is captured to KEEP IT ALIVE until the GPU is done, not to be read: the
            // handler can fire after this function returns when the bounded poll below times
            // out, and the render target is still the GPU's at that moment. Removing the
            // capture would lean on the command buffer retaining its encoder's resources,
            // which is Metal's documented contract but not something this file demonstrates.
            // The read below states the intent so the capture is not mistaken for a leftover.
            _ = off
            self?.finishOffscreen(box, bytes: obytes,
                                  slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
        }
        // Gate before commit: sealed mid-encode abandons typed.
        lock.lock()
        // P31/R1: the offscreen gate compares the authority GENERATION
        // captured at this frame's encode (flat frames included) and the
        // lock is HELD THROUGH cb.commit(), so no binding mutation -
        // revocation, byte-changing same-key replacement, or a new
        // authority appearing over a flat frame - can interleave.
        // Capture correlation never qualifies a stale-authority readback.
        let stereoStale = stereoAuthorityExhausted || photonFrame.stereoAuthorityGeneration != stereoBindingGeneration
        if stereoStale { counters.stereoBindingRefusals += 1 }
        let blocked = admissionBlockedLocked() || lease.sourceCrop != sourceCrop || !photonStillCurrentLocked(photonFrame) || stereoStale
        if blocked {
            lock.unlock()
            finishOffscreen(box, bytes: obytes, slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
            countersAdd { $0.readbackErrors += 1 }
            return .failed
        }
        barrierHeartbeat = DispatchTime.now().uptimeNanoseconds
        // P31/R1: commit UNDER the lock (one serialized section with the
        // generation check, against binding mutations); refusal cleanup
        // above stays OUTSIDE the held lock.
        cb.commit()
        lock.unlock()
        // BOUNDED monotonic poll (r6 finding 1: waitUntilCompleted was
        // unbounded). finishOffscreen is idempotent; whoever runs first
        /// (handler or this poll) does the cleanup exactly once.
        let deadline = DispatchTime.now().uptimeNanoseconds &+ 2_000_000_000
        var settled = false
        while DispatchTime.now().uptimeNanoseconds < deadline {
            if cb.status == .completed || cb.status == .error { settled = true; break }
            usleep(500)
        }
        if settled, cb.status == .completed {
            finishOffscreen(box, bytes: obytes, slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
            return .ok(texture: off, planRevision: ovl?.planRevision,
                       evidence: OffscreenEvidence(compositedOverlay: ovl != nil,
                                                   photonChain: photonFrame.snapshot != nil,
                photonSnapshot: photonFrame.snapshot.map { PhotonExportPhotonSnapshotLegs(epoch: $0.epoch, token: $0.token, revision: $0.revision) },
                photonSharpTarget: photonFrame.snapshot?.sharpTarget,
                photonGrainTarget: photonFrame.snapshot?.grainTarget,
                                                   stereoProjected: photonFrame.stereoReceipt != nil,
                                                   base: lease.baseProvenance))
        }
        if settled { // .error
            finishOffscreen(box, bytes: obytes, slotIndex: lease.slotIndex, slotEpoch: lease.epoch)
            countersAdd { $0.readbackErrors += 1 }
            return .failed
        }
        // Timeout: the GPU may still be reading the slot + target. The
        // handler (capturing off) keeps the lease, admission and bytes
        // until real completion - bounded CPU wait, no unsafe release.
        // Export gauge (2026-11-26): marked under the lock against the
        // handler's claim, so a completion racing the deadline is counted
        // exactly once, on exactly one side.
        lock.lock()
        box.timedOut = true
        if box.exportTagged, !box.claimed { counters.exportTeardownPending += 1 }
        lock.unlock()
        countersAdd { $0.readbackErrors += 1 }
        return .timedOut
    }

    /// 1:1 readback of one identity-addressed frame, 8-bit path (SDR
    /// contract only). OFFSCREEN evidence, identity-bound receipt.
    public func readbackNative(identity: FrameIdentity) -> ReadbackReceipt? {
        guard case .acquired(let lease) = acquireLease(identity: identity) else {
            countersAdd { $0.readbackErrors += 1 }; return nil
        }
        guard lease.renderState.contract.pixelFormat == .sdrRGBA8 else {
            countersAdd { $0.readbackErrors += 1 }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            return nil
        }
        let fw = lease.frameW, fh = lease.frameH
        guard fw > 0, fh > 0, case .ok(let off, let planRev, _) = renderOffscreen(lease: lease, dw: fw, dh: fh) else { return nil }
        // Staging bytes counted in the global ledger while held (the
        /// returned receipt's payload is caller-owned evidence, bounded
        /// per call by maxFrameBytes).
        let (spx, s1) = fw.multipliedReportingOverflow(by: fh)
        let (stageBytes, s2) = spx.multipliedReportingOverflow(by: 4)
        guard !s1, !s2 else { countersAdd { $0.readbackErrors += 1 }; return nil }
        lock.lock()
        if tempBytesInUse + stageBytes > MetalRenderer.maxTemporaryBytesInUse {
            lock.unlock(); countersAdd { $0.tempBudgetRejections += 1 }; return nil
        }
        tempBytesInUse += stageBytes
        lock.unlock()
        var out = [UInt8](repeating: 0, count: fw * fh * 4)
        out.withUnsafeMutableBytes { raw in
            if let base = raw.baseAddress {
                off.getBytes(base, bytesPerRow: fw * 4,
                             from: MTLRegionMake2D(0, 0, fw, fh), mipmapLevel: 0)
            }
        }
        lock.lock(); tempBytesInUse -= stageBytes; lock.unlock()
        countersAdd { $0.readbacksOK += 1 }
        let sha = SHA256.hash(data: Data(out)).map { String(format: "%02x", $0) }.joined()
        return ReadbackReceipt(sha256: sha, bytes: out, halfWords: nil,
                               identity: lease.identity,
                               surfaceRevision: lease.identity.surfaceRevision,
                               pixelFormat: .sdrRGBA8, width: fw, height: fh,
                               compositedOverlayPlanRevision: planRev)
    }

    /// Real FLOAT readback of one identity-addressed frame (16F contract).
    public func readbackNative16F(identity: FrameIdentity) -> ReadbackReceipt? {
        guard case .acquired(let lease) = acquireLease(identity: identity) else {
            countersAdd { $0.readbackErrors += 1 }; return nil
        }
        guard lease.renderState.contract.pixelFormat == .edrRGBA16F else {
            countersAdd { $0.readbackErrors += 1 }
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            return nil
        }
        let fw = lease.frameW, fh = lease.frameH
        guard fw > 0, fh > 0, case .ok(let off, let planRev, _) = renderOffscreen(lease: lease, dw: fw, dh: fh) else { return nil }
        let (spx, s1) = fw.multipliedReportingOverflow(by: fh)
        let (stageBytes, s2) = spx.multipliedReportingOverflow(by: 8)
        guard !s1, !s2 else { countersAdd { $0.readbackErrors += 1 }; return nil }
        lock.lock()
        if tempBytesInUse + stageBytes > MetalRenderer.maxTemporaryBytesInUse {
            lock.unlock(); countersAdd { $0.tempBudgetRejections += 1 }; return nil
        }
        tempBytesInUse += stageBytes
        lock.unlock()
        var out = [UInt16](repeating: 0, count: fw * fh * 4)
        out.withUnsafeMutableBytes { raw in
            if let base = raw.baseAddress {
                off.getBytes(base, bytesPerRow: fw * 8,
                             from: MTLRegionMake2D(0, 0, fw, fh), mipmapLevel: 0)
            }
        }
        lock.lock(); tempBytesInUse -= stageBytes; lock.unlock()
        countersAdd { $0.readbacksOK += 1 }
        let sha = out.withUnsafeBytes { raw in
            SHA256.hash(data: Data(raw)).map { String(format: "%02x", $0) }.joined()
        }
        return ReadbackReceipt(sha256: sha, bytes: nil, halfWords: out,
                               identity: lease.identity,
                               surfaceRevision: lease.identity.surfaceRevision,
                               pixelFormat: .edrRGBA16F, width: fw, height: fh,
                               compositedOverlayPlanRevision: planRev)
    }

    /// Letterbox probe at one pixel of an offscreen render sized like the
    /// drawable (matrix C witness; OFFSCREEN evidence, SDR path only).
    /// Dimensions bounded.
    public func probePixel(identity: FrameIdentity, px: Int, py: Int,
                           drawableW: Int, drawableH: Int) -> (r: UInt8, g: UInt8, b: UInt8)? {
        guard drawableW > 0, drawableH > 0,
              drawableW <= SurfaceContract.maxTextureSide, drawableH <= SurfaceContract.maxTextureSide,
              SurfaceContract.frameBytesOK(width: drawableW, height: drawableH, bytesPerPixel: 4),
              px >= 0, py >= 0, px < drawableW, py < drawableH else { return nil }
        guard case .acquired(let lease) = acquireLease(identity: identity) else { return nil }
        guard lease.renderState.contract.pixelFormat == .sdrRGBA8 else {
            releaseLease(slotIndex: lease.slotIndex, epoch: lease.epoch)
            return nil
        }
        guard case .ok(let off, _, _) = renderOffscreen(lease: lease, dw: drawableW, dh: drawableH) else { return nil }
        var px4 = [UInt8](repeating: 0, count: 4)
        px4.withUnsafeMutableBytes { raw in
            if let base = raw.baseAddress {
                off.getBytes(base, bytesPerRow: 4,
                             from: MTLRegionMake2D(px, py, 1, 1), mipmapLevel: 0)
            }
        }
        return (px4[0], px4[1], px4[2])
    }
}

/// CPU mirror of the shader's GorAVFrameParams (layout: 4-byte fields only).
public struct GorAVFrameParamsCPU {
    public var overlayEnabled: UInt32 = 0
    public var frameW: Float = 0
    public var frameH: Float = 0
    public var ox: Float = 0
    public var oy: Float = 0
    public var ow: Float = 0
    public var oh: Float = 0
    public var sequence: UInt32 = 0
    public var surfaceRevision: UInt32 = 0
    public var kernelID: UInt32 = 0
    public var armID: UInt32 = 0
    public var referenceWhiteNits: Float = 0
    public var sourceMinNits: Float = 0
    public var sourceMaxNits: Float = 0
    public var pad: Float = 0
    public init() {}
    public init(overlayEnabled: UInt32, frameW: Float, frameH: Float,
                ox: Float, oy: Float, ow: Float, oh: Float,
                sequence: UInt32, surfaceRevision: UInt32, kernelID: UInt32, armID: UInt32,
                referenceWhiteNits: Float, sourceMinNits: Float, sourceMaxNits: Float) {
        self.overlayEnabled = overlayEnabled; self.frameW = frameW; self.frameH = frameH
        self.ox = ox; self.oy = oy; self.ow = ow; self.oh = oh
        self.sequence = sequence; self.surfaceRevision = surfaceRevision
        self.kernelID = kernelID; self.armID = armID
        self.referenceWhiteNits = referenceWhiteNits
        self.sourceMinNits = sourceMinNits; self.sourceMaxNits = sourceMaxNits
    }
}
#endif

// L2 presenter (block 78d), revision 5 (architect r6 FULL review findings
// 1-6 + L8 r7 seam coordination):
// 1 COMMIT GATE: post-drawable + pre-commit sealed re-checks; a blocked
//   nextDrawable can never commit after seal/window close. seal() returns
//   a TYPED outcome with a keepalive-stall barrier (progress heartbeat at
//   admission/drawable/gate; a stalled bracket expires typed). Offscreen
//   renders take the SAME admission barrier; their completion wait is
//   BOUNDED (monotonic poll; on timeout the completion handler keeps the
//   lease/admission/bytes - no unsafe early release).
// 2 RETAINED FRAME: geometry changes are validated + typed; the retained
//   frame is REBOUND under a canonical renderer-issued identity at the new
//   revision (textures are drawable-independent); its stored overlay plan
//   is re-keyed and re-stamped, never silently dropped; renegotiate clears
//   the ring AND the retained identity (no presenter ghost identity).
// 3 PER-FRAME OVERLAY LEASES: a STORE keyed by FULL FrameIdentity (a bare
//   present of frame B never clobbers frame A's plan); registration is
//   PRE-COMMIT at the final gate (no post-commit race); validation is FULL
//   identity equality + epoch under lock; plan revisions echo in records,
//   receipts and readbacks; L8 can REVOKE plans (typed). L8 r7 at-commit
//   CURRENT-GENERATION check: a registered authority is queried at the
//   final gate; a superseded/withdrawn plan is a typed refusal there,
//   never only a post-hoc echo.
// 4 16F: payload length checked in BYTES (r6 passed the WORD count against
//   a byte expectation, refusing EVERY 16F upload); length first, then the
//   NaN/Inf scan.
// 5 BYTES: ghost retired bytes reclaimed when no legacy readers exist;
//   temporaries accounted in a GLOBAL in-use ledger (renderer-internal
//   bound 256 MiB) ON TOP of the per-call 64 MiB seam cap aligned with
//   L8 r7 OverlayBudget.maxBytes (67_108_864) - the seam never produces a
//   buffer this renderer must refuse on size.
// 6 TRANSITIONS: state/revision derived INSIDE the serialized transition
//   (geometry during the drain is carried, never overwritten); mutation
//   only via the TransitionContext surface; CAMetalLayer applies hop to
//   the MainActor with admission still sealed; epoch/revision/sequence
//   overflow seals typed, never aliases; close() splits ONE monotonic
//   budget between the barrier and the drain; all seconds validated
//   finite/positive (no NaN/negative UInt64 trap).
// AUTHORED NEW 2026-10-25, L2 lane.
