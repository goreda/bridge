// CoreGraphics: the geometry types already exist in Foundation on Linux, so they
// are not defined a second time here (a second CGRect would make every file that
// imports both modules ambiguous). What Foundation does not carry is added:
// CGColor, CGContext, CGImage and the small value types around them.
// Signatures follow Core Graphics' documented API.
@_exported import Foundation
import CoreFoundation

// Established by: Apple's Core Graphics documentation, CGDirectDisplayID = UInt32.
public typealias CGDirectDisplayID = UInt32

// Established by: Apple's Core Graphics documentation, CGDisplayScreenSize(_ display: CGDirectDisplayID)
// -> CGSize and CGDisplayCopyDisplayMode(_ display: CGDirectDisplayID) -> CGDisplayMode?, with
// CGDisplayMode.pixelWidth / pixelHeight: Int { get }.
public func CGDisplayScreenSize(_ display: CGDirectDisplayID) -> CGSize { .zero }
public class CGDisplayMode: NSObject {
    public var pixelWidth: Int { 0 }
    public var pixelHeight: Int { 0 }
    public var width: Int { 0 }
    public var height: Int { 0 }
}
public func CGDisplayCopyDisplayMode(_ display: CGDirectDisplayID) -> CGDisplayMode? { nil }

public class CGColor: NSObject {
    public init(gray: CGFloat, alpha: CGFloat) { super.init() }
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { super.init() }
    public init?(colorSpace space: CGColorSpace, components: UnsafePointer<CGFloat>) { super.init() }
    public var components: [CGFloat]? { nil }
    public var alpha: CGFloat { 1 }
    public var numberOfComponents: Int { 0 }
    public var colorSpace: CGColorSpace { CGColorSpace() }
}

public class CGColorSpace: NSObject {
    public override init() { super.init() }
    // Established by: Apple's Core Graphics documentation. CGColorSpace's generic names are CFString
    // constants (kCGColorSpaceSRGB and friends), not CGColorSpace objects, and
    // CGColorSpace.init?(name: CFString) resolves one to a color space. The string values are not
    // asserted here; the type is what the call sites check.
    public static let sRGB: CFString = CFStringCreateWithCString(nil, "kCGColorSpaceSRGB", 0x08000100)!
    public static let displayP3: CFString = CFStringCreateWithCString(nil, "kCGColorSpaceDisplayP3", 0x08000100)!
    public static let itur_2020: CFString = CFStringCreateWithCString(nil, "kCGColorSpaceITUR_2020", 0x08000100)!
    public static let extendedLinearSRGB: CFString = CFStringCreateWithCString(nil, "kCGColorSpaceExtendedLinearSRGB", 0x08000100)!
    public static let extendedLinearDisplayP3: CFString = CFStringCreateWithCString(nil, "kCGColorSpaceExtendedLinearDisplayP3", 0x08000100)!
    public static let extendedLinearITUR_2020: CFString = CFStringCreateWithCString(nil, "kCGColorSpaceExtendedLinearITUR_2020", 0x08000100)!
    public static let itur_2100_PQ: CFString = CFStringCreateWithCString(nil, "kCGColorSpaceITUR_2100_PQ", 0x08000100)!
    public static let itur_2100_HLG: CFString = CFStringCreateWithCString(nil, "kCGColorSpaceITUR_2100_HLG", 0x08000100)!
    public init?(name: CFString) { super.init() }
    public static func named(_ name: String) -> CGColorSpace? { nil }
}

public class CGImage: NSObject {
    public var width: Int { 0 }
    public var height: Int { 0 }
    public var bitsPerComponent: Int { 0 }
    public var bitsPerPixel: Int { 0 }
    public var bytesPerRow: Int { 0 }
    public var colorSpace: CGColorSpace? { nil }
    public var dataProvider: CGDataProvider? { nil }

    // Established by: Apple's CoreGraphics documentation, CGImage.init?(width:height:bitsPerComponent:
    // bitsPerPixel:bytesPerRow:space:bitmapInfo:provider:decode:shouldInterpolate:intent:).
    // The image is not created here; the signature is what a call site is checked against.
    public init?(width: Int, height: Int, bitsPerComponent: Int, bitsPerPixel: Int, bytesPerRow: Int,
                 space: CGColorSpace, bitmapInfo: CGBitmapInfo, provider: CGDataProvider,
                 decode: UnsafePointer<CGFloat>?, shouldInterpolate: Bool,
                 intent: CGColorRenderingIntent) { super.init() }
}

// Established by: Apple's CoreGraphics documentation, CGColorRenderingIntent (CGColorSpace.h).
// Only the case a call site uses is declared.
public enum CGColorRenderingIntent: Int32 {
    case defaultIntent = 0
}

public class CGDataProvider: NSObject {
    // Established by: Apple's CoreGraphics documentation, CGDataProvider.init?(data: CFData).
    public init?(data: CFData) { super.init() }
    // stub bridge, not real toll-free bridging: on macOS a Data argument reaches that CFData parameter
    // through the compiler's toll-free bridging. Linux has no such bridge, so the same call site needs
    // this overload here.
    public init?(data: Data) { super.init() }
}

public class CGContext: NSObject {
    public func saveGState() {}
    public func restoreGState() {}
    public func setFillColor(_ color: CGColor) {}
    public func setStrokeColor(_ color: CGColor) {}
    public func fill(_ rect: CGRect) {}
    public func stroke(_ rect: CGRect) {}
    public func clear(_ rect: CGRect) {}
    public func draw(_ image: CGImage, in rect: CGRect) {}
}

public struct CGAffineTransform: Equatable {
    public var a: CGFloat = 1, b: CGFloat = 0, c: CGFloat = 0, d: CGFloat = 1, tx: CGFloat = 0, ty: CGFloat = 0
    public init() {}
    public init(a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        self.a = a; self.b = b; self.c = c; self.d = d; self.tx = tx; self.ty = ty
    }
    public static let identity = CGAffineTransform()
}

// MARK: - Device colour space
// Established by: Apple's CoreGraphics documentation, CGColorSpaceCreateDeviceRGB() -> CGColorSpace.
// The same singleton the class already exposes; nothing is created here.
public func CGColorSpaceCreateDeviceRGB() -> CGColorSpace { CGColorSpace() }

// MARK: - Bitmap info
// Established by: Apple's CoreGraphics documentation - CGBitmapInfo is an OptionSet over UInt32 and
// CGImageAlphaInfo is a UInt32 enum. Only the case the tree uses is declared; its raw value is
// kCGImageAlphaNoneSkipLast (5) from CGImage.h. Other cases are added when a call site needs them.
public struct CGBitmapInfo: OptionSet {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
}

public enum CGImageAlphaInfo: UInt32 {
    case noneSkipLast = 5
}
