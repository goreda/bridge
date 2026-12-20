// Camera/WindowRecorder.swift
// Recording what the player window shows (3D, photon, overlays, the camera pip), with the player's sound and the microphone.
// Uses: AppKit, AVFoundation, CoreMedia, Foundation, QuartzCore, ScreenCaptureKit, App
// Engine: both
import AppKit
import AVFoundation
import CoreMedia
import Foundation
import QuartzCore
import ScreenCaptureKit

// Owner 2026-12-06 10:43 (translated, block 199eq): recording must include 3D and photon when they are active; the record path
// takes what the window shows, not only the camera's own frames. Design: one ScreenCaptureKit stream of the player window's
// rectangle on its display, filtered to gor's and mpv's own windows (no other app can appear in the movie), at the window's pixel
// size, 30 fps, BGRA; the player's sound from the same stream (capturesAudio, only the included apps); the microphone from the
// same stream on macOS 15 (captureMicrophone), so all three share one clock. Written by AVAssetWriter with the hardware H.264
// encoder and AAC. The window may move or resize while recording: the source rectangle follows, the movie size stays. When
// ScreenCaptureKit is unavailable (macOS below 13, or no screen recording permission) the caller falls back to the camera
// helper's own recording (Camera/Runtime.swift CameraRecorder) and says so in the log.
// Cost and measurement: one capture stream at window size (the GPU composites it anyway) plus one hardware encode; nothing runs
// while not recording. One "[record] window:" line every 5 s with fps, idle frames and drops, and one line at start and stop.
@available(macOS 13.0, *)
final class WindowRecorder: NSObject, SCStreamOutput, SCStreamDelegate {
    static let shared = WindowRecorder()

    private let queue = DispatchQueue(label: "gor.record.window", qos: .userInitiated)
    // main queue
    private(set) var recordingPath: String?
        private var stream: SCStream?
        private var config: SCStreamConfiguration?
        private weak var host: NSWindow?
        private var observers: [NSObjectProtocol] = []
    // queue only
    private var writer: AVAssetWriter?
        private var videoInput: AVAssetWriterInput?
        private var adaptor: AVAssetWriterInputPixelBufferAdaptor?
        private var soundInput: AVAssetWriterInput?
        private var micInput: AVAssetWriterInput?
        private var sessionStarted: Bool = false
    private var firstTime: CMTime = .invalid
    private var frames: Int = 0
    private var soundBuffers: Int = 0
    private var micBuffers: Int = 0
    private var dropped: Int = 0
    private var idle: Int = 0
    private var startedAt: CFTimeInterval = 0
    private var statSince: CFTimeInterval = 0
    private var statFrames: Int = 0

    var isRecording: Bool { recordingPath != nil }

    /// Main queue. completion(true) once the stream runs; completion(false) when the caller must fall back.
    func start(path: String, window: NSWindow, microphone: Bool, completion: @escaping (Bool) -> Void) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard recordingPath == nil else { completion(false); return }
        guard let screen = window.screen ?? NSScreen.main,
            let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
            print("[record] window: no screen for the player window")
            completion(false)
            return
        }
        let displayID: CGDirectDisplayID = CGDirectDisplayID(number.uint32Value)
        let scale: CGFloat = window.backingScaleFactor
        let rect: CGRect = Self.displayRect(window.frame, on: screen)
        let size: (width: Int, height: Int) = Self.movieSize(rect.size, scale: scale)
        recordingPath = path
        host = window
        print("[record] window: starting \(size.width)x\(size.height) from \(Int(rect.width))x\(Int(rect.height)) pt on display \(displayID) microphone=\(microphone) -> \(path)")
        SCShareableContent.getExcludingDesktopWindows(false, onScreenWindowsOnly: true) { [weak self] content, error in
            DispatchQueue.main.async {
                guard let self else { return }
                guard let content, error == nil else {
                    let code: Int = (error as NSError?)?.code ?? 0
                    print("[record] window: screen content unavailable (code \(code)); no screen recording permission?")
                    self.abandon()
                    completion(false)
                    return
                }
                guard let display = content.displays.first(where: { $0.displayID == displayID }) else {
                    print("[record] window: display \(displayID) not in the shareable content")
                    self.abandon()
                    completion(false)
                    return
                }
                let ownPID: pid_t = getpid()
                let apps: [SCRunningApplication] = content.applications.filter { app in
                    app.processID == ownPID || app.applicationName.lowercased().contains("mpv") || app.bundleIdentifier.lowercased().contains("mpv")
                }
                print("[record] window: apps in the movie: \(apps.map { "\($0.applicationName)(\($0.processID))" }.joined(separator: ", "))")
                let filter: SCContentFilter = SCContentFilter(display: display, including: apps, exceptingWindows: [])
                let made: SCStreamConfiguration = SCStreamConfiguration()
                made.sourceRect = rect
                made.width = size.width
                made.height = size.height
                made.minimumFrameInterval = CMTime(value: 1, timescale: 30)
                made.pixelFormat = kCVPixelFormatType_32BGRA
                made.showsCursor = false
                made.queueDepth = 6
                made.capturesAudio = true
                made.sampleRate = 48_000
                made.channelCount = 2
                made.excludesCurrentProcessAudio = false
                var withMic: Bool = false
                if microphone {
                    if #available(macOS 15.0, *) {
                        made.captureMicrophone = true
                        withMic = true
                    } else {
                        print("[record] window: the microphone in a window recording needs macOS 15; the movie has the player sound only")
                    }
                }
                guard self.openWriter(path: path, width: size.width, height: size.height, microphone: withMic) else {
                    self.abandon()
                    completion(false)
                    return
                }
                let capture: SCStream = SCStream(filter: filter, configuration: made, delegate: self)
                do {
                    try capture.addStreamOutput(self, type: .screen, sampleHandlerQueue: self.queue)
                    try capture.addStreamOutput(self, type: .audio, sampleHandlerQueue: self.queue)
                    if withMic, #available(macOS 15.0, *) {
                        try capture.addStreamOutput(self, type: .microphone, sampleHandlerQueue: self.queue)
                    }
                } catch {
                    print("[record] window: stream outputs refused (code \((error as NSError).code))")
                    self.queue.async { self.finish(reason: "outputs refused") }
                    self.abandon()
                    completion(false)
                    return
                }
                self.stream = capture
                self.config = made
                capture.startCapture { startError in
                    DispatchQueue.main.async {
                        if let startError {
                            print("[record] window: capture did not start (code \((startError as NSError).code))")
                            self.queue.async { self.finish(reason: "capture did not start") }
                            self.stream = nil
                            self.abandon()
                            completion(false)
                            return
                        }
                        self.observeHost(window)
                        print("[record] window: recording")
                        completion(true)
                    }
                }
            }
        }
    }

    /// Main queue: stop the stream, then finish the movie.
    func stop(reason: String) {
        dispatchPrecondition(condition: .onQueue(.main))
        guard let path = recordingPath else { return }
        let capture: SCStream? = stream
        stream = nil
        config = nil
        removeObservers()
        recordingPath = nil
        host = nil
        print("[record] window: stopping (\(reason)) -> \(path)")
        guard let capture else { queue.async { self.finish(reason: reason) }; return }
        capture.stopCapture { [weak self] _ in
            self?.queue.async { self?.finish(reason: reason) }
        }
    }

    // MARK: geometry

    /// A window frame (global, bottom-left origin) as ScreenCaptureKit's source rectangle (display points, top-left origin).
    static func displayRect(_ frame: NSRect, on screen: NSScreen) -> CGRect {
        CGRect(x: frame.minX - screen.frame.minX, y: screen.frame.maxY - frame.maxY, width: frame.width, height: frame.height)
    }

    /// The movie's pixel size: the window's backing size, even sides, at most 3840 wide (aspect kept).
    static func movieSize(_ points: CGSize, scale: CGFloat) -> (width: Int, height: Int) {
        var width: Double = Double(points.width * scale)
        var height: Double = Double(points.height * scale)
        if width > 3840 { height = height * 3840 / width; width = 3840 }
        let w: Int = max(2, Int(width.rounded()) & ~1)
        let h: Int = max(2, Int(height.rounded()) & ~1)
        return (w, h)
    }

    private func observeHost(_ window: NSWindow) {
        removeObservers()
        let center: NotificationCenter = NotificationCenter.default
        let names: [Notification.Name] = [NSWindow.didMoveNotification, NSWindow.didResizeNotification,
            NSWindow.didEnterFullScreenNotification, NSWindow.didExitFullScreenNotification]
        for name in names {
            let token: NSObjectProtocol = center.addObserver(forName: name, object: window, queue: .main) { [weak self] _ in
                self?.followHost()
            }
            observers.append(token)
        }
    }

    private func removeObservers() {
        for token in observers { NotificationCenter.default.removeObserver(token) }
        observers = []
    }

    /// Main queue: the window moved or resized; the source rectangle follows (the movie size stays).
    private func followHost() {
        guard let window = host, let capture = stream, let made = config, let screen = window.screen ?? NSScreen.main else { return }
        made.sourceRect = Self.displayRect(window.frame, on: screen)
        capture.updateConfiguration(made) { error in
            if let error { print("[record] window: source rectangle update refused (code \((error as NSError).code))") }
        }
    }

    private func abandon() {
        removeObservers()
        recordingPath = nil
        host = nil
        stream = nil
        config = nil
    }

    // MARK: writer (queue only)

    private func openWriter(path: String, width: Int, height: Int, microphone: Bool) -> Bool {
        var opened: Bool = false
        queue.sync {
            let url: URL = URL(fileURLWithPath: path)
            let made: AVAssetWriter
            do {
                made = try AVAssetWriter(outputURL: url, fileType: .mov)
            } catch {
                print("[record] window: cannot create \(path) (code \((error as NSError).code))")
                return
            }
            let compression: [String: Any] = [
            AVVideoAverageBitRateKey: width * height * 5,
                AVVideoExpectedSourceFrameRateKey: 30,
                AVVideoMaxKeyFrameIntervalKey: 60,
                ]
            let videoSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: width,
                AVVideoHeightKey: height,
                AVVideoCompressionPropertiesKey: compression,
                ]
            let video: AVAssetWriterInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
            video.expectsMediaDataInRealTime = true
            guard made.canAdd(video) else { print("[record] window: no H.264 input for \(width)x\(height)"); return }
            made.add(video)
            let pixels: AVAssetWriterInputPixelBufferAdaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: nil)
            let soundSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 48_000,
                AVNumberOfChannelsKey: 2,
                AVEncoderBitRateKey: 160_000,
                ]
            let sound: AVAssetWriterInput = AVAssetWriterInput(mediaType: .audio, outputSettings: soundSettings)
            sound.expectsMediaDataInRealTime = true
            if made.canAdd(sound) { made.add(sound); soundInput = sound } else { soundInput = nil; print("[record] window: no AAC input; the movie has no player sound") }
            micInput = nil
            if microphone {
                let micSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                    AVSampleRateKey: 48_000,
                    AVNumberOfChannelsKey: 1,
                    AVEncoderBitRateKey: 96_000,
                    ]
                let mic: AVAssetWriterInput = AVAssetWriterInput(mediaType: .audio, outputSettings: micSettings)
                mic.expectsMediaDataInRealTime = true
                if made.canAdd(mic) { made.add(mic); micInput = mic } else { print("[record] window: no microphone track") }
            }
            guard made.startWriting() else {
                print("[record] window: writer did not start (code \((made.error as NSError?)?.code ?? 0))")
                return
            }
            writer = made
            videoInput = video
            adaptor = pixels
            sessionStarted = false
            firstTime = .invalid
            frames = 0; soundBuffers = 0; micBuffers = 0; dropped = 0; idle = 0
            statSince = 0; statFrames = 0
            opened = true
        }
        return opened
    }

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard sampleBuffer.isValid else { return }
        if type == .screen { appendVideo(sampleBuffer); return }
        if type == .audio { appendAudio(sampleBuffer, into: soundInput, mic: false); return }
        if #available(macOS 15.0, *), type == .microphone { appendAudio(sampleBuffer, into: micInput, mic: true) }
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        print("[record] window: the capture stopped by itself (code \((error as NSError).code)); the movie is saved")
        queue.async { self.finish(reason: "capture stopped") }
        DispatchQueue.main.async {
            if self.stream === stream { self.abandon() }
        }
    }

    private func appendVideo(_ sampleBuffer: CMSampleBuffer) {
        guard let writer, let videoInput, let adaptor, writer.status == .writing else { return }
        guard let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
            let raw = attachments.first?[.status] as? Int,
            let status = SCFrameStatus(rawValue: raw), status == .complete else {
            idle += 1
            return
        }
        guard let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        let time: CMTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        if !sessionStarted {
            writer.startSession(atSourceTime: time)
            sessionStarted = true
            firstTime = time
            startedAt = CACurrentMediaTime()
            statSince = startedAt
            print("[record] window: first frame")
        }
        guard videoInput.isReadyForMoreMediaData else { dropped += 1; return }
        if adaptor.append(pixels, withPresentationTime: time) {
            frames += 1
            statFrames += 1
        } else {
            dropped += 1
        }
        let now: CFTimeInterval = CACurrentMediaTime()
        if now - statSince >= 5 {
            let fps: Double = Double(statFrames) / max(0.001, now - statSince)
            print("[record] window: \(String(format: "%.1f", fps)) fps, \(frames) frames, \(idle) idle, \(dropped) dropped, \(soundBuffers) sound / \(micBuffers) mic buffers")
            statFrames = 0
            statSince = now
        }
    }

    private func appendAudio(_ sampleBuffer: CMSampleBuffer, into input: AVAssetWriterInput?, mic: Bool) {
        guard sessionStarted, let writer, writer.status == .writing, let input else { return }
        let time: CMTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        guard CMTimeCompare(time, firstTime) >= 0 else { return }
        guard input.isReadyForMoreMediaData else { dropped += 1; return }
        if input.append(sampleBuffer) {
            if mic { micBuffers += 1 } else { soundBuffers += 1 }
        }
    }

    private func finish(reason: String) {
        guard let open = writer else { return }
        let target: String = open.outputURL.path
        let started: Bool = sessionStarted
        let summary: String = "\(frames) frames, \(soundBuffers) sound / \(micBuffers) mic buffers, \(dropped) dropped, \(idle) idle"
        let seconds: Int = started ? Int(CACurrentMediaTime() - startedAt) : 0
        videoInput?.markAsFinished()
        soundInput?.markAsFinished()
        micInput?.markAsFinished()
        writer = nil; videoInput = nil; adaptor = nil; soundInput = nil; micInput = nil; sessionStarted = false
        guard started, open.status == .writing else {
            open.cancelWriting()
            print("[record] window: \(target) ended (\(reason)) before any frame; nothing saved")
            return
        }
        open.finishWriting {
            let saved: Bool = open.status == .completed
            let code: Int = (open.error as NSError?)?.code ?? 0
            print("[record] window: \(saved ? "saved" : "failed (code \(code))") \(target): \(seconds) s, \(summary) (\(reason))")
        }
    }
}
