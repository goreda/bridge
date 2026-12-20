import AppKit

/// One line per UI or window movement (owner 2026-12-17 01:47). Two tags, so either side can be grepped
/// alone (owner 2026-12-17 01:48): [win-move] for the window geometry, [ui-move] for every UI element.
/// Same field list for both.
///
/// Line format, fixed field list:
///   [win-move] seq=<int> t=<ms> el=window st=<state> ph=<phase> from=<x,y,w,h> to=<x,y,w,h> d=<dx,dy,dw,dh> frames=<n> why=<writer>
///   [ui-move]  seq=<int> t=<ms> el=<id>     st=<state> ph=<phase> from=<x,y,w,h> to=<x,y,w,h> d=<dx,dy,dw,dh> frames=<n> why=<writer>
///
/// el    window (tag [win-move]) | spine | sidebar | spine.btn.<Q,M,FS,P,B,Fwd,V,S,T,A,Vid,O> | overlay.control |
///       overlay.picture | osd
///       title and controls have no read-only view symbol (SpineUI keeps them private: titleText at
///       SpineUI.swift:1148, the title metrics at :1960-1962), so they are not logged; nothing is invented.
/// st    film=flat|stereo,vr=0|1,fs=0|1,inst=<n>,layout=<n>
/// ph    settled | moving | enter3d | exit3d | resize | fullscreen
/// osd   is the rendered picture rect in mpv's own osd space: x=ml y=mb w=w-ml-mr h=h-mt-mb
///
/// Throttle: one sample per display frame. The first frame of a move and the closing frame are always
/// written; while a move runs an element gets at most one line per frame. In addition every element writes a
/// heartbeat line once a second even when it did not change (why=heartbeat), so a run can never show only a
/// zero line: the current rect is always in the log.
///
/// Kill switch: GOR_UI_MOVE_TRACE=0 in the environment writes nothing.
final class UIMoveTrace {
    static let shared = UIMoveTrace()

    private struct Item {
        var last: CGRect?
        var frames = 0
        var moving = false
    }

    private var timer: Timer?
    private weak var controller: PPController?
    private var items: [String: Item] = [:]
    private var seq = 0
    private let t0 = ProcessInfo.processInfo.systemUptime
    private var lastVr: Bool?
    private var threeDPhase: String?
    private var threeDFrames = 0
    private var lastFs = false
    private var ticks = 0

    func start() {
        guard timer == nil else { return }
        if ProcessInfo.processInfo.environment["GOR_UI_MOVE_TRACE"] == "0" { return }
        let t = Timer(timeInterval: 0.016, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        guard let c = resolveController() else { return }
        ticks += 1
        let heartbeat = ticks % 60 == 0
        let vr = c.vrModeEnabled
        // The overlay window never carries AppKit's .fullScreen mask: gor fullscreen is mpv's, and the overlay follows it
        // (AppDelegate overlay-follow). Reading the mask made every fullscreen session trace as fs=0 while the osd was
        // 2048x1280 and [SURROUND] said mpv-fullscreen=true (owner session 20261219-191249).
        let fs = c.mpvFullscreen
        if let lv = lastVr, lv != vr {
            threeDPhase = vr ? "enter3d" : "exit3d"
            threeDFrames = 0
        }
        lastVr = vr
        if threeDPhase != nil {
            threeDFrames += 1
            if threeDFrames > 180 { threeDPhase = nil }
        }
        let state = stateString(c, vr: vr, fs: fs)
        if let w = c.window?.frame {
            sample("window", w, state: state, fsChanged: fs != lastFs, isWindow: true, heartbeat: heartbeat)
        }
        lastFs = fs
        sample("spine", rect(c.spineUI), state: state, fsChanged: false, isWindow: false, heartbeat: heartbeat)
        // The sidebar is a real view with its own frame (PPController.swift:49, set at
        // PPController-Crop.swift:1413-1414 and :1425), so it is read, not guessed.
        sample("sidebar", rect(c.sidebarUI), state: state, fsChanged: false, isWindow: false, heartbeat: heartbeat)
        for (name, view) in buttons(c.spineUI) {
            sample("spine.btn.\(name)", rect(view), state: state, fsChanged: false, isWindow: false, heartbeat: heartbeat)
        }
        sample("overlay.control", c.controlChromeBounds, state: state, fsChanged: false, isWindow: false, heartbeat: heartbeat)
        sample("overlay.picture", c.visiblePictureBounds, state: state, fsChanged: false, isWindow: false, heartbeat: heartbeat)
        sample("osd", osdRect(c.latestOsdDims), state: state, fsChanged: false, isWindow: false, heartbeat: heartbeat)
    }

    private func sample(_ el: String, _ now: CGRect?, state: String, fsChanged: Bool, isWindow: Bool,
                        heartbeat: Bool) {
        var it = items[el] ?? Item()
        let prev = it.last
        if prev == now {
            if it.moving {
                emit(el, from: prev ?? .zero, to: now ?? .zero, state: state, phase: "settled",
                     frames: it.frames, why: "settle")
                it.moving = false
                it.frames = 0
            } else if heartbeat, let r = now {
                emit(el, from: r, to: r, state: state, phase: "settled", frames: 0, why: "heartbeat")
            }
            it.last = now
            items[el] = it
            return
        }
        it.last = now
        it.moving = true
        it.frames += 1
        let phase: String
        if isWindow {
            phase = fsChanged ? "fullscreen" : "resize"
        } else if let p = threeDPhase {
            phase = p
        } else {
            phase = "moving"
        }
        let why: String
        if isWindow { why = "windowDidResize" } else if it.frames == 1 { why = "start" } else { why = "frame" }
        emit(el, from: prev ?? now ?? .zero, to: now ?? .zero, state: state, phase: phase,
             frames: it.frames, why: why)
        items[el] = it
    }

    private func emit(_ el: String, from: CGRect, to: CGRect, state: String, phase: String,
                      frames: Int, why: String) {
        seq += 1
        let ms = Int((ProcessInfo.processInfo.systemUptime - t0) * 1000)
        let tag = el == "window" ? "win-move" : "ui-move"
        print("[\(tag)] seq=\(seq) t=\(ms) el=\(el) st=\(state) ph=\(phase)"
              + " from=\(r(from)) to=\(r(to)) d=\(r(delta(from, to))) frames=\(frames) why=\(why)")
    }

    private func r(_ v: CGRect) -> String {
        String(format: "%.1f,%.1f,%.1f,%.1f", v.minX, v.minY, v.width, v.height)
    }

    private func delta(_ a: CGRect, _ b: CGRect) -> CGRect {
        CGRect(x: b.minX - a.minX, y: b.minY - a.minY,
               width: b.width - a.width, height: b.height - a.height)
    }

    /// The controller is resolved every tick: at launch the app delegate may not hold one yet, and a cached
    /// reference whose window is gone is not the one on screen. Walking the window tree is the fallback that
    /// made the first run log nothing but zeros.
    private func resolveController() -> PPController? {
        if let c = controller, c.window != nil { return c }
        if let c = (NSApp.delegate as? AppDelegate)?.controller { controller = c; return c }
        for w in NSApp.windows {
            if let c = firstController(in: w.contentView) { controller = c; return c }
        }
        return controller
    }

    private func firstController(in view: NSView?) -> PPController? {
        guard let view = view else { return nil }
        if let c = view as? PPController { return c }
        for sub in view.subviews {
            if let c = firstController(in: sub) { return c }
        }
        return nil
    }

    private func rect(_ v: NSView) -> CGRect? {
        guard v.window != nil else { return nil }
        return v.convert(v.bounds, to: nil)
    }

    private func buttons(_ s: SpineUI) -> [(String, NSView)] {
        let list: [(String, NSView)] = [("Q", s.btnQ), ("M", s.btnM), ("FS", s.btnFS), ("P", s.btnP),
                                        ("B", s.btnB), ("Fwd", s.btnFwd), ("V", s.btnV), ("S", s.btnS),
                                        ("T", s.btnT), ("A", s.btnA), ("Vid", s.btnVid), ("O", s.btnO)]
        return list
    }

    private func osdRect(_ d: [String: Double]?) -> CGRect? {
        guard let d = d, let w = d["w"], let h = d["h"] else { return nil }
        let ml = d["ml"] ?? 0, mr = d["mr"] ?? 0, mt = d["mt"] ?? 0, mb = d["mb"] ?? 0
        return CGRect(x: ml, y: mb, width: max(0, w - ml - mr), height: max(0, h - mt - mb))
    }

    private func stateString(_ c: PPController, vr: Bool, fs: Bool) -> String {
        let inst = c.committedFilmFrame?["instances"] ?? 1
        let layout = c.committedFilmFrame?["layout"] ?? 0
        return "film=\(inst > 1 ? "stereo" : "flat"),vr=\(vr ? 1 : 0),fs=\(fs ? 1 : 0),"
             + "inst=\(Int(inst)),layout=\(Int(layout))"
    }
}
