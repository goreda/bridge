// CoreFoundation: the declarations this stub set's own files require.
//
// WHY THIS MODULE EXISTS. stubs-20261226a has no CoreFoundation module, and eleven of its files
// @_exported import it, so a build of the set failed on AppKit.swift:13 with "no such module
// 'CoreFoundation'" and eight modules failed behind it. The module is added here, under a new set name,
// because a set that changed is a new identity (main, 2026-12-25).
//
// SOURCE OF EVERY DECLARATION. The stub files in this set that import CoreFoundation, and the product
// call sites that reach CF types through them. Each group below names the file that established it.
// Nothing is declared to silence an error it does not describe: a member that would have to be invented
// to fit a call site is left out, and the file that needs it stays blocked and counted.

@_exported import Foundation

// The scalar type aliases. Established by: every CF signature in this set that takes a count or a time.
public typealias CFIndex = Int
public typealias CFTimeInterval = Double
public typealias CFTypeID = UInt
public typealias CFStringEncoding = UInt32
public typealias CFTypeRef = AnyObject

// The named references. Established by: ApplicationServices.h and CoreText.h signatures in this set,
// which name CFStringRef, CFDictionaryRef, CFArrayRef, CFURLRef and CFDataRef directly.
public typealias CFStringRef = CFString
public typealias CFDictionaryRef = CFDictionary
public typealias CFArrayRef = CFArray
public typealias CFURLRef = CFURL
public typealias CFDataRef = CFData
public typealias CFAllocatorRef = CFAllocator

// Established by: CoreGraphics/CoreText signatures that return a CFRange.
public struct CFRange {
    public var location: CFIndex
    public var length: CFIndex
    public init() { self.location = 0; self.length = 0 }
    public init(location: CFIndex, length: CFIndex) { self.location = location; self.length = length }
}

// Established by: AppKit.swift:1289 and ApplicationServices.swift:111, which build CFString constants with
// CFStringCreateWithCString. A class, because Metal.swift:426 adds Hashable with `===` and ObjectIdentifier.
public class CFString {
    public init() {}
    public var length: CFIndex { 0 }
}

public func CFStringCreateWithCString(_ allocator: CFAllocator?, _ cStr: UnsafePointer<CChar>?,
                                      _ encoding: CFStringEncoding) -> CFString? {
    CFString()
}

// Established by: the CFDictionary? / CFArray? / CFURL / CFData parameters in CoreText, CoreMedia,
// ImageIO and Vision signatures in this set.
public class CFDictionary { public init() {} }
public class CFArray { public init() {} }
public class CFURL { public init() {} }
public class CFData { public init() {} }
public class CFAllocator { public init() {} }
public class CFError { public init() {} }

// Established by: ApplicationServices.swift, which hands a CFRunLoopSource to CFRunLoopAddSource and
// names CFRunLoopMode; AppKit.swift uses the kCFRunLoopCommonModes constant.
public class CFRunLoopSource { public init() {} }
// CFRunLoopMode is a CFString in Swift's CF overlay: AppKit.swift:1287-1290 returns a CFString built by
// CFStringCreateWithCString from `CFRunLoopMode.commonModes`, which only typechecks if the two are the
// same type. Declaring it as a distinct struct failed that line, which is the compiler establishing the
// shape rather than a guess about it.
public typealias CFRunLoopMode = CFString
public let kCFRunLoopCommonModes: CFRunLoopMode = CFStringCreateWithCString(nil, "kCFRunLoopCommonModes", 0x08000100)!
