// Player/Input.swift
// Mouse and keyboard routing for the player (InputController).
// Uses: AppKit, CoreGraphics, CoreImage, Darwin, Foundation, IOKit, IOKit.ps, QuartzCore, App, Camera, Engine, Platform, Stereo, UI
// Engine: mpv
import AppKit
import CoreImage
import Foundation
import IOKit
import IOKit.ps
import CoreGraphics
import Darwin
import QuartzCore

// MARK: - InputController.swift

// ================================================================
//  InputController - mouse and keyboard routing
// ================================================================
final class InputController {
    private var keyMonitor:           Any?
    private var gorHeldMotion:        [UInt16: (Int, Int, Int)] = [:]
    private var gorMotionReleaseMonitor: Any?
    private var gorFocusObservers:    [NSObjectProtocol] = []
    private var brightnessKeyMonitor: Any?
    private var lastMouseMoveTime           = Date()
    private var lastVariationUpdate         = Date()
    private weak var view: NSView?
    private let commands: InputKeyCommands
    private let wakeUI: () -> Void
    private let hideUI: () -> Void
    private var handDragBaseVolume: Float?   // the volume when a hand volume drag began (set hand-gestures)
    private let musicModeActive: () -> Bool
    private let iptvModeActive: () -> Bool
    private let musicHitTest: (CGPoint) -> Bool
    private let iptvHitTest: (CGPoint) -> Bool
    private let isShowingInputPanel: () -> Bool
    private let spineAlpha: () -> CGFloat
    private let updateVariationBroadcaster: (NSPoint) -> Void
    private let notifyBrightnessKeyChanged: () -> Void
    private let volume: () -> Float
    private let setVolume: (Float) -> Void
    private let seekRelative: (Double) -> Void
    private let simulateVolumeHover: () -> Void
    private let toggleRandomSubtitlePosition: () -> Void
    private let moveSubtitleToDefaultPosition: (Int) -> Void
    private let hitTest: (NSPoint) -> NSView?
    private let dismissActiveDropdown: () -> Void
    private let toggleFullScreenIfNotInPanel: () -> Void
    private let inSpineOrSidebar: (NSPoint) -> Bool
    private let moveMpv: (CGFloat, CGFloat) -> Void
    private let resetMpvPositionCache: () -> Void

    init(
        view: NSView,
        commands: InputKeyCommands,
        wakeUI: @escaping () -> Void,
        hideUI: @escaping () -> Void,
        musicModeActive: @escaping () -> Bool,
        iptvModeActive: @escaping () -> Bool,
        musicHitTest: @escaping (CGPoint) -> Bool,
        iptvHitTest: @escaping (CGPoint) -> Bool,
        isShowingInputPanel: @escaping () -> Bool,
        spineAlpha: @escaping () -> CGFloat,
        updateVariationBroadcaster: @escaping (NSPoint) -> Void,
        notifyBrightnessKeyChanged: @escaping () -> Void,
        volume: @escaping () -> Float,
        setVolume: @escaping (Float) -> Void,
        seekRelative: @escaping (Double) -> Void,
        simulateVolumeHover: @escaping () -> Void,
        toggleRandomSubtitlePosition: @escaping () -> Void,
        moveSubtitleToDefaultPosition: @escaping (Int) -> Void,
        hitTest: @escaping (NSPoint) -> NSView?,
        dismissActiveDropdown: @escaping () -> Void,
        toggleFullScreenIfNotInPanel: @escaping () -> Void,
        inSpineOrSidebar: @escaping (NSPoint) -> Bool,
        moveMpv: @escaping (CGFloat, CGFloat) -> Void,
        resetMpvPositionCache: @escaping () -> Void
    ) {
        self.view = view
        self.commands = commands
        self.wakeUI = wakeUI
        self.hideUI = hideUI
        self.musicModeActive = musicModeActive
        self.iptvModeActive = iptvModeActive
        self.musicHitTest = musicHitTest
        self.iptvHitTest = iptvHitTest
        self.isShowingInputPanel = isShowingInputPanel
        self.spineAlpha = spineAlpha
        self.updateVariationBroadcaster = updateVariationBroadcaster
        self.notifyBrightnessKeyChanged = notifyBrightnessKeyChanged
        self.volume = volume
        self.setVolume = setVolume
        self.seekRelative = seekRelative
        self.simulateVolumeHover = simulateVolumeHover
        self.toggleRandomSubtitlePosition = toggleRandomSubtitlePosition
        self.moveSubtitleToDefaultPosition = moveSubtitleToDefaultPosition
        self.hitTest = hitTest
        self.dismissActiveDropdown = dismissActiveDropdown
        self.toggleFullScreenIfNotInPanel = toggleFullScreenIfNotInPanel
        self.inSpineOrSidebar = inSpineOrSidebar
        self.moveMpv = moveMpv
        self.resetMpvPositionCache = resetMpvPositionCache
    }

    var timeSinceLastMouseMove: TimeInterval {
        Date().timeIntervalSince(lastMouseMoveTime)
    }

    // Hand gestures (set hand-gestures, owner 2026-12-04 16:27): the camera's gestures act through the closures the
    // keyboard uses (arrows: setVolume + simulateVolumeHover, seekRelative; Space: cycle pause), so both engines and
    // every surface the keys reach behave the same. The open-palm lock shows the controls when it opens and hides them
    // (the rest fade) when it closes.
    func applyHandGesture(_ event: HandGestureEvent) {
        if case .volume = event {} else { print("[HAND] apply event=\(event)") }
        switch event {
        case let .lock(on):
            if on { wakeUI() } else { hideUI() }
        case .playPause:
            commands.cyclePause(); wakeUI()
        case let .dragBegan(axis):
            handDragBaseVolume = axis == .volume ? volume() : nil; wakeUI()
        case let .seek(seconds):
            seekRelative(seconds); wakeUI()
        case let .volume(offset):
            guard let base = handDragBaseVolume else { return }
            setVolume(min(1, max(0, base + Float(offset)))); simulateVolumeHover(); wakeUI()
        case .dragEnded:
            handDragBaseVolume = nil
        case .toggle3D:
            // Set hand-gestures-more (owner 18:46): Shift+D's own dispatch, so the 3D menu, the store and the OSD agree.
            MainActor.assumeIsolated { ThreeDMenu.dispatch(.toggle3D) }; wakeUI()
        case .fullScreen:
            // The double click's path: not while the music or IPTV panel holds the pointer's role (same closure).
            toggleFullScreenIfNotInPanel()
        }
    }

    // MARK: - Keyboard

    /// Which handler owns a player key. One decision, read by the monitor's motion gate
    /// and by the special-key dispatch, so two paths can never both claim a chord.
    ///
    /// Set zoom-move-keys (owner 2026-12-11 02:43: "shift+ö ve ç olsun diğerine gerek yok.
    /// smooth olsun. move için de aynısı geçerli. shift + yön tuşları" and "shift yukarı seek
    /// yapıyordu. onu option ile değiştir aynı seek atlaması ile. çakışmasın"):
    /// smooth zoom moves onto Shift alone, the fn+shift variant is removed rather than left
    /// dormant, Shift+arrows are the smooth move, and the seek Shift+Up used to run is
    /// Option+Up with the same 60 s jump.
    enum PlayerKeyRoute: Equatable {
        /// Held motion: x right, y up, z zoom in. The lua eases these.
        case motion(x: Int, y: Int, z: Int)
        /// One zoom step, the single-step binding the menu declares ("=" / "-").
        case stepZoom(z: Int)
        case seek(seconds: Double)
        case volume(delta: Double)
        /// Not gor's: forwarded to mpv exactly as before.
        case forward

        static func route(keyCode: Int, characters: String, shift: Bool, option: Bool,
                          control: Bool, command: Bool) -> PlayerKeyRoute {
            // One trace line per zoom route (owner 2026-12-16 22:14): the diag packages could not say which input
            // path a zoom attempt took, because nothing recorded the route. Only the two zoom routes print, so the
            // next session's log answers "did the key reach the route" with no other noise.
            let routed = unloggedRoute(keyCode: keyCode, characters: characters, shift: shift,
                                       option: option, control: control, command: command)
            switch routed {
            case .motion(_, _, let z) where z != 0:
                print("[input-trace] route=motion z=\(z) keyCode=\(keyCode) shift=\(shift ? 1 : 0) chars=\(characters)")
            case .stepZoom(let z):
                print("[input-trace] route=stepZoom z=\(z) keyCode=\(keyCode) chars=\(characters)")
            default:
                break
            }
            return routed
        }

        /// The decision itself, byte for byte as it was: route() above only adds the trace and returns this.
        private static func unloggedRoute(keyCode: Int, characters: String, shift: Bool, option: Bool,
                                          control: Bool, command: Bool) -> PlayerKeyRoute {
            // Smooth move/zoom: Shift alone. fn is deliberately not consulted any more;
            // the fn+shift branches (Home/End/Page keyCodes and the physical-fn probe) are
            // gone, so there is one shift binding and no dormant second one.
            if shift, !option, !control, !command {
                switch keyCode {
                case 123: return .motion(x: -1, y: 0, z: 0)
                case 124: return .motion(x: 1, y: 0, z: 0)
                case 126: return .motion(x: 0, y: -1, z: 0)
                case 125: return .motion(x: 0, y: 1, z: 0)
                case 43:  return .motion(x: 0, y: 0, z: 1)    // ANSI comma key = ö here
                case 47:  return .motion(x: 0, y: 0, z: -1)   // ANSI period key = ç here
                default: break
                }
                switch characters {
                case ",", "<": return .motion(x: 0, y: 0, z: 1)
                case ".", ">": return .motion(x: 0, y: 0, z: -1)
                default: break
                }
                return .forward
            }
            // Single steps: the menu's own "=" / "-" zoom keys, unmodified.
            if !shift, !option, !control, !command {
                switch characters {
                case "=": return .stepZoom(z: 1)
                case "-": return .stepZoom(z: -1)
                default: break
                }
            }
            // Arrows without Shift: left/right volume, up/down seek. Option rides along as
            // it always has, which is what puts the old Shift+Up seek on Option+Up with the
            // same jump; Shift is excluded so Shift+arrows stay the smooth move.
            if !command, !shift {
                switch keyCode {
                case 123: return .volume(delta: -0.05)
                case 124: return .volume(delta: 0.05)
                case 126: return .seek(seconds: 60)
                case 125: return .seek(seconds: -60)
                default: break
                }
            }
            return .forward
        }
    }


    // Explicit owner for fn+shift hold. While the gorav host is the active engine it owns these events, so this
    // controller passes the whole event through untouched: no forward, no consume, no refusal path.
    // The predicate is the host's own, so the two sides cannot disagree.
    private func goravHostOwnsHold(_ e: NSEvent) -> Bool {
        guard (NSApp.delegate as? AppDelegate)?.activePlayerEngine == .gorav else { return false }
        return GorAVHostWindow.holdKeyAdmitted(
            keyCode: e.keyCode, flags: e.modifierFlags,
            physicalFnDown: CGEventSource.flagsState(.combinedSessionState).contains(.maskSecondaryFn))
    }

    func startKeyboardMonitor() {
        // Re-arming must not orphan an active local monitor. The newest
        // registration owns each key event; route/reset semantics stay unchanged.
        if let previous = keyMonitor {
            NSEvent.removeMonitor(previous)
            keyMonitor = nil
        }
        startGorMotionReleaseWatch()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] e in
            guard let self = self, self.view != nil else { return e }
            if self.goravHostOwnsHold(e) { return e }
            // 3D keys reach the 3D menu in music mode too (owner 2026-12-02 01:13: Shift+S / Shift+D on an album cover did nothing,
            // because this line passed every key through untouched in music mode). Only the 3D keymap rows; text fields keep their keys.
            if self.musicModeActive(), self.threeDKeyInMusicMode(e) { return nil }
            if self.musicModeActive() { return e }
            if self.iptvModeActive() { return e }
            // Card F9/F8 (2026-12-14, owner: "photon on/off does not work while the HUD is open"): the photon
            // on/off pair are app shortcuts, not text entry. The panel/HUD gate below passes every
            // key through to whatever owns the keyboard, and that owner has no binding for them, so
            // the toggle never reached mpv. Claim the two function keys ahead of that gate and send
            // them exactly where the normal path sends them: same key, same destination, only the
            // swallow is gone.
            if PhotonKeyClaim.route(keyCode: e.keyCode, modifiers: e.modifierFlags,
                                    iptvActive: self.iptvModeActive()) == .photonToggle {
                // The mpv route forwards the key and lets photon's binding decide; the gorav route has
                // no mpv to forward to, so the pair moves the mirror and the live session instead
                // (card 2026-12-10 23:09, "F9 cannot turn photon off and on with the HUD open").
                if let app = NSApp.delegate as? AppDelegate, app.activePlayerEngine == .gorav {
                    // The monitor closure is not isolated; the toggle is @MainActor (same shape as
                    // AppDelegate.goravCurrentTime). A key event is delivered on the main thread.
                    MainActor.assumeIsolated { app.togglePhotonForActiveEngine() }
                } else {
                    self.forwardKeyToMPV(e)
                }
                return nil
            }

            if self.isShowingInputPanel() || PanelKeyOwnership.shared.panelOwnsKey || e.window is GORInputPanel { return e }

            if e.modifierFlags.intersection([.command, .option, .control, .shift]) == [.command, .option] {
                let clipKeys: [UInt16: ClipboardShortcutKey] = [8: .c, 5: .g, 6: .z, 7: .x, 31: .o, 3: .f]
                if let key = clipKeys[e.keyCode] {
                    self.commands.clipboardShortcut(key)
                    return nil
                }
            }

            if let message = self.grainSizeTrimMessage(e) {
                guard self.hasPlayerKeyFocus(e) else { return e }
                self.sendGrainSizeTrim(message)
                return nil
            }

            if self.isPhotonAdjustKey(e) {
                guard self.hasPlayerKeyFocus(e) else { return e }
                self.forwardKeyToMPV(e)
                return nil
            }

            if self.gorMotionMatches(e) {
                guard self.hasPlayerKeyFocus(e) else { return e }
                self.gorMotionApply(e)
                return nil
            }

            if e.modifierFlags.contains(.command) { return e }

            // Shift+Q is the app menu's "restart" key equivalent (AppDelegate.buildMenuBar). The
            // monitor must not swallow it into mpv (where Shift+q is quit-watch-later): pass it
            // through like the Command keys above, or keyboard restart never fires.
            if isRestartMenuKey(e) { return e }
            if isWireToggleMenuKey(e) { return e }   // camera > wireframe > all on/off (Shift+W)

            if self.handleSpecialKeyCommands(event: e) { return nil }
            self.forwardKeyToMPV(e)
            return nil
        }
    }

    func startBrightnessKeyMonitor() {
        brightnessKeyMonitor = NSEvent.addLocalMonitorForEvents(matching: .systemDefined) { [weak self] e in
            guard e.subtype.rawValue == 8 else { return e }
            let keyCode = (e.data1 & 0xFFFF0000) >> 16
            if keyCode == 2 || keyCode == 3 {
                self?.notifyBrightnessKeyChanged()
            }
            return e
        }
    }
    /// Owner 2026-12-11 02:43: "pip modda köşe değiştirmece de fn+ yön tuşu olsun." That is
    /// already the binding: PlayerPictureInPicture.direction requires fn, and this runs first in
    /// handleSpecialKeyCommands with every other modifier empty, so fn+arrow can only be a corner
    /// move. It cannot fire outside pip either: movePictureInPicture refuses unless
    /// pictureInPictureActive (or the embedded gorav pip window). The zoom ruling freed fn, and
    /// nothing else claims fn+arrow.
    private func handlePictureInPictureCornerKey(_ event: NSEvent) -> Bool {
        let modifiers = event.modifierFlags.intersection([.command, .shift, .option, .control])
        guard modifiers.isEmpty, hasPlayerKeyFocus(event),
              let direction = PlayerPictureInPicture.direction(
                keyCode: event.keyCode,
                fnHeld: CGEventSource.flagsState(.combinedSessionState).contains(.maskSecondaryFn)),
              let app = NSApp.delegate as? AppDelegate else { return false }
        return app.movePictureInPicture(direction: direction)
    }
    /// Key ownership contract (pass-5 #8): Swift owns arrows
    /// (L/R volume, U/D seek), Shift+digit speeds, Shift+V/H/R/[/],
    /// and Cmd+Opt+C/G/Z/X/O/F (re-emitted to mpv as Meta+Alt+*). Everything
    /// else is forwarded to mpv via mpvKeyName. input.conf must mirror
    /// the Swift-owned set - keep them in sync when editing either side.
    private func handleSpecialKeyCommands(event: NSEvent) -> Bool {
        if handlePictureInPictureCornerKey(event) { return true }
        let flags   = event.modifierFlags
        let keyCode = event.keyCode

        if [123, 124, 125, 126].contains(keyCode) { wakeUI() }

        switch playerKeyRoute(event) {
        case let .volume(delta):
            setVolume(min(1, max(0, volume() + Float(delta))))
            simulateVolumeHover()
            return true
        case let .seek(seconds):
            seekRelative(seconds)
            return true
        case .motion, .stepZoom:
            break   // the monitor's motion gate has already claimed these
        case .forward:
            break
        }

        // Set shot-3d: plain S went to mpv's own binding (screenshot subtitles), past gor; it now takes gor's screenshot, which
        // in 3D is the window as seen (UI/MenuActions.swift takeScreenshot). Shift+S stays the 3D key, Ctrl+S stays mpv's.
        if event.charactersIgnoringModifiers?.lowercased() == "s", flags.intersection([.command, .control, .option, .shift]).isEmpty {
            if !event.isARepeat { (NSApp.delegate as? AppDelegate)?.takeScreenshot("subtitles") }
            return true
        }

        if flags.contains(.shift) {
            if let keyChar = event.charactersIgnoringModifiers?.first,
               keyChar == "0" {
                toggleRandomSubtitlePosition()
                return true
            }
        }

        // Set zoom-move-keys: the stepped zoom that Shift+"," and Shift+"." used to run here is
        // gone, not disabled. Shift alone is the smooth zoom now (PlayerKeyRoute.motion), and the
        // single-step zoom keeps its own "=" / "-" binding above. A dead shift branch would have
        // shadowed the smooth one, because this function runs after the motion gate returns.

        // 191b B5: the ONE keymap table (ThreeDKeymap.rows) drives both the 3d menu key equivalents and this keyboard path,
        // so they can never diverge. Exact modifier equality; keyCode pins the physical bracket keys (ANSI 30=']', 33='[')
        // because Shift/Option change the typed glyph. Anything not in the table falls through to mpv exactly as before.
        // Cross-eye stays Ctrl+Shift+X (Shift+X/Option+X are photon sharpen, non-3D); subtitle depth moved to Ctrl+Shift+[/]
        // because B4 claims Option+Shift+[/] for VR180 screen size. See ThreeDKeymap.moves for the full audit.
        if let act = ThreeDKeymap.match(charactersIgnoringModifiers: event.charactersIgnoringModifiers, keyCode: Int(keyCode),
                                        shift: flags.contains(.shift), option: flags.contains(.option),
                                        control: flags.contains(.control), command: flags.contains(.command)) {
            if !event.isARepeat { MainActor.assumeIsolated {ThreeDMenu.dispatch(act)} }
            return true
        }

        if flags.contains(.shift) {
            guard let keyChar = event.charactersIgnoringModifiers?.first,
                  let number  = Int(String(keyChar)),
                  (1...9).contains(number) else { return false }
            moveSubtitleToDefaultPosition(number)
            return true
        }

        return false
    }

    // Size trim is separate from amount/strength; plain b keeps its existing binding.
    private func grainSizeTrimMessage(_ event: NSEvent) -> PhotonGrainTrim? {
        guard event.charactersIgnoringModifiers?.lowercased() == "b" else { return nil }
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        if flags == [.shift] { return .up }
        if flags == [.command] { return .down }
        if flags == [.command, .shift] { return .reset }
        return nil
    }
    /// Music mode: a ThreeDKeymap row (the same table the 3D menu and the player path use) is dispatched to the 3D menu, so the
    /// cover art can be looked at in 3D like any picture. Not while a text field or field editor (the music search) has focus,
    /// an input panel is up, or the key comes from another window.
    private func threeDKeyInMusicMode(_ e: NSEvent) -> Bool {
        guard !iptvModeActive(), !isShowingInputPanel(), !(e.window is GORInputPanel),
              let player = view as? PPController, let window = player.window, e.window === window else { return false }
        if let r = window.firstResponder, r is NSText || r is NSTextView { return false }
        let flags = e.modifierFlags
        guard let act = ThreeDKeymap.match(charactersIgnoringModifiers: e.charactersIgnoringModifiers, keyCode: Int(e.keyCode),
                                           shift: flags.contains(.shift), option: flags.contains(.option),
                                           control: flags.contains(.control), command: flags.contains(.command)) else { return false }
        if !e.isARepeat { MainActor.assumeIsolated {ThreeDMenu.dispatch(act)} }
        return true
    }

    private func sendGrainSizeTrim(_ trim: PhotonGrainTrim) {
        commands.grainSizeTrim(trim)
    }

    // Grain "strength" shortcuts adjust amount offset; sharp adjusts its factor;
    // Cmd/Shift+B trims grain size; Cmd+Shift+B resets trim.
    // Accept only exact Shift or Command modifiers, ignoring Caps Lock.
    private func isPhotonAdjustKey(_ event: NSEvent) -> Bool {
        let flags = event.modifierFlags.intersection([.command, .shift, .option, .control])
        guard flags == [.command] || flags == [.shift],
              let key = event.charactersIgnoringModifiers?.lowercased() else { return false }
        return key == "g" || key == "x"
    }

    // gor motion keys. The easing lives in gor-fit.lua. A held key is sent as "hold dx dy dz" on every key-down and key
    // repeat; "hold 0 0 0" goes out on key-up, when shift is let go, or when the app/window loses focus. The lua only
    // follows the held direction (speed eases in and out), so nothing is queued and nothing runs on after release.
    //   shift+arrows     move the picture (123 left, 124 right, 126 up, 125 down).
    //   shift+, / .      zoom in / zoom out. Matched by PHYSICAL keyCode (43 = the ANSI comma key, 47 = the ANSI period
    //                    key, which is ö and ç on the owner's layout) or by the typed character "<" ">".
    //   plain = and -    the single-step zoom the menu declares.
    // Set zoom-move-keys (owner 2026-12-11 02:43): Shift alone is the smooth chord. The fn+shift keymap that used to be
    // here (Home/End/Page Up/Page Down keyCodes 115/119/116/121, plus a physical-fn probe for arrows delivered as arrows)
    // is deleted, not disabled: there is no second binding to keep in sync, and fn is left free for the pip corner keys.
    // An unmatched Shift chord is logged (first 25 only) so a real build shows the codes it receives.
    private var gorKeyLogCount = 0
    private func playerKeyRoute(_ event: NSEvent) -> PlayerKeyRoute {
        let flags = event.modifierFlags
        return PlayerKeyRoute.route(keyCode: Int(event.keyCode),
                                    characters: event.charactersIgnoringModifiers ?? "",
                                    shift: flags.contains(.shift), option: flags.contains(.option),
                                    control: flags.contains(.control), command: flags.contains(.command))
    }
    private func gorMotionMatches(_ event: NSEvent) -> Bool {
        switch playerKeyRoute(event) {
        case .motion, .stepZoom: return true
        case .seek, .volume, .forward: break
        }
        // Unmatched Shift chords are logged (first 25) so a real build shows the codes it
        // receives; the fn+shift diagnostic that used to live here is gone with the branch.
        if gorKeyLogCount < 25, event.type == .keyDown, event.modifierFlags.contains(.shift),
           !event.modifierFlags.contains(.command) {
            gorKeyLogCount += 1
            print("[gor-motion] unmatched shift key: keyCode=\(event.keyCode) chars=\(event.charactersIgnoringModifiers ?? "") flags=\(event.modifierFlags.rawValue)")
        }
        return false
    }
    private func gorMotionApply(_ event: NSEvent) {
        switch playerKeyRoute(event) {
        case let .motion(x, y, z):
            gorHeldMotion[event.keyCode] = (x, y, z)
            gorSendHold()
        case let .stepZoom(z):
            commands.motionStep(z: z)
        case .seek, .volume, .forward:
            break
        }
    }
    private func gorSendHold() {
        var x = 0, y = 0, z = 0
        for v in gorHeldMotion.values { x += v.0; y += v.1; z += v.2 }
        x = max(-1, min(1, x)); y = max(-1, min(1, y)); z = max(-1, min(1, z))
        commands.motionHold(x: x, y: y, z: z)
    }
    private func gorReleaseAllMotion() {
        guard !gorHeldMotion.isEmpty else { return }
        gorHeldMotion.removeAll()
        gorSendHold()
    }

    // Key-up, shift/fn released, and focus loss all end a held move/zoom. (gor-fit.lua also stops by itself 0.6 s after the
    // last refresh if a key-up is ever lost.)
    private func startGorMotionReleaseWatch() {
        if let old = gorMotionReleaseMonitor { NSEvent.removeMonitor(old) }
        gorMotionReleaseMonitor = NSEvent.addLocalMonitorForEvents(matching: [.keyUp, .flagsChanged]) { [weak self] e in
            guard let self = self, !self.gorHeldMotion.isEmpty else { return e }
            if e.type == .keyUp {
                if self.gorHeldMotion.removeValue(forKey: e.keyCode) != nil { self.gorSendHold() }
                else if !e.modifierFlags.contains(.shift) { self.gorReleaseAllMotion() }
            } else if !e.modifierFlags.contains(.shift) || !e.modifierFlags.contains(.function) {
                self.gorReleaseAllMotion()
            }
            return e
        }
        if gorFocusObservers.isEmpty {
            let c = NotificationCenter.default
            for name in [NSApplication.didResignActiveNotification, NSWindow.didResignKeyNotification] {
                gorFocusObservers.append(c.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                    self?.gorReleaseAllMotion()
                })
            }
        }
    }
    private func hasPlayerKeyFocus(_ event: NSEvent) -> Bool {
        guard !musicModeActive(), !iptvModeActive(), !isShowingInputPanel(),
              let player = view as? PPController,
              let window = player.window,
              window.isKeyWindow, NSApp.keyWindow === window,
              event.window === window,
              let responder = window.firstResponder else { return false }
        // Positive identity guard rejects every text field, field editor and
        // editable control, including future/custom ones, without a panel list.
        guard !(responder is NSText), !(responder is NSTextView),
              !(responder is NSControl) else { return false }
        return responder === player
    }

    /// True for the app menu's restart key equivalent: Shift+Q alone (AppDelegate.buildMenuBar).
    /// Exact modifier equality so Shift+Option+Q and friends keep their existing routes.
    private func isRestartMenuKey(_ event: NSEvent) -> Bool {
        event.modifierFlags.intersection([.command, .control, .option, .shift]) == [.shift]
            && event.charactersIgnoringModifiers?.lowercased() == "q"
    }
    /// True for the camera > wireframe > all on/off key equivalent: Shift+W alone (AppDelegate.buildMenuBar). Plain w stays panscan -.
    private func isWireToggleMenuKey(_ event: NSEvent) -> Bool {
        event.modifierFlags.intersection([.command, .control, .option, .shift]) == [.shift]
            && event.charactersIgnoringModifiers?.lowercased() == "w"
    }
    private func forwardKeyToMPV(_ event: NSEvent) {
        let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
        if event.charactersIgnoringModifiers == " " &&
            flags.intersection([.command, .control, .option, .shift]).isEmpty {
            commands.cyclePause()
            return
        }
        let mpvKey = mpvKeyName(event)
        guard !mpvKey.isEmpty else { return }
        commands.forwardKey(mpvKey)
    }

    /// F9 (keyCode 101) with no modifiers: photon's toggle, and ONLY F9. F8 (100) is the HUD toggle
    /// (`photon-hud.lua:873`, mp.add_key_binding("F8","toggle-hud")), not a photon power key: claiming
    /// it here took the HUD key away from the HUD whenever a panel owned the keyboard, which is the
    /// owner's 2026-12-10 report read correctly ("with the HUD open, F9 cannot turn photon off and
    /// on"). photon.lua:7483 binds F9 alone as mp.add_key_binding("F9","toggle-photon").
    private func mpvKeyName(_ event: NSEvent) -> String {
        let mods  = event.modifierFlags
        var parts = [String]()
        // Never turn arbitrary Command events into mpv keys.
        if mods.contains(.command) {
            guard isPhotonAdjustKey(event), hasPlayerKeyFocus(event) else { return "" }
            parts.append("Meta")
        }
        if mods.contains(.control) { parts.append("Ctrl") }
        if mods.contains(.option)  { parts.append("Alt")  }
        if mods.contains(.shift)   { parts.append("Shift") }

        let specialKeys: [UInt16: String] = [
            36: "ENTER",  48: "TAB",       51: "BS",          53: "ESC",
            63: "PLAYPAUSE",
            71: "KP0",    75: "KP_DEC",    76: "KP_ENTER",
            78: "KP_SUBTRACT",             81: "KP_EQUAL",    82: "KP0",
            96: "F5",     97: "F6",        98: "F7",          99: "F3",
           100: "F8",    101: "F9",       103: "F11",
           109: "F10",   111: "F12",      118: "F4",
           120: "F2",    122: "F1",       123: "LEFT",       124: "RIGHT",
           125: "DOWN",  126: "UP",
        ]

        if let special = specialKeys[event.keyCode] {
            parts.append(special)
        } else if let chars = event.charactersIgnoringModifiers, !chars.isEmpty {
            let c = chars.lowercased()
            switch c {
            case " ":           parts.append("SPACE")
            case "\t":          parts.append("TAB")
            case "\r", "\n":    parts.append("ENTER")
            case "\u{1b}":      parts.append("ESC")
            default:            parts.append(c)
            }
        } else {
            return ""
        }
        return parts.joined(separator: "+")
    }

    @discardableResult
    func handleViewKeyDown(_ event: NSEvent) -> Bool {
        if goravHostOwnsHold(event) { return false }
        if let message = grainSizeTrimMessage(event) {
            guard hasPlayerKeyFocus(event) else { return false }
            sendGrainSizeTrim(message)
            return true
        }
        if isPhotonAdjustKey(event) {
            guard hasPlayerKeyFocus(event) else { return false }
            forwardKeyToMPV(event)
            return true
        }
        if gorMotionMatches(event) {
            guard hasPlayerKeyFocus(event) else { return false }
            gorMotionApply(event)
            return true
        }
        // Command events not consumed by the local monitor belong to AppKit.
        if event.modifierFlags.contains(.command) { return false }
        // Shift+Q likewise: the restart menu equivalent, never an mpv key (see startKeyboardMonitor).
        if isRestartMenuKey(event) { return false }
        if isWireToggleMenuKey(event) { return false }
        if !handleSpecialKeyCommands(event: event) { forwardKeyToMPV(event) }
        return true
    }

    // MARK: - Mouse

    @discardableResult
    func handleMouseDown(with event: NSEvent) -> Bool {
        let loc     = event.locationInWindow
        let hit = hitTest(loc)

        var current: NSView? = hit
        while current != nil {
            if let dropRow  = current as? DropRow  {
                dropRow.mouseDown(with: event); return true
            }
            if let dropList = current as? DropdownList {
                dropList.dismiss(); return true
            }
            current = current?.superview
        }

        dismissActiveDropdown()

        if event.clickCount == 2 {
            guard let view = view else { return false }
            let convertedLoc = view.convert(loc, from: nil)
            let inMusic = musicHitTest(convertedLoc)
            let inIptv  = iptvHitTest(convertedLoc)
            if !inMusic, !inIptv { toggleFullScreenIfNotInPanel() }
        }
        return false
    }

    func handleMouseDragged(with event: NSEvent) {
        guard event.type == .leftMouseDragged, let view = view else { return }
        let loc       = view.convert(event.locationInWindow, from: nil)
        let inMusic   = musicHitTest(loc)
        let inIptv    = iptvHitTest(loc)
        if !inMusic, !inIptv, !inSpineOrSidebar(loc) {
            moveMpv(event.deltaX, event.deltaY)
        }
    }

    func handleMouseUp(with event: NSEvent) {
        resetMpvPositionCache()
    }

    func handleMouseEntered(with event: NSEvent) {
        lastMouseMoveTime = Date()
    }

    func handleMouseExited(with event: NSEvent) {
        lastMouseMoveTime = Date()
    }

    func handleMouseMoved(with event: NSEvent) {
        lastMouseMoveTime = Date()

        let throttle: TimeInterval = spineAlpha() > 0.5 ? 0.5 : 0.2

        let now = Date()
        if now.timeIntervalSince(lastVariationUpdate) > throttle {
            lastVariationUpdate = now
            updateVariationBroadcaster(event.locationInWindow)
        }
    }
}

// MARK: - DragDropHandler.swift

// MARK: - DragDropHandler
// ================================================================
//  DragDropHandler - file drag routing
// ================================================================
// I11 / TRAP-04: match PPController.openMediaFile() routing for fonts, subtitles and media.
// Coupled: PPController.openMediaFile() (PPController.swift); edit both drag paths together.
// SCRIPT-02: font extension sets come from FontDropGuard; do not re-add local literals here.
final class DragDropHandler {
    private var lastDraggedURLs:      [URL]    = []
    private var dragInProgress                 = false
    private var dragStartLocation:    NSPoint  = .zero
    private var lastDragChangeCount:  Int      = 0
    private weak var window: NSWindow?
    private let stopTorrent: () -> Void
    private let streamTorrent: (String) -> Void
    private let openMediaFile: (String) -> Void
    private let photonEnabled: () -> Bool
    private let commands: InputKeyCommands
    private let batchIPC: (String) -> Void
    init(
        window: NSWindow?,
        stopTorrent: @escaping () -> Void,
        streamTorrent: @escaping (String) -> Void,
        openMediaFile: @escaping (String) -> Void,
        photonEnabled: @escaping () -> Bool,
        commands: InputKeyCommands,
        batchIPC: @escaping (String) -> Void
    ) {
        self.window = window
        self.stopTorrent = stopTorrent
        self.streamTorrent = streamTorrent
        self.openMediaFile = openMediaFile
        self.photonEnabled = photonEnabled
        self.commands = commands
        self.batchIPC = batchIPC
    }
    func start() {
        lastDragChangeCount = NSPasteboard(name: .drag).changeCount
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown]) { [weak self] _ in
            self?.dragStartLocation  = NSEvent.mouseLocation
            self?.dragInProgress     = false
            self?.lastDragChangeCount = NSPasteboard(name: .drag).changeCount
        }
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged]) { [weak self] _ in
            guard let self = self else { return }
            let cur = NSEvent.mouseLocation
            let dx  = cur.x - self.dragStartLocation.x
            let dy  = cur.y - self.dragStartLocation.y
            if sqrt(dx*dx + dy*dy) > 10 { self.dragInProgress = true }
        }
        NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseUp]) { [weak self] _ in
            guard let self = self else { return }
            defer { self.dragInProgress = false }
            guard self.dragInProgress else { return }
            let currentChangeCount = NSPasteboard(name: .drag).changeCount
            guard currentChangeCount != self.lastDragChangeCount else { return }
            guard let win = self.window else { return }
            guard win.isVisible, win.isOnActiveSpace else { return }
            guard win.frame.contains(NSEvent.mouseLocation) else { return }
            let pb = NSPasteboard(name: .drag)
            guard let items = pb.pasteboardItems, !items.isEmpty else { return }
            let urls = items.compactMap { item -> URL? in
                guard let str = item.string(forType: .fileURL) else { return nil }
                return URL(string: str)
            }
            guard !urls.isEmpty else { return }
            guard urls != self.lastDraggedURLs else { return }
            self.lastDraggedURLs = urls
            var isFirst = true
            var hasNonFont = false
            for url in urls {
                let fontExts = FontDropGuard.blockedExtensions
                if !fontExts.contains(url.pathExtension.lowercased()) { hasNonFont = true; break }
            }
            if hasNonFont { self.stopTorrent() }
            for url in urls {
                let fontExts = FontDropGuard.loadableExtensions
                if fontExts.contains(url.pathExtension.lowercased()) {
                    _ = PhotonFont.loadFromURL(url)
                    if PhotonFont.needsAxisMapping {
                        PhotonFont.presentAxisMapping()
                    }
                    continue
                }
                if FontDropGuard.rejectedExtensions.contains(url.pathExtension.lowercased()) {
                    NSLog("[block_fonts] rejected font drop: %@", url.path)
                    continue
                }
                let subExts: Set<String> = ["srt","ass","ssa","vtt","sub"]
                if subExts.contains(url.pathExtension.lowercased()) {
                    self.commands.addSubtitle(url.path)
                    continue
                }
                if url.pathExtension.lowercased() == "torrent" {
                    self.streamTorrent(url.path)
                    continue
                }
                let imageExts: Set<String> = [
                    "jpg","jpeg","png","gif","bmp","webp",
                    "tiff","tif","ico","heic","heif","avif"
                ]
                if imageExts.contains(url.pathExtension.lowercased()) {
                    self.openMediaFile(url.path)
                    continue
                }
                let mode = isFirst ? "replace" : "append-play"
                if mode == "replace" {
                    self.openMediaFile(url.path)
                } else {
                    self.commands.appendPlay(url.path)
                }
                isFirst = false
            }
        }
    }
}

/// Which keys this app claims for the photon on/off pair. F9 only: F8 is photon's HUD toggle, and claiming
/// the pair before the panel gate swallowed the HUD key (card 2026-12-14). Kept out of the event path so a
/// test can pin the claim without a window server; the press itself still needs a run.
enum PhotonKeyClaim {
    /// What the key path does with a press.
    enum Route: Equatable {
        /// Not ours: the panel/HUD gate and mpv's own bindings see the key, which is how F8 reaches the HUD.
        case passThrough
        /// Ours: applied to the active engine and swallowed, so a panel that owns the keyboard cannot eat it.
        case photonToggle
    }

    static func isToggleKey(keyCode: UInt16, modifiers: NSEvent.ModifierFlags) -> Bool {
        guard keyCode == 101 else { return false }
        return modifiers.intersection([.command, .control, .option, .shift]).isEmpty
    }

    /// The decision the key path makes, kept out of the event handler so it can be pinned without a window
    /// server: F9 with no modifiers is the photon toggle, F8 belongs to the HUD, a modified F9 is not ours, and
    /// in IPTV mode the keyboard belongs to that mode. The press itself is still a run on the Mac.
    static func route(keyCode: UInt16, modifiers: NSEvent.ModifierFlags, iptvActive: Bool) -> Route {
        guard !iptvActive else { return .passThrough }
        return isToggleKey(keyCode: keyCode, modifiers: modifiers) ? .photonToggle : .passThrough
    }
}
