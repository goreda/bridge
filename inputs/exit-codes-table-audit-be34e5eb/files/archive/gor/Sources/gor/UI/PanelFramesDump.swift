import AppKit

/// `gor --dump-panel-frames` (owner 2026-12-17 21:43): the five chromeValue-routed panel frames, measured from the
/// product itself instead of typed into a table. The flag is inert: no window, no drawing, no UI state change. The
/// views are laid out at the owner's screen size and every frame is read back off the product's own view tree, so a
/// constant change moves these numbers and the golden row goes red.
///
/// The frame values live in layout code, not in a callable function, so this dump does not re-state the arithmetic:
/// it instantiates the two views, lets their own layout run, and reports what the product produced. Panels are named
/// by the view class that carries them, in layout order, which is stable and needs no private access.
enum PanelFramesDump {
    static let flag = "--dump-panel-frames"

    static func isRequested(_ arguments: [String] = CommandLine.arguments) -> Bool { arguments.contains(flag) }

    /// The owner's screen, architect block 2455 (the same reference the golden table was frozen at).
    static let screen = NSSize(width: 2048, height: 1280)

    static func lines() -> [String] {
        var out = ["panel_frames_version 1"]
        out += panels(SidebarUI(frame: NSRect(origin: .zero, size: screen)), prefix: "sidebar", limit: 3)
        out += panels(SpineUI(frame: NSRect(origin: .zero, size: screen)), prefix: "spine", limit: 2)
        return out
    }

    /// Lays the view out at the screen size and reports its first `limit` laid-out panels, in the order the product
    /// added them. A view that lays out nothing is reported by name and a zero rect, never skipped silently.
    private static func panels(_ view: NSView, prefix: String, limit: Int) -> [String] {
        view.frame = NSRect(origin: .zero, size: screen)
        view.layoutSubtreeIfNeeded()
        let laid = view.subviews.filter { !$0.frame.isEmpty }
        if laid.isEmpty { return [(0..<limit).map { "panel_frame \(prefix).\($0).none 0 0 0 0" }].flatMap { $0 } }
        return laid.prefix(limit).enumerated().map { index, panel in
            let f = panel.frame
            return String(format: "panel_frame %@.%d.%@ %.3f %.3f %.3f %.3f",
                          prefix, index, String(describing: type(of: panel)), f.origin.x, f.origin.y, f.size.width, f.size.height)
        }
    }

    /// Prints and exits: the flag is a measurement, not a mode the app stays in.
    static func runIfRequested() {
        guard isRequested() else { return }
        lines().forEach { print($0) }
        fflush(stdout)
        exit(0)
    }
}
