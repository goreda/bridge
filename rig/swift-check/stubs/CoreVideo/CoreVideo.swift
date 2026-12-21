// CoreVideo: only what the delivered files use, declared with Apple's signatures.
//
// Established by: Packages/gorav/Sources/GorAVPlaybackCore/PlaybackCore.swift:118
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
// PlaybackCore.swift:150 picks a bi-planar video-range format.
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
public let kCVPixelBufferMetalCompatibilityKey: CFString =
    CFStringCreateWithCString(nil, "MetalCompatibility", 0x08000100)!
public let kCVPixelBufferIOSurfacePropertiesKey: CFString =
    CFStringCreateWithCString(nil, "IOSurfaceProperties", 0x08000100)!

// Established by: Apple's CoreVideo documentation, CVPixelBufferLockBaseAddress(_:_:) -> CVReturn and
// CVPixelBufferLockFlags as an OptionSet over UInt64. Nothing is locked here.
public struct CVPixelBufferLockFlags: OptionSet {
    public let rawValue: UInt64
    public init(rawValue: UInt64) { self.rawValue = rawValue }
}

public func CVPixelBufferLockBaseAddress(_ pixelBuffer: CVPixelBuffer,
                                         _ lockFlags: CVPixelBufferLockFlags) -> CVReturn { -1 }
