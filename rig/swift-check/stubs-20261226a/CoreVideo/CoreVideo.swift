// CoreVideo: only what the delivered files use, declared with Apple's signatures.
//
// Established by: the app target's call sites for this surface (not named here: this file is public).
// (a stored `CVPixelBuffer`), :132 and :149 (a stored and a parameter `OSType`),
// and the comment at :127 (CVPixelBufferGetIOSurface). No CVPixelBuffer function
// beyond that is declared here: the callers that need more stay counted.
@_exported import Foundation
@_exported import CoreFoundation
@_exported import CoreGraphics

// OSType is MacTypes' UInt32; it is declared once, here, and the audio modules
// re-export this module rather than declaring a second one.
public typealias OSType = UInt32
public typealias CVReturn = Int32
public let kCVReturnSuccess: CVReturn = 0

// Four-character codes from CVPixelFormatDescription.h; the value at
// Established by: the app target's call sites for this surface (not named here: this file is public).
public let kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange: OSType = 0x34323076  // '420v'
public let kCVPixelFormatType_420YpCbCr8BiPlanarFullRange: OSType = 0x34323066   // '420f'
public let kCVPixelFormatType_32BGRA: OSType = 0x42475241                        // 'BGRA'

open class CVPixelBuffer: NSObject {
    public override init() { super.init() }
    open var width: Int { 0 }
    open var height: Int { 0 }
    open var pixelFormatType: OSType { 0 }
}

// IOSurfaceRef is IOKit's opaque type; the address is all this gate needs.
public func CVPixelBufferGetIOSurface(_ pixelBuffer: CVPixelBuffer?) -> OpaquePointer? { nil }

open class CVMetalTextureCache: NSObject {}
// Established by: Apple's CoreVideo documentation, CVMetalTexture, CVOptionFlags = UInt64 and
// CVMetalTextureCacheFlush(_ cache: CVMetalTextureCache, _ options: CVOptionFlags).
public typealias CVOptionFlags = UInt64
open class CVMetalTexture: NSObject {}
public func CVMetalTextureCacheFlush(_ cache: CVMetalTextureCache, _ options: CVOptionFlags) {}
// Established by: Apple's CoreVideo documentation, CVMetalTextureCacheCreate,
// CVMetalTextureCacheCreateTextureFromImage and CVMetalTextureGetTexture. Metal's types are named
// here the way Apple's headers name them; the module re-exports Metal so a caller sees one surface.
@_exported import Metal
public func CVMetalTextureCacheCreate(_ allocator: CFAllocator?, _ cacheAttributes: CFDictionary?,
                                      _ metalDevice: MTLDevice, _ textureAttributes: CFDictionary?,
                                      _ cacheOut: UnsafeMutablePointer<CVMetalTextureCache?>) -> CVReturn { -1 }
public func CVMetalTextureCacheCreateTextureFromImage(_ allocator: CFAllocator?,
                                                      _ textureCache: CVMetalTextureCache,
                                                      _ sourceImage: CVPixelBuffer,
                                                      _ textureAttributes: CFDictionary?,
                                                      _ pixelFormat: MTLPixelFormat,
                                                      _ width: Int, _ height: Int,
                                                      _ planeIndex: Int,
                                                      _ textureOut: UnsafeMutablePointer<CVMetalTexture?>)
    -> CVReturn { -1 }
public func CVMetalTextureGetTexture(_ image: CVMetalTexture) -> MTLTexture? { nil }
open class CVDisplayLink: NSObject {}

// MARK: - Buffer creation (added for the gorav shell's frame tap)
// Established by: Apple's CoreVideo documentation, CVPixelBufferCreate(_:_:_:_:_:_:) with
// (CFAllocator?, Int, Int, OSType, CFDictionary?, UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn,
// and kCVPixelFormatType_420YpCbCr8Planar: OSType. The constant's numeric value is NOT asserted here:
// this stub proves the type of a call site, not what the format number is.
public let kCVPixelFormatType_420YpCbCr8Planar: OSType = 0

public func CVPixelBufferCreate(_ allocator: CFAllocator?, _ width: Int, _ height: Int,
                                _ pixelFormatType: OSType, _ pixelBufferAttributes: CFDictionary?,
                                _ pixelBufferOut: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn { -1 }

// Established by: Apple's CoreVideo documentation, kCVPixelBufferMetalCompatibilityKey and
// kCVPixelBufferIOSurfacePropertiesKey, both CFString. Their string values are NOT asserted here;
// this stub proves the type of a dictionary key, not what the key says.
// Established by: CVPixelBuffer.h, where these two are CFString attribute keys; the tap path
// builds `[CFString: Any]` from them directly, so they carry the CFString shape, not String.
public let kCVPixelBufferMetalCompatibilityKey: CFString = CFStringCreateWithCString(nil, "MetalCompatibility", 0x08000100)!
public let kCVPixelBufferIOSurfacePropertiesKey: CFString = CFStringCreateWithCString(nil, "IOSurfaceProperties", 0x08000100)!

// Established by: Apple's CoreVideo documentation, CVPixelBufferLockBaseAddress(_:_:) -> CVReturn and
// CVPixelBufferLockFlags as an OptionSet over UInt64. Nothing is locked here.
public struct CVPixelBufferLockFlags: OptionSet {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
    // Established by: Apple's CoreVideo documentation, CVPixelBufferLockFlags.readOnly.
    // kCVPixelBufferLock_ReadOnly is 1 in CVPixelBuffer.h.
    public static let readOnly = CVPixelBufferLockFlags(rawValue: 1)
}

public func CVPixelBufferLockBaseAddress(_ pixelBuffer: CVPixelBuffer,
                                         _ lockFlags: CVPixelBufferLockFlags) -> CVReturn { -1 }

// Established by: Apple's CoreVideo documentation - the plane accessors take (CVPixelBuffer, Int) and
// return the plane's address, bytes per row and height; UnlockBaseAddress takes the lock flags and
// returns CVReturn. No memory is addressed here.
public func CVPixelBufferGetBaseAddressOfPlane(_ pixelBuffer: CVPixelBuffer,
                                               _ planeIndex: Int) -> UnsafeMutableRawPointer? { nil }
public func CVPixelBufferGetBytesPerRowOfPlane(_ pixelBuffer: CVPixelBuffer, _ planeIndex: Int) -> Int { 0 }
public func CVPixelBufferGetHeightOfPlane(_ pixelBuffer: CVPixelBuffer, _ planeIndex: Int) -> Int { 0 }
public func CVPixelBufferUnlockBaseAddress(_ pixelBuffer: CVPixelBuffer,
                                           _ unlockFlags: CVPixelBufferLockFlags) -> CVReturn { -1 }

// Established by: Apple's CoreVideo documentation - CVPixelBufferIsPlanar(_:) -> Bool,
// CVPixelBufferGetPlaneCount(_:) -> Int, CVPixelBufferGetWidthOfPlane(_:_:) -> Int.
public func CVPixelBufferIsPlanar(_ pixelBuffer: CVPixelBuffer) -> Bool { false }
public func CVPixelBufferGetPlaneCount(_ pixelBuffer: CVPixelBuffer) -> Int { 0 }
public func CVPixelBufferGetWidthOfPlane(_ pixelBuffer: CVPixelBuffer, _ planeIndex: Int) -> Int { 0 }
// Established by: Apple's CoreVideo documentation, CVPixelBufferGetWidth(_:) -> Int,
// CVPixelBufferGetHeight(_:) -> Int and CVPixelBufferGetPixelFormatType(_:) -> OSType.
public func CVPixelBufferGetWidth(_ pixelBuffer: CVPixelBuffer) -> Int { 0 }
public func CVPixelBufferGetHeight(_ pixelBuffer: CVPixelBuffer) -> Int { 0 }
public func CVPixelBufferGetPixelFormatType(_ pixelBuffer: CVPixelBuffer) -> OSType { 0 }

// MARK: - Pixel format constants and accessors the camera and effects paths use
// Established by: CVPixelBuffer.h - the kCVPixelFormatType_* OSType constants and the accessors
//   void *CVPixelBufferGetBaseAddress(CVPixelBufferRef), size_t CVPixelBufferGetBytesPerRow(CVPixelBufferRef),
//   size_t CVPixelBufferGetDataSize(CVPixelBufferRef).
public let kCVPixelFormatType_OneComponent8: OSType = 0x4C303038      // 'L008'
public let kCVPixelFormatType_OneComponent16Half: OSType = 0x4C303068 // 'L00h'
public let kCVPixelFormatType_OneComponent32Float: OSType = 0x4C303066 // 'L00f'
public let kCVPixelFormatType_32ARGB: OSType = 0x00000020
public let kCVPixelFormatType_422YpCbCr8: OSType = 0x32767579

public func CVPixelBufferGetBaseAddress(_ pixelBuffer: CVPixelBuffer) -> UnsafeMutableRawPointer? { nil }
public func CVPixelBufferGetBytesPerRow(_ pixelBuffer: CVPixelBuffer) -> Int { 0 }
public func CVPixelBufferGetDataSize(_ pixelBuffer: CVPixelBuffer) -> Int { 0 }

// Established by: CVPixelBuffer.h - the CFString attribute keys an adaptor's source attributes use,
// and CVPixelBufferPool.
public let kCVPixelBufferPixelFormatTypeKey: String = "PixelFormatType"
public let kCVPixelBufferWidthKey: String = "Width"
public let kCVPixelBufferHeightKey: String = "Height"
public let kCVPixelBufferBytesPerRowAlignmentKey: String = "BytesPerRowAlignment"
public let kCVPixelBufferExtendedPixelsRightKey: String = "ExtendedPixelsRight"

open class CVPixelBufferPool: NSObject {}
public func CVPixelBufferPoolCreatePixelBuffer(_ allocator: CFAllocator?, _ pixelBufferPool: CVPixelBufferPool,
                                               _ pixelBufferOut: UnsafeMutablePointer<CVPixelBuffer?>) -> CVReturn { 0 }

// Established by: CVPixelBuffer.h - the 10-bit planar formats the export path names.
public let kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange: OSType = 0x78343230   // 'x420'
public let kCVPixelFormatType_420YpCbCr10BiPlanarFullRange: OSType = 0x78663230    // 'xf20'
public let kCVPixelFormatType_422YpCbCr10BiPlanarVideoRange: OSType = 0x78343232   // 'x422'
