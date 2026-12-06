// Camera/Pip.swift
// Camera PiP: the live camera in a small always-on-top window while a film plays (helper writer, app server, window).
// Uses: Accelerate, AppKit, CoreVideo, Darwin, Foundation, QuartzCore, App, Camera
// Engine: none
import Accelerate
import AppKit
import CoreVideo
import Darwin
import Foundation
import QuartzCore

// Set camera-pip (owner order 2026-12-05 23:47: "the camera in PiP while a film plays, now, not later"; CAMERA.md set 4: "the camera
// in a small always-on-top window while a film plays (a second, scaled stream from the helper)").
// One device owner stays the camera helper. For the window it sends a SECOND stream, scaled down to at most
// `CameraPipFormat.maxWidth` pixels wide and at most `CameraPipFormat.fps` frames a second, over one loopback TCP connection
// to a listener this process opens (port 0, 127.0.0.1). The stream is a 12 byte header (magic GPIP, width and height as
// little endian UInt32) and then raw BGRA frames of exactly width x height x 4 bytes; a size change reconnects with a new
// header. mpv and its stream are not touched, so the pip works over any film and does not change the camera view.
// Cost (measured by the log lines below): one vImage scale per sent frame in the helper (720p to 480 wide, about 1 ms), 20 fps
// x 480x270x4 = about 10 MB/s over loopback, one CGImage per drawn frame in the app, no timers; nothing runs while the pip is off.

/// Wire format and window geometry. Pure, pinned by CameraPipChecks.
enum CameraPipFormat {
    static let magic: [UInt8] = [0x47, 0x50, 0x49, 0x50]   // "GPIP"
    static let headerBytes: Int = 12
    static let maxWidth: Int = 480
    static let fps: Double = 20
    static let minInterval: CFTimeInterval = 1.0 / fps
    static let limit: Int = 2048                           // largest accepted width or height of the stream

    static func header(width: Int, height: Int) -> [UInt8] {
        var out: [UInt8] = magic
        for value in [UInt32(width), UInt32(height)] {
            out.append(UInt8(truncatingIfNeeded: value))
            out.append(UInt8(truncatingIfNeeded: value >> 8))
            out.append(UInt8(truncatingIfNeeded: value >> 16))
            out.append(UInt8(truncatingIfNeeded: value >> 24))
        }
        return out
    }

    static func parse(_ bytes: [UInt8]) -> (width: Int, height: Int)? {
        guard bytes.count == headerBytes, Array(bytes[0..<4]) == magic else { return nil }
        func word(_ at: Int) -> Int {
            Int(bytes[at]) | Int(bytes[at + 1]) << 8 | Int(bytes[at + 2]) << 16 | Int(bytes[at + 3]) << 24
        }
        let w: Int = word(4), h: Int = word(8)
        guard w >= 16, h >= 16, w <= limit, h <= limit else { return nil }
        return (w, h)
    }

    /// The size sent for a picture: the aspect kept, never upscaled, at most `maxWidth` wide, both sides even.
    static func scaledSize(sourceWidth: Int, sourceHeight: Int) -> (width: Int, height: Int) {
        guard sourceWidth > 0, sourceHeight > 0 else { return (0, 0) }
        let w: Int = min(maxWidth, sourceWidth) & ~1
        let h: Int = max(2, Int((Double(w) * Double(sourceHeight) / Double(sourceWidth)).rounded()) & ~1)
        return (w, h)
    }

    static func frameBytes(width: Int, height: Int) -> Int { width * height * 4 }

    /// The window starts at the bottom right of the visible screen, `width` points wide, the picture's aspect.
    static func defaultFrame(visible: CGRect, aspect: CGFloat, width: CGFloat = 240, margin: CGFloat = 16) -> CGRect {
        let w: CGFloat = min(width, max(80, visible.width - 2 * margin))
        let h: CGFloat = w / max(0.1, aspect)
        return CGRect(x: visible.maxX - margin - w, y: visible.minY + margin, width: w, height: h)
    }
}

// MARK: helper side

/// Helper process only. Mirrors CameraVideoWriter (Camera/Runtime.swift): one frame in flight, late frames dropped, capture never
/// waits; the difference is the direction of the data (the app listens, the helper connects) and the scaling.
final class CameraPipWriter {
    private let sink: CameraHelperSink
    private let queue = DispatchQueue(label: "gor.camera-helper.pip", qos: .utility)
    private let lock = NSLock()
    private var wanted: String = ""          // "127.0.0.1:<port>" from the configure; "" = no pip window
    private var busy: Bool = false
    private var dropped: Int = 0
    private var lastSent: CFTimeInterval = 0
    private var liveConnection: Int32 = -1
    // queue only
    private var connection: Int32 = -1
    private var gaveUp: String = ""
    private var sentWidth: Int = 0
    private var sentHeight: Int = 0
    private var out: [UInt8] = []
    private var frames: Int = 0
    private var statFrames: Int = 0
    private var statSince: CFTimeInterval = 0

    init(sink: CameraHelperSink) { self.sink = sink }

    private func log(_ message: String) { sink.send(CameraHelperIPC.Event(ev: "log", channel: "direct", message: message)) }

    /// sessionQueue: the parent's configure (endpoint) or stop (""). A blocked write is released by shutting the connection down.
    func setPath(_ endpoint: String) {
        lock.lock()
        let old: String = wanted
        wanted = endpoint
        let live: Int32 = liveConnection
        lock.unlock()
        guard old != endpoint else { return }
        if live >= 0 { _ = Darwin.shutdown(live, SHUT_RDWR) }
        queue.async {
            self.closeStream(reason: endpoint.isEmpty ? "pip off" : "new pip endpoint")
            self.gaveUp = ""
        }
    }

    /// frameQueue: one captured frame for the pip window.
    func push(_ pixels: CVPixelBuffer) {
        let now: CFTimeInterval = CACurrentMediaTime()
        lock.lock()
        let endpoint: String = wanted
        guard !endpoint.isEmpty else { lock.unlock(); return }
        if now - lastSent < CameraPipFormat.minInterval { lock.unlock(); return }
        if busy { dropped += 1; lock.unlock(); return }
        busy = true
        lastSent = now
        lock.unlock()
        queue.async {
            self.send(pixels, endpoint: endpoint)
            self.lock.lock(); self.busy = false; self.lock.unlock()
        }
    }

    private func send(_ pixels: CVPixelBuffer, endpoint: String) {
        if gaveUp == endpoint { return }
        let sw: Int = CVPixelBufferGetWidth(pixels)
        let sh: Int = CVPixelBufferGetHeight(pixels)
        let size = CameraPipFormat.scaledSize(sourceWidth: sw, sourceHeight: sh)
        guard size.width > 0 else { return }
        if connection >= 0 && (size.width != sentWidth || size.height != sentHeight) { closeStream(reason: "size change") }
        if connection < 0 {
            guard connect(endpoint) else { return }
            let head: [UInt8] = CameraPipFormat.header(width: size.width, height: size.height)
            guard writeAll(head, head.count) else { closeStream(reason: "header failed"); gaveUp = endpoint; return }
            sentWidth = size.width; sentHeight = size.height
            log("[camera] pip helper: \(sw)x\(sh) scaled to \(size.width)x\(size.height) BGRA at most \(Int(CameraPipFormat.fps)) fps to the pip window on \(endpoint)")
        }
        CVPixelBufferLockBaseAddress(pixels, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixels, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(pixels) else { return }
        let total: Int = CameraPipFormat.frameBytes(width: size.width, height: size.height)
        if out.count != total { out = [UInt8](repeating: 0, count: total) }
        var source = vImage_Buffer(data: base, height: vImagePixelCount(sh), width: vImagePixelCount(sw), rowBytes: CVPixelBufferGetBytesPerRow(pixels))
        let scaled: vImage_Error = out.withUnsafeMutableBytes { (target: UnsafeMutableRawBufferPointer) -> vImage_Error in
            var dest = vImage_Buffer(data: target.baseAddress, height: vImagePixelCount(size.height), width: vImagePixelCount(size.width), rowBytes: size.width * 4)
            return vImageScale_ARGB8888(&source, &dest, nil, vImage_Flags(kvImageNoFlags))
        }
        guard scaled == kvImageNoError else { log("[camera] pip helper: scale failed (\(scaled))"); return }
        guard writeAll(out, total) else {
            log("[camera] pip helper: the pip window closed the stream (errno \(errno))")
            closeStream(reason: "window closed")
            gaveUp = endpoint
            return
        }
        frames += 1; statFrames += 1
        let now: CFTimeInterval = CACurrentMediaTime()
        if statSince == 0 { statSince = now }
        if now - statSince >= 5 {
            lock.lock(); let drops: Int = dropped; dropped = 0; lock.unlock()
            log("[camera] pip helper: \(String(format: "%.1f", Double(statFrames) / (now - statSince))) fps to the pip window, \(drops) dropped in \(Int(now - statSince)) s, \(frames) frames")
            statFrames = 0; statSince = now
        }
    }

    private func connect(_ endpoint: String) -> Bool {
        guard let colon = endpoint.lastIndex(of: ":"), let port = UInt16(endpoint[endpoint.index(after: colon)...]) else {
            log("[camera] pip helper: bad pip endpoint \(endpoint)")
            gaveUp = endpoint
            return false
        }
        let fd: Int32 = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        guard fd >= 0 else { return false }
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = port.bigEndian
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        let length: socklen_t = socklen_t(MemoryLayout<sockaddr_in>.size)
        let result: Int32 = withUnsafePointer(to: &address) { (pointer: UnsafePointer<sockaddr_in>) -> Int32 in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.connect(fd, $0, length) }
        }
        guard result == 0 else {
            Darwin.close(fd)
            log("[camera] pip helper: the pip window did not take the stream on port \(port) (errno \(errno))")
            gaveUp = endpoint
            return false
        }
        var one: Int32 = 1
        _ = setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, socklen_t(MemoryLayout<Int32>.size))
        connection = fd
        lock.lock(); liveConnection = fd; lock.unlock()
        frames = 0; statFrames = 0; statSince = CACurrentMediaTime()
        return true
    }

    private func writeAll(_ bytes: [UInt8], _ count: Int) -> Bool {
        bytes.withUnsafeBytes { (raw: UnsafeRawBufferPointer) -> Bool in
            guard let start = raw.baseAddress else { return false }
            var done: Int = 0
            while done < count {
                let n: Int = Darwin.write(connection, start + done, count - done)
                if n > 0 { done += n; continue }
                if n < 0 && errno == EINTR { continue }
                return false
            }
            return true
        }
    }

    private func closeStream(reason: String) {
        guard connection >= 0 else { return }
        lock.lock(); liveConnection = -1; lock.unlock()
        Darwin.close(connection)
        connection = -1
        log("[camera] pip helper: stream closed (\(reason)) after \(frames) frames")
    }
}

// MARK: app side

/// App process. Listens on a free loopback port, accepts the helper's connection, hands the latest frame to the main queue
/// (latest wins: a frame that arrives while the previous one is not drawn yet replaces it).
final class CameraPipServer {
    private let lock = NSLock()
    private var listener: Int32 = -1
    private var current: Int32 = -1
    private var pending: (image: CGImage, width: Int, height: Int)?
    private var posted: Bool = false
    private var running: Bool = false
    private(set) var port: UInt16 = 0
    /// Main queue.
    var onFrame: ((CGImage, Int, Int) -> Void)?

    /// The port the helper connects to, or nil when no listener could be opened.
    func start() -> UInt16? {
        let fd: Int32 = Darwin.socket(AF_INET, SOCK_STREAM, 0)
        guard fd >= 0 else { return nil }
        var one: Int32 = 1
        _ = setsockopt(fd, SOL_SOCKET, SO_REUSEADDR, &one, socklen_t(MemoryLayout<Int32>.size))
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = 0
        address.sin_addr.s_addr = inet_addr("127.0.0.1")
        let length: socklen_t = socklen_t(MemoryLayout<sockaddr_in>.size)
        let bound: Int32 = withUnsafePointer(to: &address) { (pointer: UnsafePointer<sockaddr_in>) -> Int32 in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.bind(fd, $0, length) }
        }
        guard bound == 0, Darwin.listen(fd, 1) == 0 else { Darwin.close(fd); return nil }
        var named = sockaddr_in()
        var namedLength: socklen_t = socklen_t(MemoryLayout<sockaddr_in>.size)
        let got: Int32 = withUnsafeMutablePointer(to: &named) { (pointer: UnsafeMutablePointer<sockaddr_in>) -> Int32 in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.getsockname(fd, $0, &namedLength) }
        }
        guard got == 0 else { Darwin.close(fd); return nil }
        port = UInt16(bigEndian: named.sin_port)
        lock.lock(); listener = fd; running = true; lock.unlock()
        Thread.detachNewThread { [weak self] in self?.acceptLoop(fd) }
        return port
    }

    func stop() {
        lock.lock()
        running = false
        let l: Int32 = listener, c: Int32 = current
        listener = -1; current = -1; pending = nil
        lock.unlock()
        if c >= 0 { _ = Darwin.shutdown(c, SHUT_RDWR) }
        if l >= 0 { _ = Darwin.shutdown(l, SHUT_RDWR); Darwin.close(l) }
    }

    private func isRunning() -> Bool { lock.lock(); defer { lock.unlock() }; return running }

    private func acceptLoop(_ fd: Int32) {
        while isRunning() {
            let client: Int32 = Darwin.accept(fd, nil, nil)
            if client < 0 { if isRunning() && errno == EINTR { continue }; break }
            lock.lock(); current = client; lock.unlock()
            serve(client)
            lock.lock(); if current == client { current = -1 }; lock.unlock()
            Darwin.close(client)
        }
    }

    private func readFully(_ fd: Int32, _ target: UnsafeMutableRawPointer, _ count: Int) -> Bool {
        var done: Int = 0
        while done < count {
            let n: Int = Darwin.read(fd, target + done, count - done)
            if n > 0 { done += n; continue }
            if n < 0 && errno == EINTR { continue }
            return false
        }
        return true
    }

    private func serve(_ fd: Int32) {
        var head: [UInt8] = [UInt8](repeating: 0, count: CameraPipFormat.headerBytes)
        let gotHead: Bool = head.withUnsafeMutableBytes { readFully(fd, $0.baseAddress!, CameraPipFormat.headerBytes) }
        guard gotHead, let size = CameraPipFormat.parse(head) else { print("[camera] pip window: bad stream header"); return }
        let total: Int = CameraPipFormat.frameBytes(width: size.width, height: size.height)
        var buffer: [UInt8] = [UInt8](repeating: 0, count: total)
        print("[camera] pip window: stream \(size.width)x\(size.height)")
        var count: Int = 0
        var since: CFTimeInterval = CACurrentMediaTime()
        var statFrames: Int = 0
        let space: CGColorSpace = CGColorSpaceCreateDeviceRGB()
        let info: CGBitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        while isRunning() {
            let ok: Bool = buffer.withUnsafeMutableBytes { readFully(fd, $0.baseAddress!, total) }
            if !ok { break }
            let data: Data = Data(buffer)
            guard let provider = CGDataProvider(data: data as CFData),
                  let image = CGImage(width: size.width, height: size.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: size.width * 4,
                                      space: space, bitmapInfo: info, provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent) else { continue }
            count += 1; statFrames += 1
            post(image, size.width, size.height)
            let now: CFTimeInterval = CACurrentMediaTime()
            if now - since >= 5 {
                print("[camera] pip window: \(String(format: "%.1f", Double(statFrames) / (now - since))) fps drawn, \(count) frames")
                statFrames = 0; since = now
            }
        }
        print("[camera] pip window: stream ended after \(count) frames")
    }

    private func post(_ image: CGImage, _ w: Int, _ h: Int) {
        lock.lock()
        pending = (image, w, h)
        if posted { lock.unlock(); return }
        posted = true
        lock.unlock()
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.lock.lock()
            let frame = self.pending
            self.pending = nil
            self.posted = false
            self.lock.unlock()
            if let frame { self.onFrame?(frame.image, frame.width, frame.height) }
        }
    }
}

/// The camera pip window (owner 2026-12-06 15:17, translated: "while a film plays, if camera pip is on, it appears in the pip
/// position: in window mode at the window's corners, in fullscreen at the corners"). A borderless, never-focused panel attached
/// as a child of the player window, so it moves, resizes, changes space and goes fullscreen with it. It sits in one of the four
/// corners of the player window (in fullscreen the player window is the screen); dragging it moves it freely and on release it
/// snaps to the nearest corner, which is remembered. Its width is 24 percent of the player window, 160 to 480 points, the
/// picture's aspect. Without a player window it falls back to the bottom right of the screen. Every placement prints a
/// "[camera] pip place" line.
final class CameraPipWindow {
    static let cornerKey = "cameraPipCorner" // 0 bottom right, 1 bottom left, 2 top left, 3 top right
    static let margin: CGFloat = 16

    private let panel: NSPanel
    private let picture: NSView = NSView(frame: .zero)
    private var aspect: CGFloat = 16.0 / 9.0
    private var aspectSet: CGSize = .zero
    private weak var host: NSWindow?
        private var observers: [NSObjectProtocol] = []
    private var placing: Bool = false
    private var corner: Int = UserDefaults.standard.integer(forKey: CameraPipWindow.cornerKey)

    init() {
        panel = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 240, height: 135), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.isFloatingPanel = true
        panel.level = .floating
        panel.hidesOnDeactivate = false
        panel.isMovableByWindowBackground = true
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        picture.wantsLayer = true
        picture.layer?.cornerRadius = 10
        picture.layer?.masksToBounds = true
        picture.layer?.contentsGravity = .resizeAspectFill
        picture.layer?.backgroundColor = NSColor.black.cgColor
        picture.layer?.borderWidth = 1
        picture.layer?.borderColor = NSColor(white: 1, alpha: 0.35).cgColor
        panel.contentView = picture
        let moved: NSObjectProtocol = NotificationCenter.default.addObserver(forName: NSWindow.didMoveNotification, object: panel, queue: .main) { [weak self] _ in
            self?.panelMoved()
        }
        observers.append(moved)
    }

    /// Main queue: the player window the pip belongs to (nil = the screen fallback).
    func attach(to window: NSWindow?) {
        host?.removeChildWindow(panel)
        host = window
        if let window {
            let center: NotificationCenter = NotificationCenter.default
            let names: [Notification.Name] = [NSWindow.didResizeNotification, NSWindow.didEnterFullScreenNotification,
                NSWindow.didExitFullScreenNotification, NSWindow.didChangeScreenNotification]
            for name in names {
                let token: NSObjectProtocol = center.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                    self?.place(reason: name.rawValue)
                }
                observers.append(token)
            }
            print("[camera] pip anchor: player window \(window.windowNumber) \(Int(window.frame.width))x\(Int(window.frame.height)) fullscreen=\(window.styleMask.contains(.fullScreen)) corner=\(corner)")
        } else {
            print("[camera] pip anchor: no player window; bottom right of the screen")
        }
    }

    /// Main queue: one frame; the first one sizes, places and shows the window.
    func show(_ image: CGImage, width: Int, height: Int, mirrored: Bool) {
        if aspectSet.width != CGFloat(width) || aspectSet.height != CGFloat(height) {
            aspectSet = CGSize(width: width, height: height)
            aspect = CGFloat(width) / CGFloat(max(1, height))
            place(reason: "picture \(width)x\(height)")
        }
        picture.layer?.transform = mirrored ? CATransform3DMakeScale(-1, 1, 1) : CATransform3DIdentity
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        picture.layer?.contents = image
        CATransaction.commit()
        if !panel.isVisible {
            if let host { host.addChildWindow(panel, ordered: .above) }
            panel.orderFrontRegardless()
        }
    }

    func close() {
        for token in observers { NotificationCenter.default.removeObserver(token) }
        observers = []
        host?.removeChildWindow(panel)
        host = nil
        panel.orderOut(nil)
    }

    /// The frame for a corner of an area (pure; CameraPipChecks can pin it).
    static func cornerFrame(area: CGRect, corner: Int, aspect: CGFloat) -> CGRect {
        let w: CGFloat = max(160, min(480, area.width * 0.24))
        let h: CGFloat = w / max(0.1, aspect)
        let left: CGFloat = area.minX + margin
        let right: CGFloat = area.maxX - margin - w
        let bottom: CGFloat = area.minY + margin
        let top: CGFloat = area.maxY - margin - h
        switch corner {
            case 1: return CGRect(x: left, y: bottom, width: w, height: h)
            case 2: return CGRect(x: left, y: top, width: w, height: h)
            case 3: return CGRect(x: right, y: top, width: w, height: h)
            default: return CGRect(x: right, y: bottom, width: w, height: h)
        }
    }

    /// The corner nearest to a point inside an area (pure).
    static func nearestCorner(_ point: CGPoint, area: CGRect) -> Int {
        let isLeft: Bool = point.x < area.midX
        let isTop: Bool = point.y > area.midY
        switch (isLeft, isTop) {
            case (true, false): return 1
            case (true, true): return 2
            case (false, true): return 3
            default: return 0
        }
    }

    private func area() -> CGRect {
        if let host { return host.frame }
        return (NSScreen.main ?? NSScreen.screens.first)?.visibleFrame ?? CGRect(x: 0, y: 0, width: 1280, height: 800)
    }

    private func place(reason: String) {
        let target: CGRect = Self.cornerFrame(area: area(), corner: corner, aspect: aspect)
        placing = true
        panel.setFrame(target, display: true)
        placing = false
        print("[camera] pip place corner=\(corner) \(Int(target.width))x\(Int(target.height)) at \(Int(target.minX)),\(Int(target.minY)) (\(reason))")
    }

    /// A drag moves the pip freely; when the mouse is released it snaps to the nearest corner of the player window.
    private func panelMoved() {
        guard !placing else { return }
        if NSEvent.pressedMouseButtons & 1 != 0 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in self?.panelMoved() }
            return
        }
        let center: CGPoint = CGPoint(x: panel.frame.midX, y: panel.frame.midY)
        let next: Int = Self.nearestCorner(center, area: area())
        if next != corner {
            corner = next
            UserDefaults.standard.set(next, forKey: Self.cornerKey)
        }
        place(reason: "drag released")
    }
}

/// The switch (camera menu > camera pip). Main thread. Off at every launch: the camera light never comes on by itself.
final class CameraPip {
    static let shared = CameraPip()
    private var server: CameraPipServer?
    private var window: CameraPipWindow?
    private(set) var isOn: Bool = false

    private static let lock = NSLock()
    private static var endpointValue: String?
    private static var consumerValue: Bool = false
    /// Any thread: the endpoint every helper configure carries (CameraCapture.current); nil = no pip.
    static var endpoint: String? { lock.lock(); defer { lock.unlock() }; return endpointValue }
    /// Any thread: true while the pip holds its camera consumer (Sensing: a view-only config runs no head pass).
    static var holdsConsumer: Bool { lock.lock(); defer { lock.unlock() }; return consumerValue }

    func toggle() {
        dispatchPrecondition(condition: .onQueue(.main))
        isOn ? stop() : start()
    }

    func start() {
        dispatchPrecondition(condition: .onQueue(.main))
        guard !isOn else { return }
        let server = CameraPipServer()
        guard let port = server.start() else { print("[camera] pip: no loopback port, the pip window stays off"); return }
        let window = CameraPipWindow()
        server.onFrame = { [weak window] image, w, h in window?.show(image, width: w, height: h, mirrored: CameraLive.shared.mirrored) }
        self.server = server
        self.window = window
        window.attach(to: (NSApp.delegate as? AppDelegate)?.controller?.window) // owner 15:17: the pip lives in the player window's corners
        isOn = true
        Self.lock.lock(); Self.endpointValue = "127.0.0.1:\(port)"; Self.consumerValue = true; Self.lock.unlock()
        print("[camera] pip on: listener on port \(port) camera=\(CameraLive.shared.active)")
        HeadTracker.shared.start(owner: 7)   // the first configure after this carries the endpoint
        HeadTracker.shared.refreshHelperConfig()
    }

    func stop() {
        dispatchPrecondition(condition: .onQueue(.main))
        guard isOn else { return }
        isOn = false
        Self.lock.lock(); Self.endpointValue = nil; Self.lock.unlock()
        HeadTracker.shared.refreshHelperConfig()   // the helper closes the stream first
        Self.lock.lock(); Self.consumerValue = false; Self.lock.unlock()
        HeadTracker.shared.stop(owner: 7)
        server?.stop()
        server = nil
        window?.close()
        window = nil
        print("[camera] pip off")
    }

    /// The camera menu's check mark; nil for every other menu item.
    func menuState(_ action: Selector) -> (on: Bool, enabled: Bool)? {
        action == #selector(AppDelegate.menuCameraPip) ? (isOn, true) : nil
    }
}

extension AppDelegate {
    @objc func menuCameraPip() { CameraPip.shared.toggle() }
}
