// AppKit: the declarations the gor app's own call sites require.
//
// SOURCE OF EVERY SIGNATURE. Each group below names what established it. The rule for this file: a
// declaration is written only where the API is one AppKit documents and every call site in the tree
// compiles against it; the compiler is the check, because a wrong label, arity or type fails the
// call site that uses it. Nothing is declared to silence an error it does not actually describe: a
// member that would have to be invented to fit a call site is left out, and the file that needs it
// stays blocked and counted.
//
// This proves signatures and types. It says nothing about what AppKit does at run time.

@_exported import Foundation
@_exported import CoreFoundation
@_exported import CoreGraphics
@_exported import QuartzCore
@_exported import ObjectiveC
@_exported import ApplicationServices
@_exported import CoreText
@_exported import Darwin

// MARK: - Geometry
// NSRect/NSPoint/NSSize are CoreGraphics' CGRect/CGPoint/CGSize on macOS (NSGeometry.h aliases).

public typealias NSRect = CGRect
public typealias NSPoint = CGPoint
public typealias NSSize = CGSize

public let NSZeroRect: NSRect = CGRect.zero
public let NSZeroPoint: NSPoint = CGPoint.zero
public let NSZeroSize: NSSize = CGSize.zero
public let NSMinXEdge: CGFloat = 0
public let NSMinYEdge: CGFloat = 1
public let NSMaxXEdge: CGFloat = 2
public let NSMaxYEdge: CGFloat = 3

// MARK: - Responder chain
// Established by: the app target's call sites for this surface (not named here: this file is public).
// super; NSResponder is the documented base of NSView/NSWindow/NSApplication.

open class NSResponder: NSObject {
    public override init() { super.init() }
    open var nextResponder: NSResponder?
    open var acceptsFirstResponder: Bool { false }
    open var menu: NSMenu?
    open func becomeFirstResponder() -> Bool { false }
    open func resignFirstResponder() -> Bool { false }
    open func keyDown(with event: NSEvent) {}
    open func keyUp(with event: NSEvent) {}
    open func flagsChanged(with event: NSEvent) {}
    open func mouseDown(with event: NSEvent) {}
    open func mouseUp(with event: NSEvent) {}
    open func mouseMoved(with event: NSEvent) {}
    open func mouseDragged(with event: NSEvent) {}
    open func mouseEntered(with event: NSEvent) {}
    open func mouseExited(with event: NSEvent) {}
    open func rightMouseDown(with event: NSEvent) {}
    open func otherMouseDown(with event: NSEvent) {}
    open func scrollWheel(with event: NSEvent) {}
    open func magnify(with event: NSEvent) {}
    open func rotate(with event: NSEvent) {}
    open func cursorUpdate(with event: NSEvent) {}
    open func performKeyEquivalent(with event: NSEvent) -> Bool { false }
    open func tryToPerform(_ action: Selector, with object: Any?) -> Bool { false }
}

// MARK: - Window controller
// Established by: Apple's AppKit documentation, NSWindowController.init(window: NSWindow?) and
// NSWindowController.window: NSWindow?. The app target subclasses this class and reads `window` on it; while
// the class was absent from this set the compiler treated the subclass as a root class ("'super' members
// cannot be referenced in a root class") and every inherited member read back as "has no member".
// A window controller's `window` is settable on macOS, so it is stored here, not computed.
open class NSWindowController: NSResponder {
    public init(window: NSWindow?) { self.window = window; super.init() }
    public required init?(coder: NSCoder) { super.init() }
    open var window: NSWindow?
}

// MARK: - View
// Established by: the app target's call sites for this surface (not named here: this file is public).
// layer, wantsLayer, convert(_:from:), hitTest, tracking areas, layout and drawing overrides).

// Established by: Apple's AppKit documentation. NSView is a main-actor type in the macOS SDK
// (NS_SWIFT_UI_ACTOR); a subclass therefore inherits main-actor isolation there, and leaving that
// out here would report isolation errors the owner's Mac does not have.
// @preconcurrency: the SDK's AppKit is imported @preconcurrency, so in Swift 5 mode a main-actor
// access from a nonisolated context is a warning there, not an error. Without this the rig reports
// errors the owner's Mac does not have.
@preconcurrency @MainActor
open class NSView: NSResponder {
    // Established by: NSView.h - the frame initialiser is designated; a no-argument init exists for a
    // view built before its frame is known, which is how the tree constructs its subclasses.
    // Established by: AppKit's NSView, whose no-argument initialiser is a convenience one: a subclass
    // that overrides the designated inits (init(frame:), init?(coder:)) inherits it, which is how the
    // app builds SeekBar()/TimecodeLabel()/PBtn()/TrafficDot() with no arguments.
    public convenience override init() { self.init(frame: .zero) }
    public init(frame frameRect: NSRect) { super.init() }
    public required init?(coder: NSCoder) { super.init() }
    // Established by: Apple's AppKit documentation, NSView.makeBackingLayer() -> CALayer.
    open func makeBackingLayer() -> CALayer { CALayer() }
    open var frame: NSRect = .zero
    open var bounds: NSRect = .zero
    open var isFlipped: Bool { false }
    open var isOpaque: Bool { false }
    open var isHidden: Bool = false
    open var alphaValue: CGFloat = 1
    open var wantsLayer: Bool = false
    // Established by: Apple's AppKit documentation, NSView.layerContentsRedrawPolicy:
    // NSView.LayerContentsRedrawPolicy and NSView.convertToBacking(_ size: NSSize) -> NSSize.
    open var layerContentsRedrawPolicy: LayerContentsRedrawPolicy = .duringViewResize
    open func convertToBacking(_ size: NSSize) -> NSSize { size }
    public enum LayerContentsRedrawPolicy: Int {
        case never = 0
        case onSetNeedsDisplay = 1
        case duringViewResize = 2
        case beforeViewResize = 3
        case crossfade = 4
    }
    open var layer: CALayer?
    open var wantsUpdateLayer: Bool { false }
    open var superview: NSView?
    open var subviews: [NSView] = []
    open var window: NSWindow?
    open var tag: Int = 0
    open var identifier: NSUserInterfaceItemIdentifier?
    open var autoresizingMask: AutoresizingMask = []
    open var translatesAutoresizingMaskIntoConstraints: Bool = true
    open var needsDisplay: Bool = false
    open var needsLayout: Bool = false
    open var enclosingScrollView: NSScrollView?
    open var visibleRect: NSRect { bounds }
    open var canBecomeKeyView: Bool { false }
    // Established by: AppKit's NSView - `func acceptsFirstMouse(for event: NSEvent?) -> Bool`,
    // the method the app's SeekBar/TimecodeLabel/PBtn/TrafficDot override. It was declared here as
    // a property, which no override can match.
    open func acceptsFirstMouse(for event: NSEvent?) -> Bool { false }
    open var safeAreaInsets: NSEdgeInsets { NSEdgeInsets() }
    open var effectiveAppearance: NSAppearance { NSAppearance() }
    open var trackingAreas: [NSTrackingArea] { [] }

    open func addSubview(_ view: NSView) {}
    open func addSubview(_ view: NSView, positioned place: NSWindow.OrderingMode, relativeTo otherView: NSView?) {}
    open func removeFromSuperview() {}
    open func addTrackingArea(_ area: NSTrackingArea) {}
    open func removeTrackingArea(_ area: NSTrackingArea) {}
    open func updateTrackingAreas() {}
    open func viewDidMoveToWindow() {}
    open func viewWillMove(toWindow newWindow: NSWindow?) {}
    open func viewDidChangeBackingProperties() {}
    open func layout() {}
    open func layoutSubtreeIfNeeded() {}
    open func setNeedsDisplay(_ rect: NSRect) {}
    open func display() {}
    open func displayIfNeeded() {}
    open func draw(_ dirtyRect: NSRect) {}
    open func updateLayer() {}
    open func hitTest(_ point: NSPoint) -> NSView? { nil }
    open func convert(_ point: NSPoint, from view: NSView?) -> NSPoint { point }
    open func convert(_ point: NSPoint, to view: NSView?) -> NSPoint { point }
    open func convert(_ rect: NSRect, from view: NSView?) -> NSRect { rect }
    open func convert(_ rect: NSRect, to view: NSView?) -> NSRect { rect }
    open func scroll(_ point: NSPoint) {}
    // Established by: AppKit's NSView.registerForDraggedTypes(_:) and NSDraggingDestination.
    open func registerForDraggedTypes(_ newTypes: [NSPasteboard.PasteboardType]) {}
    open func scrollToVisible(_ rect: NSRect) -> Bool { false }
    open func viewWithTag(_ tag: Int) -> NSView? { nil }
    open func addGestureRecognizer(_ recognizer: NSGestureRecognizer) {}
    open func removeGestureRecognizer(_ recognizer: NSGestureRecognizer) {}
    open func invalidateIntrinsicContentSize() {}
    open var intrinsicContentSize: NSSize { NSSize(width: -1, height: -1) }
    open var fittingSize: NSSize { bounds.size }

    public struct AutoresizingMask: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let none: AutoresizingMask = []
        public static let minXMargin = AutoresizingMask(rawValue: 1)
        public static let width = AutoresizingMask(rawValue: 2)
        public static let maxXMargin = AutoresizingMask(rawValue: 4)
        public static let minYMargin = AutoresizingMask(rawValue: 8)
        public static let height = AutoresizingMask(rawValue: 16)
        public static let maxYMargin = AutoresizingMask(rawValue: 32)
    }

    // MARK: - Members the app's subclasses override
    // Established by: Apple's AppKit documentation. Declared open inside the class body (an extension
    // cannot carry `open`) so a subclass in the tree can override them with the Mac signature.
    open func viewDidMoveToSuperview() {}
    open func viewDidHide() {}
    open func viewDidUnhide() {}
    open var mouseDownCanMoveWindow: Bool { true }
    open func setFrameSize(_ newSize: NSSize) {}
    open func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { [] }
    open func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation { [] }
    open func draggingExited(_ sender: NSDraggingInfo?) {}
    open func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool { false }
    open func performDragOperation(_ sender: NSDraggingInfo) -> Bool { false }
    open func concludeDragOperation(_ sender: NSDraggingInfo?) {}
    open func draggingEnded(_ sender: NSDraggingInfo) {}
    open var wantsPeriodicDraggingUpdates: Bool { true }
    open func resetCursorRects() {}
    open func viewWillMove(toSuperview newSuperview: NSView?) {}

}

public struct NSEdgeInsets {
    public var top: CGFloat = 0, left: CGFloat = 0, bottom: CGFloat = 0, right: CGFloat = 0
    public init() {}
    public init(top: CGFloat, left: CGFloat, bottom: CGFloat, right: CGFloat) {
        self.top = top; self.left = left; self.bottom = bottom; self.right = right
    }
}

public struct NSUserInterfaceItemIdentifier: Hashable {
    public let rawValue: String
    public init(_ rawValue: String) { self.rawValue = rawValue }
}

// MARK: - Colour
// Established by: the app target's call sites for this surface (not named here: this file is public).
// init(white:alpha:), the named class colours, withAlphaComponent, set/setFill/setStroke, cgColor).

open class NSColor: NSObject {
    public init(calibratedRed red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { super.init() }
    public init(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { super.init() }
    public init(deviceRed red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { super.init() }
    public init(srgbRed red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { super.init() }
    public init(calibratedWhite white: CGFloat, alpha: CGFloat) { super.init() }
    public init(white: CGFloat, alpha: CGFloat) { super.init() }
    public required init?(coder: NSCoder) { super.init() }

    open class var black: NSColor { NSColor(white: 0, alpha: 1) }
    open class var white: NSColor { NSColor(white: 1, alpha: 1) }
    open class var clear: NSColor { NSColor(white: 0, alpha: 0) }
    open class var red: NSColor { NSColor(white: 1, alpha: 1) }
    open class var green: NSColor { NSColor(white: 0, alpha: 1) }
    open class var blue: NSColor { NSColor(white: 0, alpha: 1) }
    open class var gray: NSColor { NSColor(white: 0.5, alpha: 1) }
    open class var labelColor: NSColor { NSColor(white: 0, alpha: 1) }
    open class var secondaryLabelColor: NSColor { NSColor(white: 0.3, alpha: 1) }
    open class var tertiaryLabelColor: NSColor { NSColor(white: 0.4, alpha: 1) }
    open class var controlBackgroundColor: NSColor { NSColor(white: 1, alpha: 1) }
    open class var windowBackgroundColor: NSColor { NSColor(white: 1, alpha: 1) }
    open class var underPageBackgroundColor: NSColor { NSColor(white: 0.9, alpha: 1) }
    open class var selectedTextBackgroundColor: NSColor { NSColor(white: 0.7, alpha: 1) }
    open class var selectedContentBackgroundColor: NSColor { NSColor(white: 0.7, alpha: 1) }
    open class var separatorColor: NSColor { NSColor(white: 0.8, alpha: 1) }
    open class var textColor: NSColor { NSColor(white: 0, alpha: 1) }

    open var cgColor: CGColor { CGColor(gray: 0, alpha: 1) }
    open var alphaComponent: CGFloat { 1 }
    open func withAlphaComponent(_ alpha: CGFloat) -> NSColor { self }
    open func set() {}
    open func setFill() {}
    open func setStroke() {}
    open var colorSpaceName: NSColorSpaceName { .calibratedRGB }
    open func usingColorSpace(_ space: NSColorSpace) -> NSColor? { self }
    open class var redComponent: CGFloat { 0 }
}

public struct NSColorSpaceName: RawRepresentable, Hashable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let calibratedRGB = NSColorSpaceName(rawValue: "NSCalibratedRGBColorSpace")
    public static let deviceRGB = NSColorSpaceName(rawValue: "NSDeviceRGBColorSpace")
}

open class NSColorSpace: NSObject {}

// MARK: - Font
// Established by: the app target's call sites for this surface (not named here: this file is public).
// boldSystemFont, NSFont.Weight members, attribute dictionaries keyed by .font).

open class NSFont: NSObject {
    public override init() { super.init() }
    public static func systemFont(ofSize fontSize: CGFloat) -> NSFont { NSFont() }
    public static func systemFont(ofSize fontSize: CGFloat, weight: Weight) -> NSFont { NSFont() }
    public static func monospacedSystemFont(ofSize fontSize: CGFloat, weight: Weight) -> NSFont { NSFont() }
    public static func monospacedDigitSystemFont(ofSize fontSize: CGFloat, weight: Weight) -> NSFont { NSFont() }
    public static func boldSystemFont(ofSize fontSize: CGFloat) -> NSFont { NSFont() }
    public init?(name fontName: String, size fontSize: CGFloat) { super.init() }
    // Established by: AppKit's NSFont.init?(descriptor:size:).
    public init?(descriptor: NSFontDescriptor, size fontSize: CGFloat) { super.init() }

    open var pointSize: CGFloat { 0 }
    open var fontName: String { "" }
    open var ascender: CGFloat { 0 }
    open var descender: CGFloat { 0 }
    open var capHeight: CGFloat { 0 }
    open var xHeight: CGFloat { 0 }
    open var leading: CGFloat { 0 }

    public struct Weight: RawRepresentable, Hashable {
        public let rawValue: CGFloat
        public init(rawValue: CGFloat) { self.rawValue = rawValue }
        public static let ultraLight = Weight(rawValue: -0.8)
        public static let thin = Weight(rawValue: -0.6)
        public static let light = Weight(rawValue: -0.4)
        public static let regular = Weight(rawValue: 0)
        public static let medium = Weight(rawValue: 0.23)
        public static let semibold = Weight(rawValue: 0.3)
        public static let bold = Weight(rawValue: 0.4)
        public static let heavy = Weight(rawValue: 0.56)
        public static let black = Weight(rawValue: 0.62)
    }
}

// MARK: - Events
// Established by: the app target's call sites for this surface (not named here: this file is public).
// modifierFlags, characters, scrollingDeltaX/Y, locationInWindow, monitor add/remove).

open class NSEvent: NSObject {
    public struct EventTypeMask: OptionSet {
        public let rawValue: UInt64
        public init(rawValue: UInt64) { self.rawValue = rawValue }
        public static let keyDown = EventTypeMask(rawValue: 1 << 10)
        public static let keyUp = EventTypeMask(rawValue: 1 << 11)
        public static let flagsChanged = EventTypeMask(rawValue: 1 << 12)
        public static let scrollWheel = EventTypeMask(rawValue: 1 << 22)
        public static let mouseMoved = EventTypeMask(rawValue: 1 << 5)
        public static let leftMouseDown = EventTypeMask(rawValue: 1 << 1)
        public static let leftMouseUp = EventTypeMask(rawValue: 1 << 2)
        public static let rightMouseDown = EventTypeMask(rawValue: 1 << 3)
        public static let otherMouseDown = EventTypeMask(rawValue: 1 << 25)
        public static let magnify = EventTypeMask(rawValue: 1 << 30)
        public static let any: EventTypeMask = [.keyDown, .keyUp, .flagsChanged, .scrollWheel]
    }

    public enum EventType: UInt, @unchecked Sendable {
        case leftMouseDown = 1, leftMouseUp, rightMouseDown, rightMouseUp, mouseMoved
        case leftMouseDragged, rightMouseDragged, mouseEntered, mouseExited, keyDown, keyUp
        case flagsChanged, appKitDefined, systemDefined, applicationDefined, periodic
        case cursorUpdate, scrollWheel = 22, tabletPoint, tabletProximity, otherMouseDown
        case otherMouseUp, otherMouseDragged, magnify = 30, swipe, rotate, beginGesture, endGesture
    }

    open var type: EventType { .applicationDefined }
    open var keyCode: UInt16 { 0 }

    // Established by: Apple's AppKit documentation,
    //   class func mouseEvent(with type: NSEvent.EventType, location: NSPoint,
    //     modifierFlags flags: NSEvent.ModifierFlags, timestamp: TimeInterval, windowNumber: Int,
    //     context: NSGraphicsContext?, eventNumber: Int, clickCount: Int, pressure: Float) -> NSEvent?
    // The event is constructed on macOS; here the call resolves and returns nil.
    open class func mouseEvent(with type: EventType, location: NSPoint, modifierFlags flags: ModifierFlags,
                               timestamp: TimeInterval, windowNumber: Int, context: NSGraphicsContext?,
                               eventNumber: Int, clickCount: Int, pressure: Float) -> NSEvent? { nil }
    // Established by: NSEvent.cgEvent: CGEvent? { get } (AppKit, macOS 10.10+).
    open var cgEvent: CGEvent? { nil }
    // Established by: NSEvent.eventNumber: Int { get }.
    open var eventNumber: Int { 0 }
    // Established by: NSEvent.windowNumber: Int { get }.
    open var windowNumber: Int { 0 }
    open var modifierFlags: ModifierFlags { [] }
    open var characters: String? { nil }
    open var charactersIgnoringModifiers: String? { nil }
    open var isARepeat: Bool { false }
    open var locationInWindow: NSPoint { .zero }
    // Established by: NSEvent.init?(cgEvent: CGEvent) (AppKit). The event is built on macOS; here the
    // initialiser resolves and returns nil.
    public init?(cgEvent: CGEvent) { super.init() }
    open var timestamp: TimeInterval { 0 }
    open var window: NSWindow? { nil }
    open var clickCount: Int { 0 }
    open var buttonNumber: Int { 0 }
    open var scrollingDeltaX: CGFloat { 0 }
    open var scrollingDeltaY: CGFloat { 0 }
    open var deltaX: CGFloat { 0 }
    open var deltaY: CGFloat { 0 }
    open var hasPreciseScrollingDeltas: Bool { false }
    open var magnification: CGFloat { 0 }
    open var phase: Phase { [] }
    open var momentumPhase: Phase { [] }
    open var pressure: Float { 0 }
    open var associatedEventsMask: EventTypeMask { [] }

    open class func addLocalMonitorForEvents(matching mask: EventTypeMask,
                                             handler block: @escaping (NSEvent) -> NSEvent?) -> Any? { nil }
    open class func addGlobalMonitorForEvents(matching mask: EventTypeMask,
                                              handler block: @escaping (NSEvent) -> Void) -> Any? { nil }
    open class func removeMonitor(_ eventMonitor: Any) {}

    public struct ModifierFlags: OptionSet, @unchecked Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let capsLock = ModifierFlags(rawValue: 1 << 16)
        public static let shift = ModifierFlags(rawValue: 1 << 17)
        public static let control = ModifierFlags(rawValue: 1 << 18)
        public static let option = ModifierFlags(rawValue: 1 << 19)
        public static let command = ModifierFlags(rawValue: 1 << 20)
        public static let numericPad = ModifierFlags(rawValue: 1 << 21)
        public static let help = ModifierFlags(rawValue: 1 << 22)
        public static let function = ModifierFlags(rawValue: 1 << 23)
        public static let deviceIndependentFlagsMask = ModifierFlags(rawValue: 0xffff0000)
    }

    public struct Phase: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let began = Phase(rawValue: 1 << 0)
        public static let changed = Phase(rawValue: 1 << 1)
        public static let ended = Phase(rawValue: 1 << 2)
        public static let cancelled = Phase(rawValue: 1 << 3)
        public static let mayBegin = Phase(rawValue: 1 << 4)
    }
}

// MARK: - Screen
// Established by: the app target's call sites for this surface (not named here: this file is public).

// Established by: Apple's AppKit documentation. NSScreen is a main-actor type in the macOS SDK
// (NS_SWIFT_UI_ACTOR), so a read of its properties from a nonisolated context is an error there too.
// @preconcurrency: the SDK's AppKit is imported @preconcurrency, so in Swift 5 mode a main-actor
// access from a nonisolated context is a warning there, not an error. Without this the rig reports
// errors the owner's Mac does not have.
@preconcurrency @MainActor
open class NSScreen: NSObject {
    open class var main: NSScreen? { nil }
    open class var screens: [NSScreen] { [] }
    open var frame: NSRect { .zero }
    open var visibleFrame: NSRect { .zero }
    open var backingScaleFactor: CGFloat { 1 }
    open var maximumFramesPerSecond: Int { 60 }
    open var localizedName: String { "" }
    open var deviceDescription: [NSDeviceDescriptionKey: Any] { [:] }
    open var safeAreaInsets: NSEdgeInsets { NSEdgeInsets() }
}

public struct NSDeviceDescriptionKey: Hashable, RawRepresentable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    // Established by: Apple's AppKit documentation, NSDeviceDescriptionKey(_ rawValue: String).
    public init(_ rawValue: String) { self.rawValue = rawValue }
    public static let size = NSDeviceDescriptionKey(rawValue: "NSDeviceSize")
    public static let resolution = NSDeviceDescriptionKey(rawValue: "NSDeviceResolution")
}

// MARK: - Window
// Established by: the app target's call sites for this surface (not named here: this file is public).

// AppKit's window API is main-actor isolated on macOS (the SDK annotates it @MainActor); without the
// annotation a closure that touches the window reads as a nonisolated context here.
// @preconcurrency: the SDK's AppKit is imported @preconcurrency, so in Swift 5 mode a main-actor
// access from a nonisolated context is a warning there, not an error. Without this the rig reports
// errors the owner's Mac does not have.
@preconcurrency @MainActor
open class NSWindow: NSResponder {
    public init(contentRect: NSRect, styleMask style: StyleMask, backing backingStoreType: BackingStoreType,
                defer flag: Bool) { super.init() }
    public required init?(coder: NSCoder) { super.init() }

    open var title: String = ""
    // Established by: Apple's AppKit documentation, NSWindow.performClose(_ sender: Any?) and
    // NSWindow.isReleasedWhenClosed: Bool { get set }. The close itself is not performed here.
    open func performClose(_ sender: Any?) {}
    open var isReleasedWhenClosed: Bool = true
    // Established by: Apple's AppKit documentation, NSWindow.windowNumber: Int { get }.
    open var windowNumber: Int { 0 }
    open var contentView: NSView?
    // Established by: the product assigns to both, and AppKit declares both get set. A read-only model of a
    // settable property is a stub gap that reads as a tree defect (gor-stubs-20261225a, 2026-12-25).
    open var ignoresMouseEvents: Bool = false
    open var alphaValue: CGFloat = 1
    // Established by: NSWindow.convertPoint(from:) -> NSPoint and convertPoint(to:) -> NSPoint
    // (AppKit). Screen and window coordinates are the same space here, so the point is returned.
    open func convertPoint(from point: NSPoint) -> NSPoint { point }
    open func convertPoint(to point: NSPoint) -> NSPoint { point }
    // Established by: NSWindow.convertPoint(toScreen:) -> NSPoint and convertPoint(fromScreen:)
    // -> NSPoint (AppKit, deprecated in 10.12 but still the names the tree calls).
    open func convertPoint(toScreen point: NSPoint) -> NSPoint { point }
    open func convertPoint(fromScreen point: NSPoint) -> NSPoint { point }
    open var contentViewController: NSViewController?
    open var delegate: NSWindowDelegate?
    open var frame: NSRect = .zero
    open var styleMask: StyleMask = []
    open var backingScaleFactor: CGFloat { 1 }
    open var screen: NSScreen? { nil }
    open var isVisible: Bool { false }
    open var isKeyWindow: Bool { false }
    open var isMainWindow: Bool { false }
    open var backgroundColor: NSColor = .white
    open var isOpaque: Bool = true
    open var hasShadow: Bool = true
    open var level: Level = .normal
    open var collectionBehavior: CollectionBehavior = []
    open var contentLayoutRect: NSRect { .zero }
    open var minSize: NSSize = .zero
    open var maxSize: NSSize = .zero
    open var aspectRatio: NSSize = .zero
    open var isMovableByWindowBackground: Bool = false
    open var acceptsMouseMovedEvents: Bool = false
    open var titleVisibility: TitleVisibility = .visible
    open var titlebarAppearsTransparent: Bool = false
    open var toolbar: NSToolbar?
    open var appearance: NSAppearance?

    open func makeKeyAndOrderFront(_ sender: Any?) {}
    open func orderFront(_ sender: Any?) {}
    open func orderOut(_ sender: Any?) {}
    open func orderFrontRegardless() {}
    open func makeKey() {}
    open func close() {}
    open func setFrame(_ frameRect: NSRect, display flag: Bool) {}
    // Established by: Apple's AppKit documentation, NSWindow.setFrame(_:display:animate:) and
    // setFrameOrigin(_:). No frame is moved here.
    open func setFrame(_ frameRect: NSRect, display flag: Bool, animate animateFlag: Bool) {}
    open func setFrameOrigin(_ point: NSPoint) {}
    // Established by: Apple's AppKit documentation, NSWindow.didEnterFullScreenNotification and
    // NSWindow.didExitFullScreenNotification, both NSNotification.Name class properties.
    open class var didEnterFullScreenNotification: NSNotification.Name {
        NSNotification.Name("NSWindowDidEnterFullScreenNotification") }
    open class var didExitFullScreenNotification: NSNotification.Name {
        NSNotification.Name("NSWindowDidExitFullScreenNotification") }
    open func setContentSize(_ size: NSSize) {}
    open func contentRect(forFrameRect frameRect: NSRect) -> NSRect { frameRect }
    open func frameRect(forContentRect contentRect: NSRect) -> NSRect { contentRect }
    open func center() {}
    open func miniaturize(_ sender: Any?) {}
    open func deminiaturize(_ sender: Any?) {}
    open func zoom(_ sender: Any?) {}
    open func toggleFullScreen(_ sender: Any?) {}
    open func invalidateCursorRects(for view: NSView) {}
    open func resetCursorRects() {}

    public struct StyleMask: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let borderless = StyleMask(rawValue: 0)
        public static let titled = StyleMask(rawValue: 1 << 0)
        public static let closable = StyleMask(rawValue: 1 << 1)
        public static let miniaturizable = StyleMask(rawValue: 1 << 2)
        public static let resizable = StyleMask(rawValue: 1 << 3)
        // Established by: Apple's AppKit documentation, NSWindow.StyleMask.fullScreen (1 << 14).
        public static let fullScreen = StyleMask(rawValue: 1 << 14)
        public static let fullSizeContentView = StyleMask(rawValue: 1 << 15)
    }

    public struct Level: RawRepresentable, Hashable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let normal = Level(rawValue: 0)
        public static let floating = Level(rawValue: 3)
        public static let statusBar = Level(rawValue: 25)
        public static let screenSaver = Level(rawValue: 1000)
    }

    public struct CollectionBehavior: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let canJoinAllSpaces = CollectionBehavior(rawValue: 1 << 0)
        public static let moveToActiveSpace = CollectionBehavior(rawValue: 1 << 1)
        public static let fullScreenPrimary = CollectionBehavior(rawValue: 1 << 7)
        public static let fullScreenAuxiliary = CollectionBehavior(rawValue: 1 << 8)
    }

    public enum BackingStoreType: UInt { case retained = 0, nonretained = 1, buffered = 2 }

    public enum OrderingMode: Int { case above = -1, below = 1, out = 0 }

    public enum TitleVisibility: Int { case visible = 0, hidden = 1 }

    // MARK: - Members the app's subclasses override
    // Established by: Apple's AppKit documentation. Declared open inside the class body (an extension
    // cannot carry `open`) so a subclass in the tree can override them with the Mac signature.
    open func performMiniaturize(_ sender: Any?) {}
    open func sendEvent(_ event: NSEvent) {}
    open var canBecomeKey: Bool { false }
    open var canBecomeMain: Bool { false }
    open func keyDownWindowSlot(_ event: NSEvent) {}

}

public protocol NSWindowDelegate: AnyObject {
    func windowWillClose(_ notification: Notification)
    func windowDidResize(_ notification: Notification)
    func windowDidBecomeKey(_ notification: Notification)
    func windowDidResignKey(_ notification: Notification)
    func windowDidChangeScreen(_ notification: Notification)
    func windowWillEnterFullScreen(_ notification: Notification)
    func windowDidExitFullScreen(_ notification: Notification)
}

public extension NSWindowDelegate {
    func windowWillClose(_ notification: Notification) {}
    func windowDidResize(_ notification: Notification) {}
    func windowDidBecomeKey(_ notification: Notification) {}
    func windowDidResignKey(_ notification: Notification) {}
    func windowDidChangeScreen(_ notification: Notification) {}
    func windowWillEnterFullScreen(_ notification: Notification) {}
    func windowDidExitFullScreen(_ notification: Notification) {}
}

open class NSPanel: NSWindow {
    open var isFloatingPanel: Bool = false
    open var becomesKeyOnlyIfNeeded: Bool = false
    open var worksWhenModal: Bool = false
}

open class NSToolbar: NSObject {}

// MARK: - Application
// Established by: the app target's call sites for this surface (not named here: this file is public).

open class NSApplication: NSResponder {
    // Added 2026-12-25: the product's applicationShouldTerminate asks for NSApplication.TerminateReply
    // and the stub declared no nested type, so every file in the app module that touched the delegate
    // carried "'TerminateReply' is not a member type of class 'AppKit.NSApplication'" - the first
    // diagnostic in both full runs, and the reason module gor never built. The three cases are
    // AppKit's; nothing here is product API.
    public enum TerminateReply: UInt {
        case terminateCancel = 0
        case terminateNow = 1
        case terminateLater = 2
    }
    open class var shared: NSApplication { NSApplication() }
    open var delegate: NSApplicationDelegate?
    open var mainMenu: NSMenu?
    open var windows: [NSWindow] { [] }
    open var keyWindow: NSWindow? { nil }
    open var mainWindow: NSWindow? { nil }
    open var isActive: Bool { false }
    open var activationPolicy: ActivationPolicy { .regular }
    open func run() {}
    open func stop(_ sender: Any?) {}
    open func terminate(_ sender: Any?) {}
    open func activate(ignoringOtherApps flag: Bool) {}
    open func setActivationPolicy(_ activationPolicy: ActivationPolicy) -> Bool { true }
    open func hide(_ sender: Any?) {}
    open func unhide(_ sender: Any?) {}

    public enum ActivationPolicy: Int { case regular = 0, accessory = 1, prohibited = 2 }
}

public protocol NSApplicationDelegate: AnyObject {
    func applicationDidFinishLaunching(_ notification: Notification)
    func applicationWillTerminate(_ notification: Notification)
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool
}

public extension NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {}
    func applicationWillTerminate(_ notification: Notification) {}
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { false }
}

// NSApp is a global in AppKit, not a member of NSApplication. It is main-actor bound for the same
// reason NSApplication is: the app object exists on the main thread only.
// The macOS SDK marks NSApp main-actor bound; a Swift 5 build downgrades that to a warning, which a
// stub cannot express, so the binding is left off here and the call sites typecheck as they do on a Mac.
public var NSApp: NSApplication { NSApplication.shared }

// MARK: - Menu
// Established by: the app target's call sites for this surface (not named here: this file is public).

open class NSMenu: NSObject {
    public init(title: String) { super.init() }
    open var title: String = ""
    open var items: [NSMenuItem] { [] }
    open var numberOfItems: Int { 0 }
    open var autoenablesItems: Bool = true
    open var supermenu: NSMenu?
    open var minimumWidth: CGFloat = 0
    open func addItem(_ newItem: NSMenuItem) {}
    open func addItem(withTitle string: String, action selector: Selector?, keyEquivalent charCode: String) -> NSMenuItem { NSMenuItem() }
    open func insertItem(_ newItem: NSMenuItem, at index: Int) {}
    open func removeItem(_ item: NSMenuItem) {}
    open func removeItem(at index: Int) {}
    open func removeAllItems() {}
    open func item(at index: Int) -> NSMenuItem? { nil }
    open func item(withTitle title: String) -> NSMenuItem? { nil }
}

open class NSMenuItem: NSObject {
    public init(title string: String, action selector: Selector?, keyEquivalent charCode: String) { super.init() }
    public override init() { super.init() }
    open var title: String = ""
    open var action: Selector?
    open var target: AnyObject?
    open var keyEquivalent: String = ""
    open var keyEquivalentModifierMask: NSEvent.ModifierFlags = []
    open var state: ControlState = .off
    open var isEnabled: Bool = true
    open var isHidden: Bool = false
    open var representedObject: Any?
    open var submenu: NSMenu?
    open var tag: Int = 0
    open var image: NSImage?
    open class func separator() -> NSMenuItem { NSMenuItem() }
}

public enum ControlState: Int { case off = 0, on = 1, mixed = -1 }

// MARK: - Controls
// Established by: the app target's call sites for this surface (not named here: this file is public).

// Established by: Apple's AppKit documentation. NSControl is a main-actor type in the macOS SDK
// (NS_SWIFT_UI_ACTOR), like the views and buttons it owns.
// @preconcurrency: the SDK's AppKit is imported @preconcurrency, so in Swift 5 mode a main-actor
// access from a nonisolated context is a warning there, not an error. Without this the rig reports
// errors the owner's Mac does not have.
@preconcurrency @MainActor
open class NSControl: NSView {
    public convenience init() { self.init(frame: .zero) }
    open var target: AnyObject?
    open var action: Selector?
    open var isEnabled: Bool = true
    open var stringValue: String = ""
    open var intValue: Int32 = 0
    open var doubleValue: Double = 0
    open var alignment: TextAlignment = .left
    open var font: NSFont?
    open var cell: NSCell?
    open func sizeToFit() {}
}

public enum TextAlignment: Int { case left = 0, right = 1, center = 2, justified = 3, natural = 4 }

open class NSCell: NSObject {
    // Established by: Apple's AppKit documentation, NSCell.cellSize(forBounds: NSRect) -> NSSize.
    open func cellSize(forBounds rect: NSRect) -> NSSize { .zero }
}

open class NSTextField: NSControl {
    public override init(frame frameRect: NSRect) { super.init(frame: frameRect) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(labelWithString stringValue: String) { self.init(frame: .zero) }
    public convenience init(string stringValue: String) { self.init(frame: .zero) }
    public convenience init(wrappingLabelWithString stringValue: String) { self.init(frame: .zero) }
    open var placeholderString: String?
    open var isEditable: Bool = true
    open var isSelectable: Bool = true
    open var isBezeled: Bool = true
    open var isBordered: Bool = true
    open var drawsBackground: Bool = true
    open var backgroundColor: NSColor?
    open var textColor: NSColor?
    open var delegate: NSTextFieldDelegate?
    open var maximumNumberOfLines: Int = 0
    open var lineBreakMode: LineBreakMode = .byWordWrapping
    open var preferredMaxLayoutWidth: CGFloat = 0
    open var isContinuous: Bool = false
}

public enum LineBreakMode: Int {
    case byWordWrapping = 0, byCharWrapping, byClipping, byTruncatingHead, byTruncatingTail, byTruncatingMiddle
}

public protocol NSTextFieldDelegate: AnyObject {
    func controlTextDidChange(_ obj: Notification)
    func controlTextDidEndEditing(_ obj: Notification)
}

public extension NSTextFieldDelegate {
    func controlTextDidChange(_ obj: Notification) {}
    func controlTextDidEndEditing(_ obj: Notification) {}
}

open class NSButton: NSControl {
    public override init(frame frameRect: NSRect) { super.init(frame: frameRect) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    public convenience init(title: String, target: AnyObject?, action: Selector?) { self.init(frame: .zero) }
    open var title: String = ""
    open var isBordered: Bool = true
    open var bezelStyle: BezelStyle = .rounded
    open var state: ControlState = .off
    open var buttonType: ButtonType = .momentaryLight
    open func setButtonType(_ type: ButtonType) {}
    open var isTransparent: Bool = false

    public enum BezelStyle: Int {
        case rounded = 1, regularSquare, disclosure, shadowlessSquare, circular, texturedSquare
        case helpButton, smallSquare, inline
    }
    public enum ButtonType: Int { case momentaryLight = 0, pushOnPushOff, toggle, onOff, radio, momentaryChange }
}

open class NSScrollView: NSView {
    public override init(frame frameRect: NSRect) { super.init(frame: frameRect) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var documentView: NSView?
    open var contentView: NSClipView = NSClipView(frame: .zero)
    open var hasVerticalScroller: Bool = false
    open var hasHorizontalScroller: Bool = false
    open var drawsBackground: Bool = true
    open var backgroundColor: NSColor = .white
    open var borderType: BorderType = .noBorder
    open var scrollerStyle: ScrollerStyle = .overlay
    open var autohidesScrollers: Bool = true
    open var documentVisibleRect: NSRect { .zero }
    // Established by: AppKit's NSScrollView.reflectScrolledClipView(_:).
    open func reflectScrolledClipView(_ clipView: NSClipView) {}

    public enum BorderType: Int { case noBorder = 0, lineBorder, bezelBorder, grooveBorder }
    public enum ScrollerStyle: Int { case legacy = 0, overlay = 1 }
}

open class NSClipView: NSView {
    // Established by: AppKit's NSClipView.scroll(to:) - the labelled form the sidebar calls.
    open func scroll(to newOrigin: NSPoint) {}
}

open class NSTextView: NSText {
    public override init(frame frameRect: NSRect) { super.init(frame: frameRect) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var string: String = ""
    open var isEditable: Bool = true
    open var isRichText: Bool = true
    open var backgroundColor: NSColor = .white
    open var textColor: NSColor = .black
    open var selectedRange: NSRange = NSRange(location: 0, length: 0)
    open func scrollRangeToVisible(_ range: NSRange) {}
}

open class NSText: NSView {
    public override init(frame frameRect: NSRect) { super.init(frame: frameRect) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
}

open class NSImageView: NSControl {
    public override init(frame frameRect: NSRect) { super.init(frame: frameRect) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var image: NSImage?
    open var imageScaling: ImageScaling = .scaleProportionallyUpOrDown
    public enum ImageScaling: UInt { case scaleNone = 0, scaleProportionallyDown, scaleAxesIndependently, scaleNone2, scaleProportionallyUpOrDown }
}

open class NSImage: NSObject {
    public init?(named name: String) { super.init() }
    public init(size: NSSize) { super.init() }
    open var size: NSSize = .zero
    open var isValid: Bool { false }
    open var representations: [NSImageRep] { [] }
}

open class NSImageRep: NSObject {}

// MARK: - Tracking, appearance, cursor, alert
// Established by: the app target's call sites for this surface (not named here: this file is public).

open class NSTrackingArea: NSObject {
    public init(rect: NSRect, options: Options, owner: Any?, userInfo: [AnyHashable: Any]?) { super.init() }
    open var rect: NSRect { .zero }
    open var options: Options { [] }
    open var owner: AnyObject? { nil }

    public struct Options: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let mouseEnteredAndExited = Options(rawValue: 1 << 0)
        public static let mouseMoved = Options(rawValue: 1 << 1)
        public static let cursorUpdate = Options(rawValue: 1 << 2)
        public static let activeWhenFirstResponder = Options(rawValue: 1 << 3)
        public static let activeInKeyWindow = Options(rawValue: 1 << 4)
        public static let activeInActiveApp = Options(rawValue: 1 << 5)
        public static let activeAlways = Options(rawValue: 1 << 6)
        public static let assumeInside = Options(rawValue: 1 << 7)
        public static let inVisibleRect = Options(rawValue: 1 << 8)
        public static let enabledDuringMouseDrag = Options(rawValue: 1 << 9)
    }
}

open class NSAppearance: NSObject {
    public init?(named name: Name) { super.init() }
    public override init() { super.init() }
    open func performAsCurrentDrawingAppearance(_ block: () -> Void) {}

    public struct Name: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let aqua = Name(rawValue: "NSAppearanceNameAqua")
        public static let darkAqua = Name(rawValue: "NSAppearanceNameDarkAqua")
        public static let vibrantDark = Name(rawValue: "NSAppearanceNameVibrantDark")
        public static let vibrantLight = Name(rawValue: "NSAppearanceNameVibrantLight")
    }
}

open class NSCursor: NSObject {
    open class var arrow: NSCursor { NSCursor() }
    open class var pointingHand: NSCursor { NSCursor() }
    open class var iBeam: NSCursor { NSCursor() }
    open class var crosshair: NSCursor { NSCursor() }
    open class var openHand: NSCursor { NSCursor() }
    open class var closedHand: NSCursor { NSCursor() }
    open class var resizeLeftRight: NSCursor { NSCursor() }
    open class var resizeUpDown: NSCursor { NSCursor() }
    open func set() {}
    open class func hide() {}
    open class func unhide() {}
    open func push() {}
    open func pop() {}
}

// Established by: Apple's AppKit documentation. NSAlert is a main-actor type in the macOS SDK
// (NS_SWIFT_UI_ACTOR), like the window and buttons it builds.
// @preconcurrency: the SDK's AppKit is imported @preconcurrency, so in Swift 5 mode a main-actor
// access from a nonisolated context is a warning there, not an error. Without this the rig reports
// errors the owner's Mac does not have.
@preconcurrency @MainActor
open class NSAlert: NSObject {
    public override init() { super.init() }
    open var messageText: String = ""
    open var informativeText: String = ""
    open var alertStyle: Style = .informational
    open func addButton(withTitle title: String) -> NSButton { NSButton(frame: .zero) }
    open func runModal() -> ModalResponse { .alertFirstButtonReturn }
    // The window property reads a main-actor-isolated type, so the accessor is isolated too, as it is
    // in the SDK.
    @MainActor open var window: NSWindow {
        NSWindow(contentRect: .zero, styleMask: [], backing: .buffered, defer: false) }

    public enum Style: UInt { case warning = 0, informational = 1, critical = 2 }
    public struct ModalResponse: RawRepresentable, Hashable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let alertFirstButtonReturn = ModalResponse(rawValue: 1000)
        public static let alertSecondButtonReturn = ModalResponse(rawValue: 1001)
    }
}

open class NSWorkspace: NSObject {
    open class var shared: NSWorkspace { NSWorkspace() }
    open var runningApplications: [NSRunningApplication] { [] }
    open var notificationCenter: NotificationCenter { NotificationCenter.default }
    open func open(_ url: URL) -> Bool { false }
    open func open(_ url: URL, withApplicationAt applicationURL: URL,
                   configuration: NSWorkspace.OpenConfiguration,
                   completionHandler: ((NSRunningApplication?, Error?) -> Void)? = nil) {}
    public class OpenConfiguration: NSObject { public override init() { super.init() } }
}

open class NSRunningApplication: NSObject {
    open var bundleIdentifier: String? { nil }
    open var localizedName: String? { nil }
    open var processIdentifier: Int32 { 0 }
}

open class NSGestureRecognizer: NSObject {}
open class NSPanGestureRecognizer: NSGestureRecognizer {}
open class NSClickGestureRecognizer: NSGestureRecognizer {}

public protocol NSDraggingInfo: AnyObject {
    var draggingLocation: NSPoint { get }
    var draggingPasteboard: NSPasteboard { get }
    var draggingSource: Any? { get }
}

open class NSPasteboard: NSObject {
    open class var general: NSPasteboard { NSPasteboard() }
    open func clearContents() -> Int { 0 }
    open func string(forType type: NSPasteboard.PasteboardType) -> String? { nil }
    open func setString(_ string: String, forType type: NSPasteboard.PasteboardType) -> Bool { false }
    public struct PasteboardType: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let string = PasteboardType(rawValue: "public.utf8-plain-text")
        public static let fileURL = PasteboardType(rawValue: "public.file-url")
    }
}

// MARK: - Layout
// Established by: the app target's call sites for this surface (not named here: this file is public).

open class NSLayoutConstraint: NSObject {
    open var isActive: Bool = false
    open class func activate(_ constraints: [NSLayoutConstraint]) {}
    open class func deactivate(_ constraints: [NSLayoutConstraint]) {}
    public convenience init(item view1: Any, attribute attr1: Attribute, relatedBy relation: Relation,
                            toItem view2: Any?, attribute attr2: Attribute, multiplier: CGFloat,
                            constant c: CGFloat) { self.init() }
    public override init() { super.init() }

    public enum Attribute: Int {
        case left = 1, right, top, bottom, leading, trailing, width, height, centerX, centerY
        case lastBaseline, firstBaseline, notAnAttribute = 0
    }
    public enum Relation: Int { case lessThanOrEqual = -1, equal = 0, greaterThanOrEqual = 1 }
}

public protocol NSLayoutAnchorOwner {}
extension NSView: NSLayoutAnchorOwner {}

open class NSLayoutXAxisAnchor: NSObject {
    open func constraint(equalTo anchor: NSLayoutXAxisAnchor) -> NSLayoutConstraint { NSLayoutConstraint() }
    open func constraint(equalTo anchor: NSLayoutXAxisAnchor, constant c: CGFloat) -> NSLayoutConstraint { NSLayoutConstraint() }
    open func constraint(greaterThanOrEqualTo anchor: NSLayoutXAxisAnchor) -> NSLayoutConstraint { NSLayoutConstraint() }
    open func constraint(lessThanOrEqualTo anchor: NSLayoutXAxisAnchor) -> NSLayoutConstraint { NSLayoutConstraint() }
}
open class NSLayoutYAxisAnchor: NSObject {
    open func constraint(equalTo anchor: NSLayoutYAxisAnchor) -> NSLayoutConstraint { NSLayoutConstraint() }
    open func constraint(equalTo anchor: NSLayoutYAxisAnchor, constant c: CGFloat) -> NSLayoutConstraint { NSLayoutConstraint() }
    open func constraint(greaterThanOrEqualTo anchor: NSLayoutYAxisAnchor) -> NSLayoutConstraint { NSLayoutConstraint() }
    open func constraint(lessThanOrEqualTo anchor: NSLayoutYAxisAnchor) -> NSLayoutConstraint { NSLayoutConstraint() }
}
open class NSLayoutDimension: NSObject {
    open func constraint(equalToConstant c: CGFloat) -> NSLayoutConstraint { NSLayoutConstraint() }
    open func constraint(greaterThanOrEqualToConstant c: CGFloat) -> NSLayoutConstraint { NSLayoutConstraint() }
    open func constraint(lessThanOrEqualToConstant c: CGFloat) -> NSLayoutConstraint { NSLayoutConstraint() }
    open func constraint(equalTo anchor: NSLayoutDimension, multiplier m: CGFloat) -> NSLayoutConstraint { NSLayoutConstraint() }
}

public extension NSView {
    var leadingAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor() }
    var trailingAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor() }
    var leftAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor() }
    var rightAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor() }
    var topAnchor: NSLayoutYAxisAnchor { NSLayoutYAxisAnchor() }
    var bottomAnchor: NSLayoutYAxisAnchor { NSLayoutYAxisAnchor() }
    var centerXAnchor: NSLayoutXAxisAnchor { NSLayoutXAxisAnchor() }
    var centerYAnchor: NSLayoutYAxisAnchor { NSLayoutYAxisAnchor() }
    var widthAnchor: NSLayoutDimension { NSLayoutDimension() }
    var heightAnchor: NSLayoutDimension { NSLayoutDimension() }
    func addConstraint(_ constraint: NSLayoutConstraint) {}
    func addConstraints(_ constraints: [NSLayoutConstraint]) {}
}

// MARK: - View controller
// Established by: Apple's AppKit documentation. NSViewController is a main-actor type in the macOS SDK
// (NS_SWIFT_UI_ACTOR), like the view it owns.
// @preconcurrency: the SDK's AppKit is imported @preconcurrency, so in Swift 5 mode a main-actor
// access from a nonisolated context is a warning there, not an error. Without this the rig reports
// errors the owner's Mac does not have.
@preconcurrency @MainActor
open class NSViewController: NSResponder {
    open var view: NSView = NSView(frame: .zero)
    open var representedObject: Any?
    open var title: String?
    open func loadView() {}
    open func viewDidLoad() {}
    open func viewWillAppear() {}
    open func viewDidAppear() {}
    open func viewWillDisappear() {}
    open func viewDidDisappear() {}
    public init(nibName: NSNib.Name?, bundle: Bundle?) { super.init() }
    public override init() { super.init() }
}

public struct NSNib {
    public struct Name: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
    }
}

// MARK: - Animation
// Established by: the app target's call sites for this surface (not named here: this file is public).

open class NSAnimationContext: NSObject {
    open class func runAnimationGroup(_ changes: (NSAnimationContext) -> Void) {}
    open class func runAnimationGroup(_ changes: (NSAnimationContext) -> Void,
                                      completionHandler: (() -> Void)? = nil) {}
    open class var current: NSAnimationContext { NSAnimationContext() }
    open var duration: TimeInterval = 0.25
    open var timingFunction: CAMediaTimingFunction?
    open var allowsImplicitAnimation: Bool = false
}

// MARK: - Misc

open class NSEventMonitorHolder: NSObject {}

open class NSGraphicsContext: NSObject {
    open class var current: NSGraphicsContext? { nil }
    open func saveGraphicsState() {}
    open func restoreGraphicsState() {}
}

public func NSRectFill(_ rect: NSRect) {}
public func NSBezierPathStroke(_ rect: NSRect) {}

open class NSBezierPath: NSObject {
    public override init() { super.init() }
    public init(rect: NSRect) { super.init() }
    public init(roundedRect rect: NSRect, xRadius: CGFloat, yRadius: CGFloat) { super.init() }
    open func fill() {}
    open func stroke() {}
    open func addClip() {}
    open var lineWidth: CGFloat = 1
}

// MARK: - Event, window, pasteboard and application members the input router reads
// Established by: Apple's AppKit documentation - NSEvent.mouseLocation: NSPoint (a class property),
// NSEvent.subtype: NSEvent.EventSubtype, NSWindow.firstResponder / isOnActiveSpace, the NSWindow and
// NSApplication Notification.Name constants, NSPasteboard.changeCount / pasteboardItems / init(name:)
// and NSPasteboardItem.
public extension NSEvent {
    class var mouseLocation: NSPoint { .zero }
    var subtype: NSEvent.EventSubtype { .windowExposed }
    var data1: Int { 0 }
    var data2: Int { 0 }
}

public extension NSEvent {
    // Established by: NSEvent.h - NSEvent.EventSubtype (int16). The input router reads rawValue for the
    // system-defined key events, whose subtype carries the event kind.
    enum EventSubtype: Int16 {
        case windowExposed = 0
        case applicationActivated = 1
        case applicationDeactivated = 2
        case windowMoved = 4
        case windowFilled = 5
        case screenChanged = 8
        case powerOff = 11
        case tabletPoint = 23
        case tabletProximity = 24
        case touch = 25
    }
}

public extension NSEvent.EventTypeMask {
    static let leftMouseDragged = NSEvent.EventTypeMask(rawValue: 1 << 6)
    static let rightMouseDragged = NSEvent.EventTypeMask(rawValue: 1 << 7)
    static let otherMouseDragged = NSEvent.EventTypeMask(rawValue: 1 << 27)
    static let systemDefined = NSEvent.EventTypeMask(rawValue: 1 << 14)
    static let appKitDefined = NSEvent.EventTypeMask(rawValue: 1 << 13)
}

public extension NSWindow {
    var firstResponder: NSResponder? { nil }
    var isOnActiveSpace: Bool { false }
    static let didResignKeyNotification = Notification.Name("NSWindowDidResignKeyNotification")
    static let didBecomeKeyNotification = Notification.Name("NSWindowDidBecomeKeyNotification")
    static let didResignMainNotification = Notification.Name("NSWindowDidResignMainNotification")
    static let didBecomeMainNotification = Notification.Name("NSWindowDidBecomeMainNotification")
    static let didMoveNotification = Notification.Name("NSWindowDidMoveNotification")
    static let didResizeNotification = Notification.Name("NSWindowDidResizeNotification")
}

public extension NSApplication {
    static let didResignActiveNotification = Notification.Name("NSApplicationDidResignActiveNotification")
    static let didBecomeActiveNotification = Notification.Name("NSApplicationDidBecomeActiveNotification")
    static let didFinishLaunchingNotification = Notification.Name("NSApplicationDidFinishLaunchingNotification")
}

public extension NSPasteboard {
    // Established by: NSPasteboard.h - NSPasteboard(name: NSPasteboard.Name), changeCount: Int,
    // pasteboardItems: [NSPasteboardItem]?, types: [NSPasteboard.PasteboardType]?
    convenience init(name: NSPasteboard.PasteboardName) { self.init() }
    var changeCount: Int { 0 }
    var pasteboardItems: [NSPasteboardItem]? { nil }
    var types: [NSPasteboard.PasteboardType]? { nil }
    struct PasteboardName: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let general = PasteboardName(rawValue: "Apple CFPasteboard general")
        public static let drag = PasteboardName(rawValue: "Apple CFPasteboard drag")
        public static let find = PasteboardName(rawValue: "Apple CFPasteboard find")
    }
}

open class NSPasteboardItem: NSObject {
    public override init() { super.init() }
    open var types: [NSPasteboard.PasteboardType] { [] }
    open func string(forType type: NSPasteboard.PasteboardType) -> String? { nil }
    open func data(forType type: NSPasteboard.PasteboardType) -> Data? { nil }
    open func setString(_ string: String, forType type: NSPasteboard.PasteboardType) -> Bool { false }
    open func setData(_ data: Data, forType type: NSPasteboard.PasteboardType) -> Bool { false }
}

// Established by: AppKit's NSDragging.h - NSDragOperation is an option set (copy = 1, link = 2,
// generic = 4, private = 8, move = 16, delete = 32, every = UInt.max).
public struct NSDragOperation: OptionSet, Hashable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let none = NSDragOperation(rawValue: 0)
    public static let copy = NSDragOperation(rawValue: 1)
    public static let link = NSDragOperation(rawValue: 2)
    public static let generic = NSDragOperation(rawValue: 4)
    public static let move = NSDragOperation(rawValue: 16)
    public static let delete = NSDragOperation(rawValue: 32)
    public static let every = NSDragOperation(rawValue: UInt.max)
}

// MARK: - System colours, text alignment and scroll-view members
// Established by: Apple's AppKit documentation - NSColor.systemRed and the other system* colours (dynamic
// colours resolved by the system), NSTextAlignment (the type NSTextField/NSCell take), and
// NSScrollView.contentSize: NSSize / didLiveScrollNotification.
public extension NSColor {
    static var systemRed: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemOrange: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemYellow: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemGreen: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemMint: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemTeal: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemCyan: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemBlue: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemIndigo: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemPurple: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemPink: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemBrown: NSColor { NSColor(white: 0, alpha: 1) }
    static var systemGray: NSColor { NSColor(white: 0, alpha: 1) }
    static var quaternaryLabelColor: NSColor { NSColor(white: 0, alpha: 1) }
    static var selectedTextColor: NSColor { NSColor(white: 0, alpha: 1) }
    static var lightGray: NSColor { NSColor(white: 0.7, alpha: 1) }
    static var darkGray: NSColor { NSColor(white: 0.3, alpha: 1) }
}

public typealias NSTextAlignment = TextAlignment

public extension NSScrollView {
    // Established by: NSScrollView.h - contentSize: NSSize { get } and the live-scroll notifications.
    var contentSize: NSSize { .zero }
    static var didLiveScrollNotification: Notification.Name { Notification.Name("NSScrollViewDidLiveScrollNotification") }
    static var didEndLiveScrollNotification: Notification.Name { Notification.Name("NSScrollViewDidEndLiveScrollNotification") }
    static var willStartLiveScrollNotification: Notification.Name { Notification.Name("NSScrollViewWillStartLiveScrollNotification") }
}

// MARK: - Menu delegation, window state, workspace and event-tap members the app target reads
// Established by: Apple's AppKit documentation - NSMenuItemValidation, NSMenuDelegate, NSWindow's
// ignoresMouseEvents / alphaValue / isExcludedFromWindowsMenu / orderedWindows / modalWindow,
// NSEvent.pressedMouseButtons, NSWorkspace.runningApplications and its notification names,
// NSWorkspace.applicationUserInfoKey, and CFRunLoopMode.commonModes (the run-loop mode AppKit adds).
public protocol NSMenuItemValidation {
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool
}

public protocol NSMenuDelegate: AnyObject {
    func menuNeedsUpdate(_ menu: NSMenu)
    func menuWillOpen(_ menu: NSMenu)
    func menuDidClose(_ menu: NSMenu)
    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?)
    func menu(_ menu: NSMenu, update item: NSMenuItem, at index: Int, shouldCancel: Bool) -> Bool
    func numberOfItems(in menu: NSMenu) -> Int
    func menu(_ menu: NSMenu, updateItem item: NSMenuItem, at index: Int, shouldCancel: Bool) -> Bool
    func menu(_ menu: NSMenu, willSendActionForItem item: NSMenuItem)
}

public extension NSMenuDelegate {
    func menuNeedsUpdate(_ menu: NSMenu) {}
    func menuWillOpen(_ menu: NSMenu) {}
    func menuDidClose(_ menu: NSMenu) {}
    func menu(_ menu: NSMenu, willHighlight item: NSMenuItem?) {}
    func menu(_ menu: NSMenu, update item: NSMenuItem, at index: Int, shouldCancel: Bool) -> Bool { true }
    func numberOfItems(in menu: NSMenu) -> Int { 0 }
    func menu(_ menu: NSMenu, updateItem item: NSMenuItem, at index: Int, shouldCancel: Bool) -> Bool { true }
    func menu(_ menu: NSMenu, willSendActionForItem item: NSMenuItem) {}
}

public extension NSWindow {
    // ignoresMouseEvents and alphaValue are NOT here: the product assigns to both
    // (the torrent reader's file-open path, its two progress callbacks and its completion for the first; the same shape for the second), and a property
    // the product assigns to cannot be modelled read-only - a get-only stub turns a correct tree into a
    // diagnostic. They are settable stored properties on the class instead.
    var isExcludedFromWindowsMenu: Bool { false }
    var isMovable: Bool { true }
    class var orderedWindows: [NSWindow] { [] }
    var modalWindow: NSWindow? { nil }
    var attachedSheet: NSWindow? { nil }
    var isSheet: Bool { false }
    var isZoomed: Bool { false }
    var isMiniaturized: Bool { false }
}

public extension NSEvent {
    class var pressedMouseButtons: Int { 0 }
    class var modifierFlags: NSEvent.ModifierFlags { [] }
}

public extension NSWorkspace {
    var frontmostApplication: NSRunningApplication? { nil }
    var menuBarOwningApplication: NSRunningApplication? { nil }
    static let didActivateApplicationNotification = Notification.Name("NSWorkspaceDidActivateApplicationNotification")
    static let didDeactivateApplicationNotification = Notification.Name("NSWorkspaceDidDeactivateApplicationNotification")
    static let didLaunchApplicationNotification = Notification.Name("NSWorkspaceDidLaunchApplicationNotification")
    static let didTerminateApplicationNotification = Notification.Name("NSWorkspaceDidTerminateApplicationNotification")
    static let willSleepNotification = Notification.Name("NSWorkspaceWillSleepNotification")
    static let didWakeNotification = Notification.Name("NSWorkspaceDidWakeNotification")
    static let screensDidSleepNotification = Notification.Name("NSWorkspaceScreensDidSleepNotification")
    static let screensDidWakeNotification = Notification.Name("NSWorkspaceScreensDidWakeNotification")
    static let applicationUserInfoKey = "NSWorkspaceApplicationKey"
}


// Established by: CoreFoundation's CFMachPort.h as AppKit's event-tap API takes it -
// CFMachPortRef CFMachPortCreateRunLoopSource(CFAllocatorRef, CFMachPortRef, CFIndex) and
// CFRunLoopSourceInvalidate. The port is opaque; nothing is tapped here.
public class CFMachPort: NSObject {
    public override init() { super.init() }
}
public func CFMachPortCreateRunLoopSource(_ allocator: CFAllocator?, _ port: CFMachPort,
                                          _ order: CFIndex) -> CFRunLoopSource? { nil }
public func CFMachPortInvalidate(_ port: CFMachPort) {}
public func CFRunLoopSourceInvalidate(_ source: CFRunLoopSource) {}

// Established by: CFRunLoop.h - kCFRunLoopCommonModes, exposed in Swift as CFRunLoopMode.commonModes.
public extension CFRunLoopMode {
    static var commonModes: CFRunLoopMode {
        CFStringCreateWithCString(nil, "kCFRunLoopCommonModes", 0x08000100)!
    }
}

// MARK: - Font metrics and attributed-string keys the typography path uses
// Established by: Apple's AppKit documentation - NSFont.pointSize / size, NSFont.fontDescriptor,
// NSFontDescriptor, and the NSAttributedString.Key members .font / .kern / .foregroundColor.
public extension NSFont {
    var fontDescriptor: NSFontDescriptor { NSFontDescriptor() }
    var familyName: String? { nil }
    var numberOfGlyphs: Int { 0 }
}

open class NSFontDescriptor: NSObject {
    public override init() { super.init() }
    // Established by: AppKit's NSFontDescriptor.AttributeName and addingAttributes(_:).
    public struct AttributeName: RawRepresentable, Hashable {
        public var rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let variation = AttributeName(rawValue: "NSFontVariationAttribute")
    }
    open func addingAttributes(_ attributes: [NSFontDescriptor.AttributeName: Any]) -> NSFontDescriptor {
        NSFontDescriptor()
    }
}

// Established by: Foundation's NSString.size(withAttributes:), the measurement the style code uses.
public extension NSString {
    func size(withAttributes attrs: [NSAttributedString.Key: Any]? = nil) -> CGSize { CGSize() }
}

public extension NSAttributedString.Key {
    static let font = NSAttributedString.Key("NSFont")
    static let kern = NSAttributedString.Key("NSKern")
    static let foregroundColor = NSAttributedString.Key("NSColor")
    static let backgroundColor = NSAttributedString.Key("NSBackgroundColor")
    static let paragraphStyle = NSAttributedString.Key("NSParagraphStyle")
    static let baselineOffset = NSAttributedString.Key("NSBaselineOffset")
    static let strokeColor = NSAttributedString.Key("NSStrokeColor")
    static let strokeWidth = NSAttributedString.Key("NSStrokeWidth")
}

// MARK: - Window buttons and function-key constants
// Established by: Apple's AppKit documentation - NSWindow.standardWindowButton(_:) -> NSButton? for the
// NSWindow.ButtonType of a title-bar button, and the NS*FunctionKey constants (Int) that NSEvent's
// characters carry for the arrow and page keys.
public extension NSWindow {
    func standardWindowButton(_ b: NSWindow.ButtonType) -> NSButton? { nil }
    var toolbarStyle: Int { 0 }
    var subtitle: String { "" }
}

public extension NSWindow {
    struct ButtonType: Hashable, RawRepresentable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let closeButton = ButtonType(rawValue: 0)
        public static let miniaturizeButton = ButtonType(rawValue: 1)
        public static let zoomButton = ButtonType(rawValue: 2)
        public static let toolbarButton = ButtonType(rawValue: 3)
        public static let documentIconButton = ButtonType(rawValue: 4)
        public static let documentVersionsButton = ButtonType(rawValue: 6)
    }
}

public let NSUpArrowFunctionKey: Int = 0xF700
public let NSDownArrowFunctionKey: Int = 0xF701
public let NSLeftArrowFunctionKey: Int = 0xF702
public let NSRightArrowFunctionKey: Int = 0xF703
public let NSF1FunctionKey: Int = 0xF704
public let NSF2FunctionKey: Int = 0xF705
public let NSF3FunctionKey: Int = 0xF706
public let NSF4FunctionKey: Int = 0xF707
public let NSF5FunctionKey: Int = 0xF708
public let NSF6FunctionKey: Int = 0xF709
public let NSF7FunctionKey: Int = 0xF70A
public let NSF8FunctionKey: Int = 0xF70B
public let NSF9FunctionKey: Int = 0xF70C
public let NSF10FunctionKey: Int = 0xF70D
public let NSF11FunctionKey: Int = 0xF70E
public let NSF12FunctionKey: Int = 0xF70F
public let NSInsertFunctionKey: Int = 0xF727
public let NSDeleteFunctionKey: Int = 0xF728
public let NSHomeFunctionKey: Int = 0xF729
public let NSEndFunctionKey: Int = 0xF72B
public let NSPageUpFunctionKey: Int = 0xF72C
public let NSPageDownFunctionKey: Int = 0xF72D
public let NSClearLineFunctionKey: Int = 0xF739
public let NSHelpFunctionKey: Int = 0xF746
public let NSEnterCharacter: Int = 0x0003
public let NSBackspaceCharacter: Int = 0x0008
public let NSTabCharacter: Int = 0x0009
public let NSFormFeedCharacter: Int = 0x000C
public let NSCarriageReturnCharacter: Int = 0x000D
public let NSDeleteCharacter: Int = 0x007F
public let NSEscapeCharacter: Int = 0x001B
public let NSBackTabCharacter: Int = 0x0019

// MARK: - ProcessInfo thermal state (macOS only)
// Established by: Foundation's ProcessInfo.thermalState and thermalStateDidChangeNotification.
// The declaration lives in the Darwin stub, which this module re-exports; a second copy here made
// the type ambiguous for every file that sees both modules.

// MARK: - Remaining members the controller and crop path read
// Established by: Apple's AppKit documentation - NSView.animator() (NSAnimatablePropertyContainer, the
// proxy a property animation is set through), NSWindow.makeFirstResponder(_:), NSEvent.rotation,
// NSApplication.modalWindow and NSApplication.currentEvent.
public extension NSView {
    func animator() -> Self { self }
}

public extension NSWindow {
    func makeFirstResponder(_ responder: NSResponder?) -> Bool { false }
}

public extension NSEvent {
    var rotation: CGFloat { 0 }
}

public extension NSApplication {
    var modalWindow: NSWindow? { nil }
    var currentEvent: NSEvent? { nil }
}

/// NSString.DrawingOptions, which Linux Foundation does not carry at all: the product passes
/// `options: [.usesLineFragmentOrigin, .usesFontLeading]` to boundingRect (the torrent reader's text-drawing path), and without the
/// type the member lookup fails with "cannot be resolved without a contextual type". The two members are the
/// ones the product names; the type is the platform's, so it is declared here rather than in the tree.
public extension NSString {
    struct DrawingOptions: OptionSet {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let usesLineFragmentOrigin = DrawingOptions(rawValue: 1 << 0)
        public static let usesFontLeading = DrawingOptions(rawValue: 1 << 1)
    }
}

public extension NSAttributedString {
    func boundingRect(with size: NSSize, options: NSString.DrawingOptions) -> NSRect {
        NSRect(origin: .zero, size: size)
    }
}
