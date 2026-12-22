// ImageIO: image decoding/encoding and the EXIF orientation enum Vision takes.
//
// SOURCE OF EVERY SIGNATURE: ImageIO's documented C API (CGImageSource.h, CGImageDestination.h) and
// CGImageProperties.h for CGImagePropertyOrientation. The tree's call sites are the check.
// This proves signatures and types; no image is read or written here.

@_exported import Foundation
@_exported import CoreFoundation
@_exported import CoreGraphics

// MARK: - Orientation
// Established by: CGImageProperties.h - CGImagePropertyOrientation is a uint32 enum, 1 = up, through 8.
public enum CGImagePropertyOrientation: UInt32 {
    case up = 1
    case upMirrored = 2
    case down = 3
    case downMirrored = 4
    case leftMirrored = 5
    case right = 6
    case rightMirrored = 7
    case left = 8
}

// MARK: - Sources
// Established by: CGImageSource.h -
//   CGImageSourceRef CGImageSourceCreateWithURL(CFURLRef url, CFDictionaryRef options);
//   size_t CGImageSourceGetCount(CGImageSourceRef isrc);
//   CGImageRef CGImageSourceCreateImageAtIndex(CGImageSourceRef isrc, size_t index, CFDictionaryRef options);
open class CGImageSource: NSObject {
    public override init() { super.init() }
}
public func CGImageSourceCreateWithURL(_ url: CFURL, _ options: CFDictionary?) -> CGImageSource? { nil }
public func CGImageSourceCreateWithData(_ data: CFData, _ options: CFDictionary?) -> CGImageSource? { nil }
public func CGImageSourceGetCount(_ isrc: CGImageSource) -> Int { 0 }
public func CGImageSourceCreateImageAtIndex(_ isrc: CGImageSource, _ index: Int,
                                            _ options: CFDictionary?) -> CGImage? { nil }
public func CGImageSourceCreateThumbnailAtIndex(_ isrc: CGImageSource, _ index: Int,
                                                _ options: CFDictionary?) -> CGImage? { nil }

// MARK: - Destinations
// Established by: CGImageDestination.h -
//   CGImageDestinationRef CGImageDestinationCreateWithURL(CFURLRef url, CFStringRef type, size_t count, CFDictionaryRef options);
//   void CGImageDestinationAddImage(CGImageDestinationRef idst, CGImageRef image, CFDictionaryRef properties);
//   bool CGImageDestinationFinalize(CGImageDestinationRef idst);
open class CGImageDestination: NSObject {
    public override init() { super.init() }
}
public func CGImageDestinationCreateWithURL(_ url: CFURL, _ type: CFString, _ count: Int,
                                            _ options: CFDictionary?) -> CGImageDestination? { nil }
public func CGImageDestinationAddImage(_ idst: CGImageDestination, _ image: CGImage,
                                       _ properties: CFDictionary?) {}
public func CGImageDestinationFinalize(_ idst: CGImageDestination) -> Bool { false }

// MARK: - Option keys
// Established by: CGImageSource.h - CFString constants. The tree passes kCGImageSourceShouldCache in a
// dictionary literal cast to CFDictionary.
public let kCGImageSourceShouldCache: CFString = CFStringCreateWithCString(nil, "kCGImageSourceShouldCache", 0x08000100)!
public let kCGImageSourceShouldAllowFloat: CFString = CFStringCreateWithCString(nil, "kCGImageSourceShouldAllowFloat", 0x08000100)!
public let kCGImageDestinationLossyCompressionQuality: CFString = CFStringCreateWithCString(nil, "kCGImageDestinationLossyCompressionQuality", 0x08000100)!
