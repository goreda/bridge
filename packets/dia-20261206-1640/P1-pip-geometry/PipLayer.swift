import AppKit
import QuartzCore

/// Pure placement (CameraPipChecks and in2 packet P1 pin it). Owner 2026-12-06 15:17/17:06.
enum CameraPipLayout {
    static let margin: CGFloat = 16
    /// 24 % of the overlay, 160...480 pt, never over 40 % of it (a small film-pip window keeps its picture).
    static func width(area: CGRect) -> CGFloat { min(max(160, min(480, area.width * 0.24)), area.width * 0.4) }
    static func frame(area: CGRect, corner: Int, aspect: CGFloat, topInset: CGFloat = 0) -> CGRect {
        let w: CGFloat = width(area: area)
        let h: CGFloat = w / max(0.1, aspect)
        let left: CGFloat = area.minX + margin, right: CGFloat = area.maxX - margin - w
        let bottom: CGFloat = area.minY + margin, top: CGFloat = area.maxY - margin - topInset - h
        switch corner {
        case 1: return CGRect(x: left, y: bottom, width: w, height: h)
        case 2: return CGRect(x: left, y: top, width: w, height: h)
        case 3: return CGRect(x: right, y: top, width: w, height: h)
        default: return CGRect(x: right, y: bottom, width: w, height: h)
        }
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
        if isHidden { isHidden = false; print("[camera] pip layer: first frame shown") }
    }

    override func layout() {
        super.layout()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        content.bounds = bounds                                   // bounds + position, never frame: the layer may carry the mirror transform
        content.position = CGPoint(x: bounds.midX, y: bounds.midY)
        CATransaction.commit()
    }

    /// Fullscreen = the overlay covers its screen; keep the top corners under the notch.
    private func topInset() -> CGFloat {
        guard let window, let screen = window.screen, window.frame.equalTo(screen.frame) else { return 0 }
        if #available(macOS 12.0, *) { return screen.safeAreaInsets.top }
        return 0
    }

    func place(reason: String, animated: Bool) {
        guard let host = superview, dragStart == nil else { return }
        let target: CGRect = CameraPipLayout.frame(area: host.bounds, corner: corner, aspect: aspect, topInset: topInset())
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
        if reason != "overlay resized" || now - lastResizeLog > 0.5 {
            lastResizeLog = now
            print("[camera] pip place corner=\(corner) \(Int(target.width))x\(Int(target.height)) at \(Int(target.minX)),\(Int(target.minY)) in \(Int(host.bounds.width))x\(Int(host.bounds.height)) (\(reason))")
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
        frame = CameraPipLayout.clamp(frameAtDrag.offsetBy(dx: p.x - start.x, dy: p.y - start.y), into: host.bounds)
    }
    override func mouseUp(with event: NSEvent) {
        NSCursor.pop()
        guard dragStart != nil, let host = superview else { return }
        dragStart = nil
        let next: Int = CameraPipLayout.nearestCorner(CGPoint(x: frame.midX, y: frame.midY), area: host.bounds)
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
