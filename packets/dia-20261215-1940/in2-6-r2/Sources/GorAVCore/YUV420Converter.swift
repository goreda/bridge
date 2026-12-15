import Foundation

// YUV-to-RGB conversion, untagged-color policy and the VT coefficient
// set moved out of PlaybackCore.swift (G-040b45). No behavior change.
// Layer: L0

/// yuv420p -> RGBA, BT.601 limited range (K6 shell display path). Pure
/// Swift so it is Linux-testable; the macOS DisplaySink calls this.
/// Stride-explicit: callers pass each plane's stride; never assume
/// stride == width on provider-side buffers.
public enum YUV420Converter {
    /// Source matrix for the RGB stage (limited-range YUV in, full-range
    /// RGBA out). bt601 is the legacy narrow converter's fixed behavior and
    /// stays the default so existing callers are byte-identical; bt709 is
    /// the mpv-parity guess for HD sources (arch-196x item 2).
    public enum Matrix: Sendable, Equatable {
        case bt601
        case bt709
    }
    public static func rgbaFromYUV420p(y: UnsafePointer<UInt8>, yStride: Int,
                                       u: UnsafePointer<UInt8>, uStride: Int,
                                       v: UnsafePointer<UInt8>, vStride: Int,
                                       width: Int, height: Int,
                                       matrix: Matrix = .bt601) -> [UInt8] {
        var out = [UInt8](repeating: 255, count: width * height * 4)
        func clamp8(_ x: Int) -> UInt8 { UInt8(Swift.max(0, Swift.min(255, x))) }
        // Fixed-point (/256) limited-range coefficients, cy = 298 both.
        let crv: Int, cgu: Int, cgv: Int, cbu: Int
        switch matrix {
        case .bt601: crv = 409; cgu = 100; cgv = 208; cbu = 516
        case .bt709: crv = 459; cgu = 55;  cgv = 136; cbu = 541
        }
        for row in 0..<height {
            for col in 0..<width {
                let yv = Int(y[row * yStride + col])
                let uv = Int(u[(row / 2) * uStride + col / 2]) - 128
                let vv = Int(v[(row / 2) * vStride + col / 2]) - 128
                let c = yv - 16
                let o = (row * width + col) * 4
                out[o]     = clamp8((298 * c + crv * vv + 128) >> 8)
                out[o + 1] = clamp8((298 * c - cgu * uv - cgv * vv + 128) >> 8)
                out[o + 2] = clamp8((298 * c + cbu * uv + 128) >> 8)
            }
        }
        return out
    }
}

/// arch-196x item 2 (v4.4 amendment), lane (b) direct-path half: mpv-parity
/// colour policy for the shell's direct 8-bit lease path. The derived-copy
/// path already names the guess in its provenance; the direct borrow path
/// kept the legacy fixed-bt601 conversion for every source, so an untagged
/// 8-bit HD file did NOT match the default mpv path's guess. Pure value
/// logic, no adapter imports: Linux-testable; the Darwin-only shell maps the
/// borrow's typed L3SignalValue tags into this surface.
///
/// The rule (mpv parity):
///   - a tagged matrix wins: bt709 -> bt709; bt601 family (bt470bg/
///     smpte170m) -> bt601, regardless of resolution;
///   - an untagged matrix with no HDR side data guesses by resolution:
///     bt709 at width >= 1280 or height > 576, else bt601;
///   - mastering-display or content-light side data, an HDR transfer tag,
///     a decoder-unclassifiable (.unknown) tag, or an unmapped matrix name
///     leaves the matrix UNRESOLVED: nil. The caller keeps the payload nil,
///     which is the facade's typed fallback-to-mpv route (HUD reason there).
public enum UntaggedColorPolicy {
    /// mpv's resolution guess for a source with no matrix tag.
    public static func guessMatrix(width: Int, height: Int) -> YUV420Converter.Matrix {
        (width >= 1280 || height > 576) ? .bt709 : .bt601
    }
    /// Resolve the RGB-stage matrix for one decoded frame on the direct
    /// 8-bit lease path. `colorSpace`/`transfer` are the decoder's tag names
    /// (nil = unspecified). `anyTagUnknown` is true when the decoder typed
    /// any colour tag .unknown(raw:) - a value it could not classify.
    public static func resolveDirectMatrix(colorSpace: String?, transfer: String?,
                                           anyTagUnknown: Bool,
                                           hasHDRSideData: Bool,
                                           width: Int, height: Int) -> YUV420Converter.Matrix? {
        if anyTagUnknown { return nil }
        if hasHDRSideData { return nil }
        if let t = transfer, t == "smpte2084" || t == "arib-std-b67" { return nil }
        if let cs = colorSpace {
            switch cs {
            case "bt709": return .bt709
            case "bt470bg", "smpte170m": return .bt601
            default: return nil
            }
        }
        return guessMatrix(width: width, height: height)
    }
}

/// P30/W2: YUV->RGB shader constants for the VT zero-copy present path,
/// computed from the SAME fixed-point family as
/// YUV420Converter.rgbaFromYUV420p (limited range, cy=298/256) so the GPU
/// path and the CPU oracle implement ONE conversion. Pure value logic,
/// Linux-testable; the Darwin renderer forwards the floats to its uniform
/// buffer.
///
/// Normalized sample space ([0,1] texture samples), limited range only:
///   R = clamp(yGain*(Y - yCenter) + crvGain*(V - cCenter))
///   G = clamp(yGain*(Y - yCenter) - cguGain*(U - cCenter) - cgvGain*(V - cCenter))
///   B = clamp(yGain*(Y - yCenter) + cbuGain*(U - cCenter))
/// For 10-bit P010 (sample = (v10 << 6)/65535) the caller multiplies the
/// sample by p010Scale (65535/65472) to recover v10/1023 first; the
/// coefficients then apply with 10-bit centers.
public struct VTYUVToRGBCoefficients: Equatable, Sendable {
    public let yGain: Float
    public let yCenter: Float
    public let cCenter: Float
    public let crvGain: Float
    public let cguGain: Float
    public let cgvGain: Float
    public let cbuGain: Float
    public let p010Scale: Float
    /// bitDepth 8 (NV12) or 10 (P010). Other depths are not modeled.
    public static func resolve(matrix: YUV420Converter.Matrix, bitDepth: Int) -> VTYUVToRGBCoefficients {
        // Same /256 constants as the CPU oracle.
        let crv: Float, cgu: Float, cgv: Float, cbu: Float
        switch matrix {
        case .bt601: crv = 409; cgu = 100; cgv = 208; cbu = 516
        case .bt709: crv = 459; cgu = 55;  cgv = 136; cbu = 541
        }
        let fullScale: Float = bitDepth == 10 ? 1023.0 : 255.0
        let depthGain: Float = bitDepth == 10 ? fullScale / (4.0 * 255.0) : 1.0
        return VTYUVToRGBCoefficients(
            yGain: (298.0 / 256.0) * depthGain,
            yCenter: (bitDepth == 10 ? 64.0 : 16.0) / fullScale,
            cCenter: (bitDepth == 10 ? 512.0 : 128.0) / fullScale,
            crvGain: (crv / 256.0) * depthGain,
            cguGain: (cgu / 256.0) * depthGain,
            cgvGain: (cgv / 256.0) * depthGain,
            cbuGain: (cbu / 256.0) * depthGain,
            p010Scale: bitDepth == 10 ? (65535.0 / 65472.0) : 1.0)
    }
}

