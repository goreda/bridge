// Packages/gorav/Sources/GorAVCore/OffscreenExportPolicy.swift
// Pure (Metal-free) offscreen/export policy values and default resolution, 2026-11-26.
// Deliberately free of Metal/AppKit imports so the Linux synthetic harness compiles it and the
// differential tests pin every default SELECTION to the pre-export inline choice. Scope limit (ruling):
// these tests prove WHICH target/directive/geometry a nil argument selects; they do NOT prove unchanged
// render pixels - that equivalence is Mac-gate evidence.

/// The offscreen render-target format selection: a call site that names no format resolves to
/// .fromSurfaceContract - the pre-export selection. .rgba16Unorm is requestable ONLY by the qualified
/// export call.
public enum OffscreenTargetFormat {
    case fromSurfaceContract
    case rgba16Unorm
}

/// The module-internal mirror of GorAVCore's PhotonExportOverlayDirective (kept separate so
/// MetalRenderer.swift's signature stays free of the contract vocabulary; the export binding's
/// port is the only mapping).
public enum OffscreenOverlayDirective {
    case automatic
    case exclude
    case refuseIfUsable
}

/// Offscreen content geometry (2026-11-26 ruling finding 1): .display applies the live host
/// transform (viewer pan/zoom) exactly as the pre-export encode did; .exportContent forces the
/// IDENTITY host transform - CapturedStage semantics exclude viewer pan/zoom from exported
/// evidence. Source crop and aspect fit are content framing, not viewer state, and still apply.
public enum OffscreenContentGeometry {
    case display
    case exportContent
}

/// Collision-free typed cache key for export pipelines (2026-11-26 ruling finding 5; replaces the
/// r1 UInt64 pack): every baked shader input is a named field - the output transform's kernel/arm
/// provenance, the attachment pixel format, and the OT qualification bit.
public struct OffscreenExportKey: Hashable {
    public let kernelID: UInt32
    public let armID: UInt32
    public let targetPixelFormatRaw: UInt
    public let outputTransformIsIdentity: Bool
    public init(kernelID: UInt32, armID: UInt32, targetPixelFormatRaw: UInt, outputTransformIsIdentity: Bool) {
        self.kernelID = kernelID; self.armID = armID
        self.targetPixelFormatRaw = targetPixelFormatRaw
        self.outputTransformIsIdentity = outputTransformIsIdentity
    }
}

public enum OffscreenExportPolicy {
    /// Default resolution: a caller that names no format gets the surface-contract-derived
    /// target - the pre-export behavior.
    public static func resolveTargetFormat(_ requested: OffscreenTargetFormat?) -> OffscreenTargetFormat {
        requested ?? .fromSurfaceContract
    }
    /// Default resolution: no directive = the present path's behavior (composite a usable stored
    /// overlay), the pre-export behavior.
    public static func resolveOverlayDirective(_ requested: OffscreenOverlayDirective?) -> OffscreenOverlayDirective {
        requested ?? .automatic
    }
    /// Default resolution: no geometry mode = the live host transform, the pre-export behavior.
    public static func resolveContentGeometry(_ requested: OffscreenContentGeometry?) -> OffscreenContentGeometry {
        requested ?? .display
    }
    /// Bytes per pixel of the resolved target. The .fromSurfaceContract rule IS the pre-export
    /// inline rule (edrRGBA16F 8, otherwise 4); the export target is RGBA64, 8 per pixel.
    public static func bytesPerPixel(_ format: OffscreenTargetFormat, contractIsEDR16F: Bool) -> Int {
        switch format {
        case .fromSurfaceContract: return contractIsEDR16F ? 8 : 4
        case .rgba16Unorm: return 8
        }
    }
    /// The export transform policy (2026-11-26 ruling finding 2): the qualified route is
    /// pre-display-OT. ONLY an identity output transform qualifies; a custom MSL transform is
    /// display state, not export evidence, and is refused typed until the output contract defines
    /// it. The policy is explicit and fixed - never read from live display state.
    public static func isTransformQualified(outputTransformIsIdentity: Bool) -> Bool {
        outputTransformIsIdentity
    }
}
