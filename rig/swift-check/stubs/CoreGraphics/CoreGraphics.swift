// CoreGraphics: the geometry types already exist in Foundation on Linux, so they
// are not defined a second time here (a second CGRect would make every file that
// imports both modules ambiguous). What Foundation does not carry is added:
// CGColor, CGContext, CGImage and the small value types around them.
// Signatures follow Core Graphics' documented API.
@_exported import Foundation
import CoreFoundation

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
    public static let sRGB = CGColorSpace()
    public static let displayP3 = CGColorSpace()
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
}

public class CGDataProvider: NSObject {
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
