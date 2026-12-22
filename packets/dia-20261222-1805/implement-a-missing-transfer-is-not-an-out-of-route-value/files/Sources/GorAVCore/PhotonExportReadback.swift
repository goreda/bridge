// Packages/gorav/Sources/GorAVCore/PhotonExportReadback.swift
// The renderer-owned RGBA64 post-look export readback contract: what the export readback proves about the pixels it
// returns, which source signals qualify, and which are refused (never converted, never clipped, never relabeled).
// Placement (architect 2026-11-26): these shared types live in GorAVCore, the existing low-level shared module,
// because gor is an executable target that gorav can never import. The gor-side export code maps the legs onto its
// own ExportRGBA64ColorTuple through an explicit adapter (no module cycle, no second contract definition).
//
// Colour semantics are READ from the real render path, not asserted:
//   - upload: video-range YUV -> FULL-RANGE gamma RGB via the VT coefficient shader (matrix from the source tag,
//     video-range expansion yGain/yCenter; no transfer-function conversion anywhere), MetalRenderer.vtShaderSource
//     + PlaybackCore.VTYUVToRGBCoefficients.resolve;
//   - photon working graph: rgba32Float in the same gamma RGB space, sharp/grain only ("No extra output transform");
//   - final pass: overlay premultiplied-over in working space, then the output transform (identity on the SDR arm).
// The display surface label (sdrDefault: sRGB transfer, premultiplied alpha) is a DISPLAY claim and is NOT evidence
// for the export route; this contract states the content semantics explicitly instead.
//
// Bake scope (owner record 199ds, 2025-11-25 03:13-03:58): "as seen on screen" = the ACTIVE photon scripts/settings
// (grain, sharpness, light) as of the click. backlight/ambient dimming, zoom/pan, OSD and VR stereo are NEVER baked.
// Subtitle/video-overlay inclusion is NOT resolved by the owner's record, so it is an explicit typed input here and
// the unresolved state refuses when it matters: no permitted default. The display output transform is likewise a
// separate input: without a colour-managed output contract this route does not claim "exact As Seen"; it states the
// actual stage it captures (post-look working content, pre display-OT) and refuses HDR/EDR/unknown output stages.
//
// Engine: none (contract, eligibility, byte math). The Metal rgba16Unorm readback binding is the named native gate:
// format/range/pixel truth needs a Mac run (NOT_RUN until then), and stays an admission boundary, not a freeze.
import Foundation

/// A planned output raster: positive dimensions, validated for stride overflow at qualification.
public struct PhotonExportRaster: Equatable, Sendable {
    public let width: Int
    public let height: Int
    public init(width: Int, height: Int) { self.width = width; self.height = height }
}

/// The qualified export pixel route: post-look RGBA64 (rgba16Unorm store = RGBA64LE) of the SDR BT.709 working
/// content. One contract value per qualified source; the eligibility gate below is the ONLY way to obtain one.
public struct PhotonExportReadbackContract: Equatable, Sendable {
    /// The source's own YUV -> RGB matrix tag as resolved at upload. nil at the gate = unresolved: refused,
    /// never guessed (the upload path itself leaves an untagged matrix unresolved). A matrix tag is NOT primaries
    /// evidence: matrix, primaries and transfer are three separate tags and each is gated separately.
    public enum SourceMatrix: String, Equatable, Sendable { case bt709, bt601, bt2020 }
    /// The source's colour PRIMARIES tag, verified separately from the matrix (a BT.709 matrix tag does not prove
    /// BT.709 primaries). nil = unresolved: refused, never guessed.
    public enum SourcePrimaries: String, Equatable, Sendable { case bt709, smpte170m, bt2020, other }
    /// The source's transfer function. The working content carries it UNCHANGED end to end, so the qualified route
    /// accepts exactly BT.709 SDR; anything else is a different signal, not a candidate for silent clipping.
    public enum SourceTransfer: String, Equatable, Sendable { case bt709, pq, hlg, other }

    /// What the export readback does with composited overlay content (subtitles and video overlays are one leg,
    /// separate from UI chrome, which is never on the frame surface, and from the display output transform, which
    /// this route never applies). The owner's record does not resolve subtitle/overlay inclusion, so `.unresolved`
    /// is the wiring state until it is answered: a frame that WOULD carry composited overlay is then refused, while a
    /// bare frame can proceed. No permitted default.
    public enum OverlayPolicy: Equatable, Sendable {
        case excludeVideoOnly        // bake the post-look video frame only; a composited readback REFUSES (mismatch)
        case includeComposited       // bake the composited overlay as displayed
        case unresolved              // record silent: refuse any frame whose readback would composite an overlay
    }

    /// Alpha evidence the readback pass must supply. The tuple's straight-alpha claim is licensed ONLY by a proven
    /// opaque composite: video base alpha == 1 and a valid premultiplied-over composite preserve alpha == 1, where
    /// premultiplied and straight coincide. Writing 1.0 into a transparent or unproven composite and calling it
    /// straight is banned; so is guessed unpremultiply/clamp. The alternative is an explicit intended background.
    public enum AlphaEvidence: Equatable, Sendable {
        case provenOpaqueComposite
        case compositedOntoDeclaredBackground
    }

    public enum Refusal: Error, Equatable {
        /// The source matrix could not be resolved from real tags: refused, not defaulted.
        case unresolvedMatrix
        /// bt601 / bt2020: mapping either onto the qualified BT.709 route would be an invented conversion.
        case matrixOutsideQualifiedRoute(String)
        /// The source primaries could not be resolved, or are not BT.709: a matrix tag is not primaries evidence.
        case unresolvedPrimaries
        case primariesOutsideQualifiedRoute(String)
        /// The source transfer could not be resolved from a real tag: refused, not defaulted and not called a value.
        case unresolvedTransfer
        /// pq / hlg / other transfer: HDR or unknown signal; refused, never silently clipped into the SDR route.
        case transferOutsideQualifiedRoute(String)
        /// Any HDR signal or static metadata on the source: refused (the qualified route is SDR-only by construction).
        case hdrSignalPresent
        /// The renderer's EDR/float surface arm is a different (linear, display-referred) working space: not this route.
        case edrArm
        /// The frame's readback would composite an overlay and the overlay question is unresolved (owner record silent).
        case overlayUnresolved
        /// The frame carries a stereo/VR projection: excluded BEFORE encode, never exported flat silently.
        case stereoProjectionPresent
        /// The live output transform is not the qualified identity: display state, not export evidence.
        case outputTransformUnqualified
        /// The policy says video-only but the readback composited an overlay: refused before the unwanted composite is encoded.
        case overlayExcludedButComposited
        /// The composite is not proven opaque and no declared background was used: the straight-alpha claim would be a guess.
        case alphaNotProvenOpaque
        /// The planned output raster is non-positive or overflowing: refused, never wrapped or relabeled.
        case invalidPlannedRaster
    }

    // The stated content semantics (fixed by the qualified route; the gate is what licenses stating them):
    public let primaries = "bt709"       // the source primaries tag, gated separately below
    public let transfer = "bt709"        // the source transfer, carried unchanged
    public let range = "full"            // the VT coefficient shader's video-range expansion produces full-range RGB
    public let alpha = "straight"        // licensed per-frame by AlphaEvidence.provenOpaqueComposite (see above)
    public let byteOrder = "little"      // rgba16Unorm stores R,G,B,A as little-endian UInt16 lanes (RGBA64LE)
    /// What this route captures: the post-look working content (photon scripts/settings as of the click, per the
    /// owner record), WITHOUT backlight/ambient dimming, zoom/pan, OSD or VR stereo, and WITHOUT the display output
    /// transform. It is not called "exact As Seen": that claim needs a colour-managed output contract this route
    /// does not have.
    public let capturedStage = "post-look-working-content"
    public let overlayPolicy: OverlayPolicy
    /// The PLANNED encode raster (the producer capture's expectedEncode), carried end to end: the readback
    /// request, the offscreen render target and the receipt all speak in THIS raster, never silently swapped
    /// to the native frame size. The source frame identity legs stay separate from the output dimensions.
    public let outputRaster: PhotonExportRaster
    private init(overlayPolicy: OverlayPolicy, outputRaster: PhotonExportRaster) {
        self.overlayPolicy = overlayPolicy; self.outputRaster = outputRaster
    }

    /// The ONLY construction path. Every refusal is typed; nothing is converted, clipped or relabeled to qualify.
    /// Matrix, primaries and transfer are gated as three SEPARATE tags. The planned output raster is validated
    /// here (positive, overflow-free at stride = width * 8) and is what the renderer is asked to render.
    public static func qualify(matrix: SourceMatrix?, primaries: SourcePrimaries?, transfer: SourceTransfer?,
                               hdrSignalPresent: Bool, edrArm: Bool,
                               overlayPolicy: OverlayPolicy, outputRaster: PhotonExportRaster) throws -> PhotonExportReadbackContract {
        if edrArm { throw Refusal.edrArm }
        if hdrSignalPresent { throw Refusal.hdrSignalPresent }
        guard let matrix else { throw Refusal.unresolvedMatrix }
        guard matrix == .bt709 else { throw Refusal.matrixOutsideQualifiedRoute(matrix.rawValue) }
        guard let primaries else { throw Refusal.unresolvedPrimaries }
        guard primaries == .bt709 else { throw Refusal.primariesOutsideQualifiedRoute(primaries.rawValue) }
        guard let transfer else { throw Refusal.unresolvedTransfer }
        guard transfer == .bt709 else { throw Refusal.transferOutsideQualifiedRoute(transfer.rawValue) }
        let probe = PhotonExportReadbackContract(overlayPolicy: overlayPolicy, outputRaster: outputRaster)
        guard probe.bufferLayout(width: outputRaster.width, height: outputRaster.height) != nil else {
            throw Refusal.invalidPlannedRaster
        }
        return probe
    }

    /// Per-frame admission. `.excludeVideoOnly` refuses a composited readback outright (the unwanted composite must
    /// never be encoded); `.unresolved` refuses it because the owner's record is silent; bare frames proceed.
    public func admits(compositedOverlay: Bool) -> Refusal? {
        guard compositedOverlay else { return nil }
        switch overlayPolicy {
        case .includeComposited: return nil
        case .unresolved: return .overlayUnresolved
        case .excludeVideoOnly: return .overlayExcludedButComposited
        }
    }

    /// Per-frame alpha admission: the pass must prove the composite opaque (or have composited onto a declared
    /// background); otherwise the straight-alpha claim would be a guess and the frame is refused.
    public func admits(alpha evidence: AlphaEvidence?) -> Refusal? {
        evidence == nil ? .alphaNotProvenOpaque : nil
    }

    /// Stride and byte count for one frame of the planned raster: stride = width * 8, overflow-checked; a non-positive
    /// or overflowing raster is refused, never wrapped.
    public func bufferLayout(width: Int, height: Int) -> (stride: Int, bytes: Int)? {
        guard width > 0, height > 0 else { return nil }
        let (stride, o1) = width.multipliedReportingOverflow(by: 8)
        let (bytes, o2) = stride.multipliedReportingOverflow(by: height)
        guard !o1, !o2 else { return nil }
        return (stride, bytes)
    }

    /// The exact extent of real pixel data in a possibly PADDED payload: stride * (height - 1) + width * 8 (the last
    /// row carries no padding). Overflow-checked; the payload-length check against this span is the honest receipt
    /// validation (a tight-only check would accept a truncated padded buffer).
    public func payloadSpan(width: Int, height: Int, stride: Int) -> Int? {
        guard let layout = bufferLayout(width: width, height: height), stride >= layout.stride else { return nil }
        let (rows, o1) = stride.multipliedReportingOverflow(by: height - 1)
        let (span, o2) = rows.addingReportingOverflow(layout.stride)
        guard !o1, !o2 else { return nil }
        return span
    }
}

/// The IMMUTABLE descriptor identity of the lease's real texture, read from the frame owner's actual
/// descriptor (never a caller claim, never the request's say-so). Typed enums: an unknown format/storage is
/// `.other(String)`, never coerced into a known case.
public struct PhotonExportDescriptorIdentity: Equatable, Sendable {
    public enum PixelFormat: Equatable, Sendable {
        /// Only actual MTLPixelFormat identities; sRGB and linear are DISTINCT identities, never coerced
        /// into each other. Anything unmapped stays typed-unknown .other.
        case rgba16Unorm, bgra8Unorm, bgra8UnormSrgb, rgba8Unorm, rgba16Float, nv12, p010, other(String)
    }
    public enum StorageMode: Equatable, Sendable { case priv, shared, managed, memoryless, other(String) }
    public let pixelFormat: PixelFormat
    public let width: Int, height: Int
    public let storage: StorageMode
    public let usageRenderTarget: Bool
    public let usageShaderRead: Bool
    public init(pixelFormat: PixelFormat, width: Int, height: Int, storage: StorageMode,
                usageRenderTarget: Bool, usageShaderRead: Bool) {
        self.pixelFormat = pixelFormat; self.width = width; self.height = height; self.storage = storage
        self.usageRenderTarget = usageRenderTarget; self.usageShaderRead = usageShaderRead
    }
}

/// The frame's ORIGINAL provenance, carried from the real frame owner through the lease: the original rational
/// presentation time (num/den, never a seconds Double and never the request's pts_us presentation command), the
/// frame's origin stage and its monotonic frame revision. Renderer-derived evidence; separate from the
/// caller-claimed run/epoch labels, which stay claims.
public struct PhotonExportFrameProvenance: Equatable, Sendable {
    public enum Origin: Equatable, Sendable { case decoder, lookStage, presentSurface }
    /// The frame owner's recorded ORIGINAL rational presentation time: ptsNum/ptsDen are TICKS in the
    /// source timebase (ptsNum ticks of 1/ptsDen seconds each), ptsDen strictly positive. Never
    /// reconstructed from a seconds Double and never the request's pts_us command: no recorded rational,
    /// no provenance (the port reports unknown and the run refuses typed).
    public let ptsNum: Int64, ptsDen: Int64
    public let origin: Origin
    /// The lease's SURFACE CONTRACT REVISION echo - the same witness as the receipt's surfaceRevision leg,
    /// scoped as exactly that. It is NOT an independent frame revision witness.
    public let surfaceRevisionWitness: UInt64
    public init(ptsNum: Int64, ptsDen: Int64, origin: Origin, surfaceRevisionWitness: UInt64) {
        self.ptsNum = ptsNum; self.ptsDen = ptsDen; self.origin = origin
        self.surfaceRevisionWitness = surfaceRevisionWitness
    }
}

/// What the shared offscreen render ACTUALLY did, as a typed post-look render receipt returned by the port with
/// the pixels (never re-derived downstream): the real base route (the alpha proof's ground), whether an overlay
/// composited, whether the photon chain ran, whether the frame carried a stereo projection, and the alpha
/// evidence the route licenses.
/// The renderer-derived photon legs for one rendered frame: the epoch, producer token and snapshot
/// revision of the PhotonProducerSnapshot the render ACTUALLY used, taken from the working frame's own
/// snapshot - never a host echo. A nil value means the renderer's snapshot witness was unavailable for
/// that render.
///
/// This is NOT the Lua seal epoch:ordinal and NOT the mpv glsl-shaders chain state; never present it as
/// seal proof.
public struct PhotonExportPhotonSnapshotLegs: Equatable, Sendable {
    /// The epoch of the producer snapshot the render used.
    public let epoch: UInt64
    /// The producer token of the producer snapshot the render used.
    public let token: UUID
    /// The snapshot revision of the producer snapshot the render used.
    public let revision: UInt64
    public init(epoch: UInt64, token: UUID, revision: UInt64) {
        self.epoch = epoch
        self.token = token
        self.revision = revision
    }
}

/// Why a next-mint reservation was refused at the renderer's check-and-consume gate. Typed; nothing was minted or rendered.
public enum PhotonNextMintStale: Equatable, Sendable {
    /// The producer generation changed (reset / re-activation renews the token).
    case tokenDrift
    /// The renderer epoch (or the producer's initialized epoch) is not the reserved one.
    case epochDrift
    /// The sharp/grain TARGET configuration changed since the freeze.
    case targetDrift
    /// Another mint (live present, another offscreen render, or this same reservation already consumed) advanced the producer's snapshot-mint counter since the freeze.
    case revisionMoved
    /// The snapshot-mint counter cannot advance (it would wrap): refused, never wrapped to 0.
    case revisionExhausted
    /// Photon is off / activation stale at the render: the reserved producer state is not the live one.
    case photonInactive
}

/// The renderer owner's RESERVATION of its NEXT photon snapshot mint (E0 exact legs), captured at freeze time under the renderer lock.
/// It is NOT a snapshot that was already minted and NOT a surface revision: `photonRevisionBeforeMint` is the producer's snapshot-mint
/// counter (`PhotonPresenterProducer.snapshot()` advances it by exactly one per mint) at the freeze. The probe render may proceed only if
/// that counter is still exactly this value (compare-and-consume, checked in the same renderer-locked transaction as the mint); the receipt
/// then must report `expectedLegs` = (token, epoch, photonRevisionBeforeMint + 1). Never copied from the receipt being judged, never a `>=`.
/// Distinct from `PhotonExportFrameIdentity.surfaceRevision` (source-frame identity leg): no number is converted between the two.
/// Not the Lua seal epoch:ordinal; not seal proof; not an activation pin (it carries the counter the pin cannot).
public struct PhotonExportNextMintReservation: Equatable, Sendable {
    public let token: UUID
    public let photonEpoch: UInt64
    public let photonRevisionBeforeMint: UInt64
    public let sharpTarget: Bool
    public let grainTarget: Bool
    public init(token: UUID, photonEpoch: UInt64, photonRevisionBeforeMint: UInt64, sharpTarget: Bool, grainTarget: Bool) {
        self.token = token; self.photonEpoch = photonEpoch; self.photonRevisionBeforeMint = photonRevisionBeforeMint
        self.sharpTarget = sharpTarget; self.grainTarget = grainTarget
    }
    /// The photon snapshot legs the probe's own render must report: checked +1 (nil = the counter cannot advance).
    public var expectedLegs: PhotonExportPhotonSnapshotLegs? {
        Self.nextRevision(photonRevisionBeforeMint).map { PhotonExportPhotonSnapshotLegs(epoch: photonEpoch, token: token, revision: $0) }
    }
    /// Checked counter step shared by the producer mint and the reservation: nil at UInt64.max (no `&+` wrap to 0).
    public static func nextRevision(_ r: UInt64) -> UInt64? {
        let (v, o) = r.addingReportingOverflow(1); return o ? nil : v
    }
    /// The fail-closed freeze guard, pure (same activation guard as the activation pin, plus the counter). nil = photon off, activation epoch
    /// stale, producer not initialized on this epoch, or the counter cannot advance. Never mints to find out.
    public static func capture(photonEnabled: Bool, activationEpoch: UInt64?, epoch: UInt64, producerEpoch: UInt64?, token: UUID,
                               mintedRevision: UInt64, sharpTarget: Bool, grainTarget: Bool) -> PhotonExportNextMintReservation? {
        guard photonEnabled, let activationEpoch, activationEpoch == epoch, let producerEpoch, producerEpoch == epoch,
              nextRevision(mintedRevision) != nil else { return nil }
        return PhotonExportNextMintReservation(token: token, photonEpoch: epoch, photonRevisionBeforeMint: mintedRevision,
                                               sharpTarget: sharpTarget, grainTarget: grainTarget)
    }
    /// The compare-and-consume check, pure; the producer runs it BEFORE any state change of a mint. nil = this mint is exactly the reserved one.
    public func stale(token: UUID, epoch: UInt64, producerEpoch: UInt64?, mintedRevision: UInt64, sharpTarget: Bool, grainTarget: Bool) -> PhotonNextMintStale? {
        if self.token != token { return .tokenDrift }
        if self.photonEpoch != epoch || producerEpoch != epoch { return .epochDrift }
        if self.sharpTarget != sharpTarget || self.grainTarget != grainTarget { return .targetDrift }
        if Self.nextRevision(mintedRevision) == nil { return .revisionExhausted }
        if self.photonRevisionBeforeMint != mintedRevision { return .revisionMoved }
        return nil
    }
}

public struct PhotonExportRenderReceipt: Equatable, Sendable {
    public let baseRoute: PhotonExportBaseRoute
    public let compositedOverlay: Bool
    public let photonChain: Bool
    /// The renderer-derived photon legs (epoch, token, revision) of the snapshot the render actually used.
    /// nil = the renderer's snapshot witness was unavailable for this render; older call sites may report
    /// `photonChain` true with the default nil, so a consumer cannot derive the witness from
    /// `photonChain == true`.
    public let photonSnapshotLegs: PhotonExportPhotonSnapshotLegs?
    /// The exact sharp/grain TARGET configuration of the producer snapshot the render actually used
    /// (PhotonProducerSnapshot.sharpTarget/grainTarget), for the frozen-pin delivery comparison.
    /// nil = the renderer's snapshot witness was unavailable for this render (same nil condition as
    /// `photonSnapshotLegs`).
    public let sharpTarget: Bool?
    public let grainTarget: Bool?
    public let stereoProjected: Bool
    public let alphaEvidence: PhotonExportReadbackContract.AlphaEvidence?
    public init(baseRoute: PhotonExportBaseRoute, compositedOverlay: Bool, photonChain: Bool,
                stereoProjected: Bool, alphaEvidence: PhotonExportReadbackContract.AlphaEvidence?,
                photonSnapshotLegs: PhotonExportPhotonSnapshotLegs? = nil,
                sharpTarget: Bool? = nil, grainTarget: Bool? = nil) {
        self.baseRoute = baseRoute; self.compositedOverlay = compositedOverlay; self.photonChain = photonChain
        self.photonSnapshotLegs = photonSnapshotLegs
        self.sharpTarget = sharpTarget; self.grainTarget = grainTarget
        self.stereoProjected = stereoProjected; self.alphaEvidence = alphaEvidence
    }
}

/// What one export readback hands to the producer: the pixels plus the identity and lease legs that let the consumer
/// prove WHICH frame they are and under WHICH producer run they were taken. The sha256 binds the payload to the
/// identity; it is offscreen evidence, never a scanout or settlement proof.
public struct PhotonExportReadbackReceipt: Equatable, Sendable {
    public let sha256: String
    public let width: Int, height: Int, stride: Int
    /// Renderer frame identity legs, captured exactly (session, generation, sequence, surface revision).
    public let sessionID: String
    public let sessionGeneration: UInt64
    public let sequence: UInt64
    public let surfaceRevision: UInt64
    /// Per-frame evidence the contract demands: whether the readback composited an overlay, and the alpha proof.
    public let compositedOverlay: Bool
    public let alphaEvidence: PhotonExportReadbackContract.AlphaEvidence?
    /// The producer run legs, carried from the lease through buffer release: scripts run id + export epoch (two typed
    /// legs, never a colon composite). nil epoch = the pre-export state; it is carried as nil, never coerced to 0.
    /// PROVENANCE LIMIT (2026-11-26 ruling, kept OPEN): these two legs are CALLER-CLAIMED labels. The renderer
    /// checks frame identity and payload hash; it does NOT yet verify the producer epoch or the per-frame script
    /// settlement (owner ACK/seal wiring lands with the BUILD integration). The sha256 proves the payload matches
    /// this receipt; it does NOT prove the run label is true. Until the wiring closes, treat run/epoch as claims.
    public let runID: String
    public let exportEpoch: Int64?
    /// The renderer-derived typed evidence (the PROVABLE legs): the leased SOURCE texture's immutable
    /// descriptor identity (the SOURCE frame texture - NOT the output; it need not match the contract's
    /// planned outputRaster), the frame's original recorded provenance, and the post-look render receipt.
    /// These come from the frame owner and the render pass, not from the request's labels.
    public let sourceDescriptor: PhotonExportDescriptorIdentity
    public let provenance: PhotonExportFrameProvenance
    public let render: PhotonExportRenderReceipt
    public let contract: PhotonExportReadbackContract
    public init(sha256: String, width: Int, height: Int, stride: Int,
                sessionID: String, sessionGeneration: UInt64, sequence: UInt64, surfaceRevision: UInt64,
                compositedOverlay: Bool, alphaEvidence: PhotonExportReadbackContract.AlphaEvidence?,
                runID: String, exportEpoch: Int64?,
                sourceDescriptor: PhotonExportDescriptorIdentity, provenance: PhotonExportFrameProvenance,
                render: PhotonExportRenderReceipt, contract: PhotonExportReadbackContract) {
        self.sha256 = sha256; self.width = width; self.height = height; self.stride = stride
        self.sessionID = sessionID; self.sessionGeneration = sessionGeneration
        self.sequence = sequence; self.surfaceRevision = surfaceRevision
        self.compositedOverlay = compositedOverlay; self.alphaEvidence = alphaEvidence
        self.runID = runID; self.exportEpoch = exportEpoch
        self.sourceDescriptor = sourceDescriptor; self.provenance = provenance; self.render = render
        self.contract = contract
    }
}

/// Renderer frame identity legs. `sequence` identifies WHICH surface this is; it is never used as an export ordinal.
public struct PhotonExportFrameIdentity: Equatable, Hashable, Sendable {
    public let sessionID: String
    public let sessionGeneration: UInt64
    public let sequence: UInt64
    public let surfaceRevision: UInt64
    public init(sessionID: String, sessionGeneration: UInt64, sequence: UInt64, surfaceRevision: UInt64) {
        self.sessionID = sessionID; self.sessionGeneration = sessionGeneration
        self.sequence = sequence; self.surfaceRevision = surfaceRevision
    }
}

/// One frame of the export plan, in presentation order: its exact identity plus the ORIGINAL rational timing from the
/// owning frame source (seconds as num/den). The pts_us of a request is a presentation command and is not this.
public struct PhotonExportFramePlanEntry: Equatable, Sendable {
    public let identity: PhotonExportFrameIdentity
    public let ptsNum: Int64, ptsDen: Int64
    public let durationNum: Int64?, durationDen: Int64?
    public init(identity: PhotonExportFrameIdentity, ptsNum: Int64, ptsDen: Int64, durationNum: Int64? = nil, durationDen: Int64? = nil) {
        self.identity = identity; self.ptsNum = ptsNum; self.ptsDen = ptsDen
        self.durationNum = durationNum; self.durationDen = durationDen
    }
}

/// One leased readback frame: the receipt (identity + run legs + per-frame evidence) and the pixel payload it binds.
/// The borrower MUST return it through the source's release hook (close-once, success and failure alike): ARC on the
/// payload alone is not the Metal staging lease contract.
public struct PhotonExportLeasedFrame {
    public let receipt: PhotonExportReadbackReceipt
    public let payload: Data
    /// The renderer-neutral close token the release hook routes back (2026-11-26 binding): binds THIS return to the
    /// frame/run/epoch of the receipt. nil only for frames produced before the token contract existed.
    public let closeToken: PhotonExportCloseToken?
    public init(receipt: PhotonExportReadbackReceipt, payload: Data, closeToken: PhotonExportCloseToken? = nil) {
        self.receipt = receipt; self.payload = payload; self.closeToken = closeToken
    }
}

/// The renderer-neutral close token (architect 2026-11-26): the renderer module returns it WITH the leased frame and
/// the gor-side adapter routes it back through the producer feed lease's release hook. It carries the same identity
/// and run legs as the receipt, so a close can never be attributed to another frame or run, and the ledger enforces
/// close-once (a second close of the same token is a typed error, never a silent no-op).
public struct PhotonExportCloseToken: Equatable, Sendable {
    /// Renderer-issued, monotonic per ledger instance; unique within the renderer run.
    public let token: UInt64
    /// The minting ledger instance's opaque random identity (2026-11-26 ruling): two independent ledgers both
    /// start at 1 and can mint the SAME frame/run/epoch, so numeric id + legs do NOT distinguish their tokens.
    /// This per-instance UUID does. Uniqueness, not secrecy: the token travels to the producer and back.
    public let ledgerID: UUID
    public let sessionID: String
    public let sessionGeneration: UInt64
    public let sequence: UInt64
    public let surfaceRevision: UInt64
    public let runID: String
    /// nil = the pre-export state; carried as nil, never coerced to 0.
    public let exportEpoch: Int64?
    public init(token: UInt64, ledgerID: UUID, sessionID: String, sessionGeneration: UInt64, sequence: UInt64,
                surfaceRevision: UInt64, runID: String, exportEpoch: Int64?) {
        self.token = token; self.ledgerID = ledgerID; self.sessionID = sessionID
        self.sessionGeneration = sessionGeneration; self.sequence = sequence
        self.surfaceRevision = surfaceRevision; self.runID = runID; self.exportEpoch = exportEpoch
    }
}

/// Strict map from mpv `video-dec-params` colour strings to the contract's separate source tags, and the pure qualify factory on top of it. Unknown strings are nil (unresolved: the contract refuses,
/// never guesses). TRANSFER (architect/owner ruling 199eb item 5, relayed by main 01:20): the SOURCE tag decides, and it is the ffprobe `color_transfer` string (read at Sources/gor/Stereo/Source.swift:779). "bt709" is accepted; the mpv gamma name
/// "bt.1886" (or an absent mpv gamma) alongside it counts as consistent; any other mpv gamma beside ffprobe bt709 is an inconsistency and refuses; any other ffprobe tag (or none) refuses with the tag shown.
/// mpv's gamma strings are NOT read anywhere in this repo (grep of Sources/Packages: no mapping path:line), so the accepted set is a minimum and the mapping to mpv's own names is UNVERIFIED against mpv sources:
/// a wrong name only ever causes a refusal. The runtime render/output contract and the E0/E1 proof gates stay independent of this label. The overlay policy is a required parameter with no default.
public enum PhotonExportMpvLabels {
    public static func matrix(_ s: String?) -> PhotonExportReadbackContract.SourceMatrix? {
        switch s { case "bt.709": return .bt709; case "bt.601": return .bt601; case "bt.2020-ncl", "bt.2020-cl": return .bt2020; default: return nil }
    }
    public static func primaries(_ s: String?) -> PhotonExportReadbackContract.SourcePrimaries? {
        switch s {
        case "bt.709": return .bt709
        case "bt.601-525": return .smpte170m
        case "bt.2020": return .bt2020
        case "bt.601-625", "apple", "adobe", "prophoto", "cie1931", "dci-p3", "display-p3", "v-gamut", "s-gamut", "ebu3213", "film-c", "aces-ap0", "aces-ap1": return .other
        default: return nil
        }
    }
    /// ffprobe `color_transfer` -> the contract's transfer tag. "bt709" -> .bt709; "smpte2084" -> .pq; "arib-std-b67" -> .hlg; any other non-empty tag -> .other; nil/"unknown"/"unspecified"/"" -> nil (unresolved).
    public static func transfer(ffprobe t: String?) -> PhotonExportReadbackContract.SourceTransfer? {
        switch t {
        case "bt709": return .bt709
        case "smpte2084": return .pq
        case "arib-std-b67": return .hlg
        case nil, "unknown", "unspecified", "": return nil
        default: return .other
        }
    }
    /// mpv gamma beside ffprobe "bt709": consistent iff absent or "bt.1886" (ruling 199eb item 5).
    public static func mpvGammaConsistentWithBt709(_ g: String?) -> Bool { g == nil || g == "bt.1886" }

    /// The factory: ffprobe/mpv strings + HDR/EDR facts + the owner's overlay policy (required, no default) + the planned raster -> a qualified contract or a typed refusal. A transfer refusal always shows the tags.
    public static func qualify(matrix m: String?, primaries p: String?, ffprobeTransfer ft: String?, mpvGamma g: String?, hdrSignalPresent: Bool, edrArm: Bool,
                               overlayPolicy: PhotonExportReadbackContract.OverlayPolicy, outputRaster: PhotonExportRaster) -> Result<PhotonExportReadbackContract, PhotonExportReadbackContract.Refusal> {
        // The one HUD wording for transfer refusals (shared with ExportTransferGate): the ffprobe tag decides; absent/empty shows as "absent"; a bt709 tag with an inconsistent mpv gamma shows the gamma.
        let tag = ft ?? ""
        let shown = tag == "bt709" ? "source transfer refused: ffprobe color_transfer is \"bt709\" but mpv reads gamma \"\(g ?? "")\", not bt.1886"
                                   : "source transfer refused: ffprobe color_transfer is \(tag.isEmpty ? "absent" : "\"" + tag + "\""), only \"bt709\" is accepted"
        var tr = transfer(ffprobe: ft)
        if tr == .bt709, !mpvGammaConsistentWithBt709(g) { tr = .other }   // inconsistent labels never qualify
        do {
            return .success(try PhotonExportReadbackContract.qualify(matrix: matrix(m), primaries: primaries(p), transfer: tr, hdrSignalPresent: hdrSignalPresent, edrArm: edrArm,
                                                                     overlayPolicy: overlayPolicy, outputRaster: outputRaster))
        } catch {
            // `PhotonExportReadbackContract.qualify` throws only `Refusal` (its body has no other throw); anything else is a programming error, never a refusal we invent.
            guard let r = error as? PhotonExportReadbackContract.Refusal else { preconditionFailure("PhotonExportReadbackContract.qualify threw a non-Refusal error") }
            if case .transferOutsideQualifiedRoute = r { return .failure(.transferOutsideQualifiedRoute(shown)) }
            return .failure(r)
        }
    }
}
