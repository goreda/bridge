// App/AppDelegate-Menu.swift
// App delegate (part 2, from the menu section on) plus independent document router, overlay tick gate and pip window menu gate.
// Uses: AppKit, CoreAudio, CoreFoundation, CoreGraphics, CryptoKit, Darwin, Dispatch, GorAVPlaybackCore, QuartzCore, Camera, Engine, Media, Picture, Platform, Player, Session, Stereo, Subtitles, UI, Foundation
// Engine: both
import CoreFoundation
import AppKit
import GorAVPlaybackCore
import GorAVCore
import CoreAudio
import CoreGraphics
import Dispatch
import QuartzCore
import Darwin
import CryptoKit
import Foundation

/// What a pip request may do in the current window state. The menu item's validation
/// and the action both read this one plan, so the item can never be greyed out in a
/// state the action could serve.
///
/// Set pip-fullscreen (owner 2026-12-11 02:38: "pip haala window only. fullscreen iken
/// calismiyor kisayol. menu item de greyed out"). The validation refused the item
/// whenever playerFullscreenState was true and titled it "pip (window only)", while the
/// action had already learned to leave fullscreen and enter pip once the geometry
/// settled. The shortcut is that item's key equivalent, so the same refusal killed the
/// key: two opinions about fullscreen, and the menu's was the wrong one.
enum PipEntryPlan: Equatable {
    /// No overlay window: there is nothing to make small, so the item is disabled.
    case refusedNoWindow
    /// Leave fullscreen (or wait for the geometry transition to settle), then enter pip.
    case deferred
    /// Window mode and nothing in flight: enter pip now.
    case proceed

    static func plan(hasWindow: Bool, fullscreen: Bool, transitionActive: Bool) -> PipEntryPlan {
        guard hasWindow else { return .refusedNoWindow }
        if fullscreen || transitionActive { return .deferred }
        return .proceed
    }

    /// Only the missing window disables the item. Fullscreen used to disable it and must not:
    /// it is exactly the state the deferral exists to leave.
    var menuAvailable: Bool { self != .refusedNoWindow }
}

// MARK: - AppDelegate.swift
extension AppDelegate {
    // MARK: - Menu

    func item(_ title: String, action: Selector, key: String = "", mods: NSEvent.ModifierFlags = .command, target: AnyObject? = nil) -> NSMenuItem {
        let i = NSMenuItem(title: title, action: action, keyEquivalent: key)
        i.keyEquivalentModifierMask = key.isEmpty ? [] : mods
        i.target = target ?? self
        return i
    }

    /// Keep menu width stable. Progress belongs in the tooltip, never the title.
    func setCropDetectMenuStatus(_ status: String?) {
        cropDetectMenuItem?.title = "detect"
        cropDetectMenuItem?.toolTip = status
    }

    func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(menuPlayerEngine(_:)) {
            menuItem.state = menuItem.representedObject as? String == selectedPlayerEngine.rawValue ? .on : .off
            // A backend failing admission (gorav stub) is grayed out; the checkmark still reflects the saved selection.
            let engine = (menuItem.representedObject as? String).flatMap(PlayerEngine.init(rawValue:)) ?? .mpv
            return PlayerBackendRoute.resolve(engine).active == engine
        }
        guard let action = menuItem.action else { return true }
        // Set camera-live: the camera menu's check marks and availability.
        if let camera = CameraLive.shared.menuState(action) { menuItem.state = camera.on ? .on : .off; return camera.enabled }
        if action == #selector(menuCloseFilm) { return CameraLive.shared.filmLoaded }
        if activePlayerEngine == .gorav {
            if action == #selector(menuPictureInPicture) {menuItem.title="pip";menuItem.state=embeddedPiP ? .on:.off;return embeddedWindow != nil}
            if action == #selector(menuWindowFront) || action == #selector(menuWindowMinimize) {return embeddedWindow != nil}
        }
        if action == #selector(menuVideoFormat(_:)),let choice=menuItem.representedObject as? [String:String],let ratio=Double(choice["ratio"] ?? "") {
            let active:Double?
            if choice["kind"] == "crop" {active=controller?.selectedMenuCropAspect}
            else if case .ratio(let value)=currentAspectPreset {active=value} else {active=nil}
            menuItem.state=active.map{abs($0-ratio)<0.000001} == true ? .on : .off
            return controller != nil
        }

        if action == #selector(menuPictureInPicture) {
            // Set pip-fullscreen: one plan, read here and in togglePlayerPictureInPicture.
            // The title no longer says "pip (window only)" in fullscreen, because the request
            // is served there now: fullscreen is left, then pip is entered when geometry settles.
            let plan=PipEntryPlan.plan(hasWindow:overlayWin != nil,fullscreen:playerFullscreenState == true,transitionActive:windowGeometryTransitionActive)
            menuItem.title="pip"
            menuItem.state=pictureInPictureActive ? .on : .off
            return plan.menuAvailable
        }
        if action == #selector(menuWindowPlacement(_:)) {
            // Size items do nothing in PiP (placePlayerWindow): dimmed there instead of silently ignoring the click.
            let mode = menuItem.representedObject as? String ?? ""
            return overlayWin != nil && playerFullscreenState != true && PipWindowMenuGate.acts(mode: mode, pictureInPictureActive: pictureInPictureActive)
        }
        if action == #selector(menuWindowMinimize) {
            menuItem.title=playerWindowIsMinimized ? "restore" : "minimize"
            return overlayWin != nil
        }
        if action == #selector(menuWindowFront) {return overlayWin != nil}

        // gor motion items carry display-only key equivalents: a KEYBOARD event never runs them through the menu (the player's
        // key monitor owns the keys; with a text field focused the key must reach the field). Mouse clicks are unaffected.
        let gorMotionSelectors: [Selector] = [#selector(menuZoomIn), #selector(menuZoomOut), #selector(menuPanVideoLeft),
            #selector(menuPanVideoRight), #selector(menuPanVideoUp), #selector(menuPanVideoDown)]
        if gorMotionSelectors.contains(action), NSApp.currentEvent?.type == .keyDown { return false }
        let ratioSelectors: [Selector: Double] = [
            #selector(menuAspect133): 1.33, #selector(menuAspect137): 1.37,
            #selector(menuAspect143): 1.43, #selector(menuAspect166): 1.66,
            #selector(menuAspect178): 1.78, #selector(menuAspect185): 1.85,
            #selector(menuAspect200): 2.00, #selector(menuAspect220): 2.20,
            #selector(menuAspect235): 2.35, #selector(menuAspect239): 2.39,
            #selector(menuAspect255): 2.55, #selector(menuAspect259): 2.59,
            #selector(menuAspect276): 2.76, #selector(menuAspect300): 3.00,
            #selector(menuAspect400): 4.00, #selector(menuAspect500): 5.00,
            #selector(menuAspect600): 6.00, #selector(menuAspect700): 7.00,
            #selector(menuAspect1610): 1.60, #selector(menuAspect32): 1.50,
            #selector(menuAspect11): 1.00, #selector(menuAspect54): 1.25,
            #selector(menuAspect916): 0.56, #selector(menuAspect34): 0.75,
        ]
        if let ratio = ratioSelectors[action] {
            if case .ratio(let active) = currentAspectPreset {
                menuItem.state = abs(active - ratio) < 0.001 ? .on : .off
            } else {
                menuItem.state = .off
            }
            return true
        }
        if action == #selector(menuAspectDefault) {
            menuItem.state = (currentAspectPreset == .defaultAR) ? .on : .off
            return true
        }
        let photonSelectors: [Selector: String] = [
            #selector(menuPhotonToggle): "photon", #selector(menuPhotonHUD): "hud",
            #selector(menuPhotonBright): "bright", #selector(menuPhotonSharp): "sharp",
            #selector(menuPhotonGrain): "grain", #selector(menuPhotonChrome): "chrome",
            #selector(menuPhotonChromeFilter): "chrome-filter", #selector(menuPhotonNegativ): "negativ",
        ]
        if let key = photonSelectors[action] {
            let enabled = key == "photon" ? photonEnabled : (photonMenuStates[key] ?? false)
            menuItem.state = enabled ? .on : .off
            return true
        }
        if action == #selector(menuMusicMode) {
            menuItem.state = (controller?.isMusicMode == true) ? .on : .off
            return true
        }
        if action == #selector(menuIptvMode) {
            menuItem.state = (controller?.isIptvMode == true) ? .on : .off
            return true
        }
        if action == #selector(menuLiveCaption) {
            menuItem.state = LiveCaptionController.shared.isActive ? .on : .off
            return true
        }
        if action == #selector(menuCaptionModel(_:)) {
            menuItem.state = (menuItem.representedObject as? String) == LiveCaptionController.shared.modelName ? .on : .off
            return true
        }
        if action == #selector(menuNightMode) {
            menuItem.state = AudioMenuState.nightMode ? .on : .off
            return true
        }
        if action == #selector(menuNormalize) {
            menuItem.state = AudioMenuState.normalize ? .on : .off
            return true
        }
        if action == #selector(menuAudioChannels(_:)) {
            menuItem.state = (menuItem.representedObject as? String) == AudioMenuState.channelLayout ? .on : .off
            return true
        }
        if action == #selector(menuAudioEqualizer(_:)) {
            menuItem.state = (menuItem.representedObject as? String) == AudioMenuState.equalizer ? .on : .off
            return true
        }
        if action == #selector(menuSaveSrcSubtitle) {
            return controller?.subtitleView.canExportSrcSubtitle ?? false
        }
        return true
    }

    // The PiP target is intent, separate from the current physical overlay frame.
    // A fullscreen receipt can never become the next PiP size/corner proposal.
    func restorePictureInPictureAfterFullscreen() {
        guard pictureInPictureActive,let ctrl=controller else{return}
        if ctrl.finishFullscreenGeometryTransition(frame:pipWindowFrame ?? overlayWin?.frame ?? .zero) {return}
        guard let target=pipWindowFrame,let win=overlayWin,
              let screen=NSScreen.screens.max(by:{
                  let a=$0.frame.intersection(target),b=$1.frame.intersection(target)
                  return (a.isNull ? 0:a.width*a.height) < (b.isNull ? 0:b.width*b.height)
              }),
              let geom=GorOpeningFit.clampGeometry(frame:target,screen:screen,chromeStyleMask:.borderless),
              !win.frame.isAlmostEqual(to:target,epsilon:0.1) else{return}
        issueFencedGeometry(geom,before:win.frame,target:target)
    }
    func refitPictureInPicture(aspect:Double,completion:((GorGeometryOutcome)->Void)?=nil) {
        guard pictureInPictureActive,!windowGeometryTransitionActive,let win=overlayWin,aspect>0 else{completion?(.unproven);return}
        let current=pipWindowFrame ?? win.frame
        guard let screen=NSScreen.screens.first(where:{$0.frame.contains(NSPoint(x:current.midX,y:current.midY))}) ?? win.screen ?? NSScreen.main else{completion?(.unproven);return}
        let target=PlayerPictureInPicture.croppedFrame(current:current,screen:screen.frame,aspect:aspect)
        guard let geom=GorOpeningFit.clampGeometry(frame:target,screen:screen,chromeStyleMask:.borderless) else{completion?(.unproven);return}
        pipWindowFrame=target
        // Set ui-follow: a refit (3D on/off, crop) is the PiP's new shape; the saved corner frame follows it, so the next corner
        // move and the next PiP entry start from this shape (log 20:58: an arrow key brought back the 3D shape after 3D off).
        pipPreferredFrame=target
        UserDefaults.standard.set(NSStringFromRect(target),forKey:"gor.pip.preferredFrame")
        issueFencedGeometry(geom,before:win.frame,target:target,completion:completion)
    }
    func snapPictureInPicture(_ candidate:NSRect) {
        guard pictureInPictureActive,!windowGeometryTransitionActive,let win=overlayWin,let screen=win.screen ?? NSScreen.main else{return}
        let target=PlayerPictureInPicture.nearestCorner(candidate:candidate,screen:screen.frame)
        guard let geom=GorOpeningFit.clampGeometry(frame:target,screen:screen,chromeStyleMask:.borderless) else{return}
        pipWindowFrame=target;pipPreferredFrame=target
        UserDefaults.standard.set(NSStringFromRect(target),forKey:"gor.pip.preferredFrame")
        issueFencedGeometry(geom,before:win.frame,target:target)
    }
    var pictureInPictureActive:Bool {pipRestoreFrame != nil}
    // Set overlay-follow-pip-gaze (owner 2026-12-04 22:00: "PiP sometimes does not work"; 22:26: "your description will point at what is missing in the code").
    // The toggle returned without a word in four states: during a fullscreen entry, exit or its restore settle (up to 5 s after
    // leaving fullscreen), in 3D, when the ontop property could not be read in time, and when the target had no legal geometry.
    // Now: in or around fullscreen the request waits, fullscreen is left if needed, and the toggle runs once the window is back
    // (restore settled, or its timeouts); an unreadable ontop is read again twice, 0.3 s apart; 3D says why on screen. Every
    // refusal and every toggle logs one [PIP] line.
    func runPendingPictureInPicture(_ why:String) {
        guard pipEntryPending else{return}
        pipEntryPending=false
        let age=ProcessInfo.processInfo.systemUptime-pipEntryPendingAt
        guard age<8 else{print("[PIP] pending request dropped why=\(why) age=\(String(format:"%.1f",age))s");return}
        print("[PIP] pending request runs why=\(why) after=\(String(format:"%.2f",age))s")
        DispatchQueue.main.async{[weak self] in self?.togglePlayerPictureInPicture()}
    }
    /// After a resize or a deminiaturize in PiP: a PiP window lives in a corner (PlayerPictureInPicture.nearestCorner), at the size
    /// the user gave it. True when a corner move was issued.
    @discardableResult
    func snapPictureInPictureIfOffCorner(_ frame:NSRect,why:String)->Bool {
        guard pictureInPictureActive,!windowGeometryTransitionActive,let win=overlayWin,let screen=win.screen ?? NSScreen.main,frame.width>0 else{return false}
        let corner=PlayerPictureInPicture.nearestCorner(candidate:frame,screen:screen.frame)
        guard !corner.isAlmostEqual(to:frame,epsilon:1) else{return false}
        print("[PIP] corner why=\(why) from=\(frame) to=\(corner)")
        snapPictureInPicture(frame)
        return true
    }
    func notePictureInPictureDeminiaturized() {
        guard pictureInPictureActive else{return}
        DispatchQueue.main.asyncAfter(deadline:.now()+0.5){[weak self] in
            guard let self else{return}
            self.snapPictureInPictureIfOffCorner(self.lastFrame,why:"deminiaturize")
        }
    }
    func togglePlayerPictureInPicture() {
        guard let win=overlayWin,let ctrl=controller,let screen=win.screen ?? NSScreen.main else{print("[PIP] refused reason=no-player-window");return}
        // Set pip-3d (owner 2026-12-05 18:35: "after 3D, PiP does not work. why not? let's solve that"). PiP was refused in
        // 3D here and its menu item was disabled ("pip (mono window only)"), while 3D inside PiP already worked (log 18:29:
        // "3d in: window=881x654 ... during=pip", then 3d out ok). Both are the same window: the PiP frame is shaped from
        // windowMenuVideoSize, which in 3D is the stereo pair's aspect, and the [TRANSITION] baselines keep pip and 3d apart.
        if ctrl.vrModeEnabled { print("[PIP] toggle in 3d pair-aspect=\(String(format:"%.4f",Double(ctrl.windowMenuVideoSize.width/max(1,ctrl.windowMenuVideoSize.height))))") }
        let plan=PipEntryPlan.plan(hasWindow:true,fullscreen:mpvObservedFullscreen == true,transitionActive:windowGeometryTransitionActive)
        if plan == .deferred {
            pipEntryPending=true;pipEntryPendingAt=ProcessInfo.processInfo.systemUptime
            let inFullscreen=mpvObservedFullscreen == true
            // Set pip-fullscreen: leaving fullscreen is step one of the pip entry, not a refusal.
            // The window restore that follows is a geometry transition, so the entry waits for it
            // (runPendingPictureInPicture, from restore-settled / restore-timeout / exit-timeout)
            // instead of racing it. Steady fullscreen used to fall straight through to the entry
            // below, which is why the deferral had to be keyed on fullscreen and not only on a
            // transition already in flight.
            if inFullscreen {ctrl.ipcCommand(#"{"command":["set_property","fullscreen",false]}"#)}
            print("[PIP] deferred reason=\(inFullscreen ? "fullscreen" : "geometry-transition") fullscreen=\(inFullscreen) restore=\(mpvRestoreFrame != nil) pip=\(pictureInPictureActive)")
            return
        }
        let before=win.frame
        if var restore=pipRestoreFrame,let onTop=pipRestoreOnTop {
            // Set pip-reshape (owner 2026-12-05 20:31: in PiP, 3D with head tracking, head tracking off, out of PiP: bands above
            // and below; log 20:25: PiP went in from 2D at 1003x745, 3D went on inside PiP (the PiP window refit to 881x360, the 3D
            // shape), and the way out restored the 2D frame 1003x745 while 3D was still on). The frame saved at entry holds the
            // window's place and width; its shape is the content's now. When the content changed shape inside PiP (3D on or off,
            // a crop), the restored frame keeps its width and centre and takes the current aspect (logged), inside the screen.
            let video=ctrl.windowMenuVideoSize
            let want:Double=Double(video.width/max(1,video.height))
            let had:Double=Double(restore.width/max(1,restore.height))
            if want>0, abs(had-want)/want>0.004 {
                let vf:NSRect=screen.visibleFrame
                var w:CGFloat=restore.width
                var h:CGFloat=w/CGFloat(want)
                if h>vf.height {h=vf.height;w=h*CGFloat(want)}
                if w>vf.width {w=vf.width;h=w/CGFloat(want)}
                let cx:CGFloat=restore.midX, cy:CGFloat=restore.midY
                var x:CGFloat=cx-w/2, y:CGFloat=cy-h/2
                x=min(max(x,vf.minX),vf.maxX-w); y=min(max(y,vf.minY),vf.maxY-h)
                let reshaped=NSRect(x:x.rounded(),y:y.rounded(),width:w.rounded(),height:h.rounded())
                print("[PIP] exit reshape: content changed shape inside pip, restore \(Int(restore.width))x\(Int(restore.height)) (\(String(format:"%.4f",had))) -> \(Int(reshaped.width))x\(Int(reshaped.height)) (\(String(format:"%.4f",want))) 3d=\(ctrl.vrModeEnabled)")
                restore=reshaped
            }
            guard let geom=GorOpeningFit.clampGeometry(frame:restore,screen:screen,chromeStyleMask:.borderless) else{return}
            issueFencedGeometry(geom,before:before,target:restore);ctrl.logPipCrop("exit-issued",frame:restore);DispatchQueue.main.asyncAfter(deadline:.now()+1.2){[weak self] in if let w=self?.overlayWin{ctrl.logPipCrop("exit+1.2s",frame:w.frame)}}
            ctrl.ipcCommand(onTop ? #"{"command":["set_property","ontop",true]}"# : #"{"command":["set_property","ontop",false]}"#)
            pipRestoreFrame=nil;pipRestoreOnTop=nil;pipDragCandidate=nil;pipWindowFrame=nil
            ctrl.noteTransition("pip",entering:false)   // set behaviour-restore
        } else {
            // Do not change a state we cannot restore exactly.
            guard let onTop=ctrl.nativeOnTopState() else{
                if pipOnTopRetry<2 {
                    pipOnTopRetry+=1
                    print("[PIP] ontop unreadable; retry \(pipOnTopRetry)/2 in 0.3 s")
                    DispatchQueue.main.asyncAfter(deadline:.now()+0.3){[weak self] in self?.togglePlayerPictureInPicture()}
                } else {pipOnTopRetry=0;print("[PIP] refused reason=ontop-unreadable")}
                return
            }
            pipOnTopRetry=0
            let usable=screen.frame
            let video=ctrl.windowMenuVideoSize
            let shaped=PlayerPictureInPicture.croppedFrame(current:before,screen:usable,aspect:Double(video.width/max(1,video.height)))
            let saved=pipPreferredFrame ?? UserDefaults.standard.string(forKey:"gor.pip.preferredFrame").map{NSRectFromString($0)}
            let target=PlayerPictureInPicture.frame(current:shaped,visible:usable,preferred:saved)
            guard let geom=GorOpeningFit.clampGeometry(frame:target,screen:screen,chromeStyleMask:.borderless) else{print("[PIP] refused reason=no-geometry target=\(target)");return}
            print("[PIP] enter before=\(before) target=\(target)")
            ctrl.noteTransition("pip",entering:true)   // set behaviour-restore
            pipRestoreFrame=before;pipRestoreOnTop=onTop;pipWindowFrame=target
            ctrl.ipcCommand(MPVCommand.make(["set_property","user-data/gor/pip-window-owned",true]))
            ctrl.ipcCommand(#"{"command":["set_property","ontop",true]}"#)
            ctrl.logPipCrop("enter-before shaped-aspect=\(video.width/max(1,video.height))",frame:before);issueFencedGeometry(geom,before:before,target:target);DispatchQueue.main.asyncAfter(deadline:.now()+1.2){[weak self] in if let w=self?.overlayWin{ctrl.logPipCrop("enter+1.2s",frame:w.frame)}}
        }
        ctrl.ipcCommand(MPVCommand.make(["set_property","user-data/gor/pip-window-owned",pictureInPictureActive]))
        ctrl.synchronizeSubtitlePresentation(pictureInPicture:pictureInPictureActive && !windowGeometryTransitionActive)
    }

    func placePlayerWindow(_ mode:String) {
        guard let win=overlayWin,!windowGeometryTransitionActive,
              let screen=win.screen ?? NSScreen.main else{return}
        let before=win.frame
        let usable=pictureInPictureActive ? screen.frame : PlayerWindowPlacement.usableFrame(screen:screen.frame,visible:screen.visibleFrame,menuAutoHides:false) // corners are of the usable area (menu bar/Dock/notch excluded); only pip owns true screen corners
        let video=controller?.windowMenuVideoSize ?? before.size
        let position=PipWindowMenuGate.positionModes.contains(mode)
        if pictureInPictureActive {
            guard PipWindowMenuGate.acts(mode:mode,pictureInPictureActive:true) else{return}
            if !position,let resized=PlayerPictureInPicture.resizedFrame(current:before,screen:usable,mode:mode) {
                guard let geom=GorOpeningFit.clampGeometry(frame:resized,screen:screen,chromeStyleMask:.borderless) else{return}
                pipWindowFrame=resized;pipPreferredFrame=resized
                UserDefaults.standard.set(NSStringFromRect(resized),forKey:"gor.pip.preferredFrame")
                issueFencedGeometry(geom,before:before,target:resized)
                return
            }
            let target=mode == "center" ? PlayerPictureInPicture.nearestCorner(candidate:before,screen:usable) : PlayerWindowPlacement.frame(mode:mode,current:before,visible:usable)
            guard let geom=GorOpeningFit.clampGeometry(frame:target,screen:screen,chromeStyleMask:.borderless) else{return}
            pipWindowFrame=target
            issueFencedGeometry(geom,before:before,target:target)
            return
        }
        if mode == "smaller" || mode == "larger" {
            windowUserSizeScale=PlayerWindowSizing.nextScale(windowUserSizeScale,mode:mode)
            UserDefaults.standard.set(windowUserSizeScale,forKey:"gor.window.userSizeScale")
        }
        let reset=position || mode == "smaller" || mode == "larger"
        let base=PlayerWindowSizing.frame(mode:mode,current:before,screen:usable,video:video,resetDefault:reset,userScale:windowUserSizeScale)
        var target=PlayerWindowPlacement.frame(mode:reset ? (position ? mode : "center") : mode,current:base,visible:usable)
        if mode == "zoom" {
            if let saved=menuWindowRestoreFrame {target=saved;menuWindowRestoreFrame=nil}
            else {menuWindowRestoreFrame=before}
        }
        guard let geom=GorOpeningFit.clampGeometry(frame:target,screen:screen,chromeStyleMask:.borderless) else{return}
        issueFencedGeometry(geom,before:before,target:target);print("[window-place] mode=\(mode) before=\(before) target=\(target) screen=\(usable) geom=\(geom)")
    }

    func buildMenuBar() {
        let main = NSMenu()

        // One-line submenu group: item and menu share the title.
        func group(_ t: String, in parent: NSMenu) -> NSMenu { let i = NSMenuItem(); i.title = t; let m = NSMenu(title: t); i.submenu = m; parent.addItem(i); return m }
        // ── app ─────────────────────────────────────────────────────────────────
        let appItem = NSMenuItem(); main.addItem(appItem)
        let appMenu = NSMenu(); appItem.submenu = appMenu
        appMenu.addItem(item("about", action: #selector(showAbout), key: "5", mods: [.command, .control, .option]))
        appMenu.addItem(.separator())
        let engineItem = NSMenuItem(title: "engine", action: nil, keyEquivalent: "")
        let engineMenu = NSMenu(title: "engine")
        engineItem.submenu = engineMenu
        for engine in PlayerEngine.allCases {
            let title = engine == .gorav ? "\(engine.rawValue) (applies at next launch)" : engine.rawValue
            let choice = NSMenuItem(title: title, action: #selector(menuPlayerEngine(_:)), keyEquivalent: "")
            choice.target = self
            choice.representedObject = engine.rawValue
            engineMenu.addItem(choice)
        }
        appMenu.addItem(engineItem)
        appMenu.addItem(item("update", action: #selector(menuUpdate), key: "4", mods: [.command, .control, .option]))
        appMenu.addItem(.separator())
        // Shift+Q follows the player restart route; Command+Q remains standard quit.
        appMenu.addItem(item("restart", action: #selector(menuRestartQuit), key: "q", mods: [.shift]))
        appMenu.addItem(item("quit", action: #selector(NSApplication.terminate(_:)), key: "q", target: NSApp))

        // ── edit ────────────────────────────────────────────────────────────────
        let editItem = NSMenuItem(); editItem.title = "edit"; main.addItem(editItem)
        let editMenu = NSMenu(title: "edit"); editItem.submenu = editMenu
        editMenu.addItem(NSMenuItem(title: "cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        editMenu.addItem(NSMenuItem(title: "copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        editMenu.addItem(NSMenuItem(title: "paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        editMenu.addItem(NSMenuItem(title: "select all", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))

        // ── file ────────────────────────────────────────────────────────────────
        let fileItem = NSMenuItem(); fileItem.title = "file"; main.addItem(fileItem)
        let fileMenu = NSMenu(title: "file"); fileItem.submenu = fileMenu
        fileMenu.addItem(item("open…",       action: #selector(openFile), key: "o"))
        fileMenu.addItem(item("open url…",   action: #selector(menuOpenURL), key: "u"))
        fileMenu.addItem(.separator())
        fileMenu.addItem(item("archive", action: #selector(openArchive), key: "a", mods: [.command, .shift]))
        fileMenu.addItem(item("magnet", action: #selector(openMagnetSearch), key: "m"))
        // Cmd+F toggles the frontmost browser panel's search (owner 2026-11-15:
        // it beeped while a panel was open). Menu equivalent, NOT the event
        // tap - panels disable the tap for their whole lifetime.
        fileMenu.addItem(item("find in panel", action: #selector(menuFindInPanel), key: "f"))
        fileMenu.addItem(item("iptv",          action: #selector(menuIptvMode), key: "t"))
        fileMenu.addItem(item("music",    action: #selector(menuMusicMode), key: "u", mods: [.command, .control, .option]))
        fileMenu.addItem(.separator())
        fileMenu.addItem(item("close film",  action: #selector(menuCloseFilm), key: "w"))   // owner 2026-12-06 17:06: back to the first-launch state
        fileMenu.addItem(item("stop",        action: #selector(menuStop), key: "k", mods: [.command, .control, .option]))
        fileMenu.addItem(item("reload",      action: #selector(menuReload), key: "r", mods: .command))
        fileMenu.addItem(item("quit and save", action: #selector(menuQuitSave), key: "q", mods: [.command, .shift]))

        // ── playback ────────────────────────────────────────────────────────────
        let playItem = NSMenuItem(); playItem.title = "playback"; main.addItem(playItem)
        let playMenu = NSMenu(title: "playback"); playItem.submenu = playMenu
        playMenu.addItem(item("play / pause",       action: #selector(menuPlayPause), key: " ", mods: []))
        playMenu.addItem(.separator())
        let playVolumeMenu = group("volume", in: playMenu)
        playVolumeMenu.addItem(item("mute",                 action: #selector(menuMute),      key: "←", mods: .command))
        playVolumeMenu.addItem(item("max volume",           action: #selector(menuVolMax),    key: "→", mods: .command))
        let seekMenu = group("seek", in: playMenu)
        seekMenu.addItem(item("seek forward 60s",     action: #selector(menuSeekF60),   key: "↑", mods: []))
        seekMenu.addItem(item("seek backward 60s",    action: #selector(menuSeekB60),   key: "↓", mods: []))
        seekMenu.addItem(item("seek forward 20s",     action: #selector(menuSeekF20),   key: "↑", mods: .command))
        seekMenu.addItem(item("seek backward 20s",    action: #selector(menuSeekB20),   key: "↓", mods: .command))
        seekMenu.addItem(item("seek forward 5s",      action: #selector(menuSeekF5),    key: "]", mods: [.command, .control, .option]))
        seekMenu.addItem(item("seek backward 5s",     action: #selector(menuSeekB5),    key: "[", mods: [.command, .control, .option]))
        seekMenu.addItem(item("seek to beginning",  action: #selector(menuSeekStart), key: "0", mods: [.command, .control, .option]))
        // "." is mpv's default frame-step. frame-back's default "," is bound to
        // sub-scale in input.conf; previous frame uses the reserved menu modifier family.
        seekMenu.addItem(.separator())
        seekMenu.addItem(item("next frame",           action: #selector(menuFrameNext), key: ".", mods: []))
        seekMenu.addItem(item("previous frame",       action: #selector(menuFramePrev), key: ",", mods: [.command, .control, .option]))
        let speedMenu = group("speed", in: playMenu)
        speedMenu.addItem(item("speed up",           action: #selector(menuSpeedUp),    key: "]", mods: []))
        speedMenu.addItem(item("speed down",         action: #selector(menuSpeedDown),  key: "[", mods: []))
        speedMenu.addItem(item("speed ×2",           action: #selector(menuSpeedDouble), key: "=", mods: [.command, .control, .option]))
        speedMenu.addItem(item("speed ×0.5",         action: #selector(menuSpeedHalf),   key: "-", mods: [.command, .control, .option]))
        speedMenu.addItem(item("reset speed",        action: #selector(menuSpeedReset),  key: "1", mods: [.command, .control, .option]))
        let chapterMenu = group("chapters", in: playMenu)
        chapterMenu.addItem(item("next chapter",       action: #selector(menuChapterNext), key: ".", mods: [.command, .control, .option]))
        chapterMenu.addItem(item("previous chapter",   action: #selector(menuChapterPrev), key: "/", mods: [.command, .control, .option]))
        let loopMenu = group("loop", in: playMenu)
        loopMenu.addItem(item("loop file",          action: #selector(menuLoopFile),    key: "l", mods: [.command, .shift]))
        loopMenu.addItem(item("a-b loop",           action: #selector(menuABLoop),      key: "l", mods: [.command, .control, .option]))
        let playlistMenu = group("playlist", in: playMenu)
        // Owner 2026-11-15: real shortcuts for playlist next/previous
        // (the bare "<"/">" equivalents lost to shifted-character matching
        // and to panels). Cmd+P opens the file browser at the playing
        // media's folder - that folder is the playlist.
        playlistMenu.addItem(item("next in playlist",   action: #selector(menuPlaylistNext), key: "n", mods: [.command, .control, .option]))
        playlistMenu.addItem(item("previous in playlist", action: #selector(menuPlaylistPrev), key: "p", mods: [.command, .control, .option]))
        playlistMenu.addItem(item("open playlist folder", action: #selector(menuOpenPlaylistFolder), key: "p"))

        // ── video ───────────────────────────────────────────────────────────────
        let videoItem = NSMenuItem(); videoItem.title = "video"; main.addItem(videoItem)
        let videoMenu = NSMenu(title: "video"); videoItem.submenu = videoMenu
        installTrackSubmenu(in:videoMenu,type:"video")
        // 191b B4: the ONE "3d" menu (was "vr" + vr-tools extras). Rows and key equivalents come from ThreeDKeymap (B5);
        // every handler is a ThreeDStore dispatch and state reads happen only in validateMenuItem (B1).
        MainActor.assumeIsolated {ThreeDMenu.shared.install(in: videoMenu)}; startThreeDCoordinator(); let clipMenu = group("clip", in: videoMenu)
        clipMenu.addItem(item("clip video",   action: #selector(menuClipVideo), key: "c", mods: [.command, .option]))
        clipMenu.addItem(item("clip gif",     action: #selector(menuClipGif),   key: "g", mods: [.command, .option]))
        clipMenu.addItem(item("clip undo",    action: #selector(menuClipUndo),  key: "z", mods: [.command, .option]))
        clipMenu.addItem(item("clip abort",   action: #selector(menuClipAbort), key: "x", mods: [.command, .option]))
        clipMenu.addItem(.separator())
        clipMenu.addItem(item("clip open",    action: #selector(menuClipOpen),  key: "o", mods: [.command, .option]))
        clipMenu.addItem(item("toggle fade",  action: #selector(menuClipFade),  key: "f", mods: [.command, .option]))
        // gor motion: the shortcut is shown as the item's tooltip (titles and key equivalents are unchanged).
        func gorTip(_ i: NSMenuItem, _ t: String) -> NSMenuItem { i.toolTip = t; return i }
        // The key equivalents are DISPLAY (shown in the menu's shortcut column): the keys themselves are handled by the
        // player's key monitor (hold-to-move, easing), and validateMenuItem disables these items for keyboard events so the
        // menu never double-fires. Plain = and - still zoom (handled by the monitor).
        // Set zoom-move-keys (owner 2026-12-11 02:43): the chord is Shift alone now. fn+shift is retired, so nothing in
        // this menu advertises it any more; fn is free for the pip corner keys.
        func fnShift(_ f: Int) -> String { String(UnicodeScalar(UInt32(f))!) }
        let shiftOnly: NSEvent.ModifierFlags = [.shift]
        // Owner 2026-11-12 13:47 (phonemsg-01M77NX7459XYMH8W2B3VR9N01): video menu order is
        // clip, crop directly under clip, aspect ratio directly under crop, and toggle LAST.
        let cropMenu = group("crop", in: videoMenu)
        let redetectCropItem=item("detect",action:#selector(menuCropDetect),key:"d",mods:[.command,.control,.option])
        cropMenu.addItem(redetectCropItem);cropDetectMenuItem=redetectCropItem
        populateVideoFormats(cropMenu,crop:true)
        let aspectMenu = group("aspect ratio", in: videoMenu)
        populateVideoFormats(aspectMenu,crop:false)
        let zoomMenu = group("zoom", in: videoMenu)
        zoomMenu.addItem(gorTip(item("zoom in",               action: #selector(menuZoomIn),      key: ",", mods: shiftOnly), "shift+, (also =)"))
        zoomMenu.addItem(gorTip(item("zoom out",              action: #selector(menuZoomOut),     key: ".", mods: shiftOnly), "shift+. (also -)"))
        zoomMenu.addItem(item("reset zoom & pan",      action: #selector(menuZoomReset),   key: "z", mods: [.command, .control, .option]))
        let moveMenu = group("move", in: videoMenu)
        moveMenu.addItem(gorTip(item("move video left",      action: #selector(menuPanVideoLeft),   key: fnShift(NSLeftArrowFunctionKey), mods: shiftOnly), "shift+←"))
        moveMenu.addItem(gorTip(item("move video right",      action: #selector(menuPanVideoRight),   key: fnShift(NSRightArrowFunctionKey), mods: shiftOnly), "shift+→"))
        moveMenu.addItem(gorTip(item("move video up",      action: #selector(menuPanVideoUp),   key: fnShift(NSUpArrowFunctionKey), mods: shiftOnly), "shift+↑"))
        moveMenu.addItem(gorTip(item("move video down",      action: #selector(menuPanVideoDown),   key: fnShift(NSDownArrowFunctionKey), mods: shiftOnly), "shift+↓"))
        let rotateMenu = group("rotate", in: videoMenu)
        rotateMenu.addItem(item("rotate clockwise",      action: #selector(menuRotateCW),    key: "r", mods: [.command, .control, .option]))
        rotateMenu.addItem(item("rotate counter-clockwise", action: #selector(menuRotateCCW), key: "e", mods: [.command, .control, .option]))
        rotateMenu.addItem(item("reset rotation",        action: #selector(menuRotateReset), key: "2", mods: [.command, .control, .option]))
        let screenshotMenu = group("screenshot", in: videoMenu)
        screenshotMenu.addItem(item("screenshot (with subs)", action: #selector(menuScreenshot),       key: "s", mods: []))
        screenshotMenu.addItem(item("screenshot (video only)", action: #selector(menuScreenshotClean), key: "s", mods: .shift))
        screenshotMenu.addItem(item("screenshot (window)",    action: #selector(menuScreenshotWin),   key: "s", mods: .command))
        let qualityMenu = group("quality", in: videoMenu)
        qualityMenu.addItem(item("deband",                action: #selector(menuDeband),      key: "b", mods: [.command, .control, .option]))
        qualityMenu.addItem(item("deinterlace",           action: #selector(menuDeinterlace), key: "i", mods: [.command, .control, .option]))
        qualityMenu.addItem(item("hardware decoding",     action: #selector(menuHwdec),       key: "h", mods: [.command, .control, .option]))
        qualityMenu.addItem(.separator())
        qualityMenu.addItem(item("panscan +",             action: #selector(menuPanscanIn),   key: "e", mods: []))
        qualityMenu.addItem(item("panscan −",             action: #selector(menuPanscanOut),  key: "w", mods: []))
        let adjustMenu = group("adjust", in: videoMenu)
        adjustMenu.addItem(item("adjust contrast +",     action: #selector(menuContrastUp),   key: "c", mods: [.command, .control, .shift]))
        adjustMenu.addItem(item("adjust contrast −",     action: #selector(menuContrastDown), key: "v", mods: [.command, .control, .shift]))
        adjustMenu.addItem(item("adjust brightness +",   action: #selector(menuBrightUp),     key: "b", mods: [.command, .control, .shift]))
        adjustMenu.addItem(item("adjust brightness −",   action: #selector(menuBrightDown),   key: "n", mods: [.command, .control, .shift]))
        adjustMenu.addItem(item("adjust gamma +",        action: #selector(menuGammaUp),      key: "g", mods: [.command, .control, .shift]))
        adjustMenu.addItem(item("adjust gamma −",        action: #selector(menuGammaDown),    key: "h", mods: [.command, .control, .shift]))
        adjustMenu.addItem(item("adjust saturation +",   action: #selector(menuSatUp),        key: "s", mods: [.command, .control, .shift]))
        adjustMenu.addItem(item("adjust saturation −",   action: #selector(menuSatDown),      key: "a", mods: [.command, .control, .shift]))
        adjustMenu.addItem(item("reset color adjustments", action: #selector(menuColorReset), key: "3", mods: [.command, .control, .option]))
        let toggleMenu = group("toggle", in: videoMenu)
        toggleMenu.addItem(item("toggle fullscreen",     action: #selector(menuFullscreen),  key: "f", mods: []))
        toggleMenu.addItem(item("toggle always on top",  action: #selector(menuOntop),       key: "t", mods: [.command, .control, .option]))

        // ── photon ─────────────────────────────────────────────────────────────
        // Plain-letter keys are swallowed by InputController and fired from
        // input.conf - the labels document those bindings, actions match them.
        let photonItem = NSMenuItem(); photonItem.title = "photon"; main.addItem(photonItem)
        let photonMenu = NSMenu(title: "photon"); photonItem.submenu = photonMenu
        photonMenu.addItem(item("photon",         action: #selector(menuPhotonToggle),  key: "\u{F70C}", mods: []))
        photonMenu.addItem(item("hud",            action: #selector(menuPhotonHUD),     key: "\u{F70B}", mods: []))
        photonMenu.addItem(item("stats",          action: #selector(menuStatsToggle),   key: "i", mods: []))
        photonMenu.addItem(.separator())
        let photonAdjustMenu = group("adjust", in: photonMenu)
        photonAdjustMenu.addItem(item("bright",         action: #selector(menuPhotonBright),  key: "b", mods: []))
        photonAdjustMenu.addItem(item("sharp",          action: #selector(menuPhotonSharp),   key: "x", mods: []))
        photonAdjustMenu.addItem(item("grain",          action: #selector(menuPhotonGrain),   key: "g", mods: []))
        let photonFiltersMenu = group("filters", in: photonMenu)
        photonFiltersMenu.addItem(item("chrome",         action: #selector(menuPhotonChrome),  key: "c", mods: []))
        photonFiltersMenu.addItem(item("chrome filter",  action: #selector(menuPhotonChromeFilter), key: "c", mods: [.control, .shift]))   // owner 2026-12-04 23:15: shift+C = eye-centre crosshairs
        photonFiltersMenu.addItem(item("negativ",        action: #selector(menuPhotonNegativ), key: "n", mods: []))

        // ── encode ──────────────────────────────────────────────────────────
        let encodeItem = NSMenuItem(); encodeItem.title = "encode"; main.addItem(encodeItem)
        let encodeMenu = NSMenu(title: "encode"); encodeItem.submenu = encodeMenu
        ExportAsSeenAction.installMenu(in: encodeMenu, target: self)   // plan-only export entries; Start stays disabled

        // ── audio ───────────────────────────────────────────────────────────────
        let audioItem = NSMenuItem(); audioItem.title = "audio"; main.addItem(audioItem)
        let audioMenu = NSMenu(title: "audio"); audioItem.submenu = audioMenu
        installTrackSubmenu(in:audioMenu,type:"audio")
        let audioVolumeMenu = group("volume", in: audioMenu)
        audioVolumeMenu.addItem(item("volume up",             action: #selector(menuVolUp),       key: "0", mods: []))
        audioVolumeMenu.addItem(item("volume down",           action: #selector(menuVolDown),     key: "9", mods: []))
        audioVolumeMenu.addItem(item("mute / unmute",         action: #selector(menuMute),        key: "m", mods: []))
        // The 2026-11-08 audio expansion: one-of lists and toggles stay
        // chord-free like the format/model rows (reasons pinned in
        // MenuShortcuts); each row's wiring is pinned in Tests/AudioMenu.
        let audioBoostMenu = group("boost", in: audioMenu)
        audioBoostMenu.addItem(item("volume boost +10%",      action: #selector(menuVolBoostUp),   key: ""))
        audioBoostMenu.addItem(item("volume boost −10%",      action: #selector(menuVolBoostDown), key: ""))
        audioBoostMenu.addItem(item("volume boost off",       action: #selector(menuVolBoostOff),  key: ""))
        installAudioDeviceSubmenu(in:audioMenu)
        let audioChannelsMenu = group("channels", in: audioMenu)
        let chAuto=item("auto (source)",action:#selector(menuAudioChannels(_:)),key:"");chAuto.representedObject="auto-safe";audioChannelsMenu.addItem(chAuto)
        let chStereo=item("stereo downmix",action:#selector(menuAudioChannels(_:)),key:"");chStereo.representedObject="stereo";audioChannelsMenu.addItem(chStereo)
        let chMono=item("mono",action:#selector(menuAudioChannels(_:)),key:"");chMono.representedObject="mono";audioChannelsMenu.addItem(chMono)
        let ch51=item("surround 5.1",action:#selector(menuAudioChannels(_:)),key:"");ch51.representedObject="5.1";audioChannelsMenu.addItem(ch51)
        let ch71=item("surround 7.1",action:#selector(menuAudioChannels(_:)),key:"");ch71.representedObject="7.1";audioChannelsMenu.addItem(ch71)
        let audioDynamicsMenu = group("dynamics", in: audioMenu)
        audioDynamicsMenu.addItem(item("night mode",          action: #selector(menuNightMode),    key: ""))
        audioDynamicsMenu.addItem(item("normalize (loudnorm)", action: #selector(menuNormalize),   key: ""))
        let audioEqMenu = group("equalizer", in: audioMenu)
        let eqFlat=item("flat (off)",action:#selector(menuAudioEqualizer(_:)),key:"");eqFlat.representedObject="off";audioEqMenu.addItem(eqFlat)
        let eqBass=item("bass boost",action:#selector(menuAudioEqualizer(_:)),key:"");eqBass.representedObject="bass boost";audioEqMenu.addItem(eqBass)
        let eqVoice=item("voice",action:#selector(menuAudioEqualizer(_:)),key:"");eqVoice.representedObject="voice";audioEqMenu.addItem(eqVoice)
        let eqTreble=item("treble",action:#selector(menuAudioEqualizer(_:)),key:"");eqTreble.representedObject="treble";audioEqMenu.addItem(eqTreble)
        let audioDelayMenu = group("delay", in: audioMenu)
        audioDelayMenu.addItem(item("audio delay +0.1s",     action: #selector(menuAudioDelayP), key: "9", mods: [.command, .control, .option]))
        audioDelayMenu.addItem(item("audio delay −0.1s",     action: #selector(menuAudioDelayM), key: "8", mods: [.command, .control, .option]))
        audioDelayMenu.addItem(item("reset audio delay",     action: #selector(menuAudioDelayReset), key: "7", mods: [.command, .control, .option]))

        // ── subtitles ───────────────────────────────────────────────────────────
        let subItem = NSMenuItem(); subItem.title = "subtitles"; main.addItem(subItem)
        let subMenu = NSMenu(title: "subtitles"); subItem.submenu = subMenu
        installTrackSubmenu(in:subMenu,type:"sub")
        subMenu.addItem(item("toggle subtitles",        action: #selector(menuSubToggle),   key: "v", mods: []))
        subMenu.addItem(.separator())
        let subFilesMenu = group("files", in: subMenu)
        subFilesMenu.addItem(item("load subtitle file…",     action: #selector(menuSubLoad),     key: "o", mods: [.command, .control, .option]))
        subFilesMenu.addItem(item("save src subtitle",       action: #selector(menuSaveSrcSubtitle), key: "f", mods: [.command, .control, .option]))
        // Cmd+Shift+Arrows = subtitle delay. Sub-seek removed as unnecessary;
        // plain x/z stay with photon_sharp via input.conf.
        let subDelayMenu = group("delay", in: subMenu)
        subDelayMenu.addItem(item("subtitle delay +0.1s",    action: #selector(menuSubDelayP),   key: String(UnicodeScalar(NSRightArrowFunctionKey)!), mods: [.command, .shift]))
        subDelayMenu.addItem(item("subtitle delay −0.1s",    action: #selector(menuSubDelayM),   key: String(UnicodeScalar(NSLeftArrowFunctionKey)!), mods: [.command, .shift]))
        subDelayMenu.addItem(item("reset subtitle delay",  action: #selector(menuSubDelayReset),  key: "6", mods: [.command, .control, .option]))
        // "," and "ü" are the real sub-scale keys from input.conf.
        let fontSizeMenu = group("font size", in: subMenu)
        fontSizeMenu.addItem(item("subtitle font size +",    action: #selector(menuSubSizeUp),   key: ",", mods: []))
        fontSizeMenu.addItem(item("subtitle font size −",    action: #selector(menuSubSizeDown), key: "ü", mods: []))
        fontSizeMenu.addItem(item("subtitle font size reset",action:#selector(menuSubSizeReset),key:"0",mods:[.command, .control, .option, .shift]))
        let subPosMenu = group("position", in: subMenu)
        subPosMenu.addItem(item("↑",       action: #selector(menuSubUp),       key: "r", mods: []))
        subPosMenu.addItem(item("↓",     action: #selector(menuSubDown),     key: "t", mods: []))
        subPosMenu.addItem(item("random subtitle position", action: #selector(menuSubRandomPos), key: "0", mods: [.shift]))
        // Nine evenly spaced sub-pos presets (10..90), one row per chord
        // (owner 2026-11-08: "add shift+1,2,...,9 individually too").
        subPosMenu.addItem(.separator())
        let sp1=item("position 10",action:#selector(menuSubPosPreset(_:)),key:"1",mods:.shift);sp1.representedObject=10;subPosMenu.addItem(sp1)
        let sp2=item("position 20",action:#selector(menuSubPosPreset(_:)),key:"2",mods:.shift);sp2.representedObject=20;subPosMenu.addItem(sp2)
        let sp3=item("position 30",action:#selector(menuSubPosPreset(_:)),key:"3",mods:.shift);sp3.representedObject=30;subPosMenu.addItem(sp3)
        let sp4=item("position 40",action:#selector(menuSubPosPreset(_:)),key:"4",mods:.shift);sp4.representedObject=40;subPosMenu.addItem(sp4)
        let sp5=item("position 50",action:#selector(menuSubPosPreset(_:)),key:"5",mods:.shift);sp5.representedObject=50;subPosMenu.addItem(sp5)
        let sp6=item("position 60",action:#selector(menuSubPosPreset(_:)),key:"6",mods:.shift);sp6.representedObject=60;subPosMenu.addItem(sp6)
        let sp7=item("position 70",action:#selector(menuSubPosPreset(_:)),key:"7",mods:.shift);sp7.representedObject=70;subPosMenu.addItem(sp7)
        let sp8=item("position 80",action:#selector(menuSubPosPreset(_:)),key:"8",mods:.shift);sp8.representedObject=80;subPosMenu.addItem(sp8)
        let sp9=item("position 90",action:#selector(menuSubPosPreset(_:)),key:"9",mods:.shift);sp9.representedObject=90;subPosMenu.addItem(sp9)
        subMenu.addItem(.separator())
        // Recovery hammer: deliberately click-only, not a chord to hit by accident.
        subMenu.addItem(item("reset subtitles",action:#selector(menuSubtitlesReset),key:""))
        subMenu.addItem(.separator())
        subMenu.addItem(item("live captions",           action: #selector(menuLiveCaption), key: "j", mods: [.command, .control, .option]))
        let capModelMenu = group("live caption model", in: subMenu)
        for model in ["auto", "tiny", "base", "small", "medium", "large", "large-v2", "large-v3", "large-v3-turbo"] {
            let mi = item(model, action: #selector(menuCaptionModel(_:)), key: "")
            mi.representedObject = model
            capModelMenu.addItem(mi)
        }

        // Keep processing ahead of picture controls, as requested.
        main.removeItem(photonItem)
        main.insertItem(photonItem,at:main.index(of:subItem)+1)

        // Set camera-live (owner 2026-12-05 23:47: a camera menu between photon and window, lowercase; Camera/CameraLive.swift).
        let cameraItem=NSMenuItem(title:"camera",action:nil,keyEquivalent:"")
        let cameraMenu=NSMenu(title:"camera");cameraItem.submenu=cameraMenu
        cameraMenu.addItem(item("camera",action:#selector(menuCameraToggle),key:""))
        // Owner 2026-12-06 20:37 point 4: a "wireframe" switch right under "camera" (same master action, same check mark, Shift+W);
        // the old submenu is "wf settings" below.
        cameraMenu.addItem(item("wireframe",action:#selector(menuCameraWireAll),key:"w",mods:[.shift]))
        cameraMenu.addItem(.separator())
        cameraMenu.addItem(item("mirror",action:#selector(menuCameraMirror),key:""))
        cameraMenu.addItem(item("freeze",action:#selector(menuCameraFreeze),key:""))
        cameraMenu.addItem(item("photo",action:#selector(menuCameraPhoto),key:""))
        // Set camera-record: record (with the microphone when it is on), and the camera and quality lists (built when opened).
        let cameraRecordItem=item("record",action:#selector(menuCameraRecord),key:"")
        CameraFeedback.shared.recordItem=cameraRecordItem   // set camera-feedback: the title shows the running time
        cameraMenu.addItem(cameraRecordItem)
        cameraMenu.addItem(item("microphone",action:#selector(menuCameraMicrophone),key:""))
        cameraMenu.addItem(item("camera pip",action:#selector(menuCameraPip),key:""))   // set camera-pip
        cameraMenu.addItem(item("camera pip hides with ui",action:#selector(menuCameraPipHidesWithUI),key:""))   // owner 2026-12-07 12:43, default off
        // Set camera-effects: center stage toggle and the reactions submenu (the helper renders them into the stream).
        cameraMenu.addItem(item("center stage",action:#selector(menuCameraCenterStage),key:""))
        let cameraReactionsItem=NSMenuItem(title:"reactions",action:nil,keyEquivalent:"")
        let cameraReactionsMenu=NSMenu(title:"reactions");cameraReactionsItem.submenu=cameraReactionsMenu
        for reaction in CameraHelperIPC.reactions {
            let reactionItem=item(reaction.title,action:#selector(menuCameraReaction(_:)),key:"")
            reactionItem.representedObject=reaction.name
            cameraReactionsMenu.addItem(reactionItem)
        }
        cameraMenu.addItem(cameraReactionsItem)
        // Set camera-effects-state: user-only effects; the check mark follows the helper's report, the click opens the system panel.
        cameraMenu.addItem(CameraEffects.shared.levelItem(title: "background blur", key: CameraEffects.blurKey) { title, action in self.item(title, action: action, key: "") })
        cameraMenu.addItem(CameraEffects.shared.levelItem(title: "studio light", key: CameraEffects.lightKey) { title, action in self.item(title, action: action, key: "") })
        CameraEffects.shared.attach()   // set camera-effects: the saved center stage choice
        cameraMenu.addItem(.separator())
        // Set camera-overlays (owner 2026-12-05 23:47): white wireframe layers for hand, head and blink (Camera/Wireframe.swift).
        // dia-20261206-1830b C1: the same rows (same actions, so the same check marks and one source of state in CameraWireframe) are built
        // twice: camera > wireframe and video > wireframe. Only the camera copy carries Shift+W (one key, one owner).
        func makeWireframeItem(shortcut: Bool) -> NSMenuItem {
            let wireItem=NSMenuItem(title:"wf settings",action:nil,keyEquivalent:"")
            let wireMenu=NSMenu(title:"wf settings");wireItem.submenu=wireMenu
            // Set camera-wire-key (owner 2026-12-06 14:49, items 9 and 10): the master switch is the first row, Shift+W, a separator below.
            wireMenu.addItem(item("all on/off",action:#selector(menuCameraWireAll),key:""))   // point 4: Shift+W moved to the camera menu's "wireframe" item
            wireMenu.addItem(.separator())
            wireMenu.addItem(item("hand",action:#selector(menuCameraWireHand),key:""))
            wireMenu.addItem(item("head",action:#selector(menuCameraWireHead),key:""))
            wireMenu.addItem(item("blink",action:#selector(menuCameraWireBlink),key:""))
            // Set camera-wire-pose (owner 2026-12-06 11:49): the face box and the x/y/z axes shown or hidden together, persisted like the others.
            wireMenu.addItem(item("pose",action:#selector(menuCameraWirePose),key:""))
            // Set camera-wire-mesh (owner 2026-12-06 13:43 item 7): the fixed edge-table face mesh, persisted like the others. One mesh only (owner 2026-12-08 03:25 tour item 3).
            wireMenu.addItem(item("mesh",action:#selector(menuCameraWireMesh),key:""))
            // Set camera-wire-mesh-all (owner 2026-12-17 card item 7): every pair of the named face points as its own experimental row,
            // default off. The fixed mesh row above is unchanged.
            wireMenu.addItem(item("mesh all",action:#selector(menuCameraWireMeshAll),key:""))
            // WL-69 (owner list 2026-12-06 20:43): the font-derived wireframe, a glyph outline from the bundled font. The
            // one row in this menu that starts OFF: it is not a camera reading, so it draws nothing until it is checked.
            wireMenu.addItem(item("font",action:#selector(menuCameraWireFont),key:""))
            wireMenu.addItem(.separator())
            wireMenu.addItem(item("show all",action:#selector(menuCameraWireShowAll),key:""))
            wireMenu.addItem(.separator())
            wireMenu.addItem(item("fill",action:#selector(menuCameraWireFill),key:""))
            // Set camera-wire-size (owner 2026-12-08 03:25 tour item 5): three sizes scale the dot/line base together.
            wireMenu.addItem(.separator())
            wireMenu.addItem(item("size small",action:#selector(menuCameraWireSizeSmall),key:""))
            wireMenu.addItem(item("size medium",action:#selector(menuCameraWireSizeMedium),key:""))
            wireMenu.addItem(item("size large",action:#selector(menuCameraWireSizeLarge),key:""))
            return wireItem
        }
        cameraMenu.addItem(makeWireframeItem(shortcut: true))
        videoMenu.addItem(.separator())
        videoMenu.addItem(makeWireframeItem(shortcut: false))
        let cameraDeviceItem=NSMenuItem(title:"device",action:nil,keyEquivalent:"")
        let cameraDeviceMenu=NSMenu(title:"device");cameraDeviceMenu.delegate=CameraLive.shared;cameraDeviceItem.submenu=cameraDeviceMenu
        cameraMenu.addItem(cameraDeviceItem)
        let cameraQualityItem=NSMenuItem(title:"quality",action:nil,keyEquivalent:"")
        let cameraQualityMenu=NSMenu(title:"quality");cameraQualityMenu.delegate=CameraLive.shared;cameraQualityItem.submenu=cameraQualityMenu
        cameraMenu.addItem(cameraQualityItem)
        main.insertItem(cameraItem,at:main.index(of:photonItem)+1)

        let windowItem=NSMenuItem(title:"window",action:nil,keyEquivalent:"")
        let windowMenu=NSMenu(title:"window");windowItem.submenu=windowMenu
        windowMenu.addItem(item("minimize",action:#selector(menuWindowMinimize),key:"m",mods:[.command,.control,.option,.shift]))
        windowMenu.addItem(item("full screen",action:#selector(menuFullscreen),key:"f",mods:[.command,.control]))
        let pipItem=item("pip",action:#selector(menuPictureInPicture),key:"p",mods:[.command,.control,.option,.shift])
        pipItem.toolTip="small always-on-top mono player; toggle again to restore geometry and on-top state"
        windowMenu.addItem(pipItem)
        windowMenu.addItem(.separator())
        let positionMenu = group("position", in: windowMenu)
        for (title,mode,key) in [("•","center","."),
            ("↖","top-left",String(UnicodeScalar(NSUpArrowFunctionKey)!)),("↗","top-right",String(UnicodeScalar(NSRightArrowFunctionKey)!)),("↙","bottom-left",String(UnicodeScalar(NSLeftArrowFunctionKey)!)),("↘","bottom-right",String(UnicodeScalar(NSDownArrowFunctionKey)!))] {
            let entry=item(title,action:#selector(menuWindowPlacement(_:)),key:key,mods:[.function,.control,.option,.command])
            entry.representedObject=mode;positionMenu.addItem(entry);if title != "•",let f=NSFont(name:"Apple Symbols",size:NSFont.systemFontSize*8/6){entry.attributedTitle=NSAttributedString(string:title,attributes:[.font:f])} // arrows: Apple Symbols (menu font swaps U+2196/2198 for bar arrows) at 8/6 of the menu size = the 8 px glyph of the owner target (13 pt Apple Symbols drew 6 px); bullet stays in the menu font (8 px, same as target)
        }
        let sizeMenu = group("size", in: windowMenu)
        for (title,mode,key) in [("zoom / restore","zoom","z"),("fill screen","fill","f"),
            ("smaller","smaller","-"),("larger","larger","=")] {
            let entry=item(title,action:#selector(menuWindowPlacement(_:)),key:key,mods:[.command,.control,.option,.shift])
            entry.representedObject=mode;sizeMenu.addItem(entry)
        }
        windowMenu.addItem(.separator())
        windowMenu.addItem(item("bring to front",action:#selector(menuWindowFront),key:"b",mods:[.command,.control,.option,.shift]))
        // This is gor's geometry menu, not AppKit's automatic Window menu.
        // Registering it as windowsMenu injects system tiling actions that target
        // the transparent overlay rather than the mpv picture window.
        main.addItem(windowItem)

        let helpItem=NSMenuItem(title:"help",action:nil,keyEquivalent:"")
        let helpMenu=NSMenu(title:"help");helpItem.submenu=helpMenu
        helpMenu.addItem(item("shortcuts",action:#selector(menuHelpShortcuts),key:"/",mods:[.command,.control,.option,.shift]))
        helpMenu.addItem(item("issue report",action:#selector(menuHelpIssueReport),key:"i",mods:[.command,.control,.option,.shift]))
        helpMenu.addItem(item("about gor",action:#selector(showAbout),key:""))
        main.addItem(helpItem);NSApp.helpMenu=helpMenu
        NSApp.mainMenu = main
    }

    // Observation only. Append-only local file; failures never alter quit decisions.
    func quitDebug(_ phase: String) {
        let fm = FileManager.default
        let directory = StagedRunPaths.home(fm.homeDirectoryForCurrentUser).appendingPathComponent("Library/Logs/gor", isDirectory: true)
        try? fm.createDirectory(at: directory, withIntermediateDirectories: true)
        let path = directory.appendingPathComponent("quit-debug.log").path
        let line = "ts=\(Date().timeIntervalSince1970) pid=\(ProcessInfo.processInfo.processIdentifier) uptime=\(ProcessInfo.processInfo.systemUptime) main=\(Thread.isMainThread) \(phase)\n"
        _ = BoundedDiskWriter.append(Data(line.utf8),to:URL(fileURLWithPath:path))
    }

    // MARK: - Scoped restart token (quit/relaunch ordering)
    // The duplicate-guard cannot tell "old instance is mid-quit" from "old
    // instance is healthy". A magnet teardown can keep the old process alive
    // past the 3s wait; the new instance then activate-exits and the relaunch
    // is silently lost. The quitting instance writes this token; a launching
    // instance that sees a FRESH token naming a live other PID extends its
    // wait to the teardown budget. Guard stays; no helper returns.
    struct QuitToken: Equatable {
        let pid: pid_t
        let epoch: UInt64
        let wall: TimeInterval
    }
    // Pure arbitration, Linux-tested: fresh token naming a live other -> long
    // budget; anything else -> the historical 3s duplicate behavior.
    static func restartWaitBudget(token: QuitToken?, otherPIDs: [pid_t], now: TimeInterval, maxTokenAge: TimeInterval = 120) -> TimeInterval {
        guard let t = token, otherPIDs.contains(t.pid) else { return 3.0 }
        let age = now - t.wall
        guard age >= 0, age < maxTokenAge else { return 3.0 }
        return 20.0
    }
    static let quitTokenURL = StagedRunPaths.home(FileManager.default.homeDirectoryForCurrentUser)
        .appendingPathComponent("Library/Logs/gor/quit-token.json")
    static func writeQuitToken(epoch: UInt64) {
        let token: [String: Any] = ["pid": Int(ProcessInfo.processInfo.processIdentifier),
                                    "epoch": Int(epoch),
                                    "wall": Date().timeIntervalSince1970]
        guard let data = try? JSONSerialization.data(withJSONObject: token) else { return }
        try? FileManager.default.createDirectory(at: quitTokenURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: quitTokenURL, options: .atomic)
    }
    static func readQuitToken() -> QuitToken? {
        // Token writers emit integer JSON numbers. Refuse floating storage before
        // conversion: NSNumber integer accessors can truncate or wrap input.
        func exactUnsignedInteger(_ value: Any?) -> UInt64? {
            guard let number = value as? NSNumber,
                  CFGetTypeID(number) != CFBooleanGetTypeID(),
                  ["c", "s", "i", "l", "q", "C", "S", "I", "L", "Q"].contains(String(cString: number.objCType)) else { return nil }
            return UInt64(number.stringValue)
        }
        guard let data = try? Data(contentsOf: quitTokenURL),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let pid = exactUnsignedInteger(obj["pid"]), pid > 0, pid <= UInt64(pid_t.max),
              let epoch = exactUnsignedInteger(obj["epoch"]),
              let wallNumber = obj["wall"] as? NSNumber,
              CFGetTypeID(wallNumber) != CFBooleanGetTypeID(),
              wallNumber.doubleValue.isFinite else { return nil }
        return QuitToken(pid: pid_t(pid), epoch: epoch, wall: wallNumber.doubleValue)
    }
    static func consumeQuitToken() { try? FileManager.default.removeItem(at: quitTokenURL) }

    // MARK: - Quit-time brightness fade

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        quitDebug("ShouldTerminate enter restart=\(pendingRestart)")
        Self.writeQuitToken(epoch: quitRequestEpoch &+ 1) // lets a relaunch wait out our teardown
        // AppKit may ask again while the first asynchronous quit is pending.
        // Reuse that request rather than schedule competing fade groups.
        if quitApproved { return .terminateNow }
        guard !quitReplyPending else {
            quitDebug("ShouldTerminate reentry -> existing terminateLater")
            return .terminateLater
        }
        isQuittingDeliberately = true
        controller?.suspendPresentationForQuit()
        stopOverlaySync()
        checkTimer?.invalidate()
        // Quit phase map: menu tracking ends first, then visible input/About/child
        // panels fade for the existing 0.77s UI duration. Only after those panels
        // are ordered out do overlay 0.77s and media 0.44/0.66/0.88s fades start
        // together. Hardware keeps its existing fade callback. No new duration.
        // Normal cancelTracking preserves AppKit's own menu dismissal. Do not
        // use cancelTrackingWithoutAnimation or alter private menu windows.
        NSApp.mainMenu?.cancelTracking()
        quitRequestEpoch &+= 1
        let requestEpoch = quitRequestEpoch
        quitReplyPending = true
        armQuitWatchdog(epoch: requestEpoch)
        let deadline = DispatchWorkItem { [weak self] in
            self?.completeQuitRequest(epoch: requestEpoch, reason: "deadline")
        }
        quitDeadlineWorkItem = deadline
        // Ordinary two-phase UI/media fades fit the existing 3s deadline.
        // The independent 6s watchdog remains unchanged for blocked callbacks.
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0, execute: deadline)
        let fadeGroup = DispatchGroup()
        fadeGroup.enter()
        drainQuitMusic { fadeGroup.leave() }
        controller?.shutDownPlaybackCamera()
        // This sentinel prevents approval while panel animation is pending.
        fadeGroup.enter()
        GORInputPanel.fadeAllForQuit(excluding: overlayWin, duration: 0.77) { [self] in
            guard !quitApproved, quitRequestEpoch == requestEpoch else {
                fadeGroup.leave()
                return
            }
            beginQuitPlaybackFade(epoch: requestEpoch, group: fadeGroup)
            fadeGroup.leave()
        }
        fadeGroup.notify(queue: .main) { [self] in
            completeQuitRequest(epoch: requestEpoch, reason: "all gates complete")
        }
        quitDebug("ShouldTerminate returns terminateLater: panels then playback")
        return .terminateLater
    }

    private func beginQuitPlaybackFade(epoch requestEpoch: UInt64, group fadeGroup: DispatchGroup) {
        precondition(Thread.isMainThread)
        guard quitReplyPending, !quitApproved, quitRequestEpoch == requestEpoch else { return }
        if let win = overlayWin {
            win.ignoresMouseEvents = true
            fadeGroup.enter()
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.77
                win.animator().alphaValue = 0
            }, completionHandler: {
                win.alphaValue = 0
                win.orderOut(nil)
                fadeGroup.leave()
            })
        }
        guard let controller else { return }
        if mpvProcess != nil {
            fadeGroup.enter()


            quitDebug("gate mpv fade scheduled")
            let satSteps = 22
            let satDelay = 0.44 / Double(satSteps)
            for i in 0...satSteps {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * satDelay) {
                    guard !self.quitApproved else { return }
                    let t = Double(i) / Double(satSteps)
                    let eased = t * t
                    let saturation = Int(eased * (-100))
                    controller.ipcCommand(#"{"command":["set_property","saturation",\#(saturation)]}"#)
                }
            }

            let volSteps = 33
            let volDelay = 0.66 / Double(volSteps)
            let startVolume = Double(controller.volume) * 100.0
            for i in 0...volSteps {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * volDelay) {
                    guard !self.quitApproved else { return }
                    let t = Double(i) / Double(volSteps)
                    let eased = t * t
                    let volume = Int(startVolume * (1.0 - eased))
                    controller.ipcCommand(#"{"command":["set_property","volume",\#(volume)]}"#)
                }
            }

            let briSteps = 44
            let briDelay = 0.88 / Double(briSteps)
            for i in 0...briSteps {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * briDelay) {
                    if self.quitApproved {
                        if i == briSteps { fadeGroup.leave() }
                        return
                    }
                    let t = Double(i) / Double(briSteps)
                    let eased = t * t
                    let brightness = Int(eased * (-100))
                    controller.ipcCommand(#"{"command":["set_property","brightness",\#(brightness)]}"#)
                    if i == briSteps {
                        self.quitDebug("gate mpv fade commands enqueued (not ACKed)")
                        fadeGroup.leave()
                    }
                }
            }
        } else if activePlayerEngine == .gorav {
            // gorav: the embedded engine's command surface is pause/seek/volume
            // only (GorAVPlayerHost.handleChromeCommand), so the media fade is
            // volume-only; video saturation/brightness have no gorav route. The
            // display fade below (fadeToOriginalBrightnessForQuit) already runs
            // on both engines. Same 0.66s eased shape as the mpv volume fade.
            fadeGroup.enter()
            quitDebug("gate gorav volume fade scheduled")
            let volSteps = 33
            let volDelay = 0.66 / Double(volSteps)
            let startVolume = Double(controller.volume) * 100.0
            for i in 0...volSteps {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * volDelay) {
                    if self.quitApproved {
                        if i == volSteps { fadeGroup.leave() }
                        return
                    }
                    let t = Double(i) / Double(volSteps)
                    let eased = t * t
                    let volume = Int(startVolume * (1.0 - eased))
                    controller.ipcCommand(#"{"command":["set_property","volume",\#(volume)]}"#)
                    if i == volSteps { fadeGroup.leave() }
                }
            }
        }

        fadeGroup.enter()
        quitDebug("gate hardware fade requested")
        controller.fadeToOriginalBrightnessForQuit {
            self.quitDebug("gate hardware fade complete")
            fadeGroup.leave()
        }

    }

    private func armQuitWatchdog(epoch: UInt64) {
        // Arm before synchronous camera/overlay shutdown. This is an emergency
        // best-effort exit backstop, not a wall-clock bound or HAL cleanup proof.
        let state = quitWatchdogState
        state.arm(epoch: epoch)
        quitChildKiller.log = { [weak self] message in
            guard let self = self else { return }
            self.quitDebug(message)
        }
        quitChildKiller.snapshotArmSet()
        state.updateRestart(pendingRestart)
        // Freeze the approved restart decision; late writes cannot approve it.
        state.freezeRestart(pendingRestart)
        let restartBundlePath = Bundle.main.bundlePath
        let watchdogDelay = 6.0
        quitWatchdogQueue.asyncAfter(deadline: .now() + watchdogDelay) { [self] in
            var claimedPhase = state.claimEmergency(epoch: epoch)
            while claimedPhase == -1 {
                let remaining = state.remainingPostCleanupDelay(epoch: epoch)
                Thread.sleep(forTimeInterval: max(0.01, remaining))
                claimedPhase = state.claimEmergency(epoch: epoch)
            }
            guard claimedPhase != 0 else { return }
            var killResults: [String] = []
            // Post-cleanup is exit-only except this explicit unverified-child
            // carveout: one known-PID SIGKILL attempt, no restart or restore.
            if claimedPhase == 3, let pid = state.musicTimeoutPID(), pid > 0 {
                let result = kill(pid, SIGKILL)
                let error = errno
                killResults.append("music-timeout-pid=\(pid):kill-attempt=\(result):errno=\(error)")
            }
            // Phase 3 means normal cleanup/restart arbitration returned. Only
            // exit is allowed here; never start a second restart attempt.
            // Shared helper (176a/176c): runs the graceful sequence once or
            // joins it, then always applies the idempotent SIGKILL floor
            // (watchdog reason) before the exit below.
            if claimedPhase != 3 {
                killResults.append("killOwnedChildren=\(quitChildKiller.killOwnedChildren(reason: .watchdog).summary)")
            }
            if claimedPhase != 3, state.takeEmergencyRestart() {
                // A bounded wait for the attempt, not a guarantee that open
                // or the replacement app started. Do not delay emergency exit.
                let attempted = DispatchSemaphore(value: 0)
                DispatchQueue.global(qos: .utility).async { [self] in
                    let task = Process()
                    task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
                    task.arguments = ["-n", restartBundlePath]
                    do {
                        try task.run()
                        quitDebug("emergency restart spawn attempted childPID=\(task.processIdentifier)")
                    } catch {
                        quitDebug("emergency restart spawn failed error=\(error)")
                    }
                    attempted.signal()
                }
                let result = attempted.wait(timeout: .now() + 0.2)
                _ = result // spawn attempt unverified if wait times out
            }
            // Restore is requested on main, never call main-only brightness/HAL
            // code on this queue or wait for it before emergency exit.
            if claimedPhase != 3 {
                DispatchQueue.main.async { [weak self] in
                    self?.controller?.restoreOriginalBrightnessForQuitDeadline()
                }
            }
            // Kill/restart decisions are already made. This write opens, appends
            // and closes per call; it is an attempt, not a durable receipt.
            let exitCode = claimedPhase == 3 ? 71 : 70
            let reason = claimedPhase == 3 ? "post-cleanup-hang" : "cleanup-incomplete"
            let forcedLine = Data("gor quit watchdog epoch=\(epoch) phase=\(claimedPhase) reason=\(reason) exit=\(exitCode) kills=\(killResults.joined(separator: ",")) diagnostic_attempt_only\n".utf8)
            // No filesystem work occurs at arm time. Lazy diagnostics happen
            // after child-kill/restart decisions, and remain best effort.
            let forcedLogPath = StagedRunPaths.home(FileManager.default.homeDirectoryForCurrentUser).appendingPathComponent("Library/Logs/gor/quit-debug.log").path
            let forcedFD = Darwin.open(forcedLogPath, O_WRONLY | O_APPEND | O_CREAT | O_NOFOLLOW | O_NONBLOCK, mode_t(0o600))
            if forcedFD >= 0 {
                _ = forcedLine.withUnsafeBytes { Darwin.write(forcedFD, $0.baseAddress, forcedLine.count) }
                Darwin.close(forcedFD)
            }
            Darwin._exit(claimedPhase == 3 ? 71 : 70)
        }
    }

    private func drainQuitMusic(completion: @escaping () -> Void) {
        precondition(Thread.isMainThread)
        if quitMusicDrainFinished { completion(); return }
        quitMusicDrainWaiters.append(completion)
        guard !quitMusicDrainStarted else { return }
        quitMusicDrainStarted = true
        let child = controller?.musicController?.process
        guard let child, child.isRunning else {
            _ = controller?.musicController?.detachForQuit()
            quitDebug("music drain no-running-child; gate result=term-exit vacuous=true")
            finishQuitMusicDrain(result: .termExit)
            return
        }
        let pid = child.processIdentifier
        quitMusicCapturedPID = pid
        DispatchQueue.global(qos: .utility).async { [self] in
            if child.isRunning { child.terminate() }
            let deadline = ProcessInfo.processInfo.systemUptime + 0.3
            while child.isRunning, ProcessInfo.processInfo.systemUptime < deadline {
                Thread.sleep(forTimeInterval: 0.01)
            }
            var escalated = false
            if child.isRunning, pid > 0 {
                escalated = true
                let result = kill(pid, SIGKILL)
                let error = errno
                quitDebug("music escalation pid=\(pid) killResult=\(result) errno=\(error)")
            }
            quitDebug("music grace complete after escalation decision pid=\(pid) running=\(child.isRunning)")
            let reapDeadline = ProcessInfo.processInfo.systemUptime + 0.3
            while child.isRunning, ProcessInfo.processInfo.systemUptime < reapDeadline {
                Thread.sleep(forTimeInterval: 0.01)
            }
            let drainResult: QuitMusicResult = child.isRunning ? .timeoutStillRunning : (escalated ? .killExit : .termExit)
            if !child.isRunning {
                quitDebug("music drain result=\(escalated ? "kill-exit" : "term-exit") attribution=attempt-plus-observed-exit pid=\(pid) status=\(child.terminationStatus) reason=\(child.terminationReason.rawValue)")
            } else {
                quitDebug("music drain result=timeout-still-running pid=\(pid); child exit unverified")
            }
            DispatchQueue.main.async { [self] in finishQuitMusicDrain(result: drainResult) }
        }
        // The independent child worker is armed before Foundation handler
        // detach/reference release, which have no native nonblocking proof.
        _ = controller?.musicController?.detachForQuit()
    }

    private func finishQuitMusicDrain(result: QuitMusicResult) {
        precondition(Thread.isMainThread)
        guard !quitMusicDrainFinished else { return }
        quitMusicDrainFinished = true
        quitMusicResult = result
        quitWatchdogState.publishMusicTimeout(result == .timeoutStillRunning ? quitMusicCapturedPID : nil)
        let waiters = quitMusicDrainWaiters
        quitMusicDrainWaiters.removeAll()
        waiters.forEach { $0() }
    }

    private func completeQuitRequest(epoch: UInt64, reason: String) {
        precondition(Thread.isMainThread)
        guard quitReplyPending, epoch == quitRequestEpoch else { return }
        if !quitMusicDrainFinished {
            drainQuitMusic { [weak self] in
                self?.completeQuitRequest(epoch: epoch, reason: reason)
            }
            return
        }
        guard let musicResult = quitMusicResult else { return }
        // Timeout is an explicit unverified-child result, not success. The
        // emergency watchdog retains authority while cleanup proceeds.
        quitDebug("quit gate music result=\(musicResult.rawValue) allow-cleanup=true child-exit-verified=\(musicResult != .timeoutStillRunning)")
        guard quitWatchdogState.approve(epoch: epoch) else { return }
        quitReplyPending = false
        quitApproved = true
        quitDeadlineWorkItem?.cancel()
        quitDeadlineWorkItem = nil
        if reason == "deadline" {
            // Main-thread restore is best effort. The independent watchdog
            // can still attempt exit if this HAL call blocks; scheduling is not guaranteed.
            controller?.restoreOriginalBrightnessForQuitDeadline()
        }
        quitDebug("terminate reply true reason=\(reason)")
        NSApp.reply(toApplicationShouldTerminate: true)
    }

    // MARK: - Menu Actions

    func applicationWillTerminate(_ aNotification: Notification) {
        RunForensics.markCleanQuit()
        // Tiling teardown: unregister the peer-observation tokens first so no retile fires mid-shutdown,
        // then drop every tiling reference this process holds. The Lua-side publish/readback state dies
        // with the mpv process; nothing here writes to a peer.
        let tokens = Self.tiling.observers
        Self.tiling.observers = []
        for token in tokens {
            NSWorkspace.shared.notificationCenter.removeObserver(token)
            DistributedNotificationCenter.default().removeObserver(token)
        }
        Self.tiling.pending = nil
        Self.tiling.overlayKernelCell = nil
        Self.tiling.hooked = nil
        controller?.tilingContentClip = nil
        MainActor.assumeIsolated {goravHost?.closeSession()}
        quitDebug("WillTerminate enter restart=\(pendingRestart)")
        _ = PoseTraceRing.shared.writeOnQuit()
        _ = AVSessionTrace.shared.writeOnQuit()
        CommandLatencyTrace.shared.writeOnQuit()
        // 176a: owned children die on every termination, before the
        // phase/epoch gate below. No state writes, no exit in here.
        _ = quitChildKiller.killOwnedChildren(reason: .willTerminate)
        guard quitWatchdogState.cleanupAllowed(epoch: quitRequestEpoch) else { return }
        // Release the audio tap before its mpv target and unrelated cleanup.
        quitDebug("cleanup before SCE stop")
        if #available(macOS 14.2, *) {
            ScreenCaptureEngine.shared.stopForQuit()
        } else {
            ScreenCaptureEngine.shared.stop()
        }
        guard quitWatchdogState.cleanupAllowed(epoch: quitRequestEpoch) else { return }
        magnetBrowser?.stop()
        TunnelForBlockedHosts.shared.shutdown()
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: false)
        }
        removeMPVOutputDeviceListener()
        
        stopOverlaySync()
        checkTimer?.invalidate()
        
        if let activity = mainThreadPriorityActivity {
            ProcessInfo.processInfo.endActivity(activity)
            mainThreadPriorityActivity = nil
        }
        
        overlayWin?.orderOut(nil)
        overlayWin = nil
        
        guard quitWatchdogState.cleanupAllowed(epoch: quitRequestEpoch) else { return }
        quitDebug("cleanup before music")
        // Music generation/pipe cleanup and bounded child drain were awaited
        // before approval. Never schedule an unawaited grace during app exit.
        _ = controller?.musicController?.detachForQuit()

        guard quitWatchdogState.cleanupAllowed(epoch: quitRequestEpoch) else { return }
        quitDebug("cleanup before mpv kill")
        // Deliberate-quit flag stays in the chain (state write). The shared
        // helper already ran at willTerminate entry, so this is normally a
        // fast already-done. Group kill dropped (176a: own PIDs only).
        isQuittingDeliberately = true
        _ = quitChildKiller.killOwnedChildren(reason: .approvedChain)

        
        guard quitWatchdogState.cleanupAllowed(epoch: quitRequestEpoch) else { return }
        quitDebug("cleanup before torrent stop")
        stopTorrent()
        quitDebug("cleanup before mega stop")
        stopMegaRelay()
        // WT resource owners, not a stop request or the log publisher, own
        // runtime cleanup after their actual child exit/EOF evidence.
        try? FileManager.default.removeItem(atPath: ipcPath)
        
        quitDebug("cleanup before crop cancel")
        controller?.cancelCropDetection()
        
        guard quitWatchdogState.cleanupAllowed(epoch: quitRequestEpoch) else { return }
        guard quitWatchdogState.cleanupAllowed(epoch: quitRequestEpoch) else { return }
        // Only registered children are quit targets. QuitChildKiller above
        // owns our Chromium child too; no process-name kill can reach another
        // player's Chromium or an unrelated WorkflowServiceRunner.
        
        guard quitWatchdogState.cleanupAllowed(epoch: quitRequestEpoch) else { return }
        // Raw session/resource removal belongs to the session publisher after
        // this player's producer barriers and ZIP publication, never a /tmp scan.

        guard quitWatchdogState.cleanupAllowed(epoch: quitRequestEpoch) else { return }


        quitDebug("cleanup complete restart=\(pendingRestart)")
        if let context=PlayerSessionContext.shared {
            // WillTerminate cleanup has stopped producers. Keep their real pipe
            // readers alive through EOF; only this worker closes capture sinks.
            let completed=DispatchSemaphore(value:0)
            context.finishAfterProducerShutdown(drainDiagnostics:{try SessionLogPaths.drainPlayerCapture()}) { result in
                if case .failure(let error)=result {NSLog("[GOR] player ZIP incomplete: %@",String(describing:error))}
                completed.signal()
            }
            // Not success on timeout. The parent-death watcher retains crash
            // recovery authority if actual evidence never arrives before exit.
            _ = completed.wait(timeout:.now()+3)
        }
        guard quitWatchdogState.cleanupAllowed(epoch: quitRequestEpoch) else { return }
        if quitWatchdogState.claimRestart() {
            let bundlePath = Bundle.main.bundlePath
            let task = Process()
            task.executableURL = URL(fileURLWithPath: "/usr/bin/open")
            task.arguments = ["-n", bundlePath]
            task.terminationHandler = { process in
                self.quitDebug("open child exit status=\(process.terminationStatus) reason=\(process.terminationReason.rawValue)")
            }
            quitDebug("open spawn attempt bundle=\(bundlePath)")
            do {
                try task.run()
                quitDebug("open spawn success childPID=\(task.processIdentifier); exit status callback is best-effort during app exit")
            } catch {
                quitDebug("open spawn failed error=\(error.localizedDescription)")
            }
        } else {
            quitDebug("relaunch skipped: no arm-time approved restart (pendingRestart live=\(pendingRestart))")
        }
        if quitWatchdogState.finish(epoch: quitRequestEpoch) {
            quitDebug("WillTerminate return: normal cleanup finished")
        } else {
            quitDebug("WillTerminate loser returns; watchdog alone owns exit")
        }
    }

    // MARK: - Chrome-driven HDR hwdec override


    // MARK: - IPTV mpv Profile

    func applyIPTVProfile() {
        guard controller != nil else { return }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) { [weak self] in
            guard let self, let ctrl = self.controller else { return }

            let profile = """
            {"command":["set","demuxer-readahead-secs","8"]}
            {"command":["set","demuxer-max-bytes","32M"]}
            {"command":["set","demuxer-max-back-bytes","8M"]}
            {"command":["set","prefetch-playlist","no"]}
            {"command":["set","cache-pause-initial","yes"]}
            {"command":["set","cache-pause","no"]}
            {"command":["set","cache-secs","6"]}
            {"command":["set","audio-buffer","0.5"]}
            {"command":["set","hwdec","no"]}
            {"command":["set","hls-bitrate","max"]}
            {"command":["set","network-timeout","5"]}
            {"command":["set","pause","no"]}
            """
            ctrl.batchIPC(profile)

            print("[GOR] IPTV profile applied + forced play")
        }
    }

    /// Canonical per-file baseline: the launch-arg profile plus mpv defaults
    /// for every option a stream branch mutates. Runs on each file open so
    /// pixeldrain/MEGA/torrent settings cannot leak into the next file
    /// (pass-5 #7).
    func restoreDefaultProfile() {
        guard let ctrl = controller else { return }

        let restore = """
        {"command":["script-message-to","photon","set-live","false"]}
        {"command":["set","cache","yes"]}
        {"command":["set","cache-secs","8"]}
        {"command":["set","cache-pause-initial","no"]}
        {"command":["set","cache-pause","yes"]}
        {"command":["set","cache-pause-wait","10"]}
        {"command":["set","cache-on-disk","no"]}
        {"command":["set","demuxer-readahead-secs","10"]}
        {"command":["set","demuxer-max-bytes","128M"]}
        {"command":["set","demuxer-max-back-bytes","32M"]}
        {"command":["set","demuxer-seekable-cache","auto"]}
        {"command":["set","prefetch-playlist","no"]}
        {"command":["set","audio-buffer","0.5"]}
        {"command":["set","hwdec","auto-safe"]}
        {"command":["set","vd-lavc-skiploopfilter","default"]}
        {"command":["set","hls-bitrate","0"]}
        {"command":["set","network-timeout","60"]}
        {"command":["set","stream-buffer-size","128k"]}
        """
        ctrl.batchIPC(restore)

        print("[GOR] Default profile restored")
    }

    /// Playback binary. nil when vendor assets are unresolved (the miss is
    /// already logged by GORResources; the caller degrades explicitly).
    func findMPV() -> String? {
        GORResources.vendor()?.appendingPathComponent("mpv/bin/mpv").path
    }
    
    func setEventTapEnabled(_ enabled: Bool) {
        if let tap = eventTap {
            CGEvent.tapEnable(tap: tap, enable: enabled && PanelKeyOwnership.shared.mayKeyPlayerWindow())
        }
    }
}

// MARK: - extensions
// ================================================================
//  AXUIElement - AXUIElement
// ================================================================
extension AXUIElement {
    func isMinimized() -> Bool {
        var val: CFTypeRef?
        if AXUIElementCopyAttributeValue(self, kAXMinimizedAttribute as CFString, &val) == .success,
           let number = val as? NSNumber { return number.boolValue }
        return false
    }
}

// ================================================================
//  AXValue - AXValue
// ================================================================
extension AXValue {
    func toPoint() -> CGPoint? { var v = CGPoint.zero;  return AXValueGetValue(self, .cgPoint, &v) ? v : nil }
    func toSize()  -> CGSize?  { var v = CGSize.zero;   return AXValueGetValue(self, .cgSize,  &v) ? v : nil }
}

// ================================================================
//  NSRect - NSRect
// ================================================================
extension NSRect {
    func isAlmostEqual(to other: NSRect, epsilon: CGFloat = 0.5) -> Bool {
        abs(origin.x - other.origin.x) < epsilon &&
        abs(origin.y - other.origin.y) < epsilon &&
        abs(size.width  - other.size.width)  < epsilon &&
        abs(size.height - other.size.height) < epsilon
    }
}

// ================================================================
//  AppDelegate - application lifecycle
// ================================================================
extension AppDelegate: NSTextFieldDelegate {
    public func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        if commandSelector == #selector(NSResponder.insertNewline(_:)) {
            if let tf = control as? NSTextField {
                commitURL(tf)
            }
            return true
        }
        if commandSelector == #selector(NSResponder.cancelOperation(_:)) {
            (control.window as? NSPanel)?.close()
            isShowingInputPanel = false
            overlayWin?.ignoresMouseEvents = false
            if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: true) }
            return true
        }
        return false
    }
    
}


enum Diag {
    // New media telemetry only; build.sh sets the signed bundle policy.
    // Missing key is OFF. The two Diag.swift loggers stay independently ON.
    // Node: --gor-diag=true|false. mpv: --script-opts-add=gor-diag=true|false.
    static let mediaTelemetryEnabled = Bundle.main.object(forInfoDictionaryKey: "GORMediaTelemetry") as? Bool ?? false

    static func mediaRecord(_ line: @autoclosure () -> String) {
        guard mediaTelemetryEnabled else { return }
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss.SSS"
        let prefix = "\(f.string(from: Date())) "
        let marker = "...[truncated]"
        var text = line().replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
        let budget = 4096 - prefix.utf8.count - 1
        if text.utf8.count > budget {
            while text.utf8.count + marker.utf8.count > budget { text.removeLast() }
            text += marker
        }
        let data = Data((prefix + text + "\n").utf8)
        _ = BoundedDiskWriter.append(data, to: URL(fileURLWithPath: StagedRunPaths.tmp("/tmp/gor_diag.log")), cap: SharedDiagnosticRecord.cap)
    }

    // Called after writable config seeding, before the mpv subprocess starts.
    // A bundle manifest is immutable; hashes are from the actual installed tree.
    static func verifyBuildManifest(configDir: String) {
        guard mediaTelemetryEnabled else { return }
        let fm = FileManager.default
        guard let resource = Bundle.main.resourceURL else {
            mediaRecord("MANIFEST file=gor-build-manifest.json missing reason=no-resource-root")
            return
        }
        let manifest = resource.appendingPathComponent("gor-build-manifest.json")
        guard let data = try? Data(contentsOf: manifest),
              let object = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let scripts = object["scripts"] as? [String: String], !scripts.isEmpty else {
            mediaRecord("MANIFEST file=gor-build-manifest.json missing reason=absent-or-invalid")
            return
        }
        mediaRecord("MANIFEST version=\(object["version"] as? String ?? "unknown") build_time=\(object["build_time"] as? String ?? "unknown")")
        let root = URL(fileURLWithPath: configDir).appendingPathComponent("scripts", isDirectory: true)
        for name in scripts.keys.sorted() {
            let parts = name.split(separator: "/", omittingEmptySubsequences: false)
            guard !name.hasPrefix("/"), !parts.contains(".."), !parts.contains(""), name.hasSuffix(".lua") else {
                mediaRecord("MANIFEST file=\(name) MISMATCH reason=invalid-path")
                continue
            }
            let file = root.appendingPathComponent(name)
            guard let bytes = try? Data(contentsOf: file) else {
                mediaRecord("MANIFEST file=\(name) missing")
                continue
            }
            let actual = SHA256.hash(data: bytes).map { String(format: "%02x", $0) }.joined()
            let status = actual == scripts[name] ? "MATCH" : "MISMATCH"
            mediaRecord("MANIFEST file=\(name) \(status) actual=\(actual) expected=\(scripts[name] ?? "missing")")
        }
        if let enumerator = fm.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey]) {
            for case let file as URL in enumerator {
                let name = String(file.path.dropFirst(root.path.count + 1))
                if file.pathExtension == "lua", scripts[name] == nil {
                    mediaRecord("MANIFEST file=\(name) MISMATCH reason=unlisted-script")
                }
            }
        }
    }

    static let enabled: Bool = ProcessInfo.processInfo.environment["GOR_DIAG"] == "1"

    static func log(_ message: @autoclosure () -> String) {
        guard enabled else { return }
        print(message())
    }
}

// MARK: - Multi-player tiling (199du; source only, not compiled here)
// Each player is its own process. Every process observes the live set itself (PlayerPeerObservation), computes the
// plan from that observation alone (GorPlayerTiling) and moves ONLY its own window through the same fenced geometry
// path as the window menu. Nothing a peer sends is read, so there is nothing to authenticate. Never spawns.
// Convergence: a landed move posts one observation request, every process recomputes from what it then sees, and a
// recompute that lands within 1 pt of the current frame ends the loop (at most 8 moves per process per 10 s).
extension AppDelegate {
    final class PlayerTilingState {
        var natural: GorFitSize?          // the owner's pre-tiling size; a tile is never an input
        var naturalGeneration: Int?       // fileLoadedGeneration the natural size belongs to
        var lastTarget: NSRect?           // the last frame this process asked for
        var ownerMoved = false            // a mouse drag or mouse-held resize: this window is no longer tiled
        var observers: [NSObjectProtocol] = []
        var scheduled = false
        var pending: [[Int]]?
        var passes = 0
        var unreliablePasses = 0          // bounded re-checks while a peer is unresolved (a peer still publishing its window); reset once membership resolves
        var applyTimes: [TimeInterval] = []
        weak var hooked: PPController?
        /// Visible result instead of a silent stop: nil = settled or never started; otherwise why the tiling of this
        /// process is unfinished (move budget spent, observations never stabilised). Readable by status/diagnostics.
        var unfinished: String?
        /// Natural size published by the opening owner (gor-fit.lua) BEFORE any tile was applied: OUTER window points (chrome included),
        /// bound to session + opening counter + full path. It outranks the frame-sampling heuristic for that film.
        var published: (opening: UInt64, session: String, path: String, size: GorFitSize)?
        var candidate: (session: String, opening: UInt64, path: String, size: GorFitSize)?
        var naturalFromPublished = false  // natural came from an admitted publication (not the sampler fallback)
        /// This process's reserved cell in kernel space, refreshed with every committed overlay frame;
        /// nil = tiling inactive / fullscreen / PiP: hit testing and the chrome mask stay untouched.
        var overlayKernelCell: GorFitRect?
    }
    static let tiling = PlayerTilingState()

    func startPlayerTiling() {
        if let c = controller, Self.tiling.hooked !== c {
            // Chain, never replace: 6634c5d9 has no other onFileLoaded assignment, but a later tree may add one.
            Self.tiling.hooked = c
            let previous = c.onFileLoaded
            // The fit-natural consumer: gor-fit publishes, PPController observes and forwards, this admits.
            // Chain, never replace - same rule as onFileLoaded below.
            let previousFit = c.onFitNatural
            c.onFitNatural = { [weak self] data in
                previousFit?(data)
                self?.noteFitNatural(data, from: c)
            }
            c.onActiveLoadIdentity { [weak self] in DispatchQueue.main.async { self?.admitFitNatural() } }
            c.onFileLoaded = { [weak self] generation in
                previous?(generation)
                DispatchQueue.main.async { self?.admitFitNatural(); self?.sampleTilingNatural(generation: generation, attempt: 0, previous: nil) }
            }
        }
        guard Self.tiling.observers.isEmpty else { scheduleRetile("attach"); return }
        Self.tiling.observers = PlayerPeerObservation.observeChanges { [weak self] in self?.scheduleRetile("membership") }
        PlayerPeerObservation.postMembershipChanged()
        scheduleRetile("attach")
    }
    /// Natural size of the film that just loaded, taken when the opening owner is really done: same film generation
    /// as the callback (a newer film abandons this sample), opening fit disarmed, no crop/geometry transition or fenced
    /// write in flight, and the frame equal on two samples 0.2 s apart. Polling is only the sampling cadence; the
    /// gates above decide, and 25 attempts end the sample without recording anything.
    func sampleTilingNatural(generation: Int, attempt: Int, previous: NSRect?) {
        guard let c = controller, c.fileLoadedGeneration == generation, attempt < 25, let win = overlayWin else { return }
        let settled = !c.openingFitPending && !c.cropGeometryTransitionActive && !windowClampWritePending
            && cropGeometryCompletion == nil && !windowGeometryTransitionActive
        let frame = win.frame
        if settled, let p = previous, abs(p.width - frame.width) <= 1, abs(p.height - frame.height) <= 1 {
            recordTilingNatural(frame, generation: generation); return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [weak self] in
            self?.sampleTilingNatural(generation: generation, attempt: attempt + 1, previous: settled ? frame : nil)
        }
    }
    /// If the window is still exactly the tile this process asked for, the opening owner did not resize it and the
    /// stored natural size stays (a tile is never promoted to the natural size).
    /// The opening owner's untiled natural OUTER size (window points, chrome included, the same unit as the window frame
    /// and the tile) for one film. Admission needs the full active identity: this process's crop session, the opening
    /// counter exactly equal to the receiver's accepted active opening (integer, not Bool/fractional) and the full path
    /// equal to the active path. A publication that does not match yet (it can precede the receiver's load state) is
    /// kept as a candidate and re-checked at file-loaded; a stale or foreign one is dropped. Admission only recomputes.
    func noteFitNatural(_ data: Any?, from controller: PPController) {
        guard controller === self.controller, let c = Self.parseFitNatural(data) else { return }
        Self.tiling.candidate = c
        admitFitNatural()
    }
    static func parseFitNatural(_ data: Any?) -> (session: String, opening: UInt64, path: String, size: GorFitSize)? {
        guard let d = data as? [String: Any], let session = d["session"] as? String, !session.isEmpty,
              let path = d["path"] as? String, !path.isEmpty,
              let n = d["opening"] as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(),
              let opening = UInt64(exactly: n), opening > 0, opening < 9_007_199_254_740_990,
              let wn = d["w"] as? NSNumber, CFGetTypeID(wn) != CFBooleanGetTypeID(),
              let hn = d["h"] as? NSNumber, CFGetTypeID(hn) != CFBooleanGetTypeID() else { return nil }
        let w = wn.doubleValue, h = hn.doubleValue
        guard w.isFinite, h.isFinite, w >= GorPlayerTiling.minWidth, h >= GorPlayerTiling.minHeight, w <= 20000, h <= 20000 else { return nil }
        return (session, opening, path, GorFitSize(w: w, h: h))
    }
    func admitFitNatural() {
        guard let c = Self.tiling.candidate, let ctl = controller else { return }
        switch GorNaturalAdmission.decide(session: c.session, opening: c.opening, path: c.path,
                                          active: ctl.activeLoadIdentity(), ownSession: PPController.cropPacketSession) {
        case .wait: return
        case .drop:
            Self.tiling.candidate = nil
            print("[fit-natural] dropped (stale or foreign identity)")   // bounded: one line per publication
            return
        case .admit: break
        }
        print("[fit-natural] admitted opening=\(c.opening) size=\(c.size.w)x\(c.size.h)")   // verdict line per admitted publication
        Self.tiling.candidate = nil
        Self.tiling.published = (c.opening, c.session, c.path, c.size)
        guard !Self.tiling.ownerMoved else { return }
        Self.tiling.natural = c.size
        Self.tiling.naturalFromPublished = true
        scheduleRetile("natural-published")
    }
    /// True only when the admitted natural is for the active identity right now (session, opening and full path).
    func publishedNaturalIsCurrent() -> Bool {
        guard let p = Self.tiling.published, let id = controller?.activeLoadIdentity() else { return false }
        return p.session == id.session && p.opening == id.opening && p.path == id.path
    }
    func recordTilingNatural(_ frame: NSRect, generation: Int) {
        guard !Self.tiling.ownerMoved, !pictureInPictureActive, playerFullscreenState != true else { return }
        // The opening owner's published natural for this film is authoritative; sampling is only the fallback when none arrived.
        if publishedNaturalIsCurrent() { return }
        if let t = Self.tiling.lastTarget, abs(t.width - frame.width) <= 1, abs(t.height - frame.height) <= 1,
           Self.tiling.natural != nil { return }
        Self.tiling.natural = GorFitSize(w: frame.width, h: frame.height)
        Self.tiling.naturalGeneration = generation
        Self.tiling.naturalFromPublished = false
        scheduleRetile("natural")
    }
    func scheduleRetile(_ why: String) {
        guard !Self.tiling.scheduled else { return }
        Self.tiling.scheduled = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            Self.tiling.scheduled = false
            self?.retilePlayerWindow(why)
        }
    }
    func tilingUsable(_ screen: NSScreen) -> CGRect {
        PlayerWindowPlacement.usableFrame(screen: screen.frame, visible: screen.visibleFrame, menuAutoHides: false)
    }
    /// Stabilization: the plan is applied only when two observations 0.3 s apart agree on pid, screen AND size (2 pt
    /// bins), so a window that is still appearing, animating, or a Space change in flight never settles a wrong slot.
    func retilePlayerWindow(_ why: String) {
        guard !isQuittingDeliberately, !Self.tiling.ownerMoved, !windowGeometryTransitionActive,
              !pictureInPictureActive, playerFullscreenState != true,
              let win = overlayWin, let screen = win.screen ?? NSScreen.main else { return }
        let own = PlayerPeerObservation.screenID(of: screen)
        let snap = PlayerPeerObservation.observe(ownPID: getpid(), ownScreenID: own)
        // Unknown membership is not empty membership: an unresolved same-bundle peer may hold a cell
        // this plan would hand out again. Refuse placement until every peer resolves.
        guard snap.reliable else {
            Self.tiling.pending = nil
            Self.tiling.unfinished = "peer membership unknown (\(snap.unknown.count) unresolved); placement refused until resolved"
            print("[tile] REFUSED membership-unknown unresolved=\(snap.unknown.count)")   // bounded: once per debounced retile
            // A peer that is still starting publishes its window a moment later; waiting only for a launch/terminate/membership hint can miss that moment and leave
            // every window at its opening spot. Re-check on a bounded schedule (20 x 0.3 s); an unresolved peer after that stays refused.
            if Self.tiling.unreliablePasses < 20 { Self.tiling.unreliablePasses += 1; scheduleRetile(why) }
            return
        }
        Self.tiling.unreliablePasses = 0
        // Self enters through first-party facts (own pid, launch date, own window size), never the peer
        // list: the marker proof exists so OTHER processes can verify us. No launch date = no stable
        // order = refuse, the same standard a peer is held to.
        guard let me = PlayerPeerObservation.ownPeer(screenID: own,
                                                     size: (width: Double(win.frame.width), height: Double(win.frame.height))) else {
            Self.tiling.pending = nil
            Self.tiling.unfinished = "own launch date unavailable; placement refused (no stable order)"
            print("[tile] REFUSED own-launch-date-unavailable")
            return
        }
        let seen = snap.peers + [me]
        let key = seen.map { [Int($0.pid), Int($0.screenID), Int(($0.size?.width ?? 0) / 2), Int(($0.size?.height ?? 0) / 2)] }
        if let p = Self.tiling.pending, p == key { Self.tiling.pending = nil; Self.tiling.passes = 0 }
        else {
            Self.tiling.pending = key; Self.tiling.passes += 1
            if Self.tiling.passes <= 6 { scheduleRetile(why) } else {
                Self.tiling.pending = nil; Self.tiling.passes = 0
                Self.tiling.unfinished = "peer observations did not stabilise in 6 passes, placement unfinished"
                NSLog("[tile] UNFINISHED: %@", Self.tiling.unfinished ?? "")
            }
            return
        }
        // The natural must still belong to the active identity NOW (not only when it was admitted): a purge, reconnect or
        // new opening between admission and this retile makes it stale; do not place with it, the next admission retriggers.
        if Self.tiling.naturalFromPublished && !publishedNaturalIsCurrent() { return }
        let before = win.frame
        let natural = Self.tiling.natural ?? GorFitSize(w: before.width, h: before.height)
        if Self.tiling.natural == nil { Self.tiling.natural = natural }
        let peers = seen.map { GorTilePeer(pid: $0.pid, launchOrder: $0.launch, screenID: $0.screenID,
                                           size: $0.size.map { GorFitSize(w: $0.width, h: $0.height) }) }
        // Kernel space per screen: x/y relative to that screen's usable area, y down. Converted back below.
        guard let k = GorPlayerTiling.frame(for: getpid(), natural: natural, peers: peers, avail: { id in
            guard let s = PlayerPeerObservation.screen(withID: id) else { return nil }
            let u = self.tilingUsable(s)
            return GorFitRect(x: u.minX, y: 0, w: u.width, h: u.height)
        }) else { return }
        let u = tilingUsable(screen)
        let target = NSRect(x: k.x, y: u.maxY - k.y - k.h, width: k.w, height: k.h)
        // Fixed point: already within 1 pt on every side, the loop ends here without another post.
        if abs(target.minX - before.minX) <= 1, abs(target.minY - before.minY) <= 1,
           abs(target.width - before.width) <= 1, abs(target.height - before.height) <= 1 { Self.tiling.unfinished = nil }
        guard abs(target.minX - before.minX) > 1 || abs(target.minY - before.minY) > 1
                || abs(target.width - before.width) > 1 || abs(target.height - before.height) > 1,
              let geom = GorOpeningFit.clampGeometry(frame: target, screen: screen, chromeStyleMask: .borderless) else { return }
        let now = ProcessInfo.processInfo.systemUptime
        Self.tiling.applyTimes.removeAll { now - $0 >= 10 }
        guard Self.tiling.applyTimes.count < 8 else {
            Self.tiling.unfinished = "move budget spent (8 moves in 10 s), placement unfinished"
            NSLog("[tile] UNFINISHED: %@", Self.tiling.unfinished ?? "")
            return
        }
        Self.tiling.applyTimes.append(now)
        Self.tiling.lastTarget = target
        issueFencedGeometry(geom, before: before, target: target) { [weak self] outcome in
            switch outcome {
            case .landed, .alreadyEqual:
                // Peers recompute with the size this window now has; this process rechecks after its own settle.
                PlayerPeerObservation.postMembershipChanged()
                self?.refreshOverlayTilingClip()
                self?.scheduleRetile("converge")
            case .userTakeover: Self.tiling.ownerMoved = true
            case .rejected, .unproven, .superseded: break   // no retry loop on an unproven or refused write
            }
        }
        print("[tile] \(why) peers=\(peers.count) before=\(before) target=\(target) geom=\(geom)")
    }

    /// Recompute the overlay's tiling clip from the same peer observation and the same avail closure
    /// the retile path used (x: u.minX, y: 0), and push it to the controller as a content-space clip.
    /// Tiling inactive (screen group of one), fullscreen or PiP: clip cleared, hit testing untouched.
    /// Called inside commitOverlayFrame's CATransaction, so the controller's mask setter refreshes
    /// in the same main-thread transaction as the frame commit.
    func refreshOverlayTilingClip() {
        guard let win = overlayWin, let screen = win.screen,
              playerFullscreenState != true, !pictureInPictureActive else {
            Self.tiling.overlayKernelCell = nil
            controller?.tilingContentClip = nil
            return
        }
        let own = PlayerPeerObservation.screenID(of: screen)
        let snap = PlayerPeerObservation.observe(ownPID: getpid(), ownScreenID: own)
        guard snap.reliable else {   // partial-group clip can overlap an unresolved peer: stay inactive
            Self.tiling.overlayKernelCell = nil
            controller?.tilingContentClip = nil
            return
        }
        guard let me = PlayerPeerObservation.ownPeer(screenID: own,
                                                     size: (width: Double(win.frame.width), height: Double(win.frame.height))) else {
            Self.tiling.overlayKernelCell = nil   // no stable order without a launch date: no clip
            controller?.tilingContentClip = nil
            return
        }
        let peers = (snap.peers + [me]).map {
            GorTilePeer(pid: $0.pid, launchOrder: $0.launch, screenID: $0.screenID,
                        size: $0.size.map { GorFitSize(w: $0.width, h: $0.height) })
        }
        let clipAvail: (UInt32) -> GorFitRect? = { id in
            guard let s = PlayerPeerObservation.screen(withID: id) else { return nil }
            let us = self.tilingUsable(s)
            return GorFitRect(x: us.minX, y: 0, w: us.width, h: us.height)   // same closure as the retile path
        }
        Self.tiling.overlayKernelCell = GorPlayerTiling.reservedCell(for: getpid(), peers: peers, avail: clipAvail)
        let f = win.frame
        let u = tilingUsable(screen)
        let clip = GorPlayerTiling.contentClipAppKit(
            overlayFrame: GorFitRect(x: f.origin.x, y: f.origin.y, w: f.width, h: f.height),
            usable: GorFitRect(x: u.minX, y: u.minY, w: u.width, h: u.height),
            pid: getpid(), peers: peers, avail: clipAvail)
        controller?.tilingContentClip = clip.map { NSRect(x: $0.x, y: $0.y, width: $0.w, height: $0.h) }
    }
}

extension AppDelegate {
    /// First-show cell for the mpv this process is about to launch: own observation only (peers on the same verified
    /// screen, self counted), kernel space of that screen's usable area. Empty string = no tile (gor-fit.lua then takes
    /// the single-window opening path). The window moves later only through the fenced retile.
    func openingTileOptValue() -> String {
        guard PPController.gorFitScriptActive, let screen = NSScreen.main else { return "" }
        let own = PlayerPeerObservation.screenID(of: screen)
        let snap = PlayerPeerObservation.observe(ownPID: getpid(), ownScreenID: own)
        guard snap.reliable else { return "" }   // unresolved membership: open untiled, retile may follow
        guard let me = PlayerPeerObservation.ownPeer(screenID: own, size: nil) else { return "" }   // no launch date, no stable order: open untiled
        let peers = (snap.peers + [me])
            .map { GorTilePeer(pid: $0.pid, launchOrder: $0.launch, screenID: $0.screenID, size: nil) }
        guard let cell = GorPlayerTiling.openingTile(for: getpid(), peers: peers, avail: { id in
            guard id == own else { return nil }
            let u = self.tilingUsable(screen)
            return GorFitRect(x: 0, y: 0, w: u.width, h: u.height)
        }), let v = GorPlayerTiling.tileString(cell, separator: ";") else { return "" }
        return v
    }
    /// Launch-time first-show tile as a script-opt suffix, same transport as fitScriptOptSuffix
    /// (";" inside the value: "," separates script-opts; gor-fit.lua's parse_tile accepts both).
    /// Empty = no tile, the opening takes the single-window path unchanged.
    func tilingScriptOptSuffix() -> String {
        let v = openingTileOptValue()
        return v.isEmpty ? "" : ",gor_fit-tile=" + v
    }
}

// MARK: - IndependentDocumentRouter.swift

/// Request routing only. NSWorkspace carries documents through one document
/// AppleEvent, never a second copy in argv. A receiver waits for that initial
/// document even if applicationDidFinishLaunching ran first.
struct IndependentDocumentRouter {
    static let receiverArgument = "--gor-document-receiver"
    enum Action: Equatable { case initial(String), launch(String), acknowledge }
    private(set) var initialPath: String?
    private var awaitingDocument: Bool
    private var commandLineAcknowledgment: String?
    private var startupReady = false
    private var playerStarted = false

    init(commandLinePath: String?, receiver: Bool) {
        initialPath = commandLinePath
        commandLineAcknowledgment = commandLinePath.map(Self.canonical)
        awaitingDocument = receiver && commandLinePath == nil
    }
    mutating func replacePendingInitial(_ path: String) {
        initialPath = path
        awaitingDocument = false
    }
    static func canonical(_ path: String) -> String {
        URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath().path
    }
    /// The outer optional distinguishes waiting from starting an empty player.
    mutating func startup() -> String?? {
        startupReady = true
        guard !awaitingDocument, !playerStarted else { return nil }
        playerStarted = true
        return .some(initialPath)
    }
    mutating func receive(_ path: String) -> Action {
        let key = Self.canonical(path)
        // Legacy command-line launches may also receive their initial document
        // once as an AppleEvent. This is an acknowledgment, not a new player.
        // No permanent same-path ignore: a later request may reopen that file.
        if commandLineAcknowledgment == key {
            commandLineAcknowledgment = nil
            return .acknowledge
        }
        if awaitingDocument || (!playerStarted && initialPath == nil) {
            awaitingDocument = false
            initialPath = path
            if startupReady { playerStarted = true }
            return .initial(path)
        }
        return .launch(path)
    }
}

/// Pure admission policy. The caller supplies a fresh process-count snapshot
/// and monotonic time. Snapshot count is not an atomic cross-process semaphore.
enum IndependentSpawnFence {
    static func refusal(receiverInitial: Bool, runningCount: Int,
                        recentSpawnTimes: [Double], now: Double) -> String? {
        if receiverInitial { return "receiver-initial" }
        if runningCount >= 6 { return "running-count" }
        if recentSpawnTimes.filter({ now - $0 < 10 && now >= $0 }).count >= 2 {
            return "process-rate"
        }
        return nil
    }
}

// MARK: - OverlayTickGate.swift

struct OverlayTickGate {
    static let quietTicksBeforeIdle = 8   // ~1 s of full-rate sampling after the last change
    static let idleStride = 4             // then one sample per 4 ticks (~0.5 s)
    private var quiet = 0
    private var skipped = 0

    /// True = run syncOverlay on this tick.
    mutating func tick(axObserverInstalled: Bool, urgent: Bool) -> Bool {
        if !axObserverInstalled || urgent { quiet = 0; skipped = 0; return true }
        if quiet < Self.quietTicksBeforeIdle { quiet += 1; return true }
        skipped += 1
        if skipped >= Self.idleStride { skipped = 0; return true }
        return false
    }
    /// A frame change, a boost or any external signal: back to full rate.
    mutating func noteActivity() { quiet = 0; skipped = 0 }
}

// MARK: - PipWindowMenuGate.swift

enum PipWindowMenuGate {
    static let positionModes = ["top-left", "top-right", "bottom-left", "bottom-right", "center"]
    static let sizeModes = ["zoom", "fill", "smaller", "larger"]
    /// In PiP only these resize the window (PlayerPictureInPicture.resizedFrame); zoom and fill have no PiP meaning.
    static let pipResizeModes = ["smaller", "larger"]
    /// True when the item does something in the current state. Unknown modes are never enabled.
    static func acts(mode: String, pictureInPictureActive: Bool) -> Bool {
        if positionModes.contains(mode) { return true }
        if pictureInPictureActive { return pipResizeModes.contains(mode) }
        return sizeModes.contains(mode)
    }
}
