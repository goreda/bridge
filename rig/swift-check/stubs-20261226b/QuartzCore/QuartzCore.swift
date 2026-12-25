// QuartzCore: CALayer and the animation types the app's views use.
// Signatures follow Core Animation's documented API; every use in the tree
// compiles against them or the call site fails.
@_exported import Foundation
@_exported import CoreFoundation
@_exported import CoreGraphics

open class CALayer: NSObject {
    // Established by: Core Animation's CALayer.presentation() - the on-screen copy of the layer.
    open func presentation() -> Self? { nil }
    public override init() { super.init() }
    open var frame: CGRect = .zero
    open var bounds: CGRect = .zero
    open var position: CGPoint = .zero
    open var anchorPoint: CGPoint = CGPoint(x: 0.5, y: 0.5)
    open var backgroundColor: CGColor?
    open var borderColor: CGColor?
    open var borderWidth: CGFloat = 0
    open var cornerRadius: CGFloat = 0
    open var opacity: Float = 1
    open var isHidden: Bool = false
    open var masksToBounds: Bool = false
    open var contents: Any?
    open var contentsGravity: ContentsGravity = .resize
    open var contentsScale: CGFloat = 1
    open var sublayers: [CALayer]?
    open var superlayer: CALayer?
    open var mask: CALayer?
    open var zPosition: CGFloat = 0
    open var transform: CATransform3D = CATransform3DIdentity
    open var isOpaque: Bool = false
    open var drawsAsynchronously: Bool = false
    open var minificationFilter: Filter = .linear
    open var magnificationFilter: Filter = .linear
    open func addSublayer(_ layer: CALayer) {}
    open func removeFromSuperlayer() {}
    open func insertSublayer(_ layer: CALayer, at index: UInt32) {}
    open func insertSublayer(_ layer: CALayer, below sibling: CALayer?) {}
    open func insertSublayer(_ layer: CALayer, above sibling: CALayer?) {}
    open func setNeedsDisplay() {}
    open func setNeedsLayout() {}
    open func layoutIfNeeded() {}
    open func displayIfNeeded() {}
    open func removeAllAnimations() {}
    open func add(_ anim: CAAnimation, forKey key: String?) {}
    open func removeAnimation(forKey key: String) {}
    open class func animate(withDuration duration: CFTimeInterval, animations: () -> Void) {}
    open class func animate(withDuration duration: CFTimeInterval, animations: () -> Void,
                            completion: ((Bool) -> Void)?) {}

    public struct ContentsGravity: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let resize = ContentsGravity(rawValue: "resize")
        public static let resizeAspect = ContentsGravity(rawValue: "resizeAspect")
        public static let resizeAspectFill = ContentsGravity(rawValue: "resizeAspectFill")
        public static let center = ContentsGravity(rawValue: "center")
    }
    public struct Filter: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let linear = Filter(rawValue: "linear")
        public static let nearest = Filter(rawValue: "nearest")
        public static let trilinear = Filter(rawValue: "trilinear")
    }
}

open class CATextLayer: CALayer {
    open var string: Any?
    open var font: CFTypeRef?
    open var fontSize: CGFloat = 36
    open var foregroundColor: CGColor?
    open var isWrapped: Bool = false
    open var alignmentMode: AlignmentMode = .natural
    open var truncationMode: TruncationMode = .none
    public struct AlignmentMode: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let natural = AlignmentMode(rawValue: "natural")
        public static let left = AlignmentMode(rawValue: "left")
        public static let center = AlignmentMode(rawValue: "center")
        public static let right = AlignmentMode(rawValue: "right")
    }
    public struct TruncationMode: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let none = TruncationMode(rawValue: "none")
        public static let start = TruncationMode(rawValue: "start")
        public static let middle = TruncationMode(rawValue: "middle")
        public static let end = TruncationMode(rawValue: "end")
    }
}

// Established by: CATransform3D.h - the 4x4 matrix fields m11 ... m44 (CGFloat each), the identity
// constant, and CATransform3DEqualToTransform.
public struct CATransform3D {
    public var m11: CGFloat = 1, m12: CGFloat = 0, m13: CGFloat = 0, m14: CGFloat = 0
    public var m21: CGFloat = 0, m22: CGFloat = 1, m23: CGFloat = 0, m24: CGFloat = 0
    public var m31: CGFloat = 0, m32: CGFloat = 0, m33: CGFloat = 1, m34: CGFloat = 0
    public var m41: CGFloat = 0, m42: CGFloat = 0, m43: CGFloat = 0, m44: CGFloat = 1
    public init() {}
    public init(m11: CGFloat, m12: CGFloat, m13: CGFloat, m14: CGFloat,
                m21: CGFloat, m22: CGFloat, m23: CGFloat, m24: CGFloat,
                m31: CGFloat, m32: CGFloat, m33: CGFloat, m34: CGFloat,
                m41: CGFloat, m42: CGFloat, m43: CGFloat, m44: CGFloat) {
        self.m11 = m11; self.m12 = m12; self.m13 = m13; self.m14 = m14
        self.m21 = m21; self.m22 = m22; self.m23 = m23; self.m24 = m24
        self.m31 = m31; self.m32 = m32; self.m33 = m33; self.m34 = m34
        self.m41 = m41; self.m42 = m42; self.m43 = m43; self.m44 = m44
    }
    public static let identity = CATransform3D()
}
public let CATransform3DIdentity = CATransform3D()

open class CAAnimation: NSObject {
    // Established by: Core Animation's CAMediaTiming.fillMode and CAMediaTimingFillMode.
    public struct FillMode: RawRepresentable, Hashable {
        public var rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let forwards = FillMode(rawValue: "forwards")
        public static let backwards = FillMode(rawValue: "backwards")
        public static let both = FillMode(rawValue: "both")
        public static let removed = FillMode(rawValue: "removed")
    }
    open var fillMode: FillMode = .removed
    open var duration: CFTimeInterval = 0
    open var timingFunction: CAMediaTimingFunction?
    open var isRemovedOnCompletion: Bool = true
}
open class CABasicAnimation: CAAnimation {
    public init(keyPath: String?) { super.init() }
    open var fromValue: Any?
    open var toValue: Any?
    open var byValue: Any?
}
open class CAKeyframeAnimation: CAAnimation {
    public init(keyPath: String?) { super.init() }
    open var values: [Any]?
    open var keyTimes: [NSNumber]?
}
open class CATransaction: NSObject {
    open class func begin() {}
    open class func commit() {}
    open class func setDisableActions(_ flag: Bool) {}
    open class func setAnimationDuration(_ dur: CFTimeInterval) {}
}
open class CAMediaTimingFunction: NSObject {
    public init(name: Name) { super.init() }
    public struct Name: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let linear = Name(rawValue: "linear")
        public static let easeIn = Name(rawValue: "easeIn")
        public static let easeOut = Name(rawValue: "easeOut")
        public static let easeInEaseOut = Name(rawValue: "easeInEaseOut")
        public static let `default` = Name(rawValue: "default")
    }
}

// MARK: - Media time
// Established by: Apple's QuartzCore documentation, CACurrentMediaTime() -> CFTimeInterval.
// A fixed 0: this proves the type of the call site, it is not a clock.
public func CACurrentMediaTime() -> CFTimeInterval { 0 }

// MARK: - Metal-backed layers
// Established by: Apple's QuartzCore documentation, CAMetalLayer (a CALayer that Metal renders into)
// with device: MTLDevice?, pixelFormat: MTLPixelFormat, drawableSize: CGSize, framebufferOnly: Bool,
// maximumDrawableCount: Int, colorspace: CGColorSpace?, allowsNextDrawableTimeout: Bool,
// displaySyncEnabled: Bool, presentsWithTransaction: Bool and nextDrawable() -> CAMetalDrawable?.
// The tree's call sites are the check on each member. This proves signatures and types; it
// renders nothing.
@_exported import Metal

open class CAMetalLayer: CALayer {
    open var device: MTLDevice?
    open var pixelFormat: MTLPixelFormat = .bgra8Unorm
    open var drawableSize: CGSize = .zero
    open var framebufferOnly: Bool = true
    open var maximumDrawableCount: Int = 3
    open var colorspace: CGColorSpace?
    open var allowsNextDrawableTimeout: Bool = true
    open var displaySyncEnabled: Bool = true
    open var presentsWithTransaction: Bool = false
    open var wantsExtendedDynamicRangeContent: Bool = false
    open func nextDrawable() -> CAMetalDrawable? { nil }
}

open class CAMetalDrawable: NSObject, MTLDrawable {
    // Established by: Apple's QuartzCore documentation, CAMetalDrawable.texture: MTLTexture { get }
    // (not optional - a drawable always carries the texture it was vended with).
    open var texture: MTLTexture { fatalError("shim: not compiled on Linux") }
    open var layer: CAMetalLayer? { nil }
    open func present() {}
}

// MARK: - Shape and replicator layers
// Established by: Apple's QuartzCore documentation - CAShapeLayer (path: CGPath?, fillColor,
// strokeColor, lineWidth, lineCap, lineJoin, fillRule, strokeStart, strokeEnd) and CAReplicatorLayer
// (instanceCount: Int, instanceDelay: CFTimeInterval, instanceTransform: CATransform3D,
// instanceColor: CGColor?, instanceRedOffset/greenOffset/blueOffset/alphaOffset: Float).
open class CAShapeLayer: CALayer {
    open var path: CGPath?
    open var fillColor: CGColor?
    open var strokeColor: CGColor?
    open var lineWidth: CGFloat = 0
    open var lineCap: LineCap = .butt
    open var lineJoin: LineJoin = .miter
    open var fillRule: FillRule = .nonZero
    open var strokeStart: CGFloat = 0
    open var strokeEnd: CGFloat = 1
    open var miterLimit: CGFloat = 10

    public struct LineCap: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let butt = LineCap(rawValue: "butt")
        public static let round = LineCap(rawValue: "round")
        public static let square = LineCap(rawValue: "square")
    }
    public struct LineJoin: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let miter = LineJoin(rawValue: "miter")
        public static let round = LineJoin(rawValue: "round")
        public static let bevel = LineJoin(rawValue: "bevel")
    }
    public struct FillRule: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let nonZero = FillRule(rawValue: "nonZero")
        public static let evenOdd = FillRule(rawValue: "evenOdd")
    }
}

open class CAReplicatorLayer: CALayer {
    open var instanceCount: Int = 1
    open var instanceDelay: CFTimeInterval = 0
    open var instanceTransform: CATransform3D = CATransform3DIdentity
    open var instanceColor: CGColor?
    open var instanceRedOffset: Float = 0
    open var instanceGreenOffset: Float = 0
    open var instanceBlueOffset: Float = 0
    open var instanceAlphaOffset: Float = 0
}

// Established by: Apple's QuartzCore documentation - CATextLayer's remaining members the tree sets
// (truncationMode, allowsFontSubpixelQuantization, contentsScale is on CALayer).
// Nothing added here: the members the call sites use are already declared above.

// MARK: - Shadow, animator proxy and transform constructors
// Established by: Apple's QuartzCore documentation - CALayer.shadowColor: CGColor?, shadowOpacity: Float,
// shadowRadius: CGFloat, shadowOffset: CGSize, shadowPath: CGPath?, shadowColorIsOpaque;
// NSAnimatablePropertyContainer.animator() -> Self (the proxy a layer animation is set through); and
// CATransform3DMakeTranslation / MakeRotation / MakeScale.
public extension CALayer {
    var shadowColor: CGColor? {
        get { nil }
        set {}
    }
    var shadowOpacity: Float {
        get { 0 }
        set {}
    }
    var shadowRadius: CGFloat {
        get { 0 }
        set {}
    }
    var shadowOffset: CGSize {
        get { .zero }
        set {}
    }
    var shadowPath: CGPath? {
        get { nil }
        set {}
    }
    var shadowColorIsOpaque: Bool { false }
    func animator() -> Self { self }
}

public func CATransform3DMakeTranslation(_ tx: CGFloat, _ ty: CGFloat, _ tz: CGFloat) -> CATransform3D { CATransform3DIdentity }
public func CATransform3DMakeRotation(_ angle: CGFloat, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { CATransform3DIdentity }
public func CATransform3DMakeScale(_ sx: CGFloat, _ sy: CGFloat, _ sz: CGFloat) -> CATransform3D { CATransform3DIdentity }
public func CATransform3DTranslate(_ t: CATransform3D, _ tx: CGFloat, _ ty: CGFloat, _ tz: CGFloat) -> CATransform3D { t }
public func CATransform3DScale(_ t: CATransform3D, _ sx: CGFloat, _ sy: CGFloat, _ sz: CGFloat) -> CATransform3D { t }
public func CATransform3DRotate(_ t: CATransform3D, _ angle: CGFloat, _ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CATransform3D { t }

// Established by: CALayer.h - sublayerTransform: CATransform3D, applied to the sublayers.
public extension CALayer {
    var sublayerTransform: CATransform3D {
        get { CATransform3DIdentity }
        set {}
    }
}
