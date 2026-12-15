import Foundation
#if canImport(CoreVideo)
import CoreVideo
#endif

// VideoToolbox frame payload and zero-copy admission moved out of
// PlaybackCore.swift (G-040b45), Darwin-guarded. No behavior change.
// Layer: L0

#if canImport(CoreVideo)
/// P30/W2 (arch-196z E1, arch-197a item 2, arch-197b): a GPU-resident
/// VideoToolbox frame carried from decoder to presenter with NO CPU copy
/// and NO CPU YUV->RGB conversion. The presenter textures the pixel buffer
/// via CVMetalTextureCache and runs the YUV->RGB matrix in the shader
/// BEFORE the colour stage (arch-197a ordering): the renderer's output
/// transform applies after, exactly as on the CPU upload path.
///
/// @unchecked Sendable: the CVPixelBuffer is immutable after decode and
/// reference counted; sharing the read-only buffer across actors is safe.
public final class VTFramePayload: @unchecked Sendable {
    public let pixelBuffer: CVPixelBuffer
    public let ownership: NativeFrameOwnership?
    public var provenance: NativeFrameProvenance? { ownership?.provenance }
    public let coefficients: VTYUVToRGBCoefficients
    public let width: Int
    public let height: Int
    /// mpv-parity matrix resolved by the producer (UntaggedColorPolicy);
    /// the shader applies exactly this matrix - never a silent default.
    public let matrix: YUV420Converter.Matrix
    /// CVPixelBufferGetIOSurface != nil at extraction (the VTRECEIPT
    /// iosurface provenance counter reads this).
    public let ioSurfaceBacked: Bool
    /// CoreVideo pixel format of the buffer; admitted formats only
    /// (VTZeroCopyAdmission.isTexturable), checked before construction.
    public let cvPixelFormat: OSType
    public init(pixelBuffer: CVPixelBuffer, width: Int, height: Int,
                matrix: YUV420Converter.Matrix,
                ioSurfaceBacked: Bool, cvPixelFormat: OSType, provenance: NativeFrameProvenance? = nil) {
        self.pixelBuffer = pixelBuffer; self.width = width; self.height = height
        self.matrix = matrix; self.ioSurfaceBacked = ioSurfaceBacked
        self.cvPixelFormat = cvPixelFormat
        ownership = provenance.map { NativeFrameOwnership(retaining: pixelBuffer, provenance: $0) }
        coefficients = .resolve(matrix: matrix, bitDepth: 8)
    }
}

/// Current product scope: SDR video-range NV12. P010/PQ/HLG and full-range
/// support require the next color/transfer implementation, not a silent
/// RGBA8 downconversion. Unsupported variants enter the existing typed
/// software/derived fallback. This is not an indefinite HDR policy.
public enum VTZeroCopyAdmission {
    public static func isTexturable(_ format: OSType) -> Bool {
        format == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
    }
}
#endif

