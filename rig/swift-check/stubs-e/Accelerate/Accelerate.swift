// Accelerate: the vImage surface the camera path uses to hand a planar buffer to Vision.
//
// SOURCE OF EVERY SIGNATURE: Accelerate's documented vImage API (vImage_Buffer, vImagePixelCount,
// vImage_Flags and vImageBuffer_Init). The tree's call sites are the check. Bodies are empty.
@_exported import Foundation
@_exported import CoreGraphics

public typealias vImagePixelCount = UInt
public typealias vImage_Flags = UInt32

public struct vImage_Buffer {
    public var data: UnsafeMutableRawPointer?
    public var height: vImagePixelCount
    public var width: vImagePixelCount
    public var rowBytes: Int
    public init() {
        data = nil; height = 0; width = 0; rowBytes = 0
    }
    public init(data: UnsafeMutableRawPointer?, height: vImagePixelCount, width: vImagePixelCount, rowBytes: Int) {
        self.data = data; self.height = height; self.width = width; self.rowBytes = rowBytes
    }
}

public func vImageBuffer_Init(_ buf: UnsafeMutablePointer<vImage_Buffer>, _ height: vImagePixelCount,
                              _ width: vImagePixelCount, _ pixelBits: UInt32,
                              _ flags: vImage_Flags) -> Int32 { 0 }
public func vImageBuffer_InitWithCGImage(_ buf: UnsafeMutablePointer<vImage_Buffer>,
                                         _ format: UnsafePointer<Any>,
                                         _ flags: vImage_Flags,
                                         _ image: CGImage,
                                         _ backgroundColor: UInt32) -> Int32 { 0 }
