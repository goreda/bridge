// Camera/CameraLive.swift
// The camera as a live player input: the camera menu, the loopback stream mpv plays and its lifecycle.
// Uses: AppKit, Darwin, Foundation, App, Camera, Player
// Engine: mpv
import AppKit
import AVFoundation
import Darwin
import Foundation

// Set camera-record: what the camera menu chose, read by every helper configure (Camera/Sensing.swift) on any thread.
enum CameraCapture {
    static let deviceKey = "gorCameraDevice"
    static let qualityKey = "gorCameraQuality"
    static let microphoneKey = "gorCameraMicrophone"
    private static let lock = NSLock()
    private static var recordPath: String?
    private static var recordMirror: Bool = false

    static var device: String? { UserDefaults.standard.string(forKey: deviceKey) }
    /// "auto" (the largest real size) or "<w>x<h>"; an old "480p/720p/1080p" is mapped by CameraHelperEngine.resolveQuality.
    static var quality: String { UserDefaults.standard.string(forKey: qualityKey) ?? "auto" }
    static var microphone: Bool { UserDefaults.standard.object(forKey: microphoneKey) as? Bool ?? true }
    static var recording: String? {
        lock.lock(); defer { lock.unlock() }
        return recordPath
    }
    static func setRecording(_ path: String?, mirror: Bool) {
        lock.lock(); recordPath = path; recordMirror = mirror; lock.unlock()
    }
    static func current() -> CameraHelperIPC.Capture {
        lock.lock()
        let path: String? = recordPath
        let mirror: Bool = recordMirror
        lock.unlock()
        let audio: Bool = path != nil && microphone && AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        return CameraHelperIPC.Capture(device: device, quality: quality, record: path, recordAudio: audio, recordMirror: mirror, pip: CameraPip.endpoint,
            gorBlur: CameraEffects.blurLevel, gorLight: CameraEffects.lightLevel) // set camera-pip, gor effects
    }
}

// Set camera-live (owner 2026-12-05 23:37: "we will add the camera to the player. the player will show the camera ... we
// will take the camera as an input. it will play it live, like playing a video. it must be built so that every player
// feature can be applied on top: photon, 3d"; 23:47: the camera menu between photon and window, lowercase).
// The camera helper (CameraHelperEngine, Camera/Runtime.swift) stays the only owner of the device. For the view it sends
// every captured frame as raw BGRA over one loopback TCP connection to mpv, which listens on a port this side picks and
// plays the bytes with its rawvideo demuxer; photon, the picture controls, full screen, the window menu and screenshots
// act on the camera as on a film. The view is HeadTracker's fifth consumer (owner 5). Architecture and the remaining
// camera sets: docs/architecture/CAMERA.md on main.
final class CameraLive: NSObject, NSMenuDelegate {
    static let shared = CameraLive()
    static let host = "127.0.0.1"

    /// The player URL of a camera stream: mpv listens for the helper's one connection (15 s limit).
    static func streamURL(port: Int) -> String { "tcp://\(host):\(port)?listen=1&listen_timeout=15000" }
    static func isStreamPath(_ path: String) -> Bool { path.hasPrefix("tcp://\(host):") && path.contains("listen=1") }

    private(set) var active = false
    private(set) var mirrored = true
    private var port = 0
    private var loadedOnce = false
    private var startedAt = Date()
    private var watch: Timer?
    private var stopping = false      // set camera-record: waiting for 3D to report off before the player stops
    private var photoCount = 0        // set camera-record: the -<n> of gor-cam-<date>-<time>-<n>.png in this session

    private var controller: PPController? { (NSApp.delegate as? AppDelegate)?.controller }
    private var url: String { Self.streamURL(port: port) }
    /// The camera is the file mpv plays now.
    var inPlayer: Bool { active && controller?.currentFilePath == url }

    /// Owner 2026-12-06 15:17: the camera menu must not close a playing film. With a film in the player the camera opens (and
    /// closes) as the pip over it; with no film it plays in the player as before.
    func toggle() {
        if active { stop(reason: "camera menu off", stopPlayer: true); return }
        if !filmInPlayer, filmLoaded { print("[camera] camera menu: the film has ended, the camera opens in the player") }
        if filmInPlayer {
            if CameraPip.shared.isOn {
                print("[camera] camera menu with a film playing: pip off")
                CameraPip.shared.stop()
            } else {
                print("[camera] camera menu with a film playing: the camera opens in the pip, the film keeps playing")
                CameraPip.shared.start()
            }
            return
        }
        start()
    }

    /// A film (not the camera stream) is loaded in the player. Writer: if PPController has an "ended/idle" state that is
    /// more exact than an empty path (the file-ended flag the ambient gate uses), use it here too.
    var filmInPlayer: Bool {
        guard let ctrl = controller, !ctrl.currentFilePath.isEmpty, !Self.isStreamPath(ctrl.currentFilePath) else { return false }
        return !ctrl.playbackEnded   // a film that has ended is not "playing": the camera opens in the player (owner 17:06)
    }

    /// A film (ended or not) is still the player's file: File > close film is enabled.
    var filmLoaded: Bool {
        guard let path = controller?.currentFilePath, !path.isEmpty else { return false }
        return !Self.isStreamPath(path)
    }

    func start() {
        dispatchPrecondition(condition: .onQueue(.main))
        guard !active else { return }
        guard controller != nil else { print("[camera] no player yet; the camera did not start"); return }
        guard let free = Self.freeLoopbackPort() else { print("[camera] no free loopback port; the camera did not start"); return }
        port = free
        active = true
        loadedOnce = false
        startedAt = Date()
        print("[camera] on: helper -> player on port \(free), mirrored=\(mirrored)")
        HeadTracker.shared.onCameraVideo = { [weak self] endpoint, width, height in
            self?.helperReady(endpoint, width, height)
        }
        HeadTracker.shared.startCameraView(endpoint: "\(Self.host):\(free)")
        watch = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.check() }
    }

    private func helperReady(_ endpoint: String, _ width: Int, _ height: Int) {
        guard active, endpoint == "\(Self.host):\(port)", let controller else { return }
        print("[camera] the helper's picture is \(width)x\(height); opening it in the player")
        controller.openCameraStreamOnMPV(url, width: width, height: height, mirrored: mirrored)
    }

    /// Once a second while on: the camera counts as shown once mpv plays its URL; another file in its place ends it.
    private func check() {
        guard active, let controller else { return }
        if controller.currentFilePath == url {
            if !loadedOnce { loadedOnce = true; print("[camera] the player shows the camera") }
            return
        }
        guard loadedOnce else {
            let waited: TimeInterval = Date().timeIntervalSince(startedAt)
            if waited > 60 { stop(reason: "the player did not show the camera within 60 s", stopPlayer: false) }
            return
        }
        stop(reason: "another file replaced the camera", stopPlayer: false)
    }

    /// Set camera-record: a recording ends first; in 3D, 3D goes off through the store while the camera still plays, and the
    /// player stops 0.5 s after 3D reports off (its window refit lands first), at most 3 s later.
    func stop(reason: String, stopPlayer: Bool) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard active, !stopping else { return }
        watch?.invalidate()
        watch = nil
        endRecording(reason: "camera off")
        if stopPlayer, inPlayer, let controller, controller.vrModeEnabled {
            stopping = true
            controller.leaveStereoForCameraOff()
            waitForStereoOff(reason: reason, deadline: Date().addingTimeInterval(3))
            return
        }
        finishStop(reason: reason, stopPlayer: stopPlayer)
    }

    private func waitForStereoOff(reason: String, deadline: Date) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
            guard let self else { return }
            let off: Bool = self.controller?.vrModeEnabled != true
            if !off && Date() < deadline { self.waitForStereoOff(reason: reason, deadline: deadline); return }
            print(off ? "[camera] 3D reports off; the player stops in 0.5 s" : "[camera] 3D still on after 3 s; the player stops anyway")
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in self?.finishStop(reason: reason, stopPlayer: true) }
        }
    }

    private func finishStop(reason: String, stopPlayer: Bool) {
        let shown: Bool = inPlayer
        active = false
        stopping = false
        if stopPlayer && shown { controller?.stopCameraStream() }
        HeadTracker.shared.stopCameraView()
        print("[camera] off (\(reason))")
    }

    // MARK: record (set camera-record)

    var isRecording: Bool {
        if #available(macOS 13.0, *), WindowRecorder.shared.isRecording { return true }
        return CameraCapture.recording != nil || windowRecordingPending
    }

    func toggleRecord() {
        dispatchPrecondition(condition: .onQueue(.main))
        if isRecording { endRecording(reason: "record menu off"); return }
        guard active, !stopping else { print("[camera] record: the camera is off"); return }
        if CameraCapture.microphone && AVCaptureDevice.authorizationStatus(for: .audio) == .notDetermined {
            print("[camera] record: asking for microphone access")
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                DispatchQueue.main.async {
                    print("[camera] record: microphone access \(granted ? "granted" : "refused")")
                    CameraLive.shared.beginRecording()
                }
            }
            return
        }
        beginRecording()
    }

    /// Owner 2026-12-06 10:43 (199eq): the movie is what the window shows (3D, photon, overlays, the pip), with the player's
    /// sound and the microphone. The camera helper's own recording (camera picture only) is the fallback when screen capture
    /// is unavailable; the log says which one ran.
    private func beginRecording() {
        guard active || CameraPip.shared.isOn, !stopping, !isRecording else { return }
        let path: String = Self.desktop().appendingPathComponent("gor-\(Self.stamp()).mov").path
        let audio: Bool = CameraCapture.microphone && AVCaptureDevice.authorizationStatus(for: .audio) == .authorized
        if #available(macOS 13.0, *), let window = controller?.window {
            windowRecordingPending = true
            WindowRecorder.shared.start(path: path, window: window, microphone: audio) { [weak self] ok in
                guard let self else { return }
                self.windowRecordingPending = false
                if ok {
                    print("[camera] record on (window: what the player shows) -> \(path) microphone=\(audio)")
                    CameraFeedback.shared.recordingStarted() // set camera-feedback
                } else {
                    print("[camera] record: window capture unavailable; the camera recording runs instead")
                    self.beginCameraRecording(audio: audio)
                }
            }
            return
        }
        beginCameraRecording(audio: audio)
    }

    private var windowRecordingPending: Bool = false

    private func beginCameraRecording(audio: Bool) {
        guard active else { print("[camera] record: no camera in the player and no window capture; nothing recorded"); return }
        let path: String = Self.desktop().appendingPathComponent("gor-cam-\(Self.stamp()).mov").path
        CameraCapture.setRecording(path, mirror: mirrored)
        HeadTracker.shared.refreshHelperConfig()
        print("[camera] record on (camera picture) -> \(path) microphone=\(audio) mirrored=\(mirrored)")
        CameraFeedback.shared.recordingStarted() // set camera-feedback
    }

    func endRecording(reason: String) {
        if #available(macOS 13.0, *), WindowRecorder.shared.isRecording {
            WindowRecorder.shared.stop(reason: reason)
            print("[camera] record off (\(reason)), window recording")
            CameraFeedback.shared.recordingStopped() // set camera-feedback
            return
        }
        guard let path = CameraCapture.recording else { return }
        CameraCapture.setRecording(nil, mirror: false)
        HeadTracker.shared.refreshHelperConfig()
        print("[camera] record off (\(reason)) -> \(path)")
        CameraFeedback.shared.recordingStopped()   // set camera-feedback
    }

    func toggleMicrophone() {
        let on: Bool = !CameraCapture.microphone
        UserDefaults.standard.set(on, forKey: CameraCapture.microphoneKey)
        print("[camera] microphone for recordings \(on ? "on" : "off")")
    }

    // MARK: device and quality (set camera-record)

    static func videoDevices() -> [AVCaptureDevice] {
        var types: [AVCaptureDevice.DeviceType] = [.builtInWideAngleCamera]
        if #available(macOS 14.0, *) { types += [.external, .continuityCamera] } else { types.append(.externalUnknown) }
        return AVCaptureDevice.DiscoverySession(deviceTypes: types, mediaType: .video, position: .unspecified).devices
    }

    static func defaultDeviceID() -> String? {
        (AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) ?? AVCaptureDevice.default(for: .video))?.uniqueID
    }

    /// The device and quality submenus are built each time they open (cameras come and go).
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if menu.title == "device" {
            let devices: [AVCaptureDevice] = Self.videoDevices()
            let current: String? = CameraCapture.device ?? Self.defaultDeviceID()
            if devices.isEmpty {
                menu.addItem(NSMenuItem(title: "no camera", action: nil, keyEquivalent: ""))
                return
            }
            for device in devices {
                let entry: NSMenuItem = NSMenuItem(title: device.localizedName.lowercased(), action: #selector(pickDevice(_:)), keyEquivalent: "")
                entry.target = self
                entry.representedObject = device.uniqueID
                entry.state = device.uniqueID == current ? .on : .off
                menu.addItem(entry)
            }
        } else if menu.title == "quality" {
            // Owner 17:06: only sizes the device really delivers at 30 fps, plus auto (the largest); read from the device's formats.
            let id: String? = CameraCapture.device ?? Self.defaultDeviceID()
            let device: AVCaptureDevice? = id.flatMap { AVCaptureDevice(uniqueID: $0) }
            let sizes: [(width: Int, height: Int)] = device.map { CameraHelperEngine.realSizes($0) } ?? []
            let current: String = CameraHelperEngine.resolveQuality(CameraCapture.quality, sizes: sizes).choice
            for quality in ["auto"] + sizes.map({ "\($0.width)x\($0.height)" }) {
                let entry: NSMenuItem = NSMenuItem(title: quality, action: #selector(pickQuality(_:)), keyEquivalent: "")
                entry.target = self
                entry.representedObject = quality
                entry.state = quality == current ? .on : .off
                menu.addItem(entry)
            }
        }
    }

    @objc func pickDevice(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String, id != (CameraCapture.device ?? Self.defaultDeviceID()) else { return }
        UserDefaults.standard.set(id, forKey: CameraCapture.deviceKey)
        print("[camera] device -> \(sender.title) (\(id))")
        applyCaptureChange()
    }

    @objc func pickQuality(_ sender: NSMenuItem) {
        guard let quality = sender.representedObject as? String, quality != CameraCapture.quality else { return }
        UserDefaults.standard.set(quality, forKey: CameraCapture.qualityKey)
        print("[camera] quality -> \(quality)")
        applyCaptureChange()
    }

    /// A running camera view restarts on a new stream (new port, new picture size); otherwise the helper's next configure
    /// carries the choice (head tracking keeps running on the new camera).
    private func applyCaptureChange() {
        if active && !stopping {
            print("[camera] restarting the camera view with the new choice")
            stop(reason: "device or quality changed", stopPlayer: false)
            start()
        } else {
            HeadTracker.shared.refreshHelperConfig()
        }
    }

    static func desktop() -> URL {
        FileManager.default.urls(for: .desktopDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Desktop")
    }

    static func stamp() -> String {
        let format: DateFormatter = DateFormatter()
        format.locale = Locale(identifier: "en_US_POSIX")
        format.dateFormat = "yyyyMMdd-HHmmss"
        return format.string(from: Date())
    }

    func toggleMirror() {
        mirrored.toggle()
        print("[camera] mirror \(mirrored ? "on" : "off")")
        if inPlayer { controller?.toggleCameraMirror() }
    }

    func freeze() {
        guard inPlayer else { return }
        print("[camera] freeze toggled")
        controller?.togglePlay()
    }

    /// Set camera-record: gor-cam-<date>-<time>-<n>.png on the desktop; 2D keeps the asked mode, 3D is the window as seen.
    func photo(asked: String = "video") {
        guard inPlayer, let controller else { return }
        let threeD: Bool = controller.vrModeEnabled
        let mode: String = threeD ? "window" : asked
        photoCount += 1
        let path: String = Self.desktop().appendingPathComponent("gor-cam-\(Self.stamp())-\(photoCount).png").path
        print("[camera] photo asked=\(asked) mode=\(mode) 3d=\(threeD)")
        controller.saveCameraPhoto(to: path, mode: mode)
        CameraFeedback.shared.photoTaken()   // set camera-feedback: a black flash over the player
    }

    /// The camera menu's check mark and availability; nil for every other menu item.
    func menuState(_ action: Selector) -> (on: Bool, enabled: Bool)? {
        let mpv: Bool = (NSApp.delegate as? AppDelegate)?.activePlayerEngine == .mpv
        switch action {
        case #selector(AppDelegate.menuCameraToggle): return (active || (filmInPlayer && CameraPip.shared.isOn), mpv || active || filmInPlayer)
        case #selector(AppDelegate.menuCameraMirror): return (mirrored, true)
        case #selector(AppDelegate.menuCameraFreeze), #selector(AppDelegate.menuCameraPhoto): return (false, inPlayer)
        case #selector(AppDelegate.menuCameraRecord): return (isRecording, isRecording || ((active || CameraPip.shared.isOn) && !stopping))
        case #selector(AppDelegate.menuCameraMicrophone): return (CameraCapture.microphone, !isRecording)
        default: return CameraWireframe.shared.menuState(action) ?? CameraPip.shared.menuState(action) ?? CameraEffects.shared.menuState(action)   // set camera-overlays, camera-pip, camera-effects
        }
    }

    /// A loopback port the system reports free now; mpv binds it a moment later.
    static func freeLoopbackPort() -> Int? {
        let fd: Int32 = socket(AF_INET, SOCK_STREAM, 0)
        guard fd >= 0 else { return nil }
        defer { close(fd) }
        var address = sockaddr_in()
        address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        address.sin_family = sa_family_t(AF_INET)
        address.sin_port = 0
        address.sin_addr.s_addr = inet_addr(host)
        var length: socklen_t = socklen_t(MemoryLayout<sockaddr_in>.size)
        let size: socklen_t = length
        let bound: Int32 = withUnsafeMutablePointer(to: &address) { (pointer: UnsafeMutablePointer<sockaddr_in>) -> Int32 in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.bind(fd, $0, size) }
        }
        guard bound == 0 else { return nil }
        let named: Int32 = withUnsafeMutablePointer(to: &address) { (pointer: UnsafeMutablePointer<sockaddr_in>) -> Int32 in
            pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { getsockname(fd, $0, &length) }
        }
        guard named == 0 else { return nil }
        let port: Int = Int(UInt16(bigEndian: address.sin_port))
        return port > 0 ? port : nil
    }
}

// Set camera-effects (owner 2026-12-06 11:44 queue: center stage + reactions first): the camera menu owns Center Stage
// (the one system video effect an app may switch: AVCaptureDevice.centerStageControlMode = .app) and triggers reactions
// into the stream (AVCaptureDevice.performEffect, macOS 14). The capture session lives in the helper, so both ride the
// helper configure/command wire (CameraHelperIPC.Command.centerStage, cmd "perform-reaction") and the helper logs the
// applied truth ([EFFECTS]). Reactions can never be forced on: they render only while the system has them enabled, so a
// rejection logs its reason instead of pretending. Portrait (background blur) and Studio Light stay the user's (Control
// Center / Video Effects); the app only reads their active state, which recordCameraEffects already logs.
final class CameraEffects {
    static let shared = CameraEffects()
    static let storeKey = "cameraCenterStage"
    // gor's own effects (owner 2026-12-06 15:17): levels 0 off, 1 low, 2 medium, 3 high, saved; read on any thread by
    // CameraCapture.current for every helper configure.
    static let blurKey = "cameraGorBlur"
    static let lightKey = "cameraGorLight"
    static let levelTitles: [String] = ["off", "low", "medium", "high"]
    static var blurLevel: Int { max(0, min(3, UserDefaults.standard.integer(forKey: blurKey))) }
    static var lightLevel: Int { max(0, min(3, UserDefaults.standard.integer(forKey: lightKey))) }

    /// Main thread: one level from the background blur or studio light submenu (representedObject "<key>|<level>").
    func pickLevel(_ sender: NSMenuItem) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard let tag = sender.representedObject as? String else { return }
        let parts: [Substring] = tag.split(separator: "|")
        guard parts.count == 2, let level = Int(parts[1]) else { return }
        let key: String = String(parts[0])
        UserDefaults.standard.set(level, forKey: key)
        for item in sender.menu?.items ?? [] { item.state = item === sender ? .on : .off }
        let name: String = key == Self.blurKey ? "background blur" : "studio light"
        print("[EFFECTS] gor \(name) -> \(Self.levelTitles[max(0, min(3, level))]) (no system panel)")
        HeadTracker.shared.refreshHelperConfig()
    }

    /// Main thread, menu building: "background blur" or "studio light" with an off/low/medium/high submenu.
    func levelItem(title: String, key: String, make: (String, Selector) -> NSMenuItem) -> NSMenuItem {
        let parent: NSMenuItem = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let menu: NSMenu = NSMenu(title: title)
        let current: Int = max(0, min(3, UserDefaults.standard.integer(forKey: key)))
        for (level, name) in Self.levelTitles.enumerated() {
            let entry: NSMenuItem = make(name, #selector(AppDelegate.menuCameraEffectLevel(_:)))
            entry.representedObject = "\(key)|\(level)"
            entry.state = level == current ? .on : .off
            menu.addItem(entry)
        }
        parent.submenu = menu
        return parent
    }

    func toggleLevel(_ key: String) {
        let level: Int = UserDefaults.standard.integer(forKey: key) > 0 ? 0 : 2
        UserDefaults.standard.set(level, forKey: key)
        print("[EFFECTS] gor \(key == Self.blurKey ? "background blur" : "studio light") -> \(Self.levelTitles[level]) (direct click)")
        HeadTracker.shared.refreshHelperConfig()
    }
    private(set) var centerStage: Bool = false
    // Set camera-effects-state: the user-only effects as the helper's device reports them (nil = unknown: the camera is
    // off or this macOS cannot read them). The menu reflects them; only the system's Video Effects panel changes them.
    private(set) var portrait: Bool? = nil
    private(set) var studioLight: Bool? = nil

    /// Main thread, once after the menus are built: the saved Center Stage choice goes to the tracker (off by default).
    func attach() {
        centerStage = UserDefaults.standard.object(forKey: Self.storeKey) as? Bool ?? false
        HeadTracker.shared.cameraCenterStageEnabled = centerStage
        print("[EFFECTS] attach center stage \(centerStage ? "on" : "off") (persisted \(Self.storeKey))")
    }

    func toggleCenterStage() {
        dispatchPrecondition(condition: .onQueue(.main))
        centerStage.toggle()
        UserDefaults.standard.set(centerStage, forKey: Self.storeKey)
        HeadTracker.shared.cameraCenterStageEnabled = centerStage
    }

    /// A reaction button: the name travels to the helper, which renders it into the stream when the system allows it.
    func reaction(_ name: String) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard CameraHelperIPC.reactions.contains(where: { $0.name == name }) else { return }
        print("[EFFECTS] reaction \(name) asked camera=\(CameraLive.shared.active)")
        HeadTracker.shared.performCameraReaction(name)
    }

    /// Main thread: the helper's one-second effects report (Camera/Runtime.swift effectsTick).
    func updateEffects(portrait: Bool?, studioLight: Bool?) {
        dispatchPrecondition(condition: .onQueue(.main))
        self.portrait = portrait
        self.studioLight = studioLight
    }

    /// Background blur (Portrait) and Studio Light have no app control mode: the honest button opens the system's
    /// Video Effects panel (AVCaptureDevice.showSystemUserInterface, macOS 12, non-blocking deep link).
    func openVideoEffectsPanel(_ effect: String) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard #available(macOS 12.0, *) else { print("[EFFECTS] \(effect): the system panel needs macOS 12"); return }
        print("[EFFECTS] \(effect): opening the system video-effects panel (the user toggles it there)")
        AVCaptureDevice.showSystemUserInterface(.videoEffects)
    }

    /// The camera menu's check marks; nil for every other menu item.
    func menuState(_ action: Selector) -> (on: Bool, enabled: Bool)? {
        switch action {
        case #selector(AppDelegate.menuCameraCenterStage): return (centerStage, true)
        case #selector(AppDelegate.menuCameraReaction(_:)): return (false, true)
        case #selector(AppDelegate.menuCameraBackgroundBlur): return (Self.blurLevel > 0, true) // gor effects
        case #selector(AppDelegate.menuCameraStudioLight): return (Self.lightLevel > 0, true) // gor effects
        default: return nil
        }
    }
}

extension AppDelegate {
    @objc func menuCameraToggle() { CameraLive.shared.toggle() }
    @objc func menuCameraMirror() { CameraLive.shared.toggleMirror() }
    @objc func menuCameraFreeze() { CameraLive.shared.freeze() }
    @objc func menuCameraPhoto() { CameraLive.shared.photo() }
    @objc func menuCameraRecord() { CameraLive.shared.toggleRecord() }
    @objc func menuCameraMicrophone() { CameraLive.shared.toggleMicrophone() }
    @objc func menuCameraCenterStage() { CameraEffects.shared.toggleCenterStage() }   // set camera-effects
    @objc func menuCameraReaction(_ sender: NSMenuItem) {   // set camera-effects
        if let name = sender.representedObject as? String { CameraEffects.shared.reaction(name) }
    }
    // gor effects: a direct click toggles off <-> medium; the submenu sets the level. The system panel is not opened any more
    // (openVideoEffectsPanel stays for a later explicit use). Apple's own Portrait/Studio Light state is still read and logged.
    @objc func menuCameraBackgroundBlur() { CameraEffects.shared.toggleLevel(CameraEffects.blurKey) }
    @objc func menuCameraStudioLight() { CameraEffects.shared.toggleLevel(CameraEffects.lightKey) }
    @objc func menuCameraEffectLevel(_ sender: NSMenuItem) { CameraEffects.shared.pickLevel(sender) }
}

extension AppDelegate {
    /// File > close film (owner 2026-12-06 17:06): the player returns to the first-launch state (no file, mpv idle, readout cleared,
    /// gor keeps running). Writer (Q2): the no-file launch state is mpv idle plus an empty readout, which "stop" and the readout
    /// reset reach; the window keeps its size, as after the camera leaves the player.
    @objc func menuCloseFilm() {
        let path: String = controller?.currentFilePath ?? "-"
        let cameraWanted: Bool = CameraPip.shared.isOn
        print("[player] close film: \(path) -> first-launch state engine=\(activePlayerEngine) camera pip=\(cameraWanted)")
        controller?.closeFilm()
        TunnelForBlockedHosts.shared.stopOrQuit()
        if cameraWanted {
            CameraPip.shared.stop()
            CameraLive.shared.start()
            print("[camera] close film with the pip on: the camera takes the player")
        }
    }
}
