import Foundation
#if canImport(CoreVideo)
import CoreVideo
#endif

// Frame primitives moved out of PlaybackCore.swift (G-040b45): the
// display payload and the frame value type. No behavior change.
// Layer: L0

/// Optional pixel payload for display sinks. Pure value type; Linux tests
/// leave it nil, the macOS shell's FrameSource wrapper attaches RGBA bytes.
public struct PixelPayload: Sendable {
    public let width: Int
    public let height: Int
    public let bytes: [UInt8] // RGBA, width*4 stride
    public init(width: Int, height: Int, bytes: [UInt8]) {
        self.width = width; self.height = height; self.bytes = bytes
    }
}

public struct SourceFrame: Sendable {
    public let ptsSeconds: Double
    public let durationSeconds: Double
    /// The frame owner's recorded ORIGINAL pts ticks + source timebase denominator (time_base.den,
    /// num == 1), captured at decode admission; nil = not recorded (AV_NOPTS / invalid timebase). Never
    /// reconstructed from ptsSeconds: export provenance refuses typed instead of fabricating a rational.
    public let originalPtsNum: Int64?
    public let originalPtsDen: Int64?
    public let digest: String
    public let pixelPayload: PixelPayload?
    #if canImport(CoreVideo)
    /// P30/W2 (arch-196z E1, arch-197b): GPU-resident VT frame for the
    /// zero-copy present path. Set INSTEAD of pixelPayload (never both);
    /// nil on the CPU path and off-Darwin. The digest is the literal token
    /// "vt-zerocopy" for these frames - no CPU bytes exist to hash, and a
    /// fabricated hash would be a false receipt.
    public let vtPayload: VTFramePayload?
    #endif
    #if GORAV_D8_PROBES
    public var d8ProbeID: UInt64?
    #endif
    public init(ptsSeconds: Double, durationSeconds: Double, digest: String, pixelPayload: PixelPayload? = nil,
                originalPtsNum: Int64? = nil, originalPtsDen: Int64? = nil) {
        self.ptsSeconds = ptsSeconds; self.durationSeconds = durationSeconds
        self.originalPtsNum = originalPtsNum; self.originalPtsDen = originalPtsDen
        self.digest = digest; self.pixelPayload = pixelPayload
        #if canImport(CoreVideo)
        self.vtPayload = nil
        #endif
    }
    #if canImport(CoreVideo)
    public init(ptsSeconds: Double, durationSeconds: Double, digest: String, vtPayload: VTFramePayload,
                originalPtsNum: Int64? = nil, originalPtsDen: Int64? = nil) {
        self.ptsSeconds = ptsSeconds; self.durationSeconds = durationSeconds
        self.originalPtsNum = originalPtsNum; self.originalPtsDen = originalPtsDen
        self.digest = digest; self.pixelPayload = nil
        self.vtPayload = vtPayload
    }
    #endif
}

