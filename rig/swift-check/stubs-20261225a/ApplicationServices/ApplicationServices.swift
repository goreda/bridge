// ApplicationServices: the Accessibility (AX) surface the overlay window controller uses to follow and
// drive another process's window (App/AppDelegate.swift, App/AppDelegate-Menu.swift, App/MenuActions.swift).
//
// SOURCE OF EVERY SIGNATURE: ApplicationServices/HIServices.h - the AXUIElement, AXValue and AXObserver
// C API, with its declared parameter order and types. The tree's call sites are the check. Bodies are
// empty or return a zero/false value: nothing is queried from the window server here.
//
// This proves signatures and types, not what the accessibility API reports.

@_exported import Foundation
@_exported import CoreFoundation
@_exported import CoreGraphics

// MARK: - Opaque objects
// Established by: HIServices.h - AXUIElementRef, AXValueRef, AXObserverRef are Core Foundation objects.
open class AXUIElement: NSObject {
    public override init() { super.init() }
}

open class AXValue: NSObject {
    public override init() { super.init() }
}

open class AXObserver: NSObject {
    public override init() { super.init() }
}

// Established by: HIServices.h - AXError (int32): kAXErrorSuccess = 0, kAXErrorFailure, ... The tree
// compares the result with `.success`.
public enum AXError: Int32 {
    case success = 0
    case failure = -25200
    case illegalArgument = -25201
    case invalidUIElement = -25202
    case invalidUIElementObserver = -25203
    case cannotComplete = -25204
    case attributeUnsupported = -25205
    case actionUnsupported = -25206
    case notificationUnsupported = -25207
    case notImplemented = -25208
    case notificationAlreadyRegistered = -25209
    case notificationNotRegistered = -25210
    case apiDisabled = -25211
    case noValue = -25212
    case parameterizedAttributeUnsupported = -25213
    case notEnoughPrecision = -25214
}

// Established by: HIServices.h - AXValueType: kAXValueCGPointType = 1, kAXValueCGSizeType = 2, ...
public enum AXValueType: UInt32 {
    case illegal = 0
    case cgPoint = 1
    case cgSize = 2
    case cgRect = 3
    case cfRange = 4
    case axError = 5
}

// Established by: HIServices.h - AXCopyMultipleAttributeOptions, an option set.
public struct AXCopyMultipleAttributeOptions: OptionSet {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let stopOnError = AXCopyMultipleAttributeOptions(rawValue: 1 << 0)
}

// Established by: HIServices.h - AXObserverCallback is
//   void (*)(AXObserverRef observer, AXUIElementRef element, CFStringRef notification, void *refcon);
public typealias AXObserverCallback = (AXObserver, AXUIElement, CFString, UnsafeMutableRawPointer?) -> Void

// MARK: - Elements
// Established by: HIServices.h
public func AXUIElementCreateApplication(_ pid: pid_t) -> AXUIElement { AXUIElement() }
public func AXUIElementCreateSystemWide() -> AXUIElement { AXUIElement() }
public func AXUIElementCopyAttributeValue(_ element: AXUIElement, _ attribute: CFString,
                                          _ value: UnsafeMutablePointer<CFTypeRef?>) -> AXError { .failure }
public func AXUIElementSetAttributeValue(_ element: AXUIElement, _ attribute: CFString,
                                         _ value: CFTypeRef) -> AXError { .failure }
public func AXUIElementCopyAttributeValues(_ element: AXUIElement, _ attribute: CFString,
                                           _ index: CFIndex, _ maxValues: CFIndex,
                                           _ values: UnsafeMutablePointer<CFArray?>) -> AXError { .failure }
public func AXUIElementCopyMultipleAttributeValues(_ element: AXUIElement, _ attributes: CFArray,
                                                   _ options: AXCopyMultipleAttributeOptions,
                                                   _ values: UnsafeMutablePointer<CFArray?>) -> AXError { .failure }
public func AXUIElementPerformAction(_ element: AXUIElement, _ action: CFString) -> AXError { .failure }
public func AXUIElementSetMessagingTimeout(_ element: AXUIElement, _ timeoutInSeconds: Float) -> AXError { .failure }
public func AXUIElementGetPid(_ element: AXUIElement, _ pid: UnsafeMutablePointer<pid_t>) -> AXError { .failure }

// MARK: - Values
// Established by: HIServices.h
public func AXValueCreate(_ theType: AXValueType, _ valuePtr: UnsafeRawPointer) -> AXValue? { nil }
public func AXValueGetValue(_ value: AXValue, _ theType: AXValueType, _ valuePtr: UnsafeMutableRawPointer) -> Bool { false }
public func AXValueGetTypeID() -> CFTypeID { 0 }
public func AXValueGetType(_ value: AXValue) -> AXValueType { .illegal }

// MARK: - Observers
// Established by: HIServices.h
public func AXObserverCreate(_ application: pid_t, _ callback: @escaping AXObserverCallback,
                             _ outObserver: UnsafeMutablePointer<AXObserver?>) -> AXError { .failure }
public func AXObserverAddNotification(_ observer: AXObserver, _ element: AXUIElement,
                                      _ notification: CFString,
                                      _ refcon: UnsafeMutableRawPointer?) -> AXError { .failure }
public func AXObserverRemoveNotification(_ observer: AXObserver, _ element: AXUIElement,
                                         _ notification: CFString) -> AXError { .failure }
public func AXObserverGetRunLoopSource(_ observer: AXObserver) -> CFRunLoopSource { fatalError("shim: not compiled on Linux") }

// MARK: - Trust
// Established by: HIServices.h - Boolean AXIsProcessTrusted(void) and
// Boolean AXIsProcessTrustedWithOptions(CFDictionaryRef options).
public func AXIsProcessTrusted() -> Bool { false }
public func AXIsProcessTrustedWithOptions(_ options: CFDictionary?) -> Bool { false }
public let kAXTrustedCheckOptionPrompt: CFString = CFStringCreateWithCString(nil, "kAXTrustedCheckOptionPrompt", 0x08000100)!

// MARK: - Attributes, actions and notifications
// Established by: HIServices.h - CFString constants.
public let kAXMinimizedAttribute: CFString = CFStringCreateWithCString(nil, "AXMinimized", 0x08000100)!
public let kAXPositionAttribute: CFString = CFStringCreateWithCString(nil, "AXPosition", 0x08000100)!
public let kAXSizeAttribute: CFString = CFStringCreateWithCString(nil, "AXSize", 0x08000100)!
public let kAXWindowsAttribute: CFString = CFStringCreateWithCString(nil, "AXWindows", 0x08000100)!
public let kAXFrontmostAttribute: CFString = CFStringCreateWithCString(nil, "AXFrontmost", 0x08000100)!
public let kAXFocusedWindowAttribute: CFString = CFStringCreateWithCString(nil, "AXFocusedWindow", 0x08000100)!
public let kAXTitleAttribute: CFString = CFStringCreateWithCString(nil, "AXTitle", 0x08000100)!
public let kAXRoleAttribute: CFString = CFStringCreateWithCString(nil, "AXRole", 0x08000100)!
public let kAXRaiseAction: CFString = CFStringCreateWithCString(nil, "AXRaise", 0x08000100)!
public let kAXWindowMiniaturizedNotification: CFString = CFStringCreateWithCString(nil, "AXWindowMiniaturized", 0x08000100)!
public let kAXWindowDeminiaturizedNotification: CFString = CFStringCreateWithCString(nil, "AXWindowDeminiaturized", 0x08000100)!
public let kAXResizedNotification: CFString = CFStringCreateWithCString(nil, "AXWindowResized", 0x08000100)!
public let kAXMovedNotification: CFString = CFStringCreateWithCString(nil, "AXWindowMoved", 0x08000100)!
