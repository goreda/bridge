// GorAVTestPixelEvidence/PixelEvidence.swift
// Typed pixel evidence for native tests: numeric diff, diff-image PNG artifacts, channel stats, typed off-platform absence.
// Uses: Foundation; ImageIO + CoreGraphics on Darwin only.
// Engine: none
import Foundation
#if canImport(ImageIO) && canImport(CoreGraphics)
import ImageIO
import CoreGraphics
#endif

public enum PixelChannelOrder { case rgba, bgra }

public enum PixelEvidenceAbsence: Error, Equatable, CustomStringConvertible {
    case unsupportedPlatform
    case encodingFailed
    case byteCountMismatch(expected: Int, actual: Int)
    case lengthMismatch(a: Int, b: Int)
    case unwritableDirectory(String)
    public var description: String {
        switch self {
        case .unsupportedPlatform: return "pixel evidence unsupported on this platform"
        case .encodingFailed: return "PNG encoding failed"
        case .byteCountMismatch(let e, let a): return "byte count \(a) != width*height*4 (\(e))"
        case .lengthMismatch(let a, let b): return "diff length mismatch \(a) vs \(b)"
        case .unwritableDirectory(let p): return "evidence directory unwritable: \(p)"
        }
    }
}

public struct PixelDiff: Equatable {
    public let pixelCount: Int
    public let differingPixels: Int
    public let maxChannelDelta: Int
    public let meanAbsChannelDelta: Double
    public var identical: Bool { differingPixels == 0 }
}

public struct PixelStats: Equatable {
    public let channelMin: [UInt8]   // per channel (up to 4)
    public let channelMax: [UInt8]
    public let channelMean: [Double]
    /// 0 when every pixel carries the same bytes (uniform frame:
    /// black screen, decoder green-frame, solid fill).
    public let maxChannelSpread: Int
}

public enum PixelEvidence {
    public static func diff(_ a: [UInt8], _ b: [UInt8]) -> Result<PixelDiff, PixelEvidenceAbsence> {
        guard a.count == b.count else { return .failure(.lengthMismatch(a: a.count, b: b.count)) }
        guard a.count % 4 == 0 else { return .failure(.byteCountMismatch(expected: a.count / 4 * 4, actual: a.count)) }
        var differing = 0, maxD = 0, sum = 0
        var i = 0
        while i < a.count {
            var pxDiffers = false
            for c in 0..<4 {
                let d = abs(Int(a[i + c]) - Int(b[i + c]))
                if d > 0 { pxDiffers = true; sum += d; if d > maxD { maxD = d } }
            }
            if pxDiffers { differing += 1 }
            i += 4
        }
        let mean = a.isEmpty ? 0 : Double(sum) / Double(a.count)
        return .success(PixelDiff(pixelCount: a.count / 4, differingPixels: differing,
                                  maxChannelDelta: maxD, meanAbsChannelDelta: mean))
    }

    public static func stats(_ bytes: [UInt8]) -> Result<PixelStats, PixelEvidenceAbsence> {
        guard bytes.count % 4 == 0, !bytes.isEmpty else {
            return .failure(.byteCountMismatch(expected: bytes.count / 4 * 4, actual: bytes.count))
        }
        var mn = [UInt8](repeating: 255, count: 4), mx = [UInt8](repeating: 0, count: 4)
        var sum = [Int](repeating: 0, count: 4)
        var i = 0
        while i < bytes.count {
            for c in 0..<4 {
                let v = bytes[i + c]
                if v < mn[c] { mn[c] = v }
                if v > mx[c] { mx[c] = v }
                sum[c] += Int(v)
            }
            i += 4
        }
        let n = Double(bytes.count / 4)
        return .success(PixelStats(channelMin: mn, channelMax: mx,
                                   channelMean: sum.map { Double($0) / n },
                                   maxChannelSpread: (0..<4).map { Int(mx[$0]) - Int(mn[$0]) }.max() ?? 0))
    }

    /// PNG bytes; typed absence off Darwin (ImageIO/CoreGraphics).
    public static func png(_ bytes: [UInt8], width: Int, height: Int,
                           order: PixelChannelOrder = .rgba) -> Result<Data, PixelEvidenceAbsence> {
        guard bytes.count == width * height * 4, width > 0, height > 0 else {
            return .failure(.byteCountMismatch(expected: width * height * 4, actual: bytes.count))
        }
        #if canImport(ImageIO) && canImport(CoreGraphics)
        var rgba = bytes
        if order == .bgra {
            var i = 0
            while i < rgba.count { rgba.swapAt(i, i + 2); i += 4 }
        }
        let cs = CGColorSpaceCreateDeviceRGB()
        let info = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let ctx = CGContext(data: &rgba, width: width, height: height, bitsPerComponent: 8,
                                  bytesPerRow: width * 4, space: cs, bitmapInfo: info),
              let img = ctx.makeImage() else { return .failure(.encodingFailed) }
        let out = NSMutableData()
        guard let dest = CGImageDestinationCreateWithData(out as CFMutableData, "public.png" as CFString, 1, nil)
        else { return .failure(.encodingFailed) }
        CGImageDestinationAddImage(dest, img, nil)
        guard CGImageDestinationFinalize(dest) else { return .failure(.encodingFailed) }
        return .success(out as Data)
        #else
        return .failure(.unsupportedPlatform)
        #endif
    }

    /// Absolute-delta diff IMAGE: per-pixel channel deltas scaled and clamped,
    /// alpha 255; identical inputs produce an all-black image. An artifact for
    /// human review - the numeric PixelDiff remains the machine evidence.
    public static func diffImage(_ a: [UInt8], _ b: [UInt8], width: Int, height: Int,
                                 scale: Int = 4) -> Result<Data, PixelEvidenceAbsence> {
        guard a.count == b.count else { return .failure(.lengthMismatch(a: a.count, b: b.count)) }
        guard a.count == width * height * 4 else {
            return .failure(.byteCountMismatch(expected: width * height * 4, actual: a.count))
        }
        let s = max(1, scale)
        var out = [UInt8](repeating: 0, count: a.count)
        var i = 0
        while i < a.count {
            for c in 0..<3 {
                out[i + c] = UInt8(min(255, abs(Int(a[i + c]) - Int(b[i + c])) * s))
            }
            out[i + 3] = 255
            i += 4
        }
        return png(out, width: width, height: height, order: .rgba)
    }

    @discardableResult
    public static func writeDiffPNG(_ a: [UInt8], _ b: [UInt8], width: Int, height: Int,
                                    label: String, scale: Int = 4,
                                    directory: URL? = nil) -> Result<URL, PixelEvidenceAbsence> {
        switch diffImage(a, b, width: width, height: height, scale: scale) {
        case .failure(let e): return .failure(e)
        case .success(let data):
            let dir = directory
                ?? (ProcessInfo.processInfo.environment["GORAV_PIXEL_EVIDENCE_DIR"].map { URL(fileURLWithPath: $0) })
                ?? URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pixel-evidence")
            do { try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true) }
            catch { return .failure(.unwritableDirectory(dir.path)) }
            let safe = label.replacingOccurrences(of: "[^A-Za-z0-9._-]", with: "-", options: .regularExpression)
            let url = dir.appendingPathComponent("\(safe)-diff-\(width)x\(height).png")
            do { try data.write(to: url, options: .atomic) } catch { return .failure(.unwritableDirectory(dir.path)) }
            return .success(url)
        }
    }

    /// Writes a PNG artifact and returns its URL. Directory: explicit, else
    /// $GORAV_PIXEL_EVIDENCE_DIR, else NSTemporaryDirectory()/pixel-evidence.
    @discardableResult
    public static func writePNG(_ bytes: [UInt8], width: Int, height: Int, label: String,
                                order: PixelChannelOrder = .rgba,
                                directory: URL? = nil) -> Result<URL, PixelEvidenceAbsence> {
        switch png(bytes, width: width, height: height, order: order) {
        case .failure(let e): return .failure(e)
        case .success(let data):
            let dir = directory
                ?? (ProcessInfo.processInfo.environment["GORAV_PIXEL_EVIDENCE_DIR"].map { URL(fileURLWithPath: $0) })
                ?? URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("pixel-evidence")
            do { try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true) }
            catch { return .failure(.unwritableDirectory(dir.path)) }
            let safe = label.replacingOccurrences(of: "[^A-Za-z0-9._-]", with: "-", options: .regularExpression)
            let url = dir.appendingPathComponent("\(safe)-\(width)x\(height).png")
            do { try data.write(to: url, options: .atomic) } catch { return .failure(.unwritableDirectory(dir.path)) }
            return .success(url)
        }
    }
}
