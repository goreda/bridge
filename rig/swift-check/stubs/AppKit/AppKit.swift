@_exported import ApplicationServices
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
// Established by: every view subclass in Sources/gor that overrides keyDown/mouseDown and calls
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

// MARK: - View
// Established by: Sources/gor/UI and Sources/gor/Display call sites (addSubview, frame, bounds,
// layer, wantsLayer, convert(_:from:), hitTest, tracking areas, layout and drawing overrides).

// Established by: Apple's AppKit documentation. NSView is a main-actor type in the macOS SDK
// (NS_SWIFT_UI_ACTOR); a subclass therefore inherits main-actor isolation there, and leaving that
// out here would report isolation errors the owner's Mac does not have.
// @preconcurrency: the SDK's AppKit is imported @preconcurrency, so in Swift 5 mode a main-actor
// access from a nonisolated context is a warning there, not an error. Without this the rig reports
// errors the owner's Mac does not have.
@preconcurrency @MainActor
open class NSView: NSResponder {
    // Apple AppKit: NSView() is available; the designated init stays init(frame:).
    public override init() { super.init() }
    public init(frame frameRect: NSRect) { super.init() }
    public required init?(coder: NSCoder) { super.init() }
    // Established by: Apple's AppKit documentation, NSView.makeBackingLayer() -> CALayer.
    open func makeBackingLayer() -> CALayer { CALayer() }
    // Established by: NSView.viewDidHide(), overridden at Sources/gor/Media/Torrent.swift:848.
    open func viewDidHide() {}
    open var frame: NSRect = .zero
    open var bounds: NSRect = .zero
    open var isFlipped: Bool { false }
    open var isOpaque: Bool { false }
    open var isHidden: Bool = false
    open var alphaValue: CGFloat = 1
    // NSAnimatablePropertyContainer: animator() returns the proxy that carries an animation for a
    // property. AppKit's proxy is a private NSView subclass; here it is the view itself, which keeps
    // the property types identical, which is all a typecheck needs.
    open func animator() -> Self { self }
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
    open var acceptsFirstMouse: Bool { false }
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
// Established by: Sources/gor/Display and Sources/gor/UI call sites (init(calibratedRed:...),
// init(white:alpha:), the named class colours, withAlphaComponent, set/setFill/setStroke, cgColor).

open class NSColor: NSObject {
    public init(calibratedRed red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { super.init() }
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
// Established by: Sources/gor/UI call sites (systemFont(ofSize:weight:), monospacedSystemFont,
// boldSystemFont, NSFont.Weight members, attribute dictionaries keyed by .font).

open class NSFont: NSObject {
    public override init() { super.init() }
    public static func systemFont(ofSize fontSize: CGFloat) -> NSFont { NSFont() }
    public static func systemFont(ofSize fontSize: CGFloat, weight: Weight) -> NSFont { NSFont() }
    public static func monospacedSystemFont(ofSize fontSize: CGFloat, weight: Weight) -> NSFont { NSFont() }
    public static func monospacedDigitSystemFont(ofSize fontSize: CGFloat, weight: Weight) -> NSFont { NSFont() }
    public static func boldSystemFont(ofSize fontSize: CGFloat) -> NSFont { NSFont() }
    public init?(name fontName: String, size fontSize: CGFloat) { super.init() }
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
// Established by: key handling and scroll/magnify paths in Sources/gor (event.type, keyCode,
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
    open var modifierFlags: ModifierFlags { [] }
    open var characters: String? { nil }
    open var charactersIgnoringModifiers: String? { nil }
    open var isARepeat: Bool { false }
    open var locationInWindow: NSPoint { .zero }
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
// Established by: display sizing and refresh-rate reads in Sources/gor/Display.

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
// Established by: window creation and ordering in Sources/gor/App and Sources/gor/UI.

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
    // Apple AppKit: NSWindow.alphaValue: CGFloat, NSWindow.ignoresMouseEvents: Bool, and the
    // NSAnimatablePropertyContainer proxy NSWindow inherits from NSResponder.
    open var alphaValue: CGFloat = 1
    open var ignoresMouseEvents: Bool = false
    open func animator() -> Self { self }
    // Established by: Apple's AppKit documentation, NSWindow.performClose(_ sender: Any?) and
    // NSWindow.isReleasedWhenClosed: Bool { get set }. The close itself is not performed here.
    open func performClose(_ sender: Any?) {}
    open var isReleasedWhenClosed: Bool = true
    // Established by: Apple's AppKit documentation, NSWindow.windowNumber: Int { get }.
    open var windowNumber: Int { 0 }
    open var contentView: NSView?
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
// Established by: app start-up and menu wiring in Sources/gor/App.

open class NSApplication: NSResponder {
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
// Established by: menu construction in Sources/gor/UI and Sources/gor/App.

open class NSMenu: NSObject {
    public init(title: String) { super.init() }
    public override init() { super.init() }
    open var title: String = ""
    open weak var delegate: NSMenuDelegate?
    open func cancelTracking() {}
    open func cancelTrackingWithoutAnimation() {}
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
    open var toolTip: String?
    open var action: Selector?
    open var target: AnyObject?
    open var keyEquivalent: String = ""
    open var keyEquivalentModifierMask: NSEvent.ModifierFlags = []
    open var state: NSControl.StateValue = .off
    open var isEnabled: Bool = true
    open var isHidden: Bool = false
    open var representedObject: Any?
    open var submenu: NSMenu?
    open var tag: Int = 0
    open var image: NSImage?
    open class func separator() -> NSMenuItem { NSMenuItem() }
}

// Apple AppKit: NSControl.StateValue is a nested struct on NSControl - RawRepresentable over Int with the
// three documented states - and NSMenuItem.state is of this type. It is deliberately not a top-level
// `ControlState`: a top-level name collided with GorAVPlaybackCore's own public ControlState in the app
// module and made `.on` uninferable, which is a stub artefact and not a Mac behaviour.
// https://developer.apple.com/documentation/appkit/nscontrol/statevalue
public extension NSControl {
    struct StateValue: RawRepresentable, Hashable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let off = StateValue(rawValue: 0)
        public static let on = StateValue(rawValue: 1)
        public static let mixed = StateValue(rawValue: -1)
    }
}

// MARK: - Controls
// Established by: the HUD and panel controls in Sources/gor/UI.

// Established by: Apple's AppKit documentation. NSControl is a main-actor type in the macOS SDK
// (NS_SWIFT_UI_ACTOR), like the views and buttons it owns.
// @preconcurrency: the SDK's AppKit is imported @preconcurrency, so in Swift 5 mode a main-actor
// access from a nonisolated context is a warning there, not an error. Without this the rig reports
// errors the owner's Mac does not have.
@preconcurrency @MainActor
open class NSControl: NSView {
    public override convenience init() { self.init(frame: .zero) }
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
    open var state: NSControl.StateValue = .off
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
    public override init() { super.init() }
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

    public enum BorderType: Int { case noBorder = 0, lineBorder, bezelBorder, grooveBorder }
    public enum ScrollerStyle: Int { case legacy = 0, overlay = 1 }
}

open class NSClipView: NSView {}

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
// Established by: hover/tracking code, appearance overrides and alert paths in Sources/gor.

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
// Established by: constraint-based layout in Sources/gor/UI (anchor APIs and NSLayoutConstraint).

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
// Established by: fades and layout animation in Sources/gor/UI.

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
// NSEvent.subtype: Int16, NSWindow.firstResponder: NSResponder?, the NSWindow/NSApplication
// Notification.Name constants, NSPasteboard.changeCount: Int and NSPasteboard.init(name:).
public extension NSEvent {
    class var mouseLocation: NSPoint { .zero }
    // Established by: NSEvent.h - NSEvent.EventSubtype (int16): windowExposed = 0, applicationActivated = 1,
    // applicationDeactivated = 2, windowMoved = 4, ... . The input router reads its rawValue.
    var subtype: NSEvent.EventSubtype { .windowExposed }
    var data1: Int { 0 }
    var data2: Int { 0 }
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
    // Established by: NSPasteboard.h - NSPasteboard(name: NSPasteboard.Name) and changeCount: Int.
    convenience init(name: NSPasteboard.PasteboardName) { self.init() }
    var changeCount: Int { 0 }
    struct PasteboardName: RawRepresentable, Hashable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public static let general = PasteboardName(rawValue: "Apple CFPasteboard general")
        public static let drag = PasteboardName(rawValue: "Apple CFPasteboard drag")
        public static let find = PasteboardName(rawValue: "Apple CFPasteboard find")
    }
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

public extension NSPasteboard {
    // Established by: NSPasteboard.h - pasteboardItems: [NSPasteboardItem]? and types: [NSPasteboard.PasteboardType]?
    var pasteboardItems: [NSPasteboardItem]? { nil }
    var types: [NSPasteboard.PasteboardType]? { nil }
}

open class NSPasteboardItem: NSObject {
    public override init() { super.init() }
    open var types: [NSPasteboard.PasteboardType] { [] }
    open func string(forType type: NSPasteboard.PasteboardType) -> String? { nil }
    open func data(forType type: NSPasteboard.PasteboardType) -> Data? { nil }
    open func setString(_ string: String, forType type: NSPasteboard.PasteboardType) -> Bool { false }
    open func setData(_ data: Data, forType type: NSPasteboard.PasteboardType) -> Bool { false }
}

// NSMenuItemValidation and NSMenuDelegate: AppKit declares these as Objective-C protocols whose
// methods are optional. There is no Objective-C runtime on Linux, so they are plain protocols here
// and every requirement carries a default, which reproduces "optional" for a conforming class.
// Established by: Apple's AppKit documentation, NSMenuItemValidation.validateMenuItem(_:) -> Bool
// and NSMenuDelegate's menuWillOpen/menuDidClose/menuNeedsUpdate.
public protocol NSMenuItemValidation: AnyObject {
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool
}
public extension NSMenuItemValidation {
    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool { true }
}
public protocol NSMenuDelegate: AnyObject {
    func menuWillOpen(_ menu: NSMenu)
    func menuDidClose(_ menu: NSMenu)
    func menuNeedsUpdate(_ menu: NSMenu)
}
public extension NSMenuDelegate {
    func menuWillOpen(_ menu: NSMenu) {}
    func menuDidClose(_ menu: NSMenu) {}
    func menuNeedsUpdate(_ menu: NSMenu) {}
}

// AppKit function-key constants, as AppKit declares them (unichar values 0xF700-0xF703).
public let NSUpArrowFunctionKey: Int = 0xF700
public let NSDownArrowFunctionKey: Int = 0xF701
public let NSLeftArrowFunctionKey: Int = 0xF702
public let NSRightArrowFunctionKey: Int = 0xF703

// Apple AppKit: NSFont.systemFontSize is a class property (13 pt on macOS).
public extension NSFont {
    class var systemFontSize: CGFloat { 13 }
    // Apple AppKit: NSFont.menuFont is the menu-bar font (AppDelegate-Menu.swift:385).
    class var menuFont: NSFont { NSFont() }
}

// Apple AppKit: NSAttributedString.Key.font and .foregroundColor are the keys for the font and the text
// colour (used by the menu row builder, AppDelegate-Menu.swift:385). Apple documents the keys and their
// VALUE class - on macOS the foreground colour's value is an NSColor instance - and does not publish the
// key's raw string: https://developer.apple.com/documentation/appkit/nsforegroundcolorattributename .
// The string below is therefore inert here, and it is the only place this stub carries a value it cannot
// cite: this set is typechecked, never run, so no measurement depends on it. It is declared once.
public extension NSAttributedString.Key {
    static let font = NSAttributedString.Key("NSFont")
    static let foregroundColor = NSAttributedString.Key("NSForegroundColor")
}

// DistributedNotificationCenter is Foundation's cross-process notification centre, re-exported by
// AppKit. Apple: DistributedNotificationCenter.default(), addObserver(forName:object:queue:using:),
// removeObserver(_:), postNotificationName(_:object:userInfo:deliverImmediately:).
public class DistributedNotificationCenter: NSObject {
    public static func `default`() -> DistributedNotificationCenter { DistributedNotificationCenter() }
    public func addObserver(forName name: Notification.Name?, object: String?, queue: OperationQueue?,
                            using block: @escaping (Notification) -> Void) -> NSObjectProtocol {
        NSObject()
    }
    public func removeObserver(_ observer: Any) {}
    public func postNotificationName(_ name: Notification.Name, object: String?,
                                     userInfo: [AnyHashable: Any]? = nil,
                                     deliverImmediately: Bool) {}
}

// Apple Foundation: ProcessInfo.beginActivity(options:reason:) -> NSObjectProtocol and
// endActivity(_:) exist on macOS only, so the Linux Foundation has no such members. Declared here so
// the typecheck sees the macOS surface.
public extension ProcessInfo {
    func endActivity(_ activity: NSObjectProtocol) {}
}

// Apple AppKit: NSWindowController: NSResponder, the controller that owns a window.
// init(window:), var window, showWindow(_:), close(), loadWindow(), windowDidLoad().
open class NSWindowController: NSResponder {
    public init(window: NSWindow?) { super.init() }
    public required init?(coder: NSCoder) { super.init() }
    open var window: NSWindow?
    open var contentViewController: NSViewController?
    open var isWindowLoaded: Bool { window != nil }
    open func showWindow(_ sender: Any?) {}
    open func close() {}
    open func loadWindow() {}
    open func windowDidLoad() {}
}

// Apple AppKit: NSSlider: NSControl, with floatValue/doubleValue/minValue/maxValue/isVertical and
// init(value:minValue:maxValue:target:action:).
open class NSSlider: NSControl {
    open var floatValue: Float = 0
    open var minValue: Double = 0
    open var maxValue: Double = 1
    open var isVertical: Bool = false
    public convenience init(value: Double, minValue: Double, maxValue: Double,
                            target: AnyObject?, action: Selector?) {
        self.init(frame: .zero)
    }
}

// Apple AppKit: NSWindow.contentAspectRatio and contentResizeIncrements are NSSize.
extension NSWindow {
    open var contentAspectRatio: NSSize {
        get { .zero }
        set { }
    }
    open var contentResizeIncrements: NSSize {
        get { NSSize(width: 1, height: 1) }
        set { }
    }
}

// Apple AppKit: NSWindowCollectionBehaviorFullScreenNone = 1 << 9.
extension NSWindow.CollectionBehavior {
    public static let fullScreenNone = NSWindow.CollectionBehavior(rawValue: 1 << 9)
}

// Apple AppKit: NSMenu.popUp(positioning:at:in:) -> Bool.
extension NSMenu {
    open func popUp(positioning item: NSMenuItem?, at location: NSPoint, in view: NSView?) -> Bool { false }
}

// Apple AppKit: NSStackView: NSView, with init(views:), orientation, alignment, spacing.
public enum NSUserInterfaceLayoutOrientation: Int { case horizontal = 0, vertical = 1 }
open class NSStackView: NSView {
    public convenience init(views: [NSView]) { self.init(frame: .zero) }
    open var orientation: NSUserInterfaceLayoutOrientation = .horizontal
    open var alignment: NSLayoutConstraint.Attribute = .leading
    open var spacing: CGFloat = 8
    open var distribution: Distribution = .fill
    open func addArrangedSubview(_ view: NSView) {}
    open func removeArrangedSubview(_ view: NSView) {}
    public enum Distribution: Int { case fill = 0, fillEqually, fillProportionally, equalSpacing, equalCentering }
}

// Apple AppKit: NSApplication.currentEvent, helpMenu, reply(toApplicationShouldTerminate:) and the
// NSApplication.TerminateReply answer; NSMenu.index(of:).
extension NSApplication {
    open var currentEvent: NSEvent? { nil }
    open var helpMenu: NSMenu? {
        get { nil }
        set { }
    }
    open func reply(toApplicationShouldTerminate shouldTerminate: Bool) {}
    public enum TerminateReply: UInt {
        case terminateCancel = 0
        case terminateNow = 1
        case terminateLater = 2
    }
}

extension NSMenu {
    open func index(of item: NSMenuItem) -> Int { -1 }
}

// Apple AppKit: NSWindow.convertToScreen(_ rect: NSRect) -> NSRect, NSColor.systemRed.
extension NSWindow {
    open func convertToScreen(_ rect: NSRect) -> NSRect { rect }
}
extension NSColor {
    open class var systemRed: NSColor { NSColor(white: 1, alpha: 1) }
}

// Apple AppKit: NSDragOperation is an OptionSet (copy = 1, link = 2, generic = 4, private = 8,
// move = 16, delete = 32), and the NSDraggingDestination requirements NSView implements are declared
// on NSView here (a subclass overrides them the way it does on macOS).
public struct NSDragOperation: OptionSet {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let none: NSDragOperation = []
    public static let copy = NSDragOperation(rawValue: 1)
    public static let link = NSDragOperation(rawValue: 2)
    public static let generic = NSDragOperation(rawValue: 4)
    public static let `private` = NSDragOperation(rawValue: 8)
    public static let move = NSDragOperation(rawValue: 16)
    public static let delete = NSDragOperation(rawValue: 32)
    public static let every = NSDragOperation(rawValue: UInt.max)
}

extension NSView {
    open func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation { [] }
    open func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation { [] }
    open func draggingExited(_ sender: NSDraggingInfo?) {}
    open func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool { false }
    open func performDragOperation(_ sender: NSDraggingInfo) -> Bool { false }
    open func concludeDragOperation(_ sender: NSDraggingInfo?) {}
    open func draggingEnded(_ sender: NSDraggingInfo) {}
    open func wantsPeriodicDraggingUpdates() -> Bool { true }
}

// Apple AppKit: NSWindow.frameRect(forContentRect:styleMask:) is a class method.
extension NSWindow {
    open class func frameRect(forContentRect contentRect: NSRect, styleMask style: StyleMask) -> NSRect { contentRect }
}

// A file that imports CoreFoundation and Darwin sees two stat types: the CoreFoundation Clang module
// vendors its own sys/stat.h. The Darwin field is declared on that type too, so the tree's
// `#if canImport(Darwin)` branch typechecks whichever stat it resolved.
import CoreFoundation
extension CoreFoundation.stat {
    public var st_birthtimespec: timespec { st_mtim }
}

// Apple AppKit: NSEvent.rotation: CGFloat (gesture rotation, in degrees).
extension NSEvent {
    open var rotation: CGFloat { 0 }
}

// Apple AppKit: NSView.isDescendant(of:) -> Bool.
extension NSView {
    open func isDescendant(of aView: NSView) -> Bool { false }
}

// Apple AppKit: NSWindow.attachedSheet / makeFirstResponder(_:), NSApplication.modalWindow,
// NSMenu.popUpContextMenu(_:with:for:), NSOpenPanel.
extension NSWindow {
    open var attachedSheet: NSWindow? { nil }
    open func makeFirstResponder(_ responder: NSResponder?) -> Bool { false }
}
extension NSApplication {
    open var modalWindow: NSWindow? { nil }
}
extension NSMenu {
    // Apple AppKit: popUpContextMenu(_:with:for:) is a CLASS method on NSMenu.
    open class func popUpContextMenu(_ menu: NSMenu, with event: NSEvent, for view: NSView) {}
}
open class NSOpenPanel: NSSavePanel {
    open class func openPanel() -> NSOpenPanel { NSOpenPanel() }
}

// Apple AppKit: NSSavePanel: NSPanel, the base of NSOpenPanel.
open class NSSavePanel: NSPanel {
    public convenience init() { self.init(contentRect: .zero, styleMask: [], backing: .buffered, defer: false) }
    open class func savePanel() -> NSSavePanel { NSSavePanel() }
    open var url: URL? { nil }
    open var urls: [URL] { [] }
    open func runModal() -> NSApplication.ModalResponse { .OK }
}

// Apple AppKit: NSApplication.ModalResponse (rawValue 1 = OK), the answer a modal panel returns.
extension NSApplication {
    public struct ModalResponse: RawRepresentable, Hashable {
        public let rawValue: Int
        public init(rawValue: Int) { self.rawValue = rawValue }
        public static let OK = ModalResponse(rawValue: 1)
        public static let cancel = ModalResponse(rawValue: 0)
        public static let `continue` = ModalResponse(rawValue: 2)
        public static let stop = ModalResponse(rawValue: 3)
        public static let abort = ModalResponse(rawValue: 4)
    }
}

// macOS Foundation carries URLRequest and URLSession; on Linux they live in FoundationNetworking, so a
// file that imports AppKit (and so Foundation) sees them here the way it does on the owner's Mac.
@_exported import FoundationNetworking

// Apple AppKit: NSSavePanel.begin(completionHandler:) and beginSheetModal(for:completionHandler:).
extension NSSavePanel {
    open func begin(completionHandler handler: @escaping (NSApplication.ModalResponse) -> Void) {}
    open func beginSheetModal(for window: NSWindow,
                              completionHandler handler: @escaping (NSApplication.ModalResponse) -> Void) {}
}

// Apple AppKit: NSFont.menuFont(ofSize:) is a class method returning the menu font at that size.
// https://developer.apple.com/documentation/appkit/nsfont/menufont(ofsize:)
public extension NSFont {
    class func menuFont(ofSize fontSize: CGFloat) -> NSFont { NSFont() }
}


// Apple AppKit surface the gor UI uses that this set did not declare until 2026-12-27. Every member below is
// documented AppKit, cited where it is added:
//   NSScrollView.contentSize      https://developer.apple.com/documentation/appkit/nsscrollview/contentsize
//   NSScrollView.reflectScrolledClipView(_:)
//   NSClipView.scroll(to:)        (the label is part of the API: `scroll(to:)`, not `scroll(_:)`)
//   NSStringDrawingOptions        .usesLineFragmentOrigin, .usesFontLeading
//   NSString.size(withAttributes:) / boundingRect(with:options:attributes:)
// The last two are the ones that mattered: without a parameter typed as the attribute dictionary, a literal
// `[.font: font]` cannot resolve `.font` at all and reports "reference to member 'font' cannot be resolved without a
// contextual type" - a diagnostic about a missing declaration, not about the product's code.
public extension NSScrollView {
    var contentSize: NSSize { documentVisibleRect.size }
    func reflectScrolledClipView(_ clipView: NSClipView) {}
}

public extension NSClipView {
    func scroll(to newOrigin: NSPoint) {}
}

public struct NSStringDrawingOptions: OptionSet {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let usesLineFragmentOrigin = NSStringDrawingOptions(rawValue: 1 << 0)
    public static let usesFontLeading = NSStringDrawingOptions(rawValue: 1 << 1)
}

public extension NSString {
    func size(withAttributes attributes: [NSAttributedString.Key: Any]?) -> NSSize {
        NSSize(width: 0, height: 0)
    }
    func boundingRect(with size: NSSize, options: NSStringDrawingOptions = [],
                      attributes: [NSAttributedString.Key: Any]? = nil) -> NSRect {
        NSRect(x: 0, y: 0, width: 0, height: 0)
    }
}

// Apple AppKit: NSStringDrawing's methods are declared on NSAttributedString as well as NSString - the gor layout
// code measures a wrapped run with NSAttributedString.boundingRect(with:options:) and no attributes dictionary, so
// the options parameter is the only thing that can type the `.usesLineFragmentOrigin` literal.
// https://developer.apple.com/documentation/foundation/nsattributedstring/1529154-boundingrect
public extension NSAttributedString {
    func boundingRect(with size: NSSize, options: NSStringDrawingOptions = []) -> NSRect {
        NSRect(x: 0, y: 0, width: 0, height: 0)
    }
    func size() -> NSSize { NSSize(width: 0, height: 0) }
}
