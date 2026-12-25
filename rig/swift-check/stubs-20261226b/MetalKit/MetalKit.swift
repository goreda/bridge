// MetalKit: MTKView, the view Metal draws into.
//
// SOURCE OF EVERY SIGNATURE: MetalKit's documented Swift API. No file in the gor app target imports
// MetalKit today; the module exists so that an import resolves and the surface a Metal-backed view
// would need is typed rather than missing. Bodies are empty.
@_exported import Foundation
@_exported import AppKit
@_exported import Metal
@_exported import QuartzCore

open class MTKView: NSView {
    public override init(frame frameRect: CGRect) { super.init(frame: frameRect) }
    public required init?(coder: NSCoder) { super.init(coder: coder) }
    open var device: MTLDevice?
    open var colorPixelFormat: MTLPixelFormat = .bgra8Unorm
    open var depthStencilPixelFormat: MTLPixelFormat = .invalid
    open var currentRenderPassDescriptor: MTLRenderPassDescriptor? { nil }
    open var currentDrawable: CAMetalDrawable? { nil }
    open var framebufferOnly: Bool = true
    open var enableSetNeedsDisplay: Bool = false
    open var isPaused: Bool = false
    open var preferredFramesPerSecond: Int = 60
    open var drawableSize: CGSize = .zero
    open var autoResizeDrawable: Bool = true
    open var clearColor: MTLClearColor = MTLClearColorMake(0, 0, 0, 1)
    open weak var delegate: MTKViewDelegate?
    open func draw() {}
}
public protocol MTKViewDelegate: AnyObject {
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize)
    func draw(in view: MTKView)
}
