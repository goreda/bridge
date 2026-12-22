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

// MARK: - Fonts and paths
// Established by: Apple's Core Graphics documentation, CGFont.h and CGPath.h:
//   CGFontRef CGFontCreateWithDataProvider(CGDataProviderRef provider); CGFontRef CGFontCreateWithFontName(CFStringRef);
//   CGPathRef CGPathCreateMutable(void); void CGPathAddRect(CGPathRef, const CGAffineTransform *, CGRect);
//   void CGPathApply(CGPathRef path, void *info, CGPathApplierFunction function);
//   CGPathRef CGPathCreateCopy(CGPathRef path);
public class CGFont: NSObject {
    public init?(_ provider: CGDataProvider) { super.init() }
    public init?(name: CFString) { super.init() }
    public var numberOfGlyphs: Int { 0 }
    public var fullName: CFString? { nil }
}

public class CGPath: NSObject {
    public override init() { super.init() }
    public var isEmpty: Bool { true }
    public var boundingBox: CGRect { .zero }
    public func copy() -> CGPath? { nil }
    public func applyWithBlock(_ block: @escaping (UnsafePointer<CGPathElement>) -> Void) {}
}

// Established by: CGPath.h - CGPathElement { CGPathElementType type; CGPoint *points; } and
// CGPathElementType (moveToPoint = 0, addLineToPoint = 1, addQuadCurveToPoint = 2, addCurveToPoint = 3,
// closeSubpath = 4).
public enum CGPathElementType: Int32 {
    case moveToPoint = 0
    case addLineToPoint = 1
    case addQuadCurveToPoint = 2
    case addCurveToPoint = 3
    case closeSubpath = 4
}

public struct CGPathElement {
    public var type: CGPathElementType
    public var points: UnsafeMutablePointer<CGPoint>
}

public func CGPathCreateMutable() -> CGMutablePath { CGMutablePath() }

public class CGMutablePath: CGPath {
    public func addRect(_ rect: CGRect, transform: UnsafePointer<CGAffineTransform>? = nil) {}
    public func addRoundedRect(in rect: CGRect, cornerWidth: CGFloat, cornerHeight: CGFloat,
                               transform: UnsafePointer<CGAffineTransform>? = nil) {}
    public func addEllipse(in rect: CGRect, transform: UnsafePointer<CGAffineTransform>? = nil) {}
    public func move(to point: CGPoint, transform: UnsafePointer<CGAffineTransform>? = nil) {}
    public func addLine(to point: CGPoint, transform: UnsafePointer<CGAffineTransform>? = nil) {}
    public func addCurve(to end: CGPoint, control1: CGPoint, control2: CGPoint,
                         transform: UnsafePointer<CGAffineTransform>? = nil) {}
    public func closeSubpath() {}
}

// MARK: - Window list
// Established by: CGWindow.h -
//   CFArrayRef CGWindowListCopyWindowInfo(CGWindowListOption option, CGWindowID relativeToWindow);
//   CGImageRef CGWindowListCreateImage(CGRect screenBounds, CGWindowListOption listOption,
//                                      CGWindowID windowID, CGWindowImageOption imageOption);
//   int32_t CGWindowLevelForKey(CGWindowLevelKey key);
// CGWindowID is uint32; kCGNullWindowID is 0.
public typealias CGWindowID = UInt32
public typealias CGWindowLevel = Int32
public let kCGNullWindowID: CGWindowID = 0

// Established by: CGWindow.h - CGWindowListOption is an option set: kCGWindowListOptionAll = 0,
// kCGWindowListOptionOnScreenOnly = (1 << 0), kCGWindowListExcludeDesktopElements = (1 << 4).
public struct CGWindowListOption: OptionSet {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let optionAll = CGWindowListOption(rawValue: 0)
    public static let optionOnScreenOnly = CGWindowListOption(rawValue: 1 << 0)
    public static let optionOnScreenAboveWindow = CGWindowListOption(rawValue: 1 << 1)
    public static let optionOnScreenBelowWindow = CGWindowListOption(rawValue: 1 << 2)
    public static let optionIncludingWindow = CGWindowListOption(rawValue: 1 << 3)
    public static let excludeDesktopElements = CGWindowListOption(rawValue: 1 << 4)
}

// Established by: CGWindow.h - CGWindowImageOption: kCGWindowImageDefault = 0, boundsIgnoreFraming = (1 << 0),
// shouldBeOpaque = (1 << 1), onlyShadows = (1 << 2), bestResolution = (1 << 3).
public struct CGWindowImageOption: OptionSet {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let `default` = CGWindowImageOption(rawValue: 0)
    public static let boundsIgnoreFraming = CGWindowImageOption(rawValue: 1 << 0)
    public static let shouldBeOpaque = CGWindowImageOption(rawValue: 1 << 1)
    public static let onlyShadows = CGWindowImageOption(rawValue: 1 << 2)
    public static let bestResolution = CGWindowImageOption(rawValue: 1 << 3)
}

public enum CGWindowLevelKey: Int32 {
    case baseWindow = 0
    case desktopWindow = 1
    case normalWindow = 4
    case floatingWindow = 5
    case statusWindow = 6
    case mainMenuWindow = 24
    case screenSaverWindow = 17
}

public func CGWindowListCopyWindowInfo(_ option: CGWindowListOption,
                                       _ relativeToWindow: CGWindowID) -> CFArray? { nil }
public func CGWindowListCreateImage(_ screenBounds: CGRect, _ listOption: CGWindowListOption,
                                    _ windowID: CGWindowID,
                                    _ imageOption: CGWindowImageOption) -> CGImage? { nil }
public func CGWindowLevelForKey(_ key: CGWindowLevelKey) -> CGWindowLevel { 0 }

// Established by: CGWindow.h - the CFString keys of a CGWindowList row.
public let kCGWindowNumber: CFString = CFStringCreateWithCString(nil, "kCGWindowNumber", 0x08000100)!
public let kCGWindowOwnerPID: CFString = CFStringCreateWithCString(nil, "kCGWindowOwnerPID", 0x08000100)!
public let kCGWindowBounds: CFString = CFStringCreateWithCString(nil, "kCGWindowBounds", 0x08000100)!
public let kCGWindowName: CFString = CFStringCreateWithCString(nil, "kCGWindowName", 0x08000100)!
public let kCGWindowOwnerName: CFString = CFStringCreateWithCString(nil, "kCGWindowOwnerName", 0x08000100)!
public let kCGWindowLayer: CFString = CFStringCreateWithCString(nil, "kCGWindowLayer", 0x08000100)!
public let kCGWindowAlpha: CFString = CFStringCreateWithCString(nil, "kCGWindowAlpha", 0x08000100)!

// MARK: - Event sources and events
// Established by: CGEventSource.h and CGEventTypes.h -
//   CGEventFlags CGEventSourceFlagsState(CGEventSourceStateID stateID) (Swift: CGEventSource.flagsState(_:)),
//   CGEventFlags is an option set (kCGEventFlagMaskShift = 1 << 17, kCGEventFlagMaskControl = 1 << 18,
//   kCGEventFlagMaskAlternate = 1 << 19, kCGEventFlagMaskCommand = 1 << 20, kCGEventFlagMaskSecondaryFn = 1 << 23),
//   CGEventSourceStateID (kCGEventSourceStatePrivate = -1, kCGEventSourceStateCombinedSessionState = 0,
//   kCGEventSourceStateHIDSystemState = 1).
public struct CGEventFlags: OptionSet, Hashable {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    public static let maskAlphaShift = CGEventFlags(rawValue: 1 << 16)
    public static let maskShift = CGEventFlags(rawValue: 1 << 17)
    public static let maskControl = CGEventFlags(rawValue: 1 << 18)
    public static let maskAlternate = CGEventFlags(rawValue: 1 << 19)
    public static let maskCommand = CGEventFlags(rawValue: 1 << 20)
    public static let maskHelp = CGEventFlags(rawValue: 1 << 21)
    public static let maskSecondaryFn = CGEventFlags(rawValue: 1 << 23)
    public static let maskNumericPad = CGEventFlags(rawValue: 1 << 22)
    public static let maskNonCoalesced = CGEventFlags(rawValue: 1 << 8)
}

public enum CGEventSourceStateID: Int32 {
    case `private` = -1
    case combinedSessionState = 0
    case hidSystemState = 1
}

public class CGEventSource: NSObject {
    public init?(stateID: CGEventSourceStateID) { super.init() }
    public class func flagsState(_ stateID: CGEventSourceStateID) -> CGEventFlags { [] }
    public var keyboardType: Int32 = 0
}

public class CGEvent: NSObject {
    public enum Tap: UInt32 {
        case cghidEventTap = 0
        case cgSessionEventTap = 1
        case cgAnnotatedSessionEventTap = 2
    }
    public init?(keyboardEventSource source: CGEventSource?, virtualKey: UInt16, keyDown: Bool) { super.init() }
    public init?(mouseEventSource source: CGEventSource?, mouseType: CGEventType, mouseCursorPosition: CGPoint,
                 mouseButton: CGMouseButton) { super.init() }
    public var flags: CGEventFlags {
        get { [] }
        set {}
    }
    public func post(tap: Tap) {}
    public var location: CGPoint { .zero }
}

// Established by: CGEventTypes.h - CGEventType (uint32): leftMouseDown = 1 ... and CGMouseButton (uint32).
public enum CGEventType: UInt32 {
    case leftMouseDown = 1
    case leftMouseUp = 2
    case rightMouseDown = 3
    case rightMouseUp = 4
    case mouseMoved = 5
    case leftMouseDragged = 6
    case rightMouseDragged = 7
    case keyDown = 10
    case keyUp = 11
    case flagsChanged = 12
    case scrollWheel = 22
    case otherMouseDown = 25
    case otherMouseUp = 26
    case otherMouseDragged = 27
}
public typealias CGMouseButton = UInt32

// CFMachPort is a CoreFoundation type; CoreGraphics re-exports CoreFoundation, so it is declared
// here. Apple: CFMachPort.h.
public class CFMachPort: NSObject {}
public func CFMachPortCreateRunLoopSource(_ allocator: CFAllocator?, _ port: CFMachPort,
                                          _ order: CFIndex) -> CFRunLoopSource? { nil }

// Apple: CGEvent.tapEnable(tap:enable:) / tapDisable(tap:) are class methods on CGEvent.
public enum CGEventTapLocation: UInt32 {
    case cghidEventTap = 0
    case cgSessionEventTap = 1
    case cgAnnotatedSessionEventTap = 2
}

public extension CGEvent {
    // Apple: CGEventTapEnable(CGEventTapRef tap, bool enable) - the tap is a CFMachPort, not a
    // CGEventTapLocation (that one is only the argument of tapCreate).
    class func tapEnable(tap: CFMachPort, enable: Bool) {}
    class func tapDisable(tap: CFMachPort) {}
}

// Apple CoreGraphics: CGMutablePath.addPath(_:) and addPath(_:transform:).
extension CGMutablePath {
    public func addPath(_ path: CGPath) {}
    public func addPath(_ path: CGPath, transform: CGAffineTransform) {}
}

// Apple CoreGraphics/Foundation: CGRect.debugDescription, the CustomDebugStringConvertible form the
// tree prints. Linux's Foundation CGRect does not carry it.
import Foundation
extension CGRect {
    public var debugDescription: String { "({{x}}, {{y}}, {{w}}, {{h}})" }
}

// Apple CoreGraphics: CGError and the cursor calls (CGDisplayHideCursor / CGDisplayShowCursor take a
// CGDirectDisplayID and answer a CGError).
public enum CGError: Int32 {
    case success = 0
    case failure = 1000
    case illegalArgument = 1001
    case invalidConnection = 1002
    case invalidContext = 1003
    case cannotComplete = 1004
    case notImplemented = 1006
}
public func CGDisplayHideCursor(_ display: CGDirectDisplayID) -> CGError { .success }
public func CGDisplayShowCursor(_ display: CGDirectDisplayID) -> CGError { .success }

// Apple CoreGraphics: CGMainDisplayID() -> CGDirectDisplayID.
public func CGMainDisplayID() -> CGDirectDisplayID { 0 }
