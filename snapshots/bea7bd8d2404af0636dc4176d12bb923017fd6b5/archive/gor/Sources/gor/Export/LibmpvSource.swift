// Export/LibmpvSource.swift
// Export station (docs/architecture/EXPORT-PLAN.md step 2; owner design 2026-11-30 04:08, owner ruling 2026-11-30: libmpv lives in gor's vendor and runs inside gor).
// The "libmpv" frame path: an ExportMpvFrameSource that renders the look with libmpv's render API (OpenGL backend, vo=libmpv) into an offscreen FBO of exactly the job raster and reads
// the pixels straight into memory: no window, no PNG, no disk. mpv's scaler runs before photon-grain's OUTPUT hook at the export size, as in the "png" path.
// libmpv is loaded with dlopen only when this path is chosen (vendor/mpv/lib/libmpv.2.dylib next to the vendored mpv binary); the "png" path never loads it. No fallback: a missing or
// refusing libmpv fails the run by name. Properties and commands go over the instance's own JSON IPC with the same calls ExportMpvProcessSource makes, so the look is applied and read
// back exactly as there. The render API has OpenGL, D3D11 and software backends (render.h MPV_RENDER_API_TYPE_*); on macOS this path uses OpenGL: no Vulkan, no Metal surface.
// Renderer: gpu-next, asked for by name (MPV_RENDER_PARAM_RENDERER). mpv 0.41's render API has only the gpu renderer, which refuses Photon's //!PARAM and inline //!TEXTURE
// (owner run 2026-11-30 22:08); gpu-next in the render API exists from mpv master 37d7b13 (PR #18845). tools/build-libmpv-next.sh builds that libmpv into vendor/mpv/lib.
// Uses: ExportMpvFrameSource, ExportMpvRawFrame, ExportMpvProcessSource (Config, canonicalString, fileDigest, diffCount), IPCClient, PhotonLookSnapshot
// Engine: none

import Foundation
#if canImport(Darwin)
import Darwin
#endif
import GorAVCore
#if canImport(OpenGL)
import OpenGL
import OpenGL.GL3
#endif

#if canImport(Darwin) && canImport(ImageIO) && canImport(OpenGL)

/// The libmpv entry points this path uses, resolved once per dylib path (dlopen RTLD_LOCAL, never closed: libmpv is not built to be unloaded).
/// Signatures from mpv 0.41.0 include/mpv/client.h and render.h.
final class ExportLibmpvLibrary {
    typealias Create = @convention(c) () -> OpaquePointer?
    typealias SetOption = @convention(c) (OpaquePointer?, UnsafePointer<CChar>?, UnsafePointer<CChar>?) -> Int32
    typealias Initialize = @convention(c) (OpaquePointer?) -> Int32
    typealias TerminateDestroy = @convention(c) (OpaquePointer?) -> Void
    typealias WaitEvent = @convention(c) (OpaquePointer?, Double) -> UnsafeMutableRawPointer?
    typealias ErrorString = @convention(c) (Int32) -> UnsafePointer<CChar>?
    typealias UpdateCallback = @convention(c) (UnsafeMutableRawPointer?) -> Void
    typealias RenderCreate = @convention(c) (UnsafeMutablePointer<OpaquePointer?>?, OpaquePointer?, UnsafeMutableRawPointer?) -> Int32
    typealias RenderSetUpdateCallback = @convention(c) (OpaquePointer?, UpdateCallback?, UnsafeMutableRawPointer?) -> Void
    typealias RenderUpdate = @convention(c) (OpaquePointer?) -> UInt64
    typealias RenderRender = @convention(c) (OpaquePointer?, UnsafeMutableRawPointer?) -> Int32
    typealias RenderFree = @convention(c) (OpaquePointer?) -> Void

    let path: String
    let create: Create, setOption: SetOption, initialize: Initialize, terminateDestroy: TerminateDestroy
    let waitEvent: WaitEvent, errorString: ErrorString
    let renderCreate: RenderCreate, renderSetUpdateCallback: RenderSetUpdateCallback, renderUpdate: RenderUpdate
    let renderRender: RenderRender, renderFree: RenderFree

    private static let lock = NSLock()
    private static var loaded: [String: ExportLibmpvLibrary] = [:]

    static func load(path: String) throws -> ExportLibmpvLibrary {
        lock.lock(); defer { lock.unlock() }
        if let l = loaded[path] { return l }
        guard FileManager.default.fileExists(atPath: path) else {
            throw ExportMpvRenderError.frame("libmpv frame path: \(path) does not exist (copy the Homebrew libmpv.2.dylib into vendor/mpv/lib, EXPORT-PLAN step 2)")
        }
        guard let h = dlopen(path, RTLD_NOW | RTLD_LOCAL) else {
            throw ExportMpvRenderError.frame("libmpv frame path: dlopen \(path) failed: \(dlerror().map { String(cString: $0) } ?? "no reason given")")
        }
        let l = try ExportLibmpvLibrary(path: path, handle: h)
        loaded[path] = l
        return l
    }

    private init(path: String, handle h: UnsafeMutableRawPointer) throws {
        func sym<T>(_ name: String) throws -> T {
            guard let p = dlsym(h, name) else { throw ExportMpvRenderError.frame("libmpv frame path: \(path) has no symbol \(name)") }
            return unsafeBitCast(p, to: T.self)
        }
        self.path = path
        create = try sym("mpv_create"); setOption = try sym("mpv_set_option_string"); initialize = try sym("mpv_initialize")
        terminateDestroy = try sym("mpv_terminate_destroy"); waitEvent = try sym("mpv_wait_event"); errorString = try sym("mpv_error_string")
        renderCreate = try sym("mpv_render_context_create"); renderSetUpdateCallback = try sym("mpv_render_context_set_update_callback")
        renderUpdate = try sym("mpv_render_context_update"); renderRender = try sym("mpv_render_context_render"); renderFree = try sym("mpv_render_context_free")
    }

    func describe(_ rc: Int32) -> String { "\(rc) (\(errorString(rc).map { String(cString: $0) } ?? "unknown error"))" }
}

/// The render thread. It owns the CGL context, the FBO and the mpv render context: every mpv_render_* call and every GL call runs on it (render.h "Threading": one thread,
/// the GL context current, and no wait from it on a libmpv call that is not render-safe; all IPC runs on the producer thread instead).
/// It renders every frame mpv announces (MPV_RENDER_UPDATE_FRAME) so the core never stalls, and on request renders the current frame once more and reads it back.
final class ExportLibmpvRenderThread {
    private let lib: ExportLibmpvLibrary
    private let mpv: OpaquePointer
    let width: Int, height: Int
    private let cond = NSCondition()
    // under cond
    private var wake = false, stopping = false, exited = false, ready = false
    private var failure: String?
    private var lastRenderAt = 0.0
    private var renders = 0
    private var captureWanted = false, captureData: Data?
    // under cond: the readback's own cost (glReadPixels blocks until the GPU has drawn), drained per cost row
    private var readbackMs = 0.0, readbackFrames = 0
    private var lastError = "none"
    // render thread only
    private var cgl: CGLContextObj?
    private var glLib: UnsafeMutableRawPointer?
    private var fbo: GLuint = 0, tex: GLuint = 0
    private var rctx: OpaquePointer?
    private var apiType: UnsafeMutablePointer<CChar>?
    private var rendererName: UnsafeMutablePointer<CChar>?
    private var createParams: UnsafeMutableRawPointer?, initParams: UnsafeMutableRawPointer?
    private var renderParams: UnsafeMutableRawPointer?, fboParam: UnsafeMutableRawPointer?, depthParam: UnsafeMutableRawPointer?

    // mpv_render_param_type values (render.h; RENDERER = 23 exists from mpv master 37d7b13, PR #18845, built by tools/build-libmpv-next.sh)
    private static let paramInvalid: Int32 = 0, paramAPIType: Int32 = 1, paramOpenGLInit: Int32 = 2, paramOpenGLFBO: Int32 = 3, paramDepth: Int32 = 5, paramRenderer: Int32 = 23
    private static let updateFrame: UInt64 = 1   // MPV_RENDER_UPDATE_FRAME

    private static let getProcAddress: @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>?) -> UnsafeMutableRawPointer? = { handle, name in
        guard let name else { return nil }
        return dlsym(handle, name)
    }
    private static let onUpdate: ExportLibmpvLibrary.UpdateCallback = { ctx in
        guard let ctx else { return }
        Unmanaged<ExportLibmpvRenderThread>.fromOpaque(ctx).takeUnretainedValue().noteUpdate()
    }

    init(lib: ExportLibmpvLibrary, mpv: OpaquePointer, width: Int, height: Int) { self.lib = lib; self.mpv = mpv; self.width = width; self.height = height }

    /// The update callback (any mpv thread): only wakes the render loop; it never calls mpv (render.h forbids mpv_render_* inside it).
    func noteUpdate() { cond.lock(); wake = true; cond.signal(); cond.unlock() }

    func start(timeout: Double) throws {
        let t = Thread { [self] in self.run() }
        t.name = "gor-export-libmpv-render"; t.qualityOfService = .userInitiated
        t.start()
        let end = Date().addingTimeInterval(timeout)
        cond.lock(); defer { cond.unlock() }
        while !ready && failure == nil && !exited { if !cond.wait(until: end) { break } }
        if let f = failure { throw ExportMpvRenderError.frame("libmpv frame path: \(f)") }
        guard ready else { throw ExportMpvRenderError.frame("libmpv frame path: the render thread was not ready within \(Int(timeout))s") }
    }

    private func run() {
        if let why = setUp() {
            tearDown()
            cond.lock(); failure = why; exited = true; cond.broadcast(); cond.unlock()
            return
        }
        cond.lock(); ready = true; cond.broadcast(); cond.unlock()
        while true {
            cond.lock()
            while !stopping && !wake && !captureWanted { if !cond.wait(until: Date().addingTimeInterval(0.01)) { break } }
            if stopping { cond.unlock(); break }
            wake = false
            let doCapture = captureWanted
            cond.unlock()
            if lib.renderUpdate(rctx) & Self.updateFrame != 0 {
                let ok = renderOnce()
                cond.lock(); renders += 1; lastRenderAt = ProcessInfo.processInfo.systemUptime; if !ok { failure = "mpv_render_context_render failed: \(lastError)" }; cond.broadcast(); cond.unlock()
            }
            if doCapture {
                let rbStart = ProcessInfo.processInfo.systemUptime
                let data = renderOnce() ? readPixels() : nil
                let rbMs = (ProcessInfo.processInfo.systemUptime - rbStart) * 1000
                cond.lock(); captureData = data ?? Data(); captureWanted = false
                readbackMs += rbMs; readbackFrames += 1
                cond.broadcast(); cond.unlock()
            }
        }
        tearDown()
        cond.lock(); exited = true; cond.broadcast(); cond.unlock()
    }

    /// CGL context (OpenGL 3.2 core profile request, accelerated, offline renderers allowed, no drawable), one RGBA16 texture FBO of the job raster, the mpv render context.
    private func setUp() -> String? {
        var attrs: [CGLPixelFormatAttribute] = [kCGLPFAOpenGLProfile, CGLPixelFormatAttribute(rawValue: UInt32(kCGLOGLPVersion_3_2_Core.rawValue)),
                                                kCGLPFAAccelerated, kCGLPFAAllowOfflineRenderers, CGLPixelFormatAttribute(rawValue: 0)]
        var pix: CGLPixelFormatObj?
        var npix: GLint = 0
        let pe = CGLChoosePixelFormat(&attrs, &pix, &npix)
        guard pe == kCGLNoError, let pix else { return "CGLChoosePixelFormat failed (\(pe.rawValue))" }
        var ctx: CGLContextObj?
        let ce = CGLCreateContext(pix, nil, &ctx)
        CGLDestroyPixelFormat(pix)
        guard ce == kCGLNoError, let ctx else { return "CGLCreateContext failed (\(ce.rawValue))" }
        cgl = ctx
        guard CGLSetCurrentContext(ctx) == kCGLNoError else { return "CGLSetCurrentContext failed" }
        glGenTextures(1, &tex)
        glBindTexture(GLenum(GL_TEXTURE_2D), tex)
        glTexImage2D(GLenum(GL_TEXTURE_2D), 0, GLint(GL_RGBA16), GLsizei(width), GLsizei(height), 0, GLenum(GL_RGBA), GLenum(GL_UNSIGNED_SHORT), nil)
        glTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_MIN_FILTER), GL_NEAREST)
        glTexParameteri(GLenum(GL_TEXTURE_2D), GLenum(GL_TEXTURE_MAG_FILTER), GL_NEAREST)
        glBindTexture(GLenum(GL_TEXTURE_2D), 0)
        glGenFramebuffers(1, &fbo)
        glBindFramebuffer(GLenum(GL_FRAMEBUFFER), fbo)
        glFramebufferTexture2D(GLenum(GL_FRAMEBUFFER), GLenum(GL_COLOR_ATTACHMENT0), GLenum(GL_TEXTURE_2D), tex, 0)
        let status = glCheckFramebufferStatus(GLenum(GL_FRAMEBUFFER))
        glBindFramebuffer(GLenum(GL_FRAMEBUFFER), 0)
        guard status == GLenum(GL_FRAMEBUFFER_COMPLETE) else { return "the \(width)x\(height) RGBA16 framebuffer is incomplete (0x\(String(status, radix: 16)))" }
        guard let gl = dlopen("/System/Library/Frameworks/OpenGL.framework/OpenGL", RTLD_LAZY | RTLD_LOCAL) else { return "OpenGL.framework could not be opened for mpv's GL loader" }
        glLib = gl
        // mpv_opengl_init_params { get_proc_address, get_proc_address_ctx } (render_gl.h)
        let ip = UnsafeMutableRawPointer.allocate(byteCount: 16, alignment: 8)
        ip.storeBytes(of: unsafeBitCast(Self.getProcAddress, to: UnsafeMutableRawPointer.self), toByteOffset: 0, as: UnsafeMutableRawPointer.self)
        ip.storeBytes(of: gl, toByteOffset: 8, as: UnsafeMutableRawPointer.self)
        initParams = ip
        apiType = strdup("opengl")
        // The look needs the gpu-next renderer (libplacebo: //!PARAM, inline //!TEXTURE; owner run 2026-11-30 22:08 showed the gpu renderer refusing them). render.h: an omitted
        // renderer silently becomes "gpu" when gpu-next does not initialize; asked for by name, create fails instead. No silent fallback.
        rendererName = strdup("gpu-next")
        let cp = Self.params(4)
        Self.setParam(cp, 0, Self.paramAPIType, apiType.map { UnsafeMutableRawPointer($0) })
        Self.setParam(cp, 1, Self.paramOpenGLInit, ip)
        Self.setParam(cp, 2, Self.paramRenderer, rendererName.map { UnsafeMutableRawPointer($0) })
        Self.setParam(cp, 3, Self.paramInvalid, nil)
        createParams = cp
        var r: OpaquePointer?
        let rc = lib.renderCreate(&r, mpv, cp)
        guard rc >= 0, let r else { return "mpv_render_context_create failed: \(lib.describe(rc))" }
        rctx = r
        lib.renderSetUpdateCallback(r, Self.onUpdate, Unmanaged.passUnretained(self).toOpaque())
        // mpv_opengl_fbo { fbo, w, h, internal_format } and the surface depth (16 bits per channel) for every render
        let fp = UnsafeMutableRawPointer.allocate(byteCount: 16, alignment: 8)
        fp.storeBytes(of: Int32(fbo), toByteOffset: 0, as: Int32.self)
        fp.storeBytes(of: Int32(width), toByteOffset: 4, as: Int32.self)
        fp.storeBytes(of: Int32(height), toByteOffset: 8, as: Int32.self)
        fp.storeBytes(of: Int32(GL_RGBA16), toByteOffset: 12, as: Int32.self)
        fboParam = fp
        let dp = UnsafeMutableRawPointer.allocate(byteCount: 8, alignment: 8)
        dp.storeBytes(of: Int32(16), toByteOffset: 0, as: Int32.self)
        depthParam = dp
        let rp = Self.params(3)
        Self.setParam(rp, 0, Self.paramOpenGLFBO, fp)
        Self.setParam(rp, 1, Self.paramDepth, dp)
        Self.setParam(rp, 2, Self.paramInvalid, nil)
        renderParams = rp
        return nil
    }

    private static func params(_ n: Int) -> UnsafeMutableRawPointer {
        let p = UnsafeMutableRawPointer.allocate(byteCount: 16 * n, alignment: 8)
        p.initializeMemory(as: UInt8.self, repeating: 0, count: 16 * n)
        return p
    }
    /// mpv_render_param { enum mpv_render_param_type type; void *data; } = 16 bytes on arm64.
    private static func setParam(_ buf: UnsafeMutableRawPointer, _ i: Int, _ type: Int32, _ data: UnsafeMutableRawPointer?) {
        buf.storeBytes(of: type, toByteOffset: i * 16, as: Int32.self)
        buf.storeBytes(of: data, toByteOffset: i * 16 + 8, as: UnsafeMutableRawPointer?.self)
    }

    /// Renders the current frame into the FBO. No flip: an FBO target is not the flipped default framebuffer (render.h MPV_RENDER_PARAM_FLIP_Y), so row 0 of the read is the top row.
    private func renderOnce() -> Bool {
        let rc = lib.renderRender(rctx, renderParams)
        if rc < 0 { lastError = lib.describe(rc); return false }
        return true
    }

    /// Readback cost since the last call: glReadPixels blocks until the render is done, and that wait is a stage of its own.
    func takeReadbackCost() -> (ms: Double, frames: Int) {
        cond.lock(); defer { cond.unlock() }
        let r = (readbackMs, readbackFrames); readbackMs = 0; readbackFrames = 0; return r
    }

    private func readPixels() -> Data? {
        var out = Data(count: width * height * 8)
        glBindFramebuffer(GLenum(GL_FRAMEBUFFER), fbo)
        glPixelStorei(GLenum(GL_PACK_ALIGNMENT), 1)
        out.withUnsafeMutableBytes { glReadPixels(0, 0, GLsizei(width), GLsizei(height), GLenum(GL_RGBA), GLenum(GL_UNSIGNED_SHORT), $0.baseAddress) }
        let err = glGetError()
        glPixelStorei(GLenum(GL_PACK_ALIGNMENT), 4)
        glBindFramebuffer(GLenum(GL_FRAMEBUFFER), 0)
        guard err == GLenum(GL_NO_ERROR) else { lastError = "glReadPixels error 0x\(String(err, radix: 16))"; return nil }
        return out
    }

    private func tearDown() {
        if let r = rctx { lib.renderFree(r); rctx = nil }   // before the core is destroyed (render.h lifecycle); the producer destroys the core only after this thread exited
        if fbo != 0 { glDeleteFramebuffers(1, &fbo); fbo = 0 }
        if tex != 0 { glDeleteTextures(1, &tex); tex = 0 }
        if let c = cgl { CGLSetCurrentContext(nil); CGLDestroyContext(c); cgl = nil }
        for p in [createParams, initParams, renderParams, fboParam, depthParam] { p?.deallocate() }
        createParams = nil; initParams = nil; renderParams = nil; fboParam = nil; depthParam = nil
        if let a = apiType { free(a); apiType = nil }
        if let a = rendererName { free(a); rendererName = nil }
    }

    private func checkAlive() throws {
        if let f = failure { throw ExportMpvRenderError.frame("libmpv frame path: \(f)") }
        if exited { throw ExportMpvRenderError.frame("libmpv frame path: the render thread has ended") }
    }

    /// Waits until the renderer has had nothing to draw for `ms` milliseconds (no pending update, no render in that window): the frame mpv last announced is in the FBO.
    func waitQuiet(ms: Double, timeout: Double, cancelled: () -> Bool) throws {
        let end = Date().addingTimeInterval(timeout)
        cond.lock(); defer { cond.unlock() }
        while true {
            try checkAlive()
            if !wake && !captureWanted && ProcessInfo.processInfo.systemUptime - lastRenderAt >= ms / 1000 { return }
            if cancelled() { throw ExportPipelineError.stopped }
            if Date() > end { throw ExportMpvRenderError.frame("libmpv frame path: the renderer did not settle within \(Int(timeout))s") }
            _ = cond.wait(until: Date().addingTimeInterval(0.003))
        }
    }

    /// Renders the current frame once more and returns its pixels: RGBA, 16 bits per channel, native (little) endian, top row first, stride width x 8.
    func capture(timeout: Double, cancelled: () -> Bool) throws -> Data {
        let end = Date().addingTimeInterval(timeout)
        cond.lock(); defer { cond.unlock() }
        captureData = nil; captureWanted = true; cond.broadcast()
        while captureWanted {
            try checkAlive()
            if cancelled() { captureWanted = false; throw ExportPipelineError.stopped }
            if Date() > end { captureWanted = false; throw ExportMpvRenderError.frame("libmpv frame path: no frame readback within \(Int(timeout))s") }
            _ = cond.wait(until: Date().addingTimeInterval(0.01))
        }
        guard let d = captureData, d.count == width * height * 8 else { throw ExportMpvRenderError.frame("libmpv frame path: frame readback failed: \(lastError)") }
        return d
    }

    var renderCount: Int { cond.lock(); defer { cond.unlock() }; return renders }

    /// Asks the render thread to free the render context and end; true when it ended within `timeout`.
    func stop(timeout: Double) -> Bool {
        let end = Date().addingTimeInterval(timeout)
        cond.lock(); defer { cond.unlock() }
        stopping = true; cond.broadcast()
        while !exited { if !cond.wait(until: end) { break } }
        return exited
    }
}

public final class ExportLibmpvRenderSource: ExportMpvFrameSource {
    public typealias Config = ExportMpvProcessSource.Config
    /// A frame counts as presented when the renderer had nothing new to draw for this long after mpv reported the frame's time (measured, not proven: the stale-frame check backs it).
    static let quietMs = 15.0
    private static let eventPlaybackRestart: Int32 = 21, eventShutdown: Int32 = 1   // client.h mpv_event_id

    private let cfg: Config
    private let libmpvPath: String
    private let diag: (String) -> Void
    private let lock = NSLock()
    private let handleLock = NSLock()
    private var lib: ExportLibmpvLibrary?
    private var handle: OpaquePointer?                 // under handleLock
    private var restarts = 0                           // under handleLock: MPV_EVENT_PLAYBACK_RESTART seen
    private var renderer: ExportLibmpvRenderThread?
    private var dir: String?, socketPath: String?
    private var look: PhotonLookSnapshot?
    private var width = 0, height = 0, index = 0, requestId = 0
    private var cancelled = false, closed = false, closing = false, opened = false
    private var lastTimePos: Double?
    private var heldTail = 0, settleFrames = 0, staleRetries = 0
    private var optsMap: [String: String] = [:], bucketKey: String?
    private var shaderDigests: [String: String] = [:]
    private var previousFrame: Data?
    private var costStep = 0.0, costShot = 0.0, costFrames = 0

    public init(config: Config, libmpvPath: String, diag: @escaping (String) -> Void) { self.cfg = config; self.libmpvPath = libmpvPath; self.diag = diag }

    /// vendor/mpv/bin/mpv -> vendor/mpv/lib/libmpv.2.dylib (the owner's vendor layout, 2026-11-30 listing: vendor/mpv/{bin,lib}).
    public static func libmpvPath(forMpvBinary mpvPath: String) -> String {
        (((mpvPath as NSString).deletingLastPathComponent as NSString).deletingLastPathComponent as NSString).appendingPathComponent("lib/libmpv.2.dylib")
    }

    public var closePending: Bool { lock.lock(); defer { lock.unlock() }; return closing }

    /// The render instance's options: ExportMpvProcessSource's launch recipe minus the window (vo=libmpv draws only into our FBO). Set before mpv_initialize and again after it,
    /// because a config file read at initialize may override them (mpv.conf can name vo=gpu-next).
    static func runtimeOptions(_ look: PhotonLookSnapshot) -> [(String, String)] {
        var o: [(String, String)] = [("vo", "libmpv"), ("target-trc", "srgb"), ("target-peak", "auto"), ("icc-profile-auto", "no"), ("dither-depth", "no"), ("ao", "null"),
                                     ("keep-open", "always"), ("pause", "yes"), ("rebase-start-time", "no"), ("save-position-on-quit", "no"), ("cache", "no"), ("hr-seek", "yes"),
                                     // hwdec=no (21:44 owner run: with hwdec=videotoolbox the probe read two byte-identical frames; VideoToolbox interop into an offscreen CGL context is the
                                     // first suspect; software decode needs no interop). Read back as hwdec-current in the "instance up" row.
                                     ("hwdec", "no")]
        for (k, v) in ExportMpvLook.fixedOptions { o.append((k, v)) }
        for key in ["video-crop", "video-rotate", "video-aspect-override"] { if let v = look.properties[key], !v.isEmpty { o.append((key, v)) } }
        // 3D: the vr180-look shader fills the whole output with both eyes. The player turns keepaspect off for it (vr180-look.lua) and so does this
        // instance, or mpv would letterbox the 2:1 frame into the film aspect and squeeze both eyes (the png path already runs --keepaspect=no).
        let sf = ExportMpvLook.stereoFactor(look: look)
        if sf.w != 1 || sf.h != 1 { o.append(("keepaspect", "no")) }
        return o
    }

    // MARK: lifecycle

    public func open(path: String, look: PhotonLookSnapshot, width: Int, height: Int) throws {
        lock.lock(); guard !opened, !closed else { lock.unlock(); throw ExportMpvRenderError.wrongState("render instance already opened or closed") }; opened = true; lock.unlock()
        guard width > 0, height > 0, !cfg.ptsTicks.isEmpty, cfg.durationTicks.count == cfg.ptsTicks.count else { throw ExportMpvRenderError.frame("no raster or no planned frames") }
        let lib = try ExportLibmpvLibrary.load(path: libmpvPath)
        let d = NSTemporaryDirectory() + "gor-xl-" + String(UUID().uuidString.prefix(8))
        try FileManager.default.createDirectory(atPath: d, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        let sock = d + "/i.sock"
        guard sock.utf8.count < 100 else { try? FileManager.default.removeItem(atPath: d); throw ExportMpvRenderError.frame("ipc socket path is too long for a unix socket") }
        guard let h = lib.create() else { try? FileManager.default.removeItem(atPath: d); throw ExportMpvRenderError.frame("libmpv frame path: mpv_create returned NULL") }
        handleLock.lock(); handle = h; handleLock.unlock()
        lock.lock(); self.lib = lib; dir = d; socketPath = sock; self.look = look; self.width = width; self.height = height; lock.unlock()
        do {
            let initOnly: [(String, String)] = [("config", "yes"), ("config-dir", cfg.configDir), ("input-ipc-server", sock), ("load-scripts", "no"), ("idle", "yes"),
                                                ("msg-level", "all=warn,shader=v,vo=v,vd=v"), ("log-file", d + "/render-mpv.log")]
            for (k, v) in initOnly + Self.runtimeOptions(look) {
                let rc = lib.setOption(h, k, v)
                guard rc >= 0 else { throw ExportMpvRenderError.frame("libmpv frame path: option \(k)=\(v) refused: \(lib.describe(rc))") }
            }
            let rc = lib.initialize(h)
            guard rc >= 0 else { throw ExportMpvRenderError.frame("libmpv frame path: mpv_initialize failed: \(lib.describe(rc))") }
            let end = Date().addingTimeInterval(cfg.frameTimeoutSeconds)
            while !FileManager.default.fileExists(atPath: sock) {
                if Date() > end || isCancelled { throw ExportMpvRenderError.frame("libmpv frame path: the instance has no ipc socket") }
                usleep(20_000)
            }
            for (k, v) in Self.runtimeOptions(look) { _ = try command(["set_property_string", k, v]) }
            let vo = try propertyString("vo")
            guard vo == "libmpv" else { throw ExportMpvRenderError.lookNotApplied(property: "vo", wanted: "libmpv", got: vo) }
            let r = ExportLibmpvRenderThread(lib: lib, mpv: h, width: width, height: height)
            lock.lock(); renderer = r; lock.unlock()
            try r.start(timeout: cfg.frameTimeoutSeconds)
            drainEvents()
            let before = restartCount()
            _ = try command(["loadfile", path])
            try waitRestart(after: before, what: "the file did not show its first frame")
            while true {
                if isCancelled { throw ExportPipelineError.stopped }
                if let v = try? propertyString("time-pos"), Double(v) != nil, (try? propertyString("pause")) == "yes", (try? propertyString("idle-active")) == "no" { break }
                if Date() > end { throw ExportMpvRenderError.frame("libmpv frame path: the instance did not load the file within \(Int(cfg.frameTimeoutSeconds))s") }
                drainEvents(); usleep(30_000)
            }
            try applyLook(look)
            try pinPlayingState()
            let hw = (try? propertyString("hwdec-current")) ?? "unknown"
            let cvo = (try? propertyString("current-vo")) ?? "unknown"
            let ver = (try? propertyString("mpv-version")) ?? "unknown"
            diag("export-render: libmpv instance up lib=\(lib.path) mpv=\(ver) renderer=gpu-next(asked by name) vo=\(cvo) hwdec=\(hw) dir=\(d) frames=\(cfg.ptsTicks.count) raster=\(width)x\(height) (OpenGL FBO RGBA16)")
            try probeShadersApply(look: look)
        } catch {
            // The instance's own log lives in the temp dir that close() removes: copy its last lines into the diag first (21:44 run left nothing to read).
            if let text = try? String(contentsOfFile: d + "/render-mpv.log", encoding: .utf8) {
                let lines = text.split(separator: "\n", omittingEmptySubsequences: true)
                for line in lines.suffix(60) { diag("export-render: libmpv log | " + String(line.prefix(400))) }
                diag("export-render: libmpv log end (\(lines.count) lines, last \(min(60, lines.count)) shown)")
            } else {
                diag("export-render: libmpv log not readable at \(d)/render-mpv.log")
            }
            close()
            throw error
        }
    }

    public func cancel() { lock.lock(); cancelled = true; lock.unlock() }
    private var isCancelled: Bool { lock.lock(); defer { lock.unlock() }; return cancelled }

    /// Terminal, idempotent, returns at once: the render thread frees the render context first, then the core is destroyed (render.h lifecycle), then the temp directory goes.
    public func close() {
        lock.lock(); if closed { lock.unlock(); return }; closed = true; closing = true; cancelled = true
        let r = renderer, lib = self.lib; lock.unlock()
        DispatchQueue.global().async { [self] in
            let ended = r?.stop(timeout: 5) ?? true
            handleLock.lock(); let h = handle; handle = nil; handleLock.unlock()
            if let h, let lib {
                if ended { lib.terminateDestroy(h) }
                else { diag("export-render: libmpv render thread did not end within 5 s; the core is not destroyed while its render context may still be in use (render.h lifecycle)") }
            }
            removeDir()
            lock.lock(); closing = false; lock.unlock()
        }
    }

    private func removeDir() { lock.lock(); let d = dir; dir = nil; lock.unlock(); if let d { try? FileManager.default.removeItem(atPath: d) } }

    // MARK: events (producer thread; the core keeps one event queue per handle)

    private func drainEvents() {
        handleLock.lock(); defer { handleLock.unlock() }
        guard let h = handle, let lib = currentLib() else { return }
        while let e = lib.waitEvent(h, 0) {
            let id = e.load(as: Int32.self)   // mpv_event.event_id is the first field (client.h)
            if id == 0 { break }
            if id == Self.eventPlaybackRestart { restarts += 1 }
        }
    }
    private func currentLib() -> ExportLibmpvLibrary? { lock.lock(); defer { lock.unlock() }; return lib }
    private func restartCount() -> Int { handleLock.lock(); defer { handleLock.unlock() }; return restarts }

    /// Waits for MPV_EVENT_PLAYBACK_RESTART after `before` (a load or seek finished and its frame went to the VO), then for the renderer to have drawn it.
    private func waitRestart(after before: Int, what: String) throws {
        let end = Date().addingTimeInterval(cfg.frameTimeoutSeconds)
        while true {
            if isCancelled { throw ExportPipelineError.stopped }
            drainEvents()
            if restartCount() > before { break }
            if Date() > end { throw ExportMpvRenderError.frame("libmpv frame path: \(what) within \(Int(cfg.frameTimeoutSeconds))s") }
            usleep(2_000)
        }
        guard let r = currentRenderer() else { throw ExportMpvRenderError.wrongState("no renderer") }
        try r.waitQuiet(ms: Self.quietMs, timeout: cfg.frameTimeoutSeconds, cancelled: { self.isCancelled })
    }
    private func currentRenderer() -> ExportLibmpvRenderThread? { lock.lock(); defer { lock.unlock() }; return renderer }

    /// An exact seek to `seconds`, shown and drawn. A shader or option change made before it is applied to the frame it shows: the VO handles the option change before it draws a later frame.
    private func seekAndShow(_ seconds: Double) throws {
        drainEvents()
        let before = restartCount()
        _ = try command(["seek", String(format: "%.6f", seconds), "absolute+exact"])
        try waitRestart(after: before, what: "the seek to \(seconds)s did not show a frame")
        lastTimePos = try Double(propertyString("playback-time"))
    }

    // MARK: IPC (one connection per command; replies matched by request_id), as ExportMpvProcessSource

    private func command(_ args: [Any], timeout: Double = 10) throws -> [String: Any] {
        lock.lock(); requestId += 1; let rid = requestId; let sock = socketPath; lock.unlock()
        guard let sock, let data = try? JSONSerialization.data(withJSONObject: ["command": args, "request_id": rid] as [String: Any]), let line = String(data: data, encoding: .utf8) else { throw ExportMpvRenderError.frame("ipc command could not be formed") }
        for reply in IPCClient.socketRoundtrip(path: sock, payload: line, timeout: timeout) {
            guard let jd = reply.data(using: .utf8), let obj = (try? JSONSerialization.jsonObject(with: jd)) as? [String: Any], (obj["request_id"] as? Int) == rid else { continue }
            guard (obj["error"] as? String) == "success" else { throw ExportMpvRenderError.frame("mpv refused \(args.first ?? "?") \(args.dropFirst().first ?? ""): \(obj["error"] as? String ?? "no error field")") }
            return obj
        }
        throw ExportMpvRenderError.frame("no reply from the libmpv render instance for \(args.first ?? "?")")
    }

    private func propertyString(_ name: String) throws -> String {
        let r = try command(["get_property_string", name])
        guard let s = r["data"] as? String else { throw ExportMpvRenderError.frame("property \(name) has no string value") }
        return s
    }

    public func readback(property: String) throws -> String {
        let r = try command(["get_property", property])
        guard let text = ExportMpvProcessSource.canonicalString(r["data"]) else { throw ExportMpvRenderError.frame("property \(property) has a value type the look cannot compare") }
        return text
    }

    // MARK: look (same order and checks as ExportMpvProcessSource)

    private func applyLook(_ look: PhotonLookSnapshot) throws {
        let order = ["glsl-shader-opts", "glsl-shaders"] + look.properties.keys.filter { $0 != "glsl-shader-opts" && $0 != "glsl-shaders" }.sorted()
        for name in order {
            guard let value = look.properties[name], !value.isEmpty else { continue }
            if name == "glsl-shaders" {
                guard let data = value.data(using: .utf8), let list = (try? JSONSerialization.jsonObject(with: data)) as? [String], !list.isEmpty else { throw ExportMpvRenderError.frame("glsl-shaders is not a JSON array of paths") }
                for path in list {
                    let resolved = path.hasPrefix("~~/") ? cfg.configDir + "/" + path.dropFirst(3) : path
                    guard resolved.hasPrefix("/"), let digest = ExportMpvProcessSource.fileDigest(resolved) else { throw ExportMpvRenderError.frame("shader file \(path) cannot be resolved or read: the look cannot be reproduced") }
                    shaderDigests[resolved] = digest
                }
                _ = try command(["set_property", name, list])
            } else if name == "glsl-shader-opts" {
                guard let data = value.data(using: .utf8), let map = (try? JSONSerialization.jsonObject(with: data)) as? [String: String] else { throw ExportMpvRenderError.frame("glsl-shader-opts is not a JSON object of strings") }
                optsMap = map
                bucketKey = map.keys.first { $0.hasSuffix("GR_ANIM_BUCKET") }
                _ = try command(["set_property", name, map])
            } else {
                do { _ = try command(["set_property", name, ExportMpvLook.nativeValue(value)]) }
                catch let first as ExportMpvRenderError {
                    do { _ = try command(["set_property_string", name, value]) }
                    catch let second as ExportMpvRenderError { throw ExportMpvRenderError.frame("look property \(name)=\(value) refused by mpv as native value (\(first)) and as text (\(second))") }
                }
            }
        }
        diag("export-render: libmpv look applied properties=\(order.filter { (look.properties[$0] ?? "").isEmpty == false }.joined(separator: ",")) shaderFiles=\(shaderDigests.count)")
    }

    private func pinPlayingState() throws {
        guard let playing = cfg.playing else { return }
        if playing.vfJSON.isEmpty { _ = try command(["set_property", "vf", [Any]()]) }
        else if let list = (try? JSONSerialization.jsonObject(with: Data(playing.vfJSON.utf8))) as? [Any] { _ = try command(["set_property", "vf", list]) }
        else { throw ExportMpvRenderError.frame("the playing vf chain is not a JSON array") }
        if !playing.cscale.isEmpty { _ = try command(["set_property", "cscale", playing.cscale]) }
        try checkPlayingState()
        diag("export-render: libmpv pinned vf=\(playing.vfJSON.isEmpty ? "none" : String(playing.vfJSON.prefix(160))) cscale=\(playing.cscale.isEmpty ? "unset on the playing mpv (not pinned)" : playing.cscale)")
    }

    private func checkPlayingState() throws {
        if let playing = cfg.playing {
            let vf = try readback(property: "vf")
            let wantedVF = playing.vfJSON.isEmpty ? "" : ((try? JSONSerialization.jsonObject(with: Data(playing.vfJSON.utf8))).flatMap { ExportMpvProcessSource.canonicalString($0) } ?? playing.vfJSON)
            guard vf == wantedVF else { throw ExportMpvRenderError.lookNotApplied(property: "vf", wanted: String(playing.vfJSON.prefix(200)), got: String(vf.prefix(200))) }
            if !playing.cscale.isEmpty {
                let cs = try readback(property: "cscale")
                guard cs == playing.cscale else { throw ExportMpvRenderError.lookNotApplied(property: "cscale", wanted: playing.cscale, got: cs) }
            }
        }
        if let look { try ExportMpvLook.verify(look: look, readback: { try self.readback(property: $0) }) }
    }

    private func checkShadersUnchanged() throws {
        try checkPlayingState()
        for (path, digest) in shaderDigests where ExportMpvProcessSource.fileDigest(path) != digest { throw ExportMpvRenderError.frame("shader file \(path) changed on disk during the export: the look moved") }
    }

    // MARK: frames

    private func seconds(_ ticks: Int64) -> Double { Double(ticks) * Double(cfg.timeBase.num) / Double(cfg.timeBase.den) }
    private func ms(_ t: Date) -> Double { Date().timeIntervalSince(t) * 1000 }

    /// Grain clock (199eo item 2), as ExportMpvProcessSource: GR_ANIM_BUCKET for this frame's pts. Set BEFORE the frame is shown, so the VO applies it before drawing that frame.
    /// Returns whether the bucket changed (an unchanged value is not sent again).
    private func setBucket(pts: Int64) throws -> Bool {
        guard cfg.grainRate > 0 else { return false }
        let key = bucketKey ?? "photon-grain/GR_ANIM_BUCKET"
        let text = ExportMpvLook.bucketText(ExportMpvLook.grainBucket(seconds: seconds(pts), rate: cfg.grainRate, offset: cfg.grainOffset))
        guard optsMap[key] != text else { return false }
        optsMap[key] = text
        _ = try command(["set_property", "glsl-shader-opts", optsMap])
        return true
    }

    public func nextFrame() throws -> ExportMpvRawFrame? {
        if isCancelled { throw ExportPipelineError.stopped }
        guard let r = currentRenderer() else { throw ExportMpvRenderError.wrongState("render instance not open") }
        let i = index
        if i >= cfg.ptsTicks.count { try checkShadersUnchanged(); return nil }
        let planned = seconds(cfg.ptsTicks[i])
        let tStep = Date()
        let bucketMoved = try setBucket(pts: cfg.ptsTicks[i])
        var held = false
        if i == 0 {
            try seekAndShow(planned)
        } else {
            _ = try command(["frame-step"])
            let end = Date().addingTimeInterval(cfg.frameTimeoutSeconds)
            // frame-step can stall on the last frames of a file (owner run 2026-11-28): after 2 s seek exactly to the planned pts once; at the end of the file hold the frame, as a player does
            var seekAt: Date? = Date().addingTimeInterval(2)
            while true {
                if isCancelled { throw ExportPipelineError.stopped }
                drainEvents()
                if let t = try Double(propertyString("playback-time")), t != lastTimePos { lastTimePos = t; break }
                if let s = seekAt, Date() > s {
                    if i == cfg.ptsTicks.count - 1 || (try? propertyString("eof-reached")) == "yes" {
                        heldTail += 1
                        if heldTail > 3 { throw ExportMpvRenderError.frame("frame \(i): mpv is at end of file with \(cfg.ptsTicks.count - i) planned frames left") }
                        held = true; break
                    }
                    try seekAndShow(planned); seekAt = nil; break
                }
                if Date() > end { throw ExportMpvRenderError.frame("frame \(i) did not arrive within \(Int(cfg.frameTimeoutSeconds))s (frame-step, then seek to \(planned)s)") }
                usleep(2_000)
            }
            try r.waitQuiet(ms: Self.quietMs, timeout: cfg.frameTimeoutSeconds, cancelled: { self.isCancelled })
        }
        lock.lock(); costStep += ms(tStep); lock.unlock()
        if !held, let t = lastTimePos, abs(t - planned) > max(0.001, Double(cfg.timeBase.num) / Double(cfg.timeBase.den)) {
            throw ExportMpvRenderError.frame("frame \(i): instance time \(t)s is not the planned \(planned)s")
        }
        if i % 50 == 0 { try checkShadersUnchanged() }
        let tShot = Date()
        var data = try r.capture(timeout: cfg.frameTimeoutSeconds, cancelled: { self.isCancelled })
        // Stale-frame check: the grain clock moved, so this frame must differ from the previous one; equal bytes mean the FBO still held the previous frame. One settle and retry, then fail closed.
        if bucketMoved, let prev = previousFrame, data == prev {
            staleRetries += 1
            usleep(50_000)
            try r.waitQuiet(ms: Self.quietMs * 4, timeout: cfg.frameTimeoutSeconds, cancelled: { self.isCancelled })
            data = try r.capture(timeout: cfg.frameTimeoutSeconds, cancelled: { self.isCancelled })
            diag("export-render: libmpv frame \(i) equalled frame \(i - 1) with the grain clock moved; re-read after a settle (stale re-reads so far: \(staleRetries))")
            guard data != prev else { throw ExportMpvRenderError.frame("frame \(i): the libmpv renderer returned the previous frame although the grain clock moved") }
        }
        // Settle check on frame 0 and every 50th (199eo item 6): a second read of the same frame must be byte-identical.
        if i % 50 == 0 {
            var attempts = 0
            while true {
                let again = try r.capture(timeout: cfg.frameTimeoutSeconds, cancelled: { self.isCancelled })
                if again == data { break }
                attempts += 1
                guard attempts <= 3 else { throw ExportMpvRenderError.frame("frame \(i) did not settle: four consecutive libmpv reads differ (a per-render random shader seed would do this)") }
                usleep(50_000); data = again
            }
            settleFrames += 1
            diag("export-render: libmpv settle checks=\(settleFrames) at frame \(i) retries=\(attempts) renders=\(r.renderCount)")
        }
        previousFrame = data
        lock.lock(); costShot += ms(tShot); costFrames += 1; index += 1; lock.unlock()
        var frame = ExportMpvRawFrame(layout: .rgba64le, data: data, stride: width * 8, width: width, height: height, pts: cfg.ptsTicks[i])
        frame.duration = cfg.durationTicks[i]
        return frame
    }

    /// Totals since the last call: frame-step+settle, render+readback (the "screenshot" column), decode 0 (there is none), frames.
    /// The readback inside that column, drained separately: glReadPixels blocks until the GPU has drawn, so the row can
    /// report render and readback as two disjoint stages instead of one opaque "screenshot" number.
    public func takeReadbackCost() -> (ms: Double, frames: Int)? { currentRenderer()?.takeReadbackCost() }

    public func takeCost() -> (step: Double, shot: Double, decode: Double, frames: Int)? {
        lock.lock(); defer { lock.unlock(); costStep = 0; costShot = 0; costFrames = 0 }
        return (costStep, costShot, 0, costFrames)
    }

    // MARK: probe

    /// As ExportMpvProcessSource.probeShadersApply, on this renderer: frame 0 with the look, then with glsl-shaders cleared; a look with shaders whose two frames are byte-identical fails
    /// the job. Every change is followed by an exact seek to frame 0, so the frame that is read is drawn after the change.
    func probeShadersApply(look: PhotonLookSnapshot) throws {
        let wanted = look.properties["glsl-shaders"] ?? ""
        let got = try readback(property: "glsl-shaders")
        diag("export-render: libmpv probe glsl-shaders wanted=\(wanted) readback=\(got)")
        guard !wanted.isEmpty else { diag("export-render: libmpv probe skipped, the look has no shaders"); return }
        guard let r = currentRenderer() else { throw ExportMpvRenderError.wrongState("no renderer") }
        let t0 = seconds(cfg.ptsTicks[0])
        _ = try setBucket(pts: cfg.ptsTicks[0])
        try seekAndShow(t0)
        let withLook = try r.capture(timeout: cfg.frameTimeoutSeconds, cancelled: { self.isCancelled })
        _ = try command(["set_property", "glsl-shaders", [Any]()])
        try seekAndShow(t0)
        let without = try r.capture(timeout: cfg.frameTimeoutSeconds, cancelled: { self.isCancelled })
        guard let wantedList = (try? JSONSerialization.jsonObject(with: Data(wanted.utf8))) as? [String] else { throw ExportMpvRenderError.frame("glsl-shaders is not a JSON array of paths") }
        _ = try command(["set_property", "glsl-shaders", wantedList])
        let a = ExportMpvRawFrame(layout: .rgba64le, data: withLook, stride: width * 8, width: width, height: height, pts: cfg.ptsTicks[0])
        let b = ExportMpvRawFrame(layout: .rgba64le, data: without, stride: width * 8, width: width, height: height, pts: cfg.ptsTicks[0])
        let (diff, maxAbs) = ExportMpvProcessSource.diffCount(a, b)
        diag("export-render: libmpv probe frame0 with-look vs shaders-cleared differing samples=\(diff) maxAbs=\(maxAbs) renders=\(r.renderCount)")
        diag("export-render: libmpv probe with-look \(Self.stats(withLook)) | shaders-cleared \(Self.stats(without))")
        let restored = try readback(property: "glsl-shaders")
        guard restored == got else { throw ExportMpvRenderError.lookNotApplied(property: "glsl-shaders", wanted: got, got: restored) }
        guard diff > 0 else { throw ExportMpvRenderError.frame("the look's shaders did not change the libmpv frame: the look would not be baked") }
        lastTimePos = nil
    }

    /// What a read frame holds (rgba64le samples): zero samples, max sample, mean of R/G/B/A in 0..65535. All zero = the FBO was never drawn; equal non-zero = drawn without the look.
    static func stats(_ d: Data) -> String {
        var zero = 0, maxv: UInt16 = 0
        var sum = [UInt64](repeating: 0, count: 4)
        d.withUnsafeBytes { raw in
            let s = raw.bindMemory(to: UInt16.self)
            for i in 0..<s.count {
                let v = UInt16(littleEndian: s[i])
                if v == 0 { zero += 1 }
                if v > maxv { maxv = v }
                sum[i & 3] += UInt64(v)
            }
        }
        let px = max(1, d.count / 8)
        return "zeroSamples=\(zero)/\(d.count / 2) max=\(maxv) meanRGBA=\(sum.map { String($0 / UInt64(px)) }.joined(separator: ","))"
    }
}

/// The frame source the encode menu chose (EXPORT-PLAN step 2): "libmpv" = ExportLibmpvRenderSource, anything else = ExportMpvProcessSource (the png path, unchanged). No fallback:
/// the libmpv source fails the run by name when its dylib is missing or refuses. Kept out of ExportUI's ExportStartInputs expression so the type checker sees it on its own.
enum ExportFrameSourceChoice {
    static func make(framePath: String, config: ExportMpvProcessSource.Config, mpvPath: String, diag: @escaping (String, String) -> Void) -> ExportMpvFrameSource {
        if framePath == "libmpv" {
            let lib = ExportLibmpvRenderSource.libmpvPath(forMpvBinary: mpvPath)
            diag("render-plan", "frame path libmpv (render API, OpenGL FBO, vo=libmpv) lib=\(lib); no fallback to png")
            return ExportLibmpvRenderSource(config: config, libmpvPath: lib, diag: { diag("render-source", $0) })
        }
        diag("render-plan", "frame path png (window screenshot)")
        return ExportMpvProcessSource(config: config, diag: { diag("render-source", $0) })
    }
}

#endif
