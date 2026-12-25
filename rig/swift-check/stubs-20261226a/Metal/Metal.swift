import CoreFoundation

// Established by: the app target's call sites for this surface (not named here: this file is public).
// several test targets. macOS ships Metal in the SDK; Linux has no such module, so without this stub
// every one of those targets stops at "no such module" and every file above it goes unmeasured.
//
// SOURCE OF EVERY SIGNATURE. The shapes below come from the product's own Darwin declaration set
// (Tests/DarwinTypecheck/darwin_typecheck_test.py in the delivery tree, the team's transcription of the
// Metal API) and from Apple's documented Metal interfaces. Where a member is only pinned by the tree's
// call sites, the call site is the check: a wrong label, arity or type fails the file that uses it.
// Nothing is declared to silence an error it does not describe: a member that is not here stays a
// counted gap in the file that needs it.
//
// This proves signatures and types. It says nothing about what Metal does at run time.
@_exported import Foundation

// MARK: - Geometry and scalar types

public struct MTLSize {
    public var width: Int
    public var height: Int
    public var depth: Int
    public init(width: Int, height: Int, depth: Int) {
        self.width = width; self.height = height; self.depth = depth
    }
}

public struct MTLOrigin {
    public var x: Int
    public var y: Int
    public var z: Int
    public init(x: Int, y: Int, z: Int) { self.x = x; self.y = y; self.z = z }
}

public struct MTLRegion {
    public var origin: MTLOrigin
    public var size: MTLSize
    public init(origin: MTLOrigin, size: MTLSize) { self.origin = origin; self.size = size }
}

public func MTLRegionMake2D(_ x: Int, _ y: Int, _ w: Int, _ h: Int) -> MTLRegion {
    MTLRegion(origin: MTLOrigin(x: x, y: y, z: 0), size: MTLSize(width: w, height: h, depth: 1))
}

public func MTLRegionMake3D(_ x: Int, _ y: Int, _ z: Int, _ w: Int, _ h: Int, _ d: Int) -> MTLRegion {
    MTLRegion(origin: MTLOrigin(x: x, y: y, z: z), size: MTLSize(width: w, height: h, depth: d))
}

public func MTLSizeMake(_ w: Int, _ h: Int, _ d: Int) -> MTLSize {
    MTLSize(width: w, height: h, depth: d)
}

public func MTLOriginMake(_ x: Int, _ y: Int, _ z: Int) -> MTLOrigin {
    MTLOrigin(x: x, y: y, z: z)
}

public struct MTLClearColor {
    public var red: Double
    public var green: Double
    public var blue: Double
    public var alpha: Double
    public init(red: Double, green: Double, blue: Double, alpha: Double) {
        self.red = red; self.green = green; self.blue = blue; self.alpha = alpha
    }
}

public func MTLClearColorMake(_ red: Double, _ green: Double, _ blue: Double,
                              _ alpha: Double) -> MTLClearColor {
    MTLClearColor(red: red, green: green, blue: blue, alpha: alpha)
}

// MARK: - Enumerations and option sets

public enum MTLPixelFormat: UInt {
    case invalid = 0
    case r8Unorm = 10
    case r16Unorm = 20
    case r16Float = 25
    case r32Float = 55
    case rg8Unorm = 30
    case rg16Unorm = 40
    case rgba8Unorm = 70
    // Added 2026-12-25: the product's export readback asks for bgra8Unorm_srgb and the stub carried only
    // bgra8Unorm, so GorAVMetalPresenter never built ("type 'MTLPixelFormat' has no member
    // 'bgra8Unorm_srgb'"). MTLPixelFormat's sRGB variants are AppKit/Metal's own; the raw value is the
    // framework's (81, next to bgra8Unorm's 80).
    case bgra8Unorm_srgb = 81
    case bgra8Unorm = 80
    case rgba16Float = 115
    case rgba16Unorm = 110
    case rgba32Float = 125
}

// Established by: Apple's Metal documentation, MTLTextureType (type1D, type1DArray, type2D, type2DArray,
// type2DMultisample, typeCube, typeCubeArray, type3D, type2DMultisampleArray, typeTextureBuffer).
public enum MTLTextureType: UInt {
    case type1D = 0
    case type1DArray = 1
    case type2D = 2
    case type2DArray = 3
    case type2DMultisample = 4
    case typeCube = 5
    case typeCubeArray = 6
    case type3D = 7
    case type2DMultisampleArray = 8
    case typeTextureBuffer = 9
}

public struct MTLTextureUsage: OptionSet {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let unknown = MTLTextureUsage(rawValue: 0)
    public static let shaderRead = MTLTextureUsage(rawValue: 1)
    public static let shaderWrite = MTLTextureUsage(rawValue: 2)
    public static let renderTarget = MTLTextureUsage(rawValue: 4)
    public static let pixelFormatView = MTLTextureUsage(rawValue: 16)
}

public enum MTLStorageMode: UInt {
    case shared = 0
    case managed = 1
    case `private` = 2
    case memoryless = 3
}

public struct MTLResourceOptions: OptionSet {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let storageModeShared = MTLResourceOptions(rawValue: 0)
    public static let storageModeManaged = MTLResourceOptions(rawValue: 16)
    public static let storageModePrivate = MTLResourceOptions(rawValue: 32)
    public static let cpuCacheModeWriteCombined = MTLResourceOptions(rawValue: 1 << 12)
}

public enum MTLCommandBufferStatus: UInt {
    case notEnqueued = 0
    case enqueued = 1
    case committed = 2
    case scheduled = 3
    case completed = 4
    case error = 5
}

public enum MTLPrimitiveType: UInt {
    case point = 0
    case line = 1
    case lineStrip = 2
    case triangle = 3
    case triangleStrip = 4
}

public enum MTLLoadAction: UInt {
    case dontCare = 0
    case load = 1
    case clear = 2
}

public enum MTLStoreAction: UInt {
    case dontCare = 0
    case store = 1
    case multisampleResolve = 2
    case storeAndMultisampleResolve = 3
    case unknown = 4
}

public enum MTLIndexType: UInt {
    case uint16 = 0
    case uint32 = 1
}

// MARK: - Resource protocols

public protocol MTLResource: AnyObject {
    // Established by: MTLResource.device - the device that owns the resource (MTLTexture.device
    // is read by the tap path to compare texture and device identity).
    var device: MTLDevice { get }
}

public protocol MTLTexture: MTLResource {
    var width: Int { get }
    // Established by: MTLTexture in the macOS Metal framework - the sample count and texture type
    // of the resource, read by CVPixelBufferTap when it validates a tapped surface.
    var sampleCount: Int { get }
    var textureType: MTLTextureType { get }
    var height: Int { get }
    var depth: Int { get }
    var pixelFormat: MTLPixelFormat { get }
    var usage: MTLTextureUsage { get }
    var storageMode: MTLStorageMode { get }
    var label: String? { get set }
    func replace(region: MTLRegion, mipmapLevel: Int, withBytes pixelBytes: UnsafeRawPointer,
                 bytesPerRow: Int)
    func getBytes(_ pixelBytes: UnsafeMutableRawPointer, bytesPerRow: Int, from region: MTLRegion,
                  mipmapLevel: Int)
}

public protocol MTLBuffer: MTLResource {
    var length: Int { get }
    var label: String? { get set }
    func contents() -> UnsafeMutableRawPointer
}

public protocol MTLFunction: AnyObject {
    var label: String? { get set }
}

public protocol MTLLibrary: AnyObject {
    func makeFunction(name: String) -> MTLFunction?
}

public protocol MTLComputePipelineState: AnyObject {
    var maxTotalThreadsPerThreadgroup: Int { get }
    var threadExecutionWidth: Int { get }
}

public protocol MTLRenderPipelineState: AnyObject {}

public protocol MTLDepthStencilState: AnyObject {}

public protocol MTLCommandEncoder: AnyObject {
    func endEncoding()
}

public protocol MTLComputeCommandEncoder: MTLCommandEncoder {
    func setComputePipelineState(_ state: MTLComputePipelineState)
    func setBuffer(_ buffer: MTLBuffer?, offset: Int, index: Int)
    func setBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int)
    func setTexture(_ texture: MTLTexture?, index: Int)
    func dispatchThreads(_ threadsPerGrid: MTLSize, threadsPerThreadgroup: MTLSize)
    func dispatchThreadgroups(_ threadgroupsPerGrid: MTLSize,
                              threadsPerThreadgroup: MTLSize)
}

public protocol MTLBlitCommandEncoder: MTLCommandEncoder {
    func copy(from sourceTexture: MTLTexture, sourceSlice: Int, sourceLevel: Int,
              sourceOrigin: MTLOrigin, sourceSize: MTLSize, to destinationTexture: MTLTexture,
              destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin)
    func copy(from sourceTexture: MTLTexture, sourceSlice: Int, sourceLevel: Int,
              sourceOrigin: MTLOrigin, sourceSize: MTLSize, to destinationBuffer: MTLBuffer,
              destinationOffset: Int, destinationBytesPerRow: Int, destinationBytesPerImage: Int)
}

public protocol MTLRenderCommandEncoder: MTLCommandEncoder {
    func setRenderPipelineState(_ pipelineState: MTLRenderPipelineState)
    func setFragmentTexture(_ texture: MTLTexture?, index: Int)
    func setFragmentBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int)
    func setFragmentBuffer(_ buffer: MTLBuffer?, offset: Int, index: Int)
    func setFragmentSamplerState(_ sampler: MTLSamplerState?, index: Int)
    func setVertexTexture(_ texture: MTLTexture?, index: Int)
    func setVertexBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int)
    func setVertexBuffer(_ buffer: MTLBuffer?, offset: Int, index: Int)
    func drawPrimitives(type primitiveType: MTLPrimitiveType, vertexStart: Int, vertexCount: Int)
    func drawPrimitives(type primitiveType: MTLPrimitiveType, vertexStart: Int, vertexCount: Int,
                        instanceCount: Int, baseInstance: Int)
    func drawIndexedPrimitives(type primitiveType: MTLPrimitiveType, indexCount: Int,
                               indexType: MTLIndexType, indexBuffer: MTLBuffer,
                               indexBufferOffset: Int)
}

public protocol MTLCommandBuffer: AnyObject {
    var status: MTLCommandBufferStatus { get }
    // Established by: MTLCommandBuffer.commandQueue - the queue the buffer was made from.
    // The tree reads it without unwrapping (commandBuffer.commandQueue.device), so the SDK shape
    // it compiles against is non-optional.
    var commandQueue: MTLCommandQueue { get }
    var error: Error? { get }
    var label: String? { get set }
    func makeComputeCommandEncoder() -> MTLComputeCommandEncoder?
    func makeBlitCommandEncoder() -> MTLBlitCommandEncoder?
    func makeRenderCommandEncoder(descriptor: MTLRenderPassDescriptor) -> MTLRenderCommandEncoder?
    func present(_ drawable: Any)
    func commit()
    func waitUntilCompleted()
    func addCompletedHandler(_ block: @escaping (MTLCommandBuffer) -> Void)
}

public protocol MTLCommandQueue: AnyObject {
    // Established by: MTLCommandQueue.device.
    var device: MTLDevice { get }
    func makeCommandBuffer() -> MTLCommandBuffer?
}

public protocol MTLDrawable: AnyObject {
    func present()
}

// MARK: - Descriptors

public class MTLTextureDescriptor {
    public var textureType: MTLTextureType = .type2D
    public var pixelFormat: MTLPixelFormat = .invalid
    public var width: Int = 0
    public var height: Int = 0
    public var depth: Int = 1
    public var mipmapLevelCount: Int = 1
    public var sampleCount: Int = 1
    public var arrayLength: Int = 1
    public var usage: MTLTextureUsage = []
    public var storageMode: MTLStorageMode = .shared
    public init() {}
    public static func texture2DDescriptor(pixelFormat: MTLPixelFormat, width: Int, height: Int,
                                           mipmapped: Bool) -> MTLTextureDescriptor {
        let d = MTLTextureDescriptor()
        d.pixelFormat = pixelFormat; d.width = width; d.height = height
        d.mipmapLevelCount = mipmapped ? 2 : 1
        return d
    }
}

public class MTLCompileOptions {
    public init() {}
    public var fastMathEnabled = true
    public var languageVersion: Int = 0
}

public class MTLRenderPipelineColorAttachmentDescriptor {
    public var pixelFormat: MTLPixelFormat = .invalid
    public var writeMask: UInt = 0xF
    public var isBlendingEnabled: Bool = false
    public init() {}
}

public class MTLRenderPipelineColorAttachmentDescriptorArray {
    public subscript(attachmentIndex: Int) -> MTLRenderPipelineColorAttachmentDescriptor {
        get { MTLRenderPipelineColorAttachmentDescriptor() }
        set {}
    }
}

public class MTLRenderPipelineDescriptor {
    public var label: String?
    public var vertexFunction: MTLFunction?
    public var fragmentFunction: MTLFunction?
    public var depthAttachmentPixelFormat: MTLPixelFormat = .invalid
    public var stencilAttachmentPixelFormat: MTLPixelFormat = .invalid
    public var rasterSampleCount: Int = 1
    public var colorAttachments = MTLRenderPipelineColorAttachmentDescriptorArray()
    public init() {}
}

public class MTLRenderPassAttachmentDescriptor {
    public var texture: MTLTexture?
    public var loadAction: MTLLoadAction = .dontCare
    public var storeAction: MTLStoreAction = .dontCare
    public var clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
    public var level: Int = 0
    public var slice: Int = 0
    public init() {}
}

public class MTLRenderPassColorAttachmentDescriptor: MTLRenderPassAttachmentDescriptor {}

public class MTLRenderPassColorAttachmentDescriptorArray {
    public subscript(attachmentIndex: Int) -> MTLRenderPassColorAttachmentDescriptor {
        get { MTLRenderPassColorAttachmentDescriptor() }
        set {}
    }
}

public class MTLRenderPassDescriptor {
    public var colorAttachments = MTLRenderPassColorAttachmentDescriptorArray()
    public var renderTargetWidth: Int = 0
    public var renderTargetHeight: Int = 0
    public init() {}
}

// Established by: Apple's Metal documentation, MTLSamplerMinMagFilter (nearest, linear),
// MTLSamplerMipFilter (notMipmapped, nearest, linear) and MTLSamplerAddressMode.
public enum MTLSamplerMinMagFilter: UInt {
    case nearest = 0
    case linear = 1
}

public enum MTLSamplerMipFilter: UInt {
    case notMipmapped = 0
    case nearest = 1
    case linear = 2
}

public enum MTLSamplerAddressMode: UInt {
    case clampToEdge = 0
    case mirrorClampToEdge = 1
    case `repeat` = 2
    case mirrorRepeat = 3
    case clampToZero = 4
}

public class MTLSamplerDescriptor {
    public var minFilter: MTLSamplerMinMagFilter = .nearest
    public var magFilter: MTLSamplerMinMagFilter = .nearest
    public var mipFilter: MTLSamplerMipFilter = .notMipmapped
    public var sAddressMode: MTLSamplerAddressMode = .clampToEdge
    public var tAddressMode: MTLSamplerAddressMode = .clampToEdge
    public var label: String?
    public init() {}
}

public protocol MTLSamplerState: AnyObject {}

// MARK: - Device

public protocol MTLDevice: AnyObject {
    var name: String { get }
    // Established by: MTLDevice.registryID - the GPU's registry identifier.
    var registryID: UInt64 { get }
    func makeCommandQueue() -> MTLCommandQueue?
    func makeLibrary(source: String, options: MTLCompileOptions?) throws -> MTLLibrary
    func makeComputePipelineState(function: MTLFunction) throws -> MTLComputePipelineState
    func makeRenderPipelineState(descriptor: MTLRenderPipelineDescriptor) throws
        -> MTLRenderPipelineState
    func makeSamplerState(descriptor: MTLSamplerDescriptor) -> MTLSamplerState?
    func makeTexture(descriptor: MTLTextureDescriptor) -> MTLTexture?
    func makeBuffer(length: Int, options: MTLResourceOptions) -> MTLBuffer?
    func makeBuffer(bytes pointer: UnsafeRawPointer, length: Int,
                    options: MTLResourceOptions) -> MTLBuffer?
}

public func MTLCreateSystemDefaultDevice() -> MTLDevice? { nil }

// MARK: - Rig-side gap: CFString as a dictionary key
// Established by: Darwin's CoreFoundation, where CFString is toll-free bridged to String and is
// therefore Hashable, so `[CFString: Any]` is a legal dictionary key type. Linux's Foundation
// ships a CFString class that is not bridged and declares no Hashable conformance. This is the
// class-identity conformance the rig needs to compile such a literal; it carries no bridging
// behaviour, and the `as CFDictionary` cast that depends on real bridging stays a platform gap.
extension CFString: @retroactive Hashable {
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
    public static func == (lhs: CFString, rhs: CFString) -> Bool { lhs === rhs }
}
