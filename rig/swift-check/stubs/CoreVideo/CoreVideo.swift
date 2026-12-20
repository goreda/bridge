// CoreVideo: only what the delivered files use, declared with Apple's signatures.
//
// Established by: Packages/gorav/Sources/GorAVPlaybackCore/PlaybackCore.swift:118
// (a stored `CVPixelBuffer`), :132 and :149 (a stored and a parameter `OSType`),
// and the comment at :127 (CVPixelBufferGetIOSurface). No CVPixelBuffer function
// beyond that is declared here: the callers that need more stay counted.
@_exported import Foundation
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
