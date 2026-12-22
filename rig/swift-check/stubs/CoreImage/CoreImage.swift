// CoreImage: the image-filter surface the effects path, the brightness overlay and the depth runner use.
//
// SOURCE OF EVERY SIGNATURE: Core Image's documented Swift API (CIImage, CIContext, CIFilter). The
// tree's call sites are the check. Bodies are empty or return nil/zero: no pixel is filtered here.
//
// This proves signatures and types, not what Core Image renders.

@_exported import Foundation
@_exported import CoreGraphics
@_exported import CoreVideo
@_exported import ImageIO

// MARK: - Images
// Established by: CIImage - init(cvPixelBuffer:), init(image:), init(color:), init(contentsOf:),
// init(bitmapData:bytesPerRow:size:format:colorSpace:), extent: CGRect, func applyingFilter(_:parameters:),
// func cropped(to:), func composited(over:), func transformed(by:), func settingAlphaOne(in:).
open class CIImage: NSObject {
    public init(cvPixelBuffer pixelBuffer: CVPixelBuffer) { super.init() }
    public init(cvPixelBuffer pixelBuffer: CVPixelBuffer, options: [CIImageOption: Any]? = nil) { super.init() }
    public init(image: CGImage) { super.init() }
    public init(color: CIColor) { super.init() }
    public init(contentsOf url: URL) throws { super.init() }
    public override init() { super.init() }
    open var extent: CGRect { .zero }
    open func applyingFilter(_ name: String, parameters params: [String: Any] = [:]) -> CIImage { self }
    open func applyingFilter(_ name: String, withInputParameters params: [String: Any]?) -> CIImage? { self }
    open func cropped(to rect: CGRect) -> CIImage { self }
    open func composited(over dest: CIImage) -> CIImage { self }
    open func transformed(by matrix: CGAffineTransform) -> CIImage { self }
    open func settingAlphaOne(in extent: CGRect) -> CIImage { self }
    open func oriented(_ orientation: CGImagePropertyOrientation) -> CIImage { self }
}

// Established by: CIImageOption - the dictionary keys CIImage's initialisers take.
public struct CIImageOption: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let colorSpace = CIImageOption(rawValue: "kCIImageColorSpace")
    public static let applyOrientationProperty = CIImageOption(rawValue: "kCIImageApplyOrientationProperty")
    public static let auxiliaryDepth = CIImageOption(rawValue: "kCIImageAuxiliaryDepth")
}

// Established by: CIColor - init(red:green:blue:alpha:) and the same in the 0...1 range.
open class CIColor: NSObject {
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { super.init() }
    public init(red: CGFloat, green: CGFloat, blue: CGFloat) { super.init() }
}

// MARK: - Context
// Established by: CIContext - init(), init(options:), func createCGImage(_:from:) -> CGImage?,
// func render(_:to:bounds:colorSpace:), func clearCaches().
open class CIContext: NSObject {
    public override init() { super.init() }
    public init(options: [CIContextOption: Any]? = nil) { super.init() }
    open func createCGImage(_ image: CIImage, from rect: CGRect) -> CGImage? { nil }
    open func createCGImage(_ image: CIImage, from rect: CGRect, format: CIFormat, colorSpace: CGColorSpace?) -> CGImage? { nil }
    open func render(_ image: CIImage, to buffer: CVPixelBuffer) {}
    open func clearCaches() {}
}

// Established by: CIContextOption - the dictionary keys CIContext's initialiser takes.
public struct CIContextOption: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let useSoftwareRenderer = CIContextOption(rawValue: "kCIContextUseSoftwareRenderer")
    public static let workingColorSpace = CIContextOption(rawValue: "kCIContextWorkingColorSpace")
    public static let outputColorSpace = CIContextOption(rawValue: "kCIContextOutputColorSpace")
}

// Established by: CIFormat - kCIFormatRGBA8 = 24, kCIFormatBGRA8 = 25, kCIFormatRGBAh = 28.
public enum CIFormat: Int32 {
    case RGBA8 = 24
    case BGRA8 = 25
    case RGBAh = 28
    case RGBAf = 30
}

// MARK: - Filters
// Established by: CIFilter - init?(name:), class func filter(withName:), setValue(_:forKey:),
// value(forKey:), outputImage: CIImage?, and the CIFilter(name:) initialiser the tree uses.
open class CIFilter: NSObject {
    public init?(name: String) { super.init() }
    public init?(name: String, parameters params: [String: Any]) { super.init() }
    public override init() { super.init() }
    open class func filter(withName name: String) -> CIFilter? { nil }
    open func setValue(_ value: Any?, forKey key: String) {}
    open func value(forKey key: String) -> Any? { nil }
    open var outputImage: CIImage? { nil }
    open var name: String { "" }
}

// Established by: CIFilterBuiltins - the typed filter classes the tree names (CIExposureAdjust,
// CIVibrance, CIBlendWithMask). Each exposes inputImage/inputEV/inputAmount/inputMaskImage and outputImage.
open class CIExposureAdjust: CIFilter {
    open var inputImage: CIImage?
    open var inputEV: Float = 0
}
open class CIVibrance: CIFilter {
    open var inputImage: CIImage?
    open var inputAmount: Float = 0
}
open class CIBlendWithMask: CIFilter {
    open var inputImage: CIImage?
    open var inputBackgroundImage: CIImage?
    open var inputMaskImage: CIImage?
}

// Apple CoreImage: CIContextOption.cacheIntermediates.
extension CIContextOption {
    public static let cacheIntermediates = CIContextOption(rawValue: "CIContextCacheIntermediates")
}
