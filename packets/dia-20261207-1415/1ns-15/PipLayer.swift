import AppKit
import QuartzCore

/// Pure placement (CameraPipChecks and in2 packet P1 pin it; H-0760 statics integrated 2026-12-06: frame() caps the height to the vertical band and runs clampAspect,
/// safeArea and clampToScreens are new). Owner 2026-12-06 15:17/17:06. The area stays the film rect (PPController.visiblePictureBounds).
enum CameraPipLayout {
    static let margin: CGFloat = 16
    /// 24 % of the overlay, 160...480 pt, never over 40 % of it (a small film-pip window keeps its picture).
    static func width(area: CGRect) -> CGFloat { min(max(160, min(480, area.width * 0.24)), area.width * 0.4) }

    /// Limits the picture aspect to 9:16 (0.5625) .. 21:9; non-finite or
    /// zero input returns 16/9.
    static func clampAspect(_ aspect: CGFloat) -> CGFloat {
        guard aspect.isFinite, aspect != 0 else { return 16.0 / 9.0 }
        return min(21.0 / 9.0, max(9.0 / 16.0, aspect))
    }

    /// Fullscreen: the area the pip may use - the menu bar and dock are out
    /// via visibleFrame, the notch band (topInset) comes off the top.
    /// In a window: the caller's frame (screenFrame) unchanged.
    static func safeArea(screenFrame: CGRect, visibleFrame: CGRect, topInset: CGFloat, fullscreen: Bool) -> CGRect {
        guard fullscreen else { return screenFrame }
        return CGRect(x: visibleFrame.minX, y: visibleFrame.minY,
                      width: visibleFrame.width, height: visibleFrame.height - topInset)
    }

    /// Keeps the whole rect inside the screen that holds most of it; with a
    /// rect between two screens it picks the larger overlap. No screens:
    /// unchanged. No overlap anywhere: clamps into the last screen (the
    /// max-by ordering keeps the last maximal) - documented default.
    static func clampToScreens(_ rect: CGRect, screens: [CGRect]) -> CGRect {
        guard let best = screens.max(by: { overlapArea(rect, $0) < overlapArea(rect, $1) }) else { return rect }
        return clamp(rect, into: best)
    }
    private static func overlapArea(_ a: CGRect, _ b: CGRect) -> CGFloat {
        let w = min(a.maxX, b.maxX) - max(a.minX, b.minX)
        let h = min(a.maxY, b.maxY) - max(a.minY, b.minY)
        return (w > 0 && h > 0) ? w * h : 0
    }

    static func frame(area: CGRect, corner: Int, aspect: CGFloat, topInset: CGFloat = 0) -> CGRect {
        let a: CGFloat = clampAspect(aspect)
        var w: CGFloat = width(area: area)
        var h: CGFloat = w / a
        // Stay inside the area for every corner: cap the height to the band
        // (shrink the width with it; the picture aspect never distorts).
        let maxH: CGFloat = area.height - 2 * margin - topInset
        if h > maxH { h = maxH; w = h * a }
        let left: CGFloat = area.minX + margin, right: CGFloat = area.maxX - margin - w
        let bottom: CGFloat = area.minY + margin, top: CGFloat = area.maxY - margin - topInset - h
        let f: CGRect
        switch corner {
        case 1: f = CGRect(x: left, y: bottom, width: w, height: h)
        case 2: f = CGRect(x: left, y: top, width: w, height: h)
        case 3: f = CGRect(x: right, y: top, width: w, height: h)
        default: f = CGRect(x: right, y: bottom, width: w, height: h)
        }
        return clamp(f, into: area)   // the file's own inside-the-overlay net
    }

    /// 0 bottom right, 1 bottom left, 2 top left, 3 top right.
    static func nearestCorner(_ p: CGPoint, area: CGRect) -> Int {
        switch (p.x < area.midX, p.y > area.midY) {
        case (true, false): return 1
        case (true, true): return 2
        case (false, true): return 3
        default: return 0
        }
    }
    /// A dragged frame stays inside the overlay.
    static func clamp(_ f: CGRect, into area: CGRect) -> CGRect {
        let x: CGFloat = min(max(area.minX, f.minX), area.maxX - f.width)
        let y: CGFloat = min(max(area.minY, f.minY), area.maxY - f.height)
        return CGRect(x: x, y: y, width: f.width, height: f.height)
    }
}

/// Overlay views that keep the mouse where they cover the pip. Conform every custom (non-NSControl) interactive view:
/// browser panels, the HUD/control bar, custom buttons. Writer: list what you conformed in the inbox (Q1).
protocol GorInteractiveLayer: AnyObject {}

/// The pip itself: a layer-backed view placed in PPController just above the video surface (gorav) or at the bottom (mpv:
/// the film is in mpv's own window under the overlay). Every gor view added later lands above it by AppKit order.
final class CameraPipView: NSView {
    static let cornerKey = "cameraPipCorner"
    private let content = CALayer()
    private var aspect: CGFloat = 16.0 / 9.0
    private var sizeSeen: CGSize = .zero
    private var corner: Int = UserDefaults.standard.integer(forKey: CameraPipView.cornerKey)
    private var dragStart: NSPoint?
    private var frameAtDrag: CGRect = .zero
    private var hostObserver: NSObjectProtocol?
    private var lastResizeLog: CFTimeInterval = 0
    /// Set r2 P1 (owner dia-20261206-1806): the film's on-screen picture rectangle (settled crop and letterbox), in the host's coordinates;
    /// nil or empty = unknown, the host bounds are the area. CameraPip.reattach sets it from PPController.visiblePictureBounds.
    var filmRect: (() -> CGRect?)?
    /// Set r2 P2: the wireframe layers drawn inside the pip's own picture while the pip is on (not over the film).
    let wire: WireframeView = WireframeView.forPip()
    private var fpsSince: CFTimeInterval = 0
    private var fpsFrames: Int = 0

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.cornerRadius = 10
        layer?.masksToBounds = true
        layer?.backgroundColor = NSColor.black.cgColor
        layer?.borderWidth = 1
        layer?.borderColor = NSColor(white: 1, alpha: 0.35).cgColor
        layer?.zPosition = 1   // the overlay's chrome views sit at zPosition 2 and up: the pip is under them, over the film (z 0)
        content.contentsGravity = .resizeAspectFill
        content.actions = ["contents": NSNull(), "bounds": NSNull(), "position": NSNull(), "transform": NSNull()]
        layer?.addSublayer(content)
        addSubview(wire)
        isHidden = true   // until the first frame
    }
    required init?(coder: NSCoder) { return nil }

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }

    /// Main queue. surface = the engine's video view inside this overlay (gorav), nil for mpv.
    func install(in host: NSView, above surface: NSView?, reason: String) {
        uninstall()
        if let surface, surface.superview === host { host.addSubview(self, positioned: .above, relativeTo: surface) }
        else { host.addSubview(self, positioned: .below, relativeTo: nil) }
        host.postsFrameChangedNotifications = true
        hostObserver = NotificationCenter.default.addObserver(forName: NSView.frameDidChangeNotification, object: host, queue: .main) { [weak self] _ in
            self?.place(reason: "overlay resized", animated: false)
        }
        CameraWireframe.shared.retarget()
        let index: Int = host.subviews.firstIndex(of: self) ?? -1
        let below: String = surface.map { String(describing: type(of: $0)) } ?? "nothing (mpv window under the overlay)"
        print("[camera] pip layer: in the player overlay at index \(index) of \(host.subviews.count), above \(below) (\(reason))")
        place(reason: reason, animated: false)
    }

    func uninstall() {
        if let hostObserver { NotificationCenter.default.removeObserver(hostObserver) }
        hostObserver = nil
        removeFromSuperview()
    }

    /// Main queue: one frame from CameraPipServer.
    func show(_ image: CGImage, width: Int, height: Int, mirrored: Bool) {
        if sizeSeen.width != CGFloat(width) || sizeSeen.height != CGFloat(height) {
            sizeSeen = CGSize(width: width, height: height)
            aspect = CGFloat(width) / CGFloat(max(1, height))
            place(reason: "picture \(width)x\(height)", animated: false)
        }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        content.transform = mirrored ? CATransform3DMakeScale(-1, 1, 1) : CATransform3DIdentity
        content.contents = image
        CATransaction.commit()
        wire.mirrored = mirrored
        logFps()
        if isHidden { isHidden = false; print("[camera] pip layer: first frame shown") }
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        content.bounds = bounds                                   // bounds + position, never frame: the layer may carry the mirror transform
        content.position = CGPoint(x: bounds.midX, y: bounds.midY)
        CATransaction.commit()
        wire.frame = bounds
    }

    /// Set r2 P2: pip frames per second with the wireframe target, every 5 s while frames arrive (owner check: pip with the wire on holds 14 fps).
    private func logFps() {
        let now: CFTimeInterval = CACurrentMediaTime()
        if fpsSince == 0 { fpsSince = now }
        fpsFrames += 1
        let span: CFTimeInterval = now - fpsSince
        guard span >= 5 else { return }
        let wireState: String = CameraWireframe.shared.flags.any ? "pip" : "off"
        print(String(format: "[camera] pip fps=%.1f frames=%d in %.1fs wire=%@", Double(fpsFrames) / span, fpsFrames, span, wireState))
        fpsSince = now
        fpsFrames = 0
    }

    /// Set r2 P1: the area the pip lives in: the film's picture rectangle when PPController knows it, else the host bounds.
    private func area(in host: NSView) -> (rect: CGRect, label: String) {
        if let film = filmRect?(), film.width > 80, film.height > 80 {
            let inside: CGRect = film.intersection(host.bounds)
            if !inside.isNull, inside.width > 80, inside.height > 80 { return (inside, "film") }
        }
        return (host.bounds, "bounds")
    }

    /// Fullscreen = the overlay covers its screen; keep the top corners under the notch.
    private func topInset(area: CGRect, host: NSView) -> CGFloat {
        guard area.maxY >= host.bounds.maxY - 0.5 else { return 0 }   // the film's top edge is below the notch band already
        guard let window, let screen = window.screen, window.frame.equalTo(screen.frame) else { return 0 }
        if #available(macOS 12.0, *) { return screen.safeAreaInsets.top }
        return 0
    }

    func place(reason: String, animated: Bool) {
        guard let host = superview, dragStart == nil else { return }
        let placed = area(in: host)
        let target: CGRect = CameraPipLayout.frame(area: placed.rect, corner: corner, aspect: aspect, topInset: topInset(area: placed.rect, host: host))
        if !animated, reason == "film rect", target.equalTo(frame) { return }   // the picture rectangle moved but the pip did not
        if animated {
            NSAnimationContext.runAnimationGroup { ctx in
                ctx.duration = 0.18
                ctx.timingFunction = CAMediaTimingFunction(name: .easeOut)
                self.animator().frame = target
            }
        } else {
            frame = target
        }
        let now: CFTimeInterval = CACurrentMediaTime()
        if (reason != "overlay resized" && reason != "film rect") || now - lastResizeLog > 0.5 {
            lastResizeLog = now
            let r: CGRect = placed.rect
            print("[camera] pip place corner=\(corner) \(Int(target.width))x\(Int(target.height)) at \(Int(target.minX)),\(Int(target.minY)) in \(Int(r.width))x\(Int(r.height))@\(Int(r.minX)),\(Int(r.minY)) (\(placed.label)) (\(reason))")
        }
    }

    // The pip keeps its own drags: no super call, so PPController never starts a window drag from here.
    override func mouseDown(with event: NSEvent) {
        dragStart = event.locationInWindow
        frameAtDrag = frame
        NSCursor.closedHand.push()
    }
    override func mouseDragged(with event: NSEvent) {
        guard let start = dragStart, let host = superview else { return }
        let p: NSPoint = event.locationInWindow
        frame = CameraPipLayout.clamp(frameAtDrag.offsetBy(dx: p.x - start.x, dy: p.y - start.y), into: area(in: host).rect)
    }
    override func mouseUp(with event: NSEvent) {
        NSCursor.pop()
        guard dragStart != nil, let host = superview else { return }
        dragStart = nil
        let next: Int = CameraPipLayout.nearestCorner(CGPoint(x: frame.midX, y: frame.midY), area: area(in: host).rect)
        if next != corner { corner = next; UserDefaults.standard.set(next, forKey: Self.cornerKey) }
        place(reason: "drag released", animated: true)
    }
}

/// Who takes a click on the pip. Pure apart from the view tree walk.
/// Writer rule (Q1): a real control (NSControl, text, scroll view, GorInteractiveLayer, or a view with tracking areas, a gesture
/// recogniser or first-responder duty) keeps the click; a passive layer or a container as large as the overlay lets it through
/// to the pip. The owner's "the intersection can never cover the whole pip" holds because a full-size container never counts.
enum CameraPipHit {
    static func pipTakes(_ hit: NSView?, pip: NSView, root: NSView) -> Bool {
        guard let hit, hit !== root else { return true }               // transparent overlay: the pip
        if hit === pip || hit.isDescendant(of: pip) { return true }
        var view: NSView? = hit
        while let v = view, v !== root {
            if v is NSControl || v is NSText || v is NSScrollView || v is GorInteractiveLayer { return false }   // a real control over the pip
            let fullSize: Bool = v.bounds.width >= root.bounds.width * 0.95 && v.bounds.height >= root.bounds.height * 0.95
            if !fullSize && (!v.trackingAreas.isEmpty || !v.gestureRecognizers.isEmpty || v.acceptsFirstResponder) { return false }
            view = v.superview
        }
        return true                                                    // a passive layer (subtitles, wireframe, osd text): the pip
    }
}

