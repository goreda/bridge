// Camera/Runtime.swift
// Camera helper runtime: parent-side client, wire host and child-side engine across the process boundary.
// Uses: AVFoundation, CoreML, CoreMedia, CoreVideo, Darwin, Foundation, Glibc, Vision, App, Platform, Stereo, Session
// Engine: none
import Foundation
#if os(Linux)
import Glibc
#else
import Darwin
#endif

// Same-executable camera helper: the child owns AVCaptureSession and all
// camera Vision work; the parent (HeadTracker) keeps consumer policy,
// pose/blink/gaze/ambient downstream math and every receipt. This file
// holds the process boundary: the parent-side client, the wire host and
// the child-side engine. Lifetime honesty notes from QuitChildKiller
// apply here: SIGKILL targets only our own registered child pid while
// it is live and unreaped; the residual TOCTOU is named, not eliminated.
// Termination is at most one automatic relaunch per consumer
// generation, decided by HeadTracker -- no unlimited retry loop.

/// Parent side: owns the helper Process, the NDJSON pipes and the
/// 2 s stop guarantee. All callbacks fire on a single serial queue, so
/// HeadTracker consumes frames with the same serialized discipline the
/// old visionQueue gave it. Never touches the main thread itself.
final class CameraHelperClient {
    enum Incoming {
        case running(generation: UInt64)
        case stopped(generation: UInt64, stillRunning: Bool)
        case failed(reason: String)
        /// The child process ended, expectedly (after stop/shutdown) or not.
        case exited
        /// The stop deadline passed; SIGKILL was sent to the owned child.
        case terminatedAfterTimeout
        /// The helper's bounded Vision watchdog expired this token (C2):
        /// the frame carrying it will never arrive, and in-flight blink
        /// deliveries must be invalidated (blink epoch bump).
        case visionCancelled(token: UInt64)
        case log(channel: String, message: String)
        case frame(CameraHelperIPC.Frame)
        /// Set camera-live: the helper's picture size for a camera view endpoint; its frames follow on that endpoint.
        case video(endpoint: String, width: Int, height: Int)
        /// Set camera-effects-state: the user-only effects (Portrait, Studio Light) as the helper's device reports them.
        case effects(portrait: Bool?, studioLight: Bool?)
    }
    var onIncoming: (Incoming) -> Void = { _ in }

    private let queue = DispatchQueue(label: "gor.camera-helper.client", qos: .userInitiated)
    private var child: Process?
    private var childStdin: FileHandle?
    private var splitter = CameraHelperIPC.LineSplitter()
    /// Bumps per spawn; reader/termination callbacks of an older child
    /// are rejected, so a stale pipe can never deliver into a new epoch.
    private var epoch: UInt64 = 0
    private(set) var helperPID: pid_t = 0
    private var stopCompletions: [(Bool) -> Void] = []
    private var stopTimer: DispatchWorkItem?
    private var killConfirmTimer: DispatchWorkItem?
    private let stopTimeout: TimeInterval
    /// Test seam: the fake helper's path. nil = this app's own executable.
    var executableOverride: URL?

    init(stopTimeout: TimeInterval = 2.0) { self.stopTimeout = stopTimeout }

    var hasLiveChild: Bool { queue.sync { child != nil } }

    // hand (set hand-gestures): the hand-pose worker slot; defaulted, so every existing caller keeps its meaning.
    // video (set camera-live): the camera view's stream endpoint; defaulted, so every existing caller keeps its meaning.
    // capture (set camera-record): device, quality and recording from the camera menu; defaulted like video.
    func ensureRunning(generation: UInt64, window: UInt64, headPose: Bool, blink: Bool, ambientOnly: Bool, hand: Bool = false, video: String? = nil, multi: Bool = false, centerStage: Bool = false, capture: CameraHelperIPC.Capture = CameraHelperIPC.Capture()) {
        queue.async {
            guard self.spawnLocked() else { self.onIncoming(.failed(reason: "spawn")); return }
            var command: CameraHelperIPC.Command = CameraHelperIPC.Command(cmd: "configure", generation: generation, window: window, headPose: headPose, blink: blink, ambientOnly: ambientOnly, hand: hand ? true : nil, multi: multi ? true : nil, video: video, centerStage: centerStage ? true : nil)
            capture.apply(to: &command)
            self.sendLocked(command)
        }
    }

    func setConfig(generation: UInt64, window: UInt64, headPose: Bool, blink: Bool, ambientOnly: Bool, hand: Bool = false, video: String? = nil, multi: Bool = false, centerStage: Bool = false, capture: CameraHelperIPC.Capture = CameraHelperIPC.Capture()) {
        queue.async {
            guard self.child != nil else { return }
            var command: CameraHelperIPC.Command = CameraHelperIPC.Command(cmd: "configure", generation: generation, window: window, headPose: headPose, blink: blink, ambientOnly: ambientOnly, hand: hand ? true : nil, multi: multi ? true : nil, video: video, centerStage: centerStage ? true : nil)
            capture.apply(to: &command)
            self.sendLocked(command)
        }
    }

    /// Set camera-effects: one reaction into the stream (macOS 14, the helper decides with canPerformReactionEffects).
    func performReaction(_ name: String) {
        queue.async {
            guard self.child != nil else { return }
            self.sendLocked(CameraHelperIPC.Command(cmd: "perform-reaction", reaction: name))
        }
    }

    func resetSettling(generation: UInt64, window: UInt64) {
        queue.async { self.sendLocked(CameraHelperIPC.Command(cmd: "reset-settling", generation: generation, window: window)) }
    }

    /// Zero-consumer stop. completion(true) means the camera is
    /// confirmed off (helper reported stopped, or the process is gone:
    /// exit releases the device). completion(false) means even SIGKILL
    /// could not be confirmed -- a truthful failure, never a false off.
    func stopSession(generation: UInt64, completion: @escaping (Bool) -> Void) {
        queue.async {
            guard let p = self.child, p.isRunning else { completion(true); return }
            self.stopCompletions.append(completion)
            guard self.stopCompletions.count == 1 else { return } // one stop in flight; completions chain
            self.sendLocked(CameraHelperIPC.Command(cmd: "stop", generation: generation))
            let timer = DispatchWorkItem { [weak self] in self?.stopTimedOutLocked() }
            self.stopTimer = timer
            self.queue.asyncAfter(deadline: .now() + self.stopTimeout, execute: timer)
        }
    }

    /// App quit: ask politely, never wait. The QuitChildKiller registry
    /// (SIGTERM -> 300 ms -> SIGKILL) owns the quit-time guarantee.
    func shutdown() {
        queue.async { self.sendLocked(CameraHelperIPC.Command(cmd: "shutdown")) }
    }

    /// 197i: escalate blink landmark admission while a gesture episode is
    /// in flight under the 196v thermal stride. until is a CACurrentMediaTime
    /// deadline on the same clock; 0 clears. Additive command: an old helper
    /// ignores the unknown cmd string (default: break in apply()).
    func blinkBoost(until: Double) {
        queue.async { self.sendLocked(CameraHelperIPC.Command(cmd: "blink-boost", blinkBoostUntil: until)) }
    }

    // MARK: - internals (all on `queue`)

    /// Set parent-heartbeat: written from the MAIN queue on purpose. A blocked main thread stops beating, which is the
    /// one signal that tells a child (which otherwise only watches the parent's pid) that the app is not healthy.
    private var beatTimer: Timer?

    private func spawnLocked() -> Bool {
        guard child == nil else { return true }
        guard let exe = executableOverride ?? Bundle.main.executableURL else { return false }
        epoch &+= 1
        let myEpoch = epoch
        let p = Process()
        p.executableURL = exe
        p.arguments = [CameraHelperCLI.flag, PrepareProcessLifetime.ownerFlag, String(ProcessInfo.processInfo.processIdentifier)]
        let inPipe = Pipe(), outPipe = Pipe()
        p.standardInput = inPipe
        p.standardOutput = outPipe
        p.standardError = FileHandle.standardError
        splitter = CameraHelperIPC.LineSplitter()
        outPipe.fileHandleForReading.readabilityHandler = { [weak self] handle in
            let data = handle.availableData
            guard let self else { return }
            self.queue.async {
                guard self.epoch == myEpoch else { return } // stale reader of an older child
                if data.isEmpty { self.childExitedLocked(); return }
                for line in self.splitter.push(data) { self.handleLineLocked(line) }
            }
        }
        p.terminationHandler = { [weak self] _ in
            guard let self else { return }
            self.queue.async { guard self.epoch == myEpoch else {return}; self.childExitedLocked() }
        }
        do {
            try p.run()
            QuitChildKiller.shared.register(p)
            child = p
            childStdin = inPipe.fileHandleForWriting
            helperPID = p.processIdentifier
            startHeartbeatLocked(epoch: myEpoch)
            return true
        } catch {
            child = nil
            childStdin = nil
            return false
        }
    }

    private func startHeartbeatLocked(epoch: UInt64) {
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            self.beatTimer?.invalidate()
            self.beatTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
                guard let self else { return }
                self.queue.async {
                    guard self.epoch == epoch else { return }
                    self.sendLocked(CameraHelperIPC.Command(cmd: "beat"))
                }
            }
        }
    }

    private func sendLocked(_ command: CameraHelperIPC.Command) {
        guard let handle = childStdin, child?.isRunning == true else { return }
        try? handle.write(contentsOf: CameraHelperIPC.encode(command))
    }

    private func handleLineLocked(_ line: Data) {
        guard let event = CameraHelperIPC.decodeEvent(line) else { return }
        switch event.ev {
        case "hello":
            // Identity binding: the wire pid must be the child we
            // spawned and the schema must match. Anything else is not
            // our helper; it is killed before any of its output is used.
            guard event.version == CameraHelperIPC.protocolVersion,
                  let p = child, event.pid == p.processIdentifier else {
                if let p = child, p.isRunning { kill(p.processIdentifier, SIGKILL) }
                onIncoming(.failed(reason: "hello-mismatch"))
                return
            }
        case "state":
            switch event.state {
            case "running": onIncoming(.running(generation: event.generation))
            case "stopped":
                finishStopLocked(event.running ? false : true)
                onIncoming(.stopped(generation: event.generation, stillRunning: event.running))
            case "failed": onIncoming(.failed(reason: event.reason))
            default: break
            }
        case "log": onIncoming(.log(channel: event.channel, message: event.message))
        case "vision-cancelled": onIncoming(.visionCancelled(token: event.token))
        case "frame": if let f = event.frame { onIncoming(.frame(f)) }
        case "video":
            if let width = event.width, let height = event.height { onIncoming(.video(endpoint: event.message, width: width, height: height)) }
        case "effects": onIncoming(.effects(portrait: event.portrait, studioLight: event.studioLight))   // set camera-effects-state
        default: break
        }
    }

    private func childExitedLocked() {
        guard child != nil else { return }
        child = nil
        childStdin = nil
        helperPID = 0
        stopTimer?.cancel(); stopTimer = nil
        killConfirmTimer?.cancel(); killConfirmTimer = nil
        DispatchQueue.main.async { [weak self] in self?.beatTimer?.invalidate(); self?.beatTimer = nil }
        // Process exit releases the camera device: a pending stop
        // completes as off. Consumers learn of the exit separately and
        // HeadTracker decides on the single bounded relaunch.
        finishStopLocked(true)
        onIncoming(.exited)
    }

    private func finishStopLocked(_ off: Bool) {
        let completions = stopCompletions
        stopCompletions = []
        stopTimer?.cancel(); stopTimer = nil
        for c in completions { c(off) }
    }

    private func stopTimedOutLocked() {
        guard let p = child, p.isRunning else { finishStopLocked(true); return }
        // The helper did not report stopped within the deadline. Process
        // exit is the guaranteed camera-off; signal only our own live
        // child pid (QuitChildKiller identity honesty applies).
        onIncoming(.terminatedAfterTimeout)
        kill(p.processIdentifier, SIGKILL)
        let confirm = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if let p = self.child, p.isRunning { self.finishStopLocked(false) }
            // otherwise childExitedLocked already completed the stop as off
        }
        killConfirmTimer = confirm
        queue.asyncAfter(deadline: .now() + 1.0, execute: confirm)
    }
}

// MARK: - Helper-side (child process)

#if canImport(AVFoundation) && canImport(Darwin)
import AVFoundation
import Vision
import CoreML
import CoreMedia
import CoreVideo
import Accelerate

/// Bounded event writer: state/log lines are FIFO (capped, oldest log
/// lines dropped under sustained backpressure, never state lines --
/// they are rare), frame events coalesce to the latest one, matching
/// LatestMainFrame's "one pending callback, never a FIFO of old
/// frames". Blocking pipe writes happen only on this queue, so a
/// stalled parent can never wedge capture or Vision behind stdout.
final class CameraHelperSink {
    private let lock = NSLock()
    private var lines: [Data] = []
    private var pendingFrames: [String:Data] = [:]
    private var pendingKinds: [String] = []
    private var draining = false
    private let writeQueue = DispatchQueue(label: "gor.camera-helper.emit", qos: .userInitiated)
    private let out: FileHandle
    init(out: FileHandle) { self.out = out }
    func send(_ event: CameraHelperIPC.Event) {
        let data = CameraHelperIPC.encode(event)
        lock.lock()
        if event.ev == "frame" {
            let kind=event.frame?.delivery ?? "ambient"
            if pendingFrames[kind]==nil {pendingKinds.append(kind)}
            pendingFrames[kind]=data
        }
        else {
            if event.ev == "log", lines.count >= 256 { lines.removeFirst(lines.count - 255) }
            lines.append(data)
        }
        if draining { lock.unlock(); return }
        draining = true
        lock.unlock()
        writeQueue.async { self.drain() }
    }
    private func drain() {
        while true {
            lock.lock()
            let line: Data?
            if !lines.isEmpty { line = lines.removeFirst() }
            else if !pendingKinds.isEmpty {line=pendingFrames.removeValue(forKey:pendingKinds.removeFirst())}
            else {line=nil}
            if line == nil { draining = false; lock.unlock(); return }
            lock.unlock()
            if let line { try? out.write(contentsOf: line) }
        }
    }
}

// Capture-free inference boundary. Raw BGRA bytes travel losslessly over owned pipes.
// A head worker and a landmark worker have independent single slots and deadlines.
private final class CameraVisionDeadline {
    private let lock=NSLock()
    private var active=true,expired=false
    // seconds (set hand-gestures-log): the hand worker's first inference loads its model; every other caller keeps 1 s.
    init(_ request:VNRequest,seconds:Double=1) {
        DispatchQueue.global(qos:.utility).asyncAfter(deadline:.now()+seconds) { [self] in
            lock.lock();let cancel=active;if cancel {active=false;expired=true};lock.unlock()
            if cancel {request.cancel()}
        }
    }
    func finish()->Bool {lock.lock();defer{lock.unlock()};active=false;return !expired}
}
private struct CameraVisionPacket: Codable {
    var frame: CameraHelperIPC.Frame
    var kind: String
    var stride: Int
    var bytes: Int
    /// Set camera-wire-multi: collect every person, not only the primary one (WireMulti caps). Optional like Command.multi.
    var multi: Bool? = nil
}

private enum CameraVisionWire {
    static func read(_ handle: FileHandle, count: Int) throws -> Data {
        guard count >= 0 else { throw CocoaError(.fileReadUnknown) }
        var data=Data()
        while data.count<count {
            guard let part=try handle.read(upToCount:count-data.count), !part.isEmpty else { throw CocoaError(.fileReadUnknown) }
            data.append(part)
        }
        return data
    }
    static func line(_ handle: FileHandle) throws -> Data {
        var data=Data()
        while data.count<CameraHelperIPC.maxLineBytes {
            let next=try read(handle,count:1)
            if next.first==10 {return data}
            data.append(next)
        }
        throw CocoaError(.fileReadCorruptFile)
    }
}

private final class CameraVisionWorkerClient {
    private let lock=NSLock()
    private var child:Process?, input:FileHandle?, output:FileHandle?
    private var requestID:UInt64=0,activeID:UInt64?,expired=false
    private var generation:UInt64=0,failures=0
    private let kind:String
    // coldTimeout (set hand-gestures-log): the deadline for a request that has to spawn its worker first (the hand
    // model loads on the first inference); a running worker keeps the 1 s deadline. Every existing client keeps 1 s.
    private let coldTimeout:Double
    /// Set camera-wire-multi: the engine sets this from the configure snapshot before an inference; it rides the packet.
    var multi:Bool=false
    init(kind:String,coldTimeout:Double=1) {self.kind=kind;self.coldTimeout=coldTimeout}
    func stop() {
        lock.lock();activeID=nil;requestID &+= 1
        let p=child;child=nil;input=nil;output=nil;lock.unlock()
        if let p,p.isRunning {kill(p.processIdentifier,SIGKILL)}
    }
    private func spawn() throws {
        lock.lock();if child?.isRunning==true {lock.unlock();return};lock.unlock()
        let p=Process(),i=Pipe(),o=Pipe()
        p.executableURL=Bundle.main.executableURL
        p.arguments=[CameraVisionWorkerCLI.flag,PrepareProcessLifetime.ownerFlag,String(getpid())]
        p.standardInput=i;p.standardOutput=o;p.standardError=FileHandle.standardError
        try p.run();QuitChildKiller.shared.register(p)
        lock.lock();child=p;input=i.fileHandleForWriting;output=o.fileHandleForReading;lock.unlock()
        // A worker's handshake binds its response stream to this exact child.
        let hello=try JSONDecoder().decode(CameraHelperIPC.Event.self,from:CameraVisionWire.line(o.fileHandleForReading))
        guard hello.ev=="hello",hello.pid==p.processIdentifier,hello.version==CameraHelperIPC.protocolVersion else {throw CocoaError(.fileReadCorruptFile)}
    }
    func infer(_ pixels:CVPixelBuffer,frame:CameraHelperIPC.Frame,log:@escaping(String)->Void) -> CameraHelperIPC.Frame? {
        // Exactly one caller owns each client slot; stop may invalidate it concurrently.
        lock.lock()
        if generation != frame.generation {generation=frame.generation;failures=0}
        guard failures<2 else {lock.unlock();return nil}
        requestID &+= 1;let token=requestID;activeID=token;expired=false
        let warm=child?.isRunning==true
        lock.unlock()
        let deadline=DispatchWorkItem { [self] in
            lock.lock();let timeout=activeID==token
            if timeout {expired=true}
            let p=child;lock.unlock()
            guard timeout else {return}
            log("VISION-WORKER timeout kind=\(kind) generation=\(frame.generation) request=\(token) recovery=sample-owned-worker-then-retire")
            if let p {self.sampleAndRetire(p,token:token,log:log)}
        }
        DispatchQueue.global(qos:.utility).asyncAfter(deadline:.now()+(warm ? 1 : coldTimeout),execute:deadline)
        do {
            // The timeout covers spawn, handshake, input backpressure and inference.
            try spawn()
            lock.lock()
            guard activeID==token,!expired,let i=input,let o=output else {lock.unlock();throw CocoaError(.fileReadUnknown)}
            lock.unlock()
            let stride=CVPixelBufferGetBytesPerRow(pixels),height=CVPixelBufferGetHeight(pixels)
            guard stride>0,height>0,stride*height<=32*1024*1024 else {throw CocoaError(.fileReadCorruptFile)}
            var packet=CameraVisionPacket(frame:frame,kind:kind,stride:stride,bytes:stride*height)
            packet.multi=multi ? true : nil   // set camera-wire-multi
            CVPixelBufferLockBaseAddress(pixels,.readOnly)
            guard let base=CVPixelBufferGetBaseAddress(pixels) else {CVPixelBufferUnlockBaseAddress(pixels,.readOnly);throw CocoaError(.fileReadUnknown)}
            let data=Data(bytes:base,count:packet.bytes)
            CVPixelBufferUnlockBaseAddress(pixels,.readOnly)
            try i.write(contentsOf:CameraHelperIPC.encode(packet));try i.write(contentsOf:data)
            while true {
                let event=try JSONDecoder().decode(CameraHelperIPC.Event.self,from:CameraVisionWire.line(o))
                if event.ev=="log" {log(event.message);continue}
                guard event.ev=="frame",let result=event.frame,result.generation==frame.generation,result.now==frame.now,result.delivery==kind else {throw CocoaError(.fileReadCorruptFile)}
                lock.lock();let accepted=activeID==token && !expired
                lock.unlock()
                guard accepted,result.processed,!result.visionFailed else {throw CocoaError(.userCancelled)}
                lock.lock();if activeID==token {activeID=nil};lock.unlock();deadline.cancel()
                return result
            }
        } catch {
            lock.lock();if activeID==token {activeID=nil};failures+=1
            let p=child;child=nil;input=nil;output=nil;lock.unlock();deadline.cancel()
            if let p,p.isRunning {kill(p.processIdentifier,SIGKILL)}
            log("VISION-WORKER failed kind=\(kind) generation=\(frame.generation) failures=\(failures) error=\((error as NSError).code)")
            return nil
        }
    }
    private func sampleAndRetire(_ p:Process,token:UInt64,log:@escaping(String)->Void) {
        let folder=FileManager.default.temporaryDirectory.appendingPathComponent("gor-vision-worker-"+UUID().uuidString)
        let file=folder.appendingPathComponent("sample.txt")
        try? FileManager.default.createDirectory(at:folder,withIntermediateDirectories:false,attributes:[.posixPermissions:0o700])
        defer {try? FileManager.default.removeItem(at:folder)}
        let sampler=Process();sampler.executableURL=URL(fileURLWithPath:"/usr/bin/sample")
        sampler.arguments=[String(p.processIdentifier),"2","-file",file.path]
        sampler.standardOutput=FileHandle.nullDevice;sampler.standardError=FileHandle.nullDevice
        do {
            try sampler.run()
            DispatchQueue.global(qos:.utility).asyncAfter(deadline:.now()+4) {if sampler.isRunning {kill(sampler.processIdentifier,SIGKILL)}}
            sampler.waitUntilExit()
            if let h=try? FileHandle(forReadingFrom:file) {
                let data=(try? h.read(upToCount:1024*1024)) ?? Data();try? h.close()
                let receipt="VISION-WORKER sample kind=\(kind) pid=\(p.processIdentifier) request=\(token) bytes=\(data.count)"
                log(receipt)
                _=BoundedDiskWriter.append(Data((receipt+"\n").utf8)+data,to:URL(fileURLWithPath:StagedRunPaths.tmp("/tmp/gor_camera_helper_sample.txt")),cap:16*1024*1024)
            }
        } catch {log("VISION-WORKER sample-unavailable kind=\(kind)")}
        lock.lock();let retire=activeID==token && expired && child===p;lock.unlock()
        if retire,p.isRunning {kill(p.processIdentifier,SIGKILL)}
    }
}

// No AVCaptureSession, AVCaptureDevice or CameraHelperEngine instance is created here.
enum CameraVisionWorkerCLI {
    static let flag="--camera-vision-worker"
    private static func cpu(_ request:VNRequest) throws {
        if #available(macOS 14.0,*) {
            let stages=try request.supportedComputeStageDevices
            guard !stages.isEmpty else {throw CocoaError(.featureUnsupported)}
            for (stage,devices) in stages {
                guard let cpu=devices.first(where:{if case .cpu = $0 {return true};return false}) else {throw CocoaError(.featureUnsupported)}
                request.setComputeDevice(cpu,for:stage)
            }
        } else {request.usesCPUOnly=true}
    }
    /// Set hand-gestures-log: the compute devices Vision offers per stage, for the one [HAND] worker start line.
    private static func handDevices(_ request:VNRequest)->String {
        guard #available(macOS 14.0,*) else {return "pre-macos14"}
        guard let stages=try? request.supportedComputeStageDevices else {return "unlisted"}
        return stages.map { stage,devices in
            stage.rawValue+":"+devices.map { device -> String in
                switch device {case .cpu: return "cpu"; case .gpu: return "gpu"; case .neuralEngine: return "ane"; @unknown default: return "other"}
            }.joined(separator:"+")
        }.sorted().joined(separator:",")
    }
    static func cli(arguments:[String])->Int32? {
        guard arguments.contains(flag) else {return nil}
        PrepareProcessLifetime.watchOwner(arguments:arguments)
        let sink=CameraHelperSink(out:FileHandle.standardOutput)
        sink.send(CameraHelperIPC.Event(ev:"hello",version:CameraHelperIPC.protocolVersion,pid:getpid()))
        let input=FileHandle.standardInput
        // Set hand-gestures-log: per worker process; the hand model is loaded once the first inference succeeded.
        var handWarm=false,handReported=false,handLogT=0.0
        // Block dia-20261207-1820 B7 (ii): HandInputChoice decides the hand buffer; handZeroRun spaces the second-buffer probe.
        var handChoice=HandInputChoice.State(),handBuffer:HandInputChoice.Buffer = .full,handZeroRun=0
        while true {
            do {
                let packet=try JSONDecoder().decode(CameraVisionPacket.self,from:CameraVisionWire.line(input))
                let w=packet.frame.pixelWidth,h=packet.frame.pixelHeight
                guard w>0,w<=8192,h>0,h<=8192,packet.stride>=w*4,packet.bytes==packet.stride*h,packet.bytes<=32*1024*1024,["head","blink","ambient","hand"].contains(packet.kind) else {return 4}
                let data=try CameraVisionWire.read(input,count:packet.bytes)
                var buffer:CVPixelBuffer?
                guard CVPixelBufferCreate(kCFAllocatorDefault,w,h,kCVPixelFormatType_32BGRA,nil,&buffer)==kCVReturnSuccess,let pixels=buffer else {return 4}
                CVPixelBufferLockBaseAddress(pixels,[])
                let stride=CVPixelBufferGetBytesPerRow(pixels)
                guard let base=CVPixelBufferGetBaseAddress(pixels) else {return 4}
                data.withUnsafeBytes {raw in
                    for y in 0..<h {memcpy(base.advanced(by:y*stride),raw.baseAddress!.advanced(by:y*packet.stride),w*4)}
                }
                CVPixelBufferUnlockBaseAddress(pixels,[])
                let visionPixels=CameraHelperEngine.visionCopy(pixels)   // dia-1830b C5: Vision sees a 640 longest-side copy
                var frame=packet.frame;frame.delivery=packet.kind
                frame.visionToken=0
                // Landmark observations can omit pitch. Measure the same frame's
                // rectangle pose separately; never fill missing landmark angles.
                if packet.kind=="blink" {
                    let pose=VNDetectFaceRectanglesRequest();try cpu(pose)
                    let poseDeadline=CameraVisionDeadline(pose)
                    do {try VNImageRequestHandler(cvPixelBuffer:visionPixels,orientation:.up,options:[:]).perform([pose])} catch {frame.visionFailed=true}
                    guard poseDeadline.finish() else {return 5}
                    if let face=pose.results?.first {frame.rect=CameraHelperEngine.faceRect(face,count:pose.results?.count ?? 0)}
                }
                // Hand pose (set hand-gestures): its own request and result shape, same CPU pin, watchdog and receipts.
                if packet.kind=="hand" {
                    guard #available(macOS 11.0,*) else {
                        frame.processed=true;frame.visionFailed=true
                        sink.send(CameraHelperIPC.Event(ev:"log",channel:"media",message:"VISION-WORKER hand unavailable reason=macos-below-11"))
                        sink.send(CameraHelperIPC.Event(ev:"frame",frame:frame));continue
                    }
                    // Set hand-gestures-log (owner 2026-12-04 17:39: "izin veriyorum. nasıl iyi çalışacaksa"): the hand pose is the
                    // one Vision request NOT pinned to the CPU; Vision picks the device per stage (Neural Engine / GPU where
                    // offered). The first inference of a worker process gets 20 s: it loads the model (measured 8.3 s on the
                    // owner's Mac, 2026-12-04 18:30; set hand-gestures-ready). Lines go to the "direct" channel
                    // (gor_direct.log, always written): the start once per process, the first inference, every failure.
                    // Set camera-wire-multi: while a wireframe layer is on (packet.multi) the worker collects every hand,
                    // capped; the gesture path alone keeps the single hand and its lower cost.
                    let hand=VNDetectHumanHandPoseRequest();hand.maximumHandCount=packet.multi == true ? WireMulti.maxHands : 1
                    if !handReported {
                        handReported=true
                        sink.send(CameraHelperIPC.Event(ev:"log",channel:"direct",message:"[HAND] worker start pid=\(getpid()) revision=\(hand.revision) devices=\(handDevices(hand)) pinned=none"))
                    }
                    let started=CACurrentMediaTime(),watchdog=CameraVisionDeadline(hand,seconds:handWarm ? 1 : 60)
                    var handError="none"
                    // Block dia-20261207-1545 D1 (ii), wired to HandInputChoice by block dia-20261207-1820 B7 (ii): the hand request starts on the
                    // full-size camera buffer. GOR_HAND_FULL=0 stays the switch (copy buffer only). While the buffer in use sees no hand, every 4th
                    // frame also runs the other buffer, and HandInputChoice picks the buffer for the next frames (a hand seen by only one buffer
                    // is used at once). Vision returned 0 hands on every frame of two owner sessions; this probe is the way to learn which buffer sees one.
                    let handChooser=HandInputChoice(fullSizeSwitch: ProcessInfo.processInfo.environment["GOR_HAND_FULL"] != "0")
                    if !handChooser.fullSizeSwitch {handBuffer = .copy}
                    let handPixels = handBuffer == .full ? pixels : visionPixels
                    var handResults:[VNHumanHandPoseObservation]?=nil
                    do {try VNImageRequestHandler(cvPixelBuffer:handPixels,orientation:.up,options:[:]).perform([hand])} catch {frame.visionFailed=true;handError=String(String(describing:error).prefix(200))}
                    handResults=hand.results
                    if !frame.visionFailed {
                        let usedCount=handResults?.count ?? 0
                        handZeroRun = usedCount == 0 ? handZeroRun+1 : 0
                        var altCount:Int?=nil
                        var altResults:[VNHumanHandPoseObservation]?=nil
                        if handChooser.fullSizeSwitch && usedCount == 0 && handZeroRun % 4 == 1 {
                            let alt=VNDetectHumanHandPoseRequest();alt.maximumHandCount=hand.maximumHandCount
                            let altPixels = handBuffer == .full ? visionPixels : pixels
                            if (try? VNImageRequestHandler(cvPixelBuffer:altPixels,orientation:.up,options:[:]).perform([alt])) != nil {
                                altResults=alt.results;altCount=alt.results?.count ?? 0
                            }
                        }
                        func result(_ px:CVPixelBuffer,_ n:Int)->HandInputChoice.BufferResult {HandInputChoice.BufferResult(count:n,width:Double(CVPixelBufferGetWidth(px)),height:Double(CVPixelBufferGetHeight(px)))}
                        let usedResult=result(handPixels,usedCount)
                        let altPx = handBuffer == .full ? visionPixels : pixels
                        let altResult=altCount.map{result(altPx,$0)}
                        let obs=HandInputChoice.Observation(worker:"hand",copy: handBuffer == .copy ? usedResult : altResult,full: handBuffer == .full ? usedResult : altResult,orientation:"up",mirrored:false)
                        let (decision,next)=handChooser.decide(obs,state:handChoice)
                        handChoice=next
                        for line in decision.logs {sink.send(CameraHelperIPC.Event(ev:"log",channel:"direct",message:line))}
                        for line in decision.refused {sink.send(CameraHelperIPC.Event(ev:"log",channel:"direct",message:"[hand] \(line)"))}
                        if decision.buffer != handBuffer {
                            if let r=altResults,usedCount == 0 {handResults=r}   // the other buffer saw the hand: use it this frame too
                            handBuffer=decision.buffer
                        }
                    }
                    let accepted=watchdog.finish()
                    frame.visionMS=(CACurrentMediaTime()-started)*1000;frame.processed=accepted
                    if !accepted {frame.visionFailed=true}
                    if accepted,let observation=handResults?.first {
                        frame.hand=CameraHelperEngine.handPose(observation,count:handResults?.count ?? 0)
                        // Set camera-wire-multi: the other hands ride the optional extras; the primary hand keeps frame.hand.
                        if packet.multi == true,let results=handResults,results.count>1 {
                            frame.extraHands=results.dropFirst().prefix(WireMulti.maxHands-1).map { CameraHelperEngine.handPose($0,count:results.count) }
                        }
                    }
                    if !handWarm || frame.visionFailed {
                        sink.send(CameraHelperIPC.Event(ev:"log",channel:"direct",message:"[HAND] worker \(handWarm ? "inference" : "first-inference") pid=\(getpid()) elapsed_ms=\(Int(frame.visionMS)) accepted=\(accepted) failed=\(frame.visionFailed) hands=\(handResults?.count ?? 0) error=\(handError)"))
                    }
                    if accepted && !frame.visionFailed {handWarm=true}
                    // D1 (a): at most one line per second, so hands=0 from Vision is told apart from frames dropped later by age or busy.
                    let nowT=CACurrentMediaTime()
                    if nowT-handLogT>=1 {
                        handLogT=nowT
                        sink.send(CameraHelperIPC.Event(ev:"log",channel:"direct",message:"[hand] n=\(handResults?.count ?? 0) vision_ms=\(Int(frame.visionMS)) accepted=\(accepted) failed=\(frame.visionFailed) buffer=\(handBuffer == .full ? "full" : "copy640")"))
                    }
                    sink.send(CameraHelperIPC.Event(ev:"frame",frame:frame))
                    continue
                }
                let request:VNImageBasedRequest=packet.kind=="ambient" ? VNDetectFaceRectanglesRequest() : (packet.kind=="head" ? VNDetectFaceRectanglesRequest():VNDetectFaceLandmarksRequest())
                try cpu(request)
                sink.send(CameraHelperIPC.Event(ev:"log",channel:"media",message:"VISION-WORKER start kind=\(packet.kind) pid=\(getpid()) capture_session=false revision=\(request.revision) configured=cpu-all-stages executed_device=not-exposed"))
                let started=CACurrentMediaTime(),watchdog=CameraVisionDeadline(request)
                do {try VNImageRequestHandler(cvPixelBuffer:visionPixels,orientation:.up,options:[:]).perform([request])} catch {frame.visionFailed=true}
                let accepted=watchdog.finish()
                frame.visionMS=(CACurrentMediaTime()-started)*1000;frame.processed=accepted
                if !accepted {frame.visionFailed=true}
                if accepted,let r=request as? VNDetectFaceRectanglesRequest,let face=r.results?.first {
                    frame.rect=CameraHelperEngine.faceRect(face,count:r.results?.count ?? 0)
                    frame.lumaRectFace=HeadTracker.averageLumaTwoRegion(of:pixels,faceBox:face.boundingBox).map{CameraHelperIPC.Luma2(face:$0.faceLuma,room:$0.roomLuma,combined:$0.combined)}
                    // Set camera-wire-multi: the other faces ride the optional extras; the primary face keeps frame.rect.
                    if packet.multi == true,let results=r.results,results.count>1 {
                        frame.extraRects=results.dropFirst().prefix(WireMulti.maxFaces-1).map { CameraHelperEngine.faceRect($0,count:results.count) }
                    }
                }
                if accepted,let r=request as? VNDetectFaceLandmarksRequest,let face=r.results?.first {
                    frame.landmarks=CameraHelperEngine.faceLandmarks(face,count:r.results?.count ?? 0)
                    frame.lumaLandmarkFace=HeadTracker.averageLumaTwoRegion(of:pixels,faceBox:face.boundingBox).map{CameraHelperIPC.Luma2(face:$0.faceLuma,room:$0.roomLuma,combined:$0.combined)}
                    frame.quality=CameraHelperEngine.measureQuality(pixels,frame:frame)
                    // Set camera-wire-multi: the other faces ride the optional extras; the primary face keeps frame.landmarks.
                    if packet.multi == true,let results=r.results,results.count>1 {
                        frame.extraLandmarks=results.dropFirst().prefix(WireMulti.maxFaces-1).map { CameraHelperEngine.faceLandmarks($0,count:results.count) }
                    }
                }
                sink.send(CameraHelperIPC.Event(ev:"log",channel:"media",message:"VISION-WORKER end kind=\(packet.kind) pid=\(getpid()) elapsed_ms=\(frame.visionMS) accepted=\(accepted) failed=\(frame.visionFailed)"))
                sink.send(CameraHelperIPC.Event(ev:"frame",frame:frame))
            } catch {return 0}
        }
    }
}

/// The capture engine that used to live inside HeadTracker, now owning
/// the camera in the child. Behavior is the in-process code's: same
/// session configuration, same throttle, same AE/AWB settle gate, same
/// single-slot Vision admission, same requests and revisions. Where the
/// old code wrote Diag lines directly it now emits log events; where it
/// ran downstream math it now emits typed frame events.
// Set camera-live (Camera/CameraLive.swift): the camera view's frames as raw BGRA rows without padding, over one loopback TCP
// connection to the mpv that plays them. mpv listens on tcp://127.0.0.1:<port>?listen=1 (the parent picks the port) and
// accepts exactly one connection, so no file scanner can open the stream and take bytes from it. One frame in flight: a
// frame that arrives while the previous one is still being written, or before the player is connected, is dropped, so
// capture never waits on the player; only whole frames are written, so the stream stays aligned. Camera bytes still never
// cross the helper's JSON pipe to the parent.
final class CameraVideoWriter {
    private let sink: CameraHelperSink
    private let queue = DispatchQueue(label: "gor.camera-helper.video", qos: .userInitiated)
    private let lock = NSLock()
    private var wanted: String = ""          // "127.0.0.1:<port>" from the parent's configure; "" = no camera view
    private var busy: Bool = false
    private var dropped: Int = 0
    private var liveConnection: Int32 = -1   // the open connection, for setPath's shutdown from sessionQueue
    // queue only
    private var connection: Int32 = -1
    private var announced: String = ""
    private var gaveUp: String = ""
    private var width: Int = 0
    private var height: Int = 0
    private var written: Int = 0
    private var statFrames: Int = 0
    private var statSince: CFTimeInterval = 0
    private var statCPU: Double = 0          // set shot-3d: the helper's CPU seconds at statSince
    /// Set shot-3d (owner 2026-12-06 02:02: CPU at 95 degrees in 3D with photons; "always take performance into account"): the
    /// helper process's own CPU seconds (user + system), so the 5 s line shows what the camera itself costs.
    private static func processCPU() -> Double {
        var usage = rusage()
        guard getrusage(RUSAGE_SELF, &usage) == 0 else { return 0 }
        let user: Double = Double(usage.ru_utime.tv_sec) + Double(usage.ru_utime.tv_usec) / 1_000_000
        let system: Double = Double(usage.ru_stime.tv_sec) + Double(usage.ru_stime.tv_usec) / 1_000_000
        return user + system
    }
    private var rows: [UInt8] = []

    init(sink: CameraHelperSink) {
        self.sink = sink
    }

    private func log(_ message: String) { sink.send(CameraHelperIPC.Event(ev: "log", channel: "direct", message: message)) }

    /// sessionQueue: the parent's configure (endpoint) or stop (""). A write blocked on a paused player is released by
    /// shutting the connection down.
    func setPath(_ endpoint: String) {
        lock.lock()
        let old: String = wanted
        wanted = endpoint
        let live: Int32 = liveConnection
        lock.unlock()
        guard old != endpoint else { return }
        if live >= 0 { _ = Darwin.shutdown(live, SHUT_RDWR) }
        queue.async {
            self.closeStream(reason: endpoint.isEmpty ? "camera view off" : "new stream endpoint")
            self.announced = ""
            self.gaveUp = ""
        }
    }

    /// frameQueue: one captured frame for the camera view.
    func push(_ pixels: CVPixelBuffer) {
        lock.lock()
        let endpoint: String = wanted
        guard !endpoint.isEmpty else { lock.unlock(); return }
        if busy { dropped += 1; lock.unlock(); return }
        busy = true
        lock.unlock()
        queue.async {
            self.writeFrame(pixels, endpoint: endpoint)
            self.lock.lock(); self.busy = false; self.lock.unlock()
        }
    }

    private func writeFrame(_ pixels: CVPixelBuffer, endpoint: String) {
        let w: Int = CVPixelBufferGetWidth(pixels)
        let h: Int = CVPixelBufferGetHeight(pixels)
        if announced != endpoint {
            closeStream(reason: "new picture announcement")
            announced = endpoint; gaveUp = ""; width = w; height = h
            log("[camera] helper: picture \(w)x\(h) BGRA for the camera view on \(endpoint)")
            sink.send(CameraHelperIPC.Event(ev: "video", message: endpoint, width: w, height: h, sizes: CameraHelperEngine.deviceSizes))
            return   // the player opens the stream now; the next frames connect to it
        }
        if w != width || h != height {
            log("[camera] helper: picture size changed \(width)x\(height) -> \(w)x\(h); announcing it again")
            closeStream(reason: "size change")
            announced = ""
            return
        }
        if gaveUp == endpoint { return }
        if connection < 0 && !connectPlayer(endpoint) { return }
        CVPixelBufferLockBaseAddress(pixels, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixels, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(pixels) else { return }
        let stride: Int = CVPixelBufferGetBytesPerRow(pixels)
        let row: Int = w * 4
        let total: Int = row * h
        let ok: Bool
        if stride == row {
            ok = writeAll(UnsafeRawPointer(base), total)
        } else {
            if rows.count != total { rows = [UInt8](repeating: 0, count: total) }
            rows.withUnsafeMutableBytes { (target: UnsafeMutableRawBufferPointer) in
                guard let start = target.baseAddress else { return }
                for y in 0..<h { memcpy(start + y * row, base + y * stride, row) }
            }
            ok = rows.withUnsafeBytes { (source: UnsafeRawBufferPointer) -> Bool in
                guard let start = source.baseAddress else { return false }
                return self.writeAll(start, total)
            }
        }
        guard ok else {
            let code: Int32 = errno
            log("[camera] helper: the player closed the stream (errno \(code))")
            closeStream(reason: "player closed")
            gaveUp = endpoint
            return
        }
        written += 1; statFrames += 1
        let now: CFTimeInterval = CACurrentMediaTime()
        if now - statSince >= 5 {
            lock.lock(); let drops: Int = dropped; dropped = 0; lock.unlock()
            let fps: Double = Double(statFrames) / (now - statSince)
            let cpuNow: Double = Self.processCPU()
            let cpuPct: Double = statCPU > 0 ? (cpuNow - statCPU) / max(0.001, now - statSince) * 100 : 0
            log("[camera] helper: \(String(format: "%.1f", fps)) fps to the player, \(drops) dropped in \(Int(now - statSince)) s, \(written) frames, helper cpu \(Int(cpuPct.rounded()))% of one core")
            statFrames = 0; statSince = now; statCPU = cpuNow
        }
    }

    /// mpv listens once the parent has loaded the stream; connect within 15 s or give up for this endpoint.
    private func connectPlayer(_ endpoint: String) -> Bool {
        guard let colon = endpoint.lastIndex(of: ":"), let port = UInt16(endpoint[endpoint.index(after: colon)...]) else {
            log("[camera] helper: bad stream endpoint \(endpoint)")
            gaveUp = endpoint
            return false
        }
        let started: CFTimeInterval = CACurrentMediaTime()
        var attempts: Int = 0
        while CACurrentMediaTime() - started < 15 {
            lock.lock(); let still: Bool = wanted == endpoint; lock.unlock()
            guard still else { return false }
            attempts += 1
            let fd: Int32 = Darwin.socket(AF_INET, SOCK_STREAM, 0)
            if fd >= 0 {
                var address = sockaddr_in()
                address.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
                address.sin_family = sa_family_t(AF_INET)
                address.sin_port = port.bigEndian
                address.sin_addr.s_addr = inet_addr("127.0.0.1")
                let length: socklen_t = socklen_t(MemoryLayout<sockaddr_in>.size)
                let result: Int32 = withUnsafePointer(to: &address) { (pointer: UnsafePointer<sockaddr_in>) -> Int32 in
                    pointer.withMemoryRebound(to: sockaddr.self, capacity: 1) { Darwin.connect(fd, $0, length) }
                }
                if result == 0 {
                    var one: Int32 = 1
                    _ = setsockopt(fd, SOL_SOCKET, SO_NOSIGPIPE, &one, socklen_t(MemoryLayout<Int32>.size))
                    connection = fd
                    lock.lock(); liveConnection = fd; lock.unlock()
                    written = 0; statFrames = 0; statSince = CACurrentMediaTime(); statCPU = Self.processCPU()
                    log("[camera] helper: connected to the player on port \(port) after \(attempts) attempt(s)")
                    return true
                }
                Darwin.close(fd)
            }
            Thread.sleep(forTimeInterval: 0.1)
        }
        log("[camera] helper: the player did not take the stream on port \(port) within 15 s")
        gaveUp = endpoint
        return false
    }

    private func writeAll(_ start: UnsafeRawPointer, _ count: Int) -> Bool {
        var done: Int = 0
        while done < count {
            let n: Int = Darwin.write(connection, start + done, count - done)
            if n > 0 { done += n; continue }
            if n < 0 && errno == EINTR { continue }
            return false
        }
        return true
    }

    private func closeStream(reason: String) {
        guard connection >= 0 else { return }
        lock.lock(); liveConnection = -1; lock.unlock()
        Darwin.close(connection)
        connection = -1
        log("[camera] helper: stream closed (\(reason)) after \(written) frames")
    }
}

// Set camera-record (owner 2026-12-05 23:47: "record"; the microphone "the same way"): the camera's frames, and the microphone
// while it is on, written to a QuickTime movie in the helper with the hardware H.264 encoder (AVAssetWriter, VideoToolbox).
// The same sample buffers the view uses, so recording costs one hardware encode and no copy. The movie is the camera's own
// picture; mirroring is a track transform (players show it mirrored, the pixels stay as captured). One queue; a frame the
// encoder is not ready for is dropped and counted. Every step prints a "[camera] helper: record" line.
final class CameraRecorder {
    private let sink: CameraHelperSink
    private let queue = DispatchQueue(label: "gor.camera-helper.record", qos: .userInitiated)
    private let lock = NSLock()
    private var wanted: String = ""
    private var wantAudio: Bool = false
    private var wantMirror: Bool = false
    // queue only
    private var writer: AVAssetWriter?
    private var videoInput: AVAssetWriterInput?
        private var adaptor: AVAssetWriterInputPixelBufferAdaptor? // frames arrive as pixel buffers (gor effects)
    private var audioInput: AVAssetWriterInput?
    private var path: String = ""
    private var failedPath: String = ""
    private var sessionStarted: Bool = false
    private var videoFrames: Int = 0
    private var audioBuffers: Int = 0
    private var droppedVideo: Int = 0
    private var droppedAudio: Int = 0
    private var startedAt: CFTimeInterval = 0

    init(sink: CameraHelperSink) {
        self.sink = sink
    }

    private func log(_ message: String) { sink.send(CameraHelperIPC.Event(ev: "log", channel: "direct", message: message)) }

    var isRecording: Bool {
        lock.lock(); defer { lock.unlock() }
        return !wanted.isEmpty
    }

    /// sessionQueue: the parent's configure (path) or stop (""); a changed path ends the movie that is open.
    func setPath(_ newPath: String, audio: Bool, mirror: Bool) {
        lock.lock()
        let old: String = wanted
        wanted = newPath
        wantAudio = audio
        wantMirror = mirror
        lock.unlock()
        guard old != newPath else { return }
        queue.async { self.finish(reason: newPath.isEmpty ? "record off" : "new recording") }
    }

    /// Helper shutdown: the open movie is finished before the process exits (bounded).
    func finishBlocking(timeout: TimeInterval) {
        lock.lock(); wanted = ""; lock.unlock()
        let done = DispatchSemaphore(value: 0)
        queue.async { self.finish(reason: "helper shutdown") { done.signal() } }
        _ = done.wait(timeout: .now() + timeout)
    }

    func pushVideo(_ pixels: CVPixelBuffer, at time: CMTime) {
        lock.lock()
        let target: String = wanted
        let audio: Bool = wantAudio
        let mirror: Bool = wantMirror
        lock.unlock()
        guard !target.isEmpty else { return }
        queue.async { self.appendVideo(pixels, at: time, target: target, audio: audio, mirror: mirror) }
    }

    func pushAudio(_ sample: CMSampleBuffer) {
        guard isRecording else { return }
        queue.async { self.appendAudio(sample) }
    }

    private func appendVideo(_ pixels: CVPixelBuffer, at time: CMTime, target: String, audio: Bool, mirror: Bool) {
        if writer == nil {
            guard failedPath != target else { return }
            guard open(target, pixels, audio: audio, mirror: mirror) else { failedPath = target; return }
        }
        guard path == target, let writer, let videoInput, let adaptor, writer.status == .writing else { return }
        if !sessionStarted {
            writer.startSession(atSourceTime: time)
            sessionStarted = true
            startedAt = CACurrentMediaTime()
            log("[camera] helper: record started (first frame)")
        }
        guard videoInput.isReadyForMoreMediaData else { droppedVideo += 1; return }
        if adaptor.append(pixels, withPresentationTime: time) {
            videoFrames += 1
        } else {
            let reason: String = writer.error.map { "\(($0 as NSError).domain) \(($0 as NSError).code)" } ?? "unknown"
            log("[camera] helper: record append failed (\(reason)); the movie is closed")
            finish(reason: "append failed")
            failedPath = target
        }
    }

    private func appendAudio(_ sample: CMSampleBuffer) {
        guard sessionStarted, let writer, writer.status == .writing, let audioInput else { return }
        guard audioInput.isReadyForMoreMediaData else { droppedAudio += 1; return }
        if audioInput.append(sample) { audioBuffers += 1 }
    }

    private func open(_ target: String, _ pixels: CVPixelBuffer, audio: Bool, mirror: Bool) -> Bool {
        let width: Int = CVPixelBufferGetWidth(pixels)
        let height: Int = CVPixelBufferGetHeight(pixels)
        let made: AVAssetWriter
        do {
            made = try AVAssetWriter(outputURL: URL(fileURLWithPath: target), fileType: .mov)
        } catch {
            log("[camera] helper: record could not create \(target): \((error as NSError).domain) \((error as NSError).code)")
            return false
        }
        let compression: [String: Any] = [
            AVVideoAverageBitRateKey: width * height * 6,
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
        if mirror { video.transform = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: CGFloat(width), ty: 0) }
        guard made.canAdd(video) else { log("[camera] helper: record has no H.264 input for \(width)x\(height)"); return false }
        made.add(video)
        let pixelInput: AVAssetWriterInputPixelBufferAdaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: video, sourcePixelBufferAttributes: nil)
        var sound: AVAssetWriterInput? = nil
        if audio {
            let audioSettings: [String: Any] = [
                AVFormatIDKey: kAudioFormatMPEG4AAC,
                AVSampleRateKey: 48_000,
                AVNumberOfChannelsKey: 1,
                AVEncoderBitRateKey: 128_000,
            ]
            let input: AVAssetWriterInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
            input.expectsMediaDataInRealTime = true
            if made.canAdd(input) { made.add(input); sound = input } else { log("[camera] helper: record has no AAC input; the movie is silent") }
        }
        guard made.startWriting() else {
            let reason: String = made.error.map { "\(($0 as NSError).domain) \(($0 as NSError).code)" } ?? "unknown"
            log("[camera] helper: record could not start writing (\(reason))")
            return false
        }
        writer = made
        videoInput = video
        adaptor = pixelInput
        audioInput = sound
        path = target
        sessionStarted = false
        videoFrames = 0; audioBuffers = 0; droppedVideo = 0; droppedAudio = 0
        log("[camera] helper: record open \(target) \(width)x\(height) h264 microphone=\(sound != nil) mirrored=\(mirror)")
        return true
    }

    private func finish(reason: String, done: (() -> Void)? = nil) {
        failedPath = ""
        guard let open = writer else { done?(); return }
        let video: AVAssetWriterInput? = videoInput
        let sound: AVAssetWriterInput? = audioInput
        let target: String = path
        let frames: Int = videoFrames
        let buffers: Int = audioBuffers
        let drops: String = "\(droppedVideo) video / \(droppedAudio) audio dropped"
        let seconds: Int = sessionStarted ? Int(CACurrentMediaTime() - startedAt) : 0
        let started: Bool = sessionStarted
        writer = nil; videoInput = nil; audioInput = nil; adaptor = nil; path = ""; sessionStarted = false
        guard started, open.status == .writing else {
            open.cancelWriting()
            log("[camera] helper: record \(target) ended (\(reason)) before any frame; nothing saved")
            done?()
            return
        }
        video?.markAsFinished()
        sound?.markAsFinished()
        let sink: CameraHelperSink = self.sink
        open.finishWriting {
            let saved: Bool = open.status == .completed
            let detail: String = saved ? "saved" : "failed (\(open.error.map { "\(($0 as NSError).domain) \(($0 as NSError).code)" } ?? "unknown"))"
            sink.send(CameraHelperIPC.Event(ev: "log", channel: "direct", message: "[camera] helper: record \(detail) \(target): \(seconds) s, \(frames) frames, \(buffers) audio buffers, \(drops) (\(reason))"))
            done?()
        }
    }
}

final class CameraHelperEngine: NSObject, AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureAudioDataOutputSampleBufferDelegate {
    private let sink: CameraHelperSink
    private let videoWriter: CameraVideoWriter   // set camera-live
    private let pipWriter: CameraPipWriter // set camera-pip
    private let gorEffects: CameraGorEffects // gor effects (Camera/GorEffects.swift)
    private var gorEffectsWasOn: Bool = false
    // Set camera-record: the recorder, the microphone (only while recording) and the capture choice the session was built with.
    private let recorder: CameraRecorder
    private let audioOutput = AVCaptureAudioDataOutput()
    private let audioQueue = DispatchQueue(label: "gor.camera-helper.audio", qos: .userInitiated)
    private var micInput: AVCaptureDeviceInput?
    private var configuredKey: String = ""
    private let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "gor.camera-helper.session", qos: .userInitiated)
    private let frameQueue = DispatchQueue(label: "gor.camera-helper.frame", qos: .utility)
    private let visionQueue = DispatchQueue(label: "gor.camera-helper.vision", qos: .userInitiated)
    private let ambientVisionQueue = DispatchQueue(label: "gor.camera-helper.ambient", qos: .utility)
    private let blinkVisionQueue = DispatchQueue(label: "gor.camera-helper.blink-worker", qos: .userInitiated)
    private let headWorker=CameraVisionWorkerClient(kind:"head")
    private let blinkWorker=CameraVisionWorkerClient(kind:"blink")
    private let ambientWorker=CameraVisionWorkerClient(kind:"ambient")
    private var blinkVisionInFlight=false
    // 196v heat: counts frames admitted past the frameInterval floor so the blink
    // slot can drop to a 1-in-5 sub-cadence under thermal pressure (see below).
    private var blinkAdmissionCounter: UInt64=0
    // Hand slot (set hand-gestures): its own worker, queue and in-flight flag like the blink slot, so a slow hand pose
    // never holds the head or landmark slot. frameQueue owns the flag and the admission time.
    private let handVisionQueue = DispatchQueue(label: "gor.camera-helper.hand-worker", qos: .userInitiated)
    // coldTimeout 20 s (set hand-gestures-ready): the first inference loads the hand model, 8.3 s measured 2026-12-04 18:30;
    // the 5 s of set hand-gestures-log killed the worker twice mid-load and retired the detector for the session.
    // 60 s (set hand-gestures-more): the second measured model load took 16706 ms (2026-12-04 18:42), too near 20 s.
    private let handWorker=CameraVisionWorkerClient(kind:"hand",coldTimeout:60)
    private var handVisionInFlight=false
    private var lastHandAdmit: CFTimeInterval=0
    private static let handInterval: CFTimeInterval = 1.0/15.0          // a pinch or a palm hold reads well at 15 Hz
    private static let handThermalInterval: CFTimeInterval = 0.2        // 196v heat policy for optional passes: 5 Hz
    /// dia-20261206-1830b C5: hand request 5 Hz while no hand was seen for 1 s, 15 Hz while one is; face/pose slot 15 Hz. The blink slot keeps
    /// the frame rate (the double-blink seek is cadence sensitive, 197i; in2-6 fixtures pending).
    private var lastHandSeen: CFTimeInterval=0
    private var lastFaceAdmit: CFTimeInterval=0
    private static let faceInterval: CFTimeInterval = 1.0/15.0
    private var statFaceAdmits=0, statHandAdmits=0
    private var statVisionSince: CFTimeInterval=0
    private func noteVisionHz(_ now: CFTimeInterval) {
        if statVisionSince==0 {statVisionSince=now;return}
        let span=now-statVisionSince
        guard span>=5 else {return}
        mediaLog(String(format:"[wire] vision hz face=%.1f hand=%.1f (640 longest-side copy)",Double(statFaceAdmits)/span,Double(statHandAdmits)/span))
        statFaceAdmits=0;statHandAdmits=0;statVisionSince=now
    }
    // Legacy in-helper head path below remains for characterization while the
    // capture-free worker replaces it. process() routes all nonambient frames
    // to independent workers before reaching it. C5 ambient now returns through its own worker too.
    // Head-path requests are built fresh per frame (arch-196b C2): a
    // request the watchdog cancelled is never reused. The ambient-only
    // request stays shared, exactly as the in-process code kept it.
    private func makeFaceRequest() -> VNDetectFaceRectanglesRequest {
        let r = VNDetectFaceRectanglesRequest()
        // Match the standalone CPU probe that returns on the owner's Mac.
        // The old explicit revision3 was not the revision policy tested by E1.
        return r
    }
    private func makeBlinkRequest() -> VNDetectFaceLandmarksRequest {
        let r = VNDetectFaceLandmarksRequest()
        return r
    }
    private let ambientFaceRequest: VNDetectFaceRectanglesRequest = {
        let r = VNDetectFaceRectanglesRequest()
        r.revision = VNDetectFaceRectanglesRequestRevision3
        return r
    }()

    // MARK: - bounded CPU Vision watchdog (arch-196b C2, ported from HeadTracker)
    private let visionEpochLock = NSLock()
    private var visionEpoch: UInt64 = 0
    private var activeVisionEpoch: UInt64?
    private func visionEpochIsCurrent(_ epoch: UInt64) -> Bool {
        visionEpochLock.lock(); defer { visionEpochLock.unlock() }; return visionEpoch == epoch
    }
    /// Cancel once on expiry, reject the expired result, then sample the helper.
    /// Retire only if the same perform is still stuck after sampling.
    private func beginVisionWatchdog(_ requests: [VNRequest]) -> UInt64 {
        visionEpochLock.lock(); visionEpoch &+= 1; let epoch = visionEpoch; activeVisionEpoch = epoch; visionEpochLock.unlock()
        let started = CACurrentMediaTime()
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now()+1) { [weak self] in
            guard let self else { return }; self.visionEpochLock.lock()
            let expired = self.activeVisionEpoch == epoch && self.visionEpoch == epoch
            if expired { self.visionEpoch &+= 1 }
            self.visionEpochLock.unlock(); guard expired else { return }
            for request in requests { request.cancel() }
            self.sink.send(CameraHelperIPC.Event(ev: "vision-cancelled", token: epoch))
            self.mediaLog("HEAD-CAPTURE vision busy watchdog elapsed_s=\(CACurrentMediaTime()-started) cancel_once=true recovery=sample-then-bounded-process-exit")
            self.sampleHungVision(epoch: epoch)
        }
        return epoch }
    /// The active helper samples ITSELF before retiring the stuck process.
    /// Parent already limits unexpected-exit relaunch to one per consumer generation.
    private func sampleHungVision(epoch: UInt64) {
        let generation = snapshot().generation
        DispatchQueue.global(qos: .utility).async {
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent("gor-camera-sample-" + UUID().uuidString, isDirectory: true)
            let output = folder.appendingPathComponent("sample.txt")
            var receipt = "CAMERA-HELPER sample pid=\(getpid()) generation=\(generation) epoch=\(epoch)"
            var data = Data()
            do {
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
                defer { try? FileManager.default.removeItem(at: folder) }
                let sampler = Process()
                sampler.executableURL = URL(fileURLWithPath: "/usr/bin/sample")
                sampler.arguments = [String(getpid()), "2", "-file", output.path]
                sampler.standardOutput = FileHandle.nullDevice; sampler.standardError = FileHandle.nullDevice
                try sampler.run()
                DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now()+4) {
                    if sampler.isRunning { kill(sampler.processIdentifier, SIGKILL) }
                }
                sampler.waitUntilExit()
                if sampler.terminationStatus == 0 {
                    let file = try FileHandle(forReadingFrom: output); defer { try? file.close() }
                    data = try file.read(upToCount: 1024*1024) ?? Data()
                    receipt += " result=sampled bytes=\(data.count)"
                } else { receipt += " result=sample-failed status=\(sampler.terminationStatus)" }
            } catch { receipt += " result=sample-unavailable" }
            self.mediaLog(receipt)
            let record = Data((receipt+"\n").utf8)+data+Data("\n".utf8)
            _ = BoundedDiskWriter.append(record, to: URL(fileURLWithPath: StagedRunPaths.tmp("/tmp/gor_camera_helper_sample.txt")), cap: 16*1024*1024)
            // End/stop may have won during sampling. Never retire a healthy/new epoch.
            self.visionEpochLock.lock()
            let stillHung = self.activeVisionEpoch == epoch
            self.visionEpochLock.unlock()
            let current = self.snapshot()
            if stillHung && generation > 0 && current.generation == generation && !current.ambientOnly && (current.headPose || current.blink) {
                exit(75)
            }
        }
    }
    private func endVisionWatchdog(_ epoch: UInt64) {
        visionEpochLock.lock(); if activeVisionEpoch == epoch { activeVisionEpoch = nil }; visionEpochLock.unlock() }
    /// CPU-only compute selection: every stage must offer a CPU device,
    /// otherwise the frame is skipped rather than falling back to the
    /// ANE (the in-process guard, unchanged).
    private func selectVisionCPU(_ request: VNRequest) -> Bool {
        if #available(macOS 14.0, *) {
            do {
                let stages = try request.supportedComputeStageDevices; guard !stages.isEmpty else { return false }
                for (stage, devices) in stages {
                    guard let cpu = devices.first(where: { if case .cpu = $0 { return true }; return false }) else {
                        mediaLog("VISION-CPU unsupported type=\(type(of:request)) stage=\(stage); no ANE fallback"); return false }
                    request.setComputeDevice(cpu, for: stage)
                }
            } catch { mediaLog("VISION-CPU supported-query-error=\((error as NSError).code)"); return false }
        } else { request.usesCPUOnly = true }
        return true }
    private var configured = false
    private var device: AVCaptureDevice?
    private var deliveredChoice = "auto"
    private var deliveredLogged = true
    /// The helper is one process with one engine: the writer reads this for the "video" event's sizes.
    static var deviceSizes: [String] = []
    private var visionInFlight = false
    private var ambientVisionInFlight = false
    private var busyReceiptAt: CFTimeInterval = 0
    private var lastFrameTime: CFTimeInterval = 0
    private var ambientConsecutiveSettledFrames = 0
    private var ambientHasSeenFirstSettledFrame = false
    private var ambientDiagLastIsSettled: Bool?
    private var ambientDiagRawFrameCount = 0
    private var ambientDiagLastRawLogTime: CFTimeInterval = 0
    private static let ambientSettleFramesRequired = 3
    private static let ambientOnlyMinFrameInterval: CFTimeInterval = 1.0 / 2.0
    private static let ambientPreSettleMinFrameInterval: CFTimeInterval = 1.0 / 10.0
    private var visionDiagID: UInt64 = 0

    /// Current consumer configuration, lock-protected like the old
    /// lifecycleSnapshot; written by sessionQueue (command handling),
    /// read by frameQueue (capture callbacks).
    private let configLock = NSLock()
    private var config = CameraHelperIPC.Command(cmd: "configure")

    // Set parent-heartbeat (owner 2026-12-19 15:22): this child releases the camera on its own when the parent stops
    // beating (30 s window). A parent whose main thread is blocked (the 01:58 HAL init) never beats, so the device is freed without
    // the parent's launch watchdog, the quit path or a successful launch: two independent protections, one failure point.
    static let silentParentSeconds: TimeInterval = 30
    private let beatLock = NSLock()
    private var lastBeat = Date()
    private var releasingForSilentParent = false
    func noteBeat() { beatLock.lock(); lastBeat = Date(); beatLock.unlock() }
    var silentFor: TimeInterval { beatLock.lock(); defer { beatLock.unlock() }; return Date().timeIntervalSince(lastBeat) }
    func releaseForSilentParent() {
        beatLock.lock()
        if releasingForSilentParent { beatLock.unlock(); return }   // one release, whatever the watchdog thread does next
        releasingForSilentParent = true
        let silent = Date().timeIntervalSince(lastBeat), last = lastBeat.timeIntervalSince1970
        beatLock.unlock()
        // One line, on both routes: stderr reaches gor_direct.log even while the parent's main thread is blocked, and the
        // diag event reaches the parent's own log. A silent exit here would be the same silent zero this card is about.
        let line = String(format: "[camera-helper] parent-heartbeat: silent %.1f s (last beat at epoch %.3f), releasing the camera, exit 76", silent, last)
        FileHandle.standardError.write(Data((line + "\n").utf8))
        sink.send(CameraHelperIPC.Event(ev: "log", channel: "diag", message: line))
        sessionQueue.async { [self] in
            configLock.lock(); let generation = config.generation; configLock.unlock()
            stopSessionLocked(generation: generation) { exit(76) }
        }
    }
    init(sink: CameraHelperSink) {
        self.sink = sink
        self.videoWriter = CameraVideoWriter(sink: sink)
        self.pipWriter = CameraPipWriter(sink: sink)
        self.gorEffects = CameraGorEffects(sink: sink)
        self.recorder = CameraRecorder(sink: sink)
    }

    // Set camera-record: the capture choice as one key; a session built with another key is rebuilt.
    private static func captureKey(_ command: CameraHelperIPC.Command) -> String { "\(command.device ?? "default")|\(command.quality ?? "auto")" }
    /// The sizes this device really delivers at >= 30 fps, largest first, no duplicates (owner 2026-12-06 17:06).
    static func realSizes(_ device: AVCaptureDevice) -> [(width: Int, height: Int)] {
        var seen = Set<Int>()
        var out: [(width: Int, height: Int)] = []
        for format in device.formats {
            guard format.videoSupportedFrameRateRanges.contains(where: { $0.maxFrameRate >= 29.9 }) else { continue }
            let d = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
            if seen.insert(Int(d.width) << 16 | Int(d.height)).inserted { out.append((Int(d.width), Int(d.height))) }
        }
        return out.sorted { $0.width * $0.height > $1.width * $1.height }
    }
    /// The saved choice against what the device has: "auto" = the largest; an old "480p/720p/1080p" maps to 640x480, 1280x720,
    /// 1920x1080; a choice the device lacks falls back to auto. note is the log line for a fallback.
    static func resolveQuality(_ saved: String?, sizes: [(width: Int, height: Int)]) -> (choice: String, size: (width: Int, height: Int)?, note: String?) {
        let largest: (width: Int, height: Int)? = sizes.first
        let raw: String = saved ?? "auto"
        if raw == "auto" { return ("auto", largest, nil) }
        let mapped: String
        switch raw { case "480p": mapped = "640x480"; case "720p": mapped = "1280x720"; case "1080p": mapped = "1920x1080"; default: mapped = raw }
        if let hit = sizes.first(where: { "\($0.width)x\($0.height)" == mapped }) { return (mapped, hit, nil) }
        return ("auto", largest, "[camera] quality \(raw) not on this camera; auto")
    }
    /// The chosen size is applied ONLY through activeFormat (+ 30 fps) and macOS then switches the session preset to inputPriority by itself (the .inputPriority constant is unavailable on macOS), so no preset
    /// resets the format at commit (log 16:55: preset Medium kept 1280x720 whatever the menu said).
    private static func pinFormat(_ device: AVCaptureDevice, quality: String?, log: (String) -> Void) -> String {
        let sizes = realSizes(device)
        let r = resolveQuality(quality, sizes: sizes)
        if let note = r.note { log(note.replacingOccurrences(of: "this camera", with: device.localizedName)) }
        guard let want = r.size else { log("[camera] quality \(quality ?? "auto"): \(device.localizedName) lists no 30 fps size; its active format stays"); return r.choice }
        let match: AVCaptureDevice.Format? = device.formats.first { format in
            let d = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
            return Int(d.width) == want.width && Int(d.height) == want.height
                && format.videoSupportedFrameRateRanges.contains(where: { $0.maxFrameRate >= 29.9 && $0.minFrameRate <= 30 })
        }
        guard let format = match else { return r.choice }
        do {
            try device.lockForConfiguration()
            device.activeFormat = format
            device.activeVideoMinFrameDuration = CMTime(value: 1, timescale: 30)
            device.activeVideoMaxFrameDuration = CMTime(value: 1, timescale: 30)
            device.unlockForConfiguration()
        } catch {
            log("[camera] quality \(r.choice): could not set the format (\(error.localizedDescription))")
        }
        return r.choice
    }

    /// sessionQueue: another camera or quality while the session is built; the video input is swapped and the session rebuilt
    /// (running or not), so every consumer gets the new picture.
    private func reconfigureIfChanged(_ command: CameraHelperIPC.Command) {
        let key: String = Self.captureKey(command)
        guard configured, key != configuredKey else { return }
        directLog("[camera] helper: capture changed \(configuredKey) -> \(key); rebuilding the session")
        session.beginConfiguration()
        for input in session.inputs {
            if let deviceInput = input as? AVCaptureDeviceInput, deviceInput.device.hasMediaType(.video) { session.removeInput(deviceInput) }
        }
        session.commitConfiguration()
        configured = false
        if !configureSessionIfNeeded() { directLog("[camera] helper: rebuilding the session for \(key) failed") }
    }

    /// sessionQueue: the microphone joins the session only while a recording wants it (the system's microphone light is on
    /// only then).
    private func updateMicrophone(_ want: Bool) {
        guard want != (micInput != nil) else { return }
        if want {
            guard AVCaptureDevice.authorizationStatus(for: .audio) == .authorized else {
                directLog("[camera] helper: microphone not authorized; the movie is silent")
                return
            }
            guard let mic = AVCaptureDevice.default(for: .audio), let input = try? AVCaptureDeviceInput(device: mic) else {
                directLog("[camera] helper: no microphone; the movie is silent")
                return
            }
            session.beginConfiguration()
            if session.canAddInput(input) { session.addInput(input); micInput = input }
            if micInput != nil, !session.outputs.contains(audioOutput), session.canAddOutput(audioOutput) { session.addOutput(audioOutput) }
            audioOutput.setSampleBufferDelegate(self, queue: audioQueue)
            session.commitConfiguration()
            directLog("[camera] helper: microphone \(micInput != nil ? "on (\(mic.localizedName))" : "could not join the session")")
        } else {
            session.beginConfiguration()
            if let input = micInput { session.removeInput(input) }
            if session.outputs.contains(audioOutput) { session.removeOutput(audioOutput) }
            session.commitConfiguration()
            micInput = nil
            directLog("[camera] helper: microphone off")
        }
    }

    private func applyRecording(_ command: CameraHelperIPC.Command) {
        let target: String = command.record ?? ""
        updateMicrophone(!target.isEmpty && command.recordAudio == true)
        recorder.setPath(target, audio: !target.isEmpty && micInput != nil, mirror: command.recordMirror == true)
    }

    private func snapshot() -> CameraHelperIPC.Command {
        configLock.lock(); defer { configLock.unlock() }
        return config
    }
    private func mediaLog(_ message: String) { sink.send(CameraHelperIPC.Event(ev: "log", channel: "media", message: message)) }
    private func diagLog(_ message: String) { sink.send(CameraHelperIPC.Event(ev: "log", channel: "diag", message: message)) }
    /// Set hand-gestures-log: the parent prints "direct" lines to stdout, which is gor_direct.log in every build.
    private func directLog(_ message: String) { sink.send(CameraHelperIPC.Event(ev: "log", channel: "direct", message: message)) }

    private var commandSplitter = CameraHelperIPC.LineSplitter()

    /// All command handling is serialized on sessionQueue, so stop and a
    /// following configure are applied in wire order: a stop that was
    /// mid-flight when a new consumer arrived finishes first, then the
    /// session starts again (the Z2 stop/start/stop ordering).
    private func apply(_ command: CameraHelperIPC.Command) {
        dispatchPrecondition(condition: .onQueue(sessionQueue))
        do {
            switch command.cmd {
            case "configure":
                self.configLock.lock(); let handWas = self.config.hand == true; self.config = command; self.configLock.unlock()
                if handWas != (command.hand == true) {
                    self.directLog("[HAND] helper configure hand=\(command.hand == true) headPose=\(command.headPose) ambientOnly=\(command.ambientOnly) generation=\(command.generation)")
                }
                self.videoWriter.setPath(command.video ?? "")   // set camera-live
                self.pipWriter.setPath(command.pip ?? "")       // set camera-pip
                self.reconfigureIfChanged(command)              // set camera-record
                self.startIfNeeded()
                self.applyRecording(command)                    // set camera-record
                self.applyCenterStage(command.centerStage == true)   // set camera-effects: live while the session runs
            case "reset-settling":
                self.configLock.lock(); self.config.window = command.window; self.config.generation = command.generation; self.configLock.unlock()
                self.frameQueue.async {
                    self.ambientConsecutiveSettledFrames = 0
                    self.ambientHasSeenFirstSettledFrame = false
                    self.ambientDiagLastIsSettled = nil
                    self.ambientDiagRawFrameCount = 0
                    self.ambientDiagLastRawLogTime = 0
                }
            case "blink-boost":
                self.configLock.lock(); self.config.blinkBoostUntil = command.blinkBoostUntil; self.configLock.unlock()
            case "perform-reaction":
                self.performReactionLocked(command.reaction)   // set camera-effects
            case "stop":
                self.configLock.lock(); self.config.generation=command.generation; self.config.headPose=false; self.config.blink=false; self.config.hand=nil; self.config.multi=nil; self.config.centerStage=nil; self.configLock.unlock()
                self.applyCenterStage(false)   // set camera-effects: the H2 probe's default comes back with the session down
                self.videoWriter.setPath("")   // set camera-live
                self.pipWriter.setPath("")     // set camera-pip
                self.recorder.setPath("", audio: false, mirror: false); self.updateMicrophone(false)   // set camera-record
                self.stopSessionLocked(generation: command.generation)
            case "beat":
                self.noteBeat()   // set parent-heartbeat: no session work, just "the parent is alive"
            case "shutdown":
                self.recorder.finishBlocking(timeout: 1.5)   // set camera-record: the open movie is saved first
                self.stopSessionLocked(generation: command.generation) { exit(0) }
                if !self.session.isRunning { exit(0) }
            default: break
            }
        }
    }

    private func startIfNeeded() {
        dispatchPrecondition(condition: .onQueue(sessionQueue))
        let snap = snapshot()
        guard snap.generation > 0, !session.isRunning else { return }
        guard AVCaptureDevice.authorizationStatus(for: .video) == .authorized else {
            sink.send(CameraHelperIPC.Event(ev: "state", state: "failed", generation: snap.generation, reason: "unauthorized"))
            return
        }
        let ready = configureSessionIfNeeded()
        if ready {
            videoOutput.setSampleBufferDelegate(self, queue: frameQueue)
            mediaLog("HEAD-CAPTURE event=delegate generation=\(snap.generation) attached=true")
            configureCameraEffects()
            recordCameraEffects(phase: "before-start", generation: snap.generation)
            session.startRunning()
            recordCameraEffects(phase: "after-start", generation: snap.generation)
        }
        let running = ready && session.isRunning
        mediaLog("HEAD-CAPTURE event=hardware-started running=\(running) generation=\(snap.generation)")
        sink.send(CameraHelperIPC.Event(ev: "state", state: running ? "running" : "failed", generation: snap.generation, reason: running ? "" : "start-failed"))
    }

    // H2 probe: system effects may share Vision resources. This is not a proven hang cure.
    private func configureCameraEffects() {
        applyCenterStage(snapshot().centerStage == true)   // set camera-effects: the menu's saved choice; default off keeps the probe
    }
    /// Set camera-effects (owner 2026-12-06 11:44 queue): Center Stage is the one system video effect an app may switch
    /// (centerStageControlMode = .app, isCenterStageEnabled); Portrait and Studio Light stay the user's (Control Center),
    /// and reactions can only be triggered while the system has them enabled. The applied truth is logged, never assumed.
    private func applyCenterStage(_ on: Bool) {
        guard #available(macOS 12.3, *) else { return }
        AVCaptureDevice.centerStageControlMode = .app
        let supported: Bool? = device?.activeFormat.isCenterStageSupported
        if supported != false { AVCaptureDevice.isCenterStageEnabled = on }
        directLog("[EFFECTS] center-stage requested=\(on) applied=\(supported == false ? false : on) supported=\(supported.map { String($0) } ?? "unknown") active=\(device?.isCenterStageActive == true)")
    }
    /// sessionQueue. The reaction renders into this process's capture stream; it can never be forced on.
    private func performReactionLocked(_ name: String?) {
        guard let name, CameraHelperIPC.reactions.contains(where: { $0.name == name }) else {
            directLog("[EFFECTS] reaction rejected reason=unknown-type name=\(name ?? "nil")")
            return
        }
        guard #available(macOS 14.0, *) else { directLog("[EFFECTS] reaction \(name) rejected reason=macos-below-14"); return }
        guard let type = Self.reactionEffect(named: name) else { return }
        guard let device else { directLog("[EFFECTS] reaction \(name) rejected reason=no-device"); return }
        guard device.canPerformReactionEffects else {
            directLog("[EFFECTS] reaction \(name) rejected reason=cannot-perform (system Video Effects > Reactions off, or the active format)")
            return
        }
        device.performEffect(for: type)
        directLog("[EFFECTS] reaction \(name) performed available=\(device.availableReactionTypes.count)")
    }
    @available(macOS 14.0, *)
    private static func reactionEffect(named name: String) -> AVCaptureReactionType? {
        switch name {
        case "thumbsUp": return .thumbsUp
        case "thumbsDown": return .thumbsDown
        case "heart": return .heart
        case "balloons": return .balloons
        case "rain": return .rain
        case "confetti": return .confetti
        case "fireworks": return .fireworks
        case "lasers": return .lasers
        default: return nil
        }
    }
    // Set camera-effects-state (owner 2026-12-06 11:44 queue: background blur + studio light): Portrait and Studio
    // Light are the user's alone (Control Center; no app control mode), so the menu can only reflect them. Once a
    // second the frame callback re-reads the two device properties and a change rides one event line; no timer added.
    private var effectsLastCheck: CFTimeInterval = 0
    private var effectsLastPortrait: Bool? = nil
    private var effectsLastStudio: Bool? = nil
    private func effectsTick(_ now: CFTimeInterval) {
        guard now - effectsLastCheck >= 1.0 else { return }
        effectsLastCheck = now
        var portrait: Bool? = nil, studio: Bool? = nil
        if #available(macOS 12.0, *), let device { portrait = device.isPortraitEffectActive }
        if #available(macOS 13.0, *), let device { studio = device.isStudioLightActive }
        guard portrait != effectsLastPortrait || studio != effectsLastStudio else { return }
        effectsLastPortrait = portrait; effectsLastStudio = studio
        sink.send(CameraHelperIPC.Event(ev: "effects", portrait: portrait, studioLight: studio))
        directLog("[EFFECTS] state portrait=\(portrait.map { String($0) } ?? "unknown") studio-light=\(studio.map { String($0) } ?? "unknown")")
    }

    private func recordCameraEffects(phase: String, generation: UInt64) {
        var state = "HEAD-CAPTURE event=camera-effects hypothesis=H2 phase=\(phase) generation=\(generation)"
        if #available(macOS 12.3, *), let device {
            state += " isCenterStageActive=\(device.isCenterStageActive)"
        }
        if #available(macOS 12.0, *), let device { state += " isPortraitEffectActive=\(device.isPortraitEffectActive)" }
        if #available(macOS 13.0, *), let device { state += " isStudioLightActive=\(device.isStudioLightActive)" }
        if #available(macOS 14.0, *), let device {
            state += " reactionEffectsEnabled=\(AVCaptureDevice.reactionEffectsEnabled) canPerformReactionEffects=\(device.canPerformReactionEffects) reactionEffectGesturesEnabled=\(AVCaptureDevice.reactionEffectGesturesEnabled)"
        }
        mediaLog(state)
    }

    private static let stopReturnBudget: TimeInterval = 1.2

    private func stopSessionLocked(generation: UInt64, after: (() -> Void)? = nil) {
        dispatchPrecondition(condition: .onQueue(sessionQueue))
        videoOutput.setSampleBufferDelegate(nil, queue: nil)
        headWorker.stop();blinkWorker.stop();ambientWorker.stop();handWorker.stop()
        mediaLog("HEAD-CAPTURE event=delegate generation=\(generation) attached=false")
        // A missing completion does not identify an Apple-stack wait site.
        // Bound this call below the parent's 2 s stop deadline regardless.
        // sessionQueue waits here, preserving stop/configure wire order.
        // Only the detached stop thread touches the session during this wait.
        let stopReturned = DispatchSemaphore(value: 0)
        Thread.detachNewThread { [session] in
            session.stopRunning()
            stopReturned.signal()
        }
        if stopReturned.wait(timeout: .now() + Self.stopReturnBudget) == .timedOut {
            mediaLog("HEAD-CAPTURE event=hardware-stop-timeout elapsed_s=\(Self.stopReturnBudget) generation=\(generation) recovery=bounded-self-exit")
            // Best effort log drain, not a hardware-off acknowledgment.
            // The parent reports off only after observing child exit.
            Thread.sleep(forTimeInterval: 0.05)
            after?()
            exit(0)
        }
        let running = session.isRunning
        mediaLog("HEAD-CAPTURE event=hardware-stopped running=\(running) stopped=\(!running) generation=\(generation)")
        sink.send(CameraHelperIPC.Event(ev: "state", state: "stopped", generation: generation, running: running))
        after?()
    }

    /// Same body as the in-process configureSessionIfNeeded: partial
    /// input installation is rolled back so a retry never duplicates.
    private func configureSessionIfNeeded() -> Bool {
        guard !configured else { return true }
        session.beginConfiguration()
        defer { session.commitConfiguration() }
        session.sessionPreset = .medium
        // Set camera-record: the camera and quality chosen in the camera menu (nil = the default front camera, medium).
        let wanted: CameraHelperIPC.Command = snapshot()
        let chosen: AVCaptureDevice? = wanted.device.flatMap { AVCaptureDevice(uniqueID: $0) }
        if let id = wanted.device, chosen == nil { directLog("[camera] helper: camera \(id) not found; the default camera is used") }
        let device = chosen ?? AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
            ?? AVCaptureDevice.default(for: .video)
        guard let device, let input = try? AVCaptureDeviceInput(device: device),
              session.canAddInput(input) else {
            return false
        }
        session.addInput(input)
        // Set camera-feedback (quality): a session preset alone is only a request, and the format it picks is read back
        // before the deferred commit. The chosen quality is therefore pinned as the device format when the camera offers it
        // (width 640, 1280 or 1920 at 30 fps), so the picture size really follows the menu; no match keeps the preset.
        deliveredChoice = Self.pinFormat(device, quality: wanted.quality, log: directLog)
        CameraHelperEngine.deviceSizes = Self.realSizes(device).map { "\($0.width)x\($0.height)" }
        deliveredLogged = false
        videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: frameQueue)
        // Set camera-record: a rebuilt session keeps its video output.
        if !session.outputs.contains(videoOutput) {
            guard session.canAddOutput(videoOutput) else {
                session.removeInput(input)
                return false
            }
            session.addOutput(videoOutput)
        }
        // Upright, unmirrored pixels for Vision; anatomical eye names.
        if let connection = videoOutput.connection(with: .video), connection.isVideoMirroringSupported {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = false
        }
        self.device = device
        let dimensions = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
        mediaLog("VISION-DIAG camera type=\(device.deviceType.rawValue) model=\(device.modelID) format=\(dimensions.width)x\(dimensions.height)")
        configuredKey = Self.captureKey(wanted)
        directLog("[camera] helper: session built: \(device.localizedName) format \(dimensions.width)x\(dimensions.height) preset \(session.sessionPreset.rawValue) key \(configuredKey)")
        configured = true
        return true
    }

    /// Vision perform with the same start/end receipt shape as
    /// VisionRequestDiag, relayed instead of written directly (the
    /// helper never writes the parent's log files).
    private func perform(_ handler: VNImageRequestHandler, _ requests: [VNRequest], label: String) throws {
        configLock.lock(); visionDiagID &+= 1; let id = visionDiagID; configLock.unlock()
        let started = CACurrentMediaTime()
        for request in requests {
            mediaLog("VISION-DIAG request label=\(label) type=\(type(of:request)) revision=\(request.revision) configured=cpu-all-stages executed_device=not-exposed")
        }
        mediaLog("VISION-DIAG start id=\(id) label=\(label) uptime=\(started) count=\(requests.count)")
        var result = "ok"
        defer { mediaLog("VISION-DIAG end id=\(id) label=\(label) uptime=\(CACurrentMediaTime()) elapsed_s=\(CACurrentMediaTime() - started) result=\(result)") }
        do { try handler.perform(requests) }
        catch { result = "error-\((error as NSError).domain)-\((error as NSError).code)"; throw error }
    }

    private static func pointList(_ region: VNFaceLandmarkRegion2D?) -> [[Double]]? {
        guard let region, region.pointCount > 0 else { return nil }
        return region.normalizedPoints.map { [Double($0.x), Double($0.y)] }
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        // Set camera-record: microphone buffers go to the recorder only.
        if output === audioOutput { recorder.pushAudio(sampleBuffer); return }
        let snap = snapshot()
        guard snap.generation > 0 else { return }
        let now = CACurrentMediaTime()
        if !deliveredLogged, let device, let pixels = CMSampleBufferGetImageBuffer(sampleBuffer) {
            deliveredLogged = true
            let f = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
            let fps = device.activeFormat.videoSupportedFrameRateRanges.map { $0.maxFrameRate }.max() ?? 0
            directLog("[camera] quality \(deliveredChoice): delivered \(CVPixelBufferGetWidth(pixels))x\(CVPixelBufferGetHeight(pixels)) (format \(f.width)x\(f.height), preset \(session.sessionPreset.rawValue), max fps \(Int(fps)))")
        }
        effectsTick(now)   // set camera-effects-state
        if snap.ambientOnly {
            ambientDiagRawFrameCount += 1
            if now - ambientDiagLastRawLogTime >= 1.0 {
                let elapsed = ambientDiagLastRawLogTime == 0 ? 1.0 : (now - ambientDiagLastRawLogTime)
                diagLog("[AmbientDiag] raw captureOutput calls in last \(String(format: "%.2f", elapsed))s: \(ambientDiagRawFrameCount) t=\(String(format: "%.2f", now))")
                ambientDiagRawFrameCount = 0
                ambientDiagLastRawLogTime = now
            }
        }
        // Same throttle as the in-process code: ~30fps head rate (owner
        // knob gorHeadTrackFPS), 2 Hz ambient post-settle, 10 Hz pre-settle.
        let frameInterval: CFTimeInterval
        if snap.ambientOnly {
            frameInterval = ambientHasSeenFirstSettledFrame
                ? Self.ambientOnlyMinFrameInterval
                : Self.ambientPreSettleMinFrameInterval
        } else {
            frameInterval = HeatTelemetry.headTrackInterval
        }
        // Set camera-live: every captured frame goes to the camera view (30 fps), ahead of the Vision throttle.
        // One source for the view, the pip and the camera recording; gor's effects run once, before all three. The Vision passes
        // below keep reading the unprocessed frame.
        if snap.video != nil || snap.pip != nil || snap.record != nil, let outPixels = CMSampleBufferGetImageBuffer(sampleBuffer) {
            let outTime: CMTime = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            let toView: Bool = snap.video != nil
            let toPip: Bool = snap.pip != nil
            let toRecord: Bool = snap.record != nil
            let deliver: (CVPixelBuffer, CMTime) -> Void = { [videoWriter, pipWriter, recorder] pixels, time in
                if toView { videoWriter.push(pixels) }
                if toPip { pipWriter.push(pixels) }
                if toRecord { recorder.pushVideo(pixels, at: time) }
            }
            let blur: Int = snap.gorBlur ?? 0
            let light: Int = snap.gorLight ?? 0
            if blur > 0 || light > 0 {
                gorEffectsWasOn = true
                gorEffects.process(outPixels, at: outTime, blur: blur, light: light, deliver: deliver)
            } else {
                if gorEffectsWasOn { gorEffectsWasOn = false; gorEffects.reset() }
                deliver(outPixels, outTime)
            }
        }
        guard now - lastFrameTime >= frameInterval else { return }
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        lastFrameTime = now

        // Exposure before Vision admission: a hung classifier cannot
        // prevent the deadline from reaching three real settled frames.
        let isSettled = (device.map { !$0.isAdjustingExposure && !$0.isAdjustingWhiteBalance } ?? true)
        if ambientDiagLastIsSettled != isSettled {
            mediaLog("AMBIENT-SETTLE transition -> isSettled=\(isSettled) consecutiveBefore=\(ambientConsecutiveSettledFrames) hadSeenFirst=\(ambientHasSeenFirstSettledFrame) t=\(String(format: "%.2f", CACurrentMediaTime()))")
            ambientDiagLastIsSettled = isSettled
        }
        if isSettled {
            ambientConsecutiveSettledFrames += 1
            if ambientConsecutiveSettledFrames <= Self.ambientSettleFramesRequired {
                mediaLog("AMBIENT-SETTLE frame=\(ambientConsecutiveSettledFrames) generation=\(snap.generation)")
            }
            ambientHasSeenFirstSettledFrame = true
        } else {
            ambientConsecutiveSettledFrames = 0
            ambientHasSeenFirstSettledFrame = false
        }
        let ambientSettled = ambientConsecutiveSettledFrames >= Self.ambientSettleFramesRequired
        let pts = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sampleBuffer))
        let host = CMTimeGetSeconds(CMClockGetTime(CMClockGetHostTimeClock()))
        let age = pts.isFinite && host.isFinite ? max(0, host - pts) : 0
        var frame = CameraHelperIPC.Frame(
            generation: snap.generation, window: snap.window, now: now,
            pts: pts.isFinite ? pts : -1, age: pts.isFinite && host.isFinite ? age : -1,
            pixelWidth: CVPixelBufferGetWidth(pixelBuffer), pixelHeight: CVPixelBufferGetHeight(pixelBuffer),
            ambientOnly: snap.ambientOnly, settled: isSettled,
            consecutiveSettled: ambientConsecutiveSettledFrames,
            seenFirstSettled: ambientHasSeenFirstSettledFrame,
            ambientSettled: ambientSettled,
            processed: false, visionFailed: false, visionMS: 0,
            exposureChanging: device.map { ($0.isAdjustingExposure || $0.isAdjustingWhiteBalance) ? 1.0 : 0.0 } ?? -1)
        if ambientSettled { frame.lumaFull = HeadTracker.averageLumaSingleRegion(of: pixelBuffer) }

        // Independent landmark slot: a blocked blink worker cannot occupy the head slot.
        // 196v heat: under thermal pressure admit the blink pass on every 5th
        // gated frame (about 2 Hz at the 10 fps thermal floor) while the
        // head/pose cadence is untouched. A cool machine admits every frame
        // exactly as before. 197i correction: the double-blink seek IS fed
        // from this pass (the 196v note here claimed no command was bound -
        // stale), so at 2 Hz the shipped detector gates cancelled on every
        // sample; the parent's cadence layer plus the blink-boost escalation
        // below restore the gesture without re-adding the chronic blink load.
        blinkAdmissionCounter &+= 1
        // 197i boost: while the parent's gesture detector reports an episode
        // in flight (blink-boost command), admit every frame so the episode
        // resolves at full cadence; bounded by the detector's own deadline.
        let blinkBoosted = (snap.blinkBoostUntil ?? 0) > now
        let blinkThermalAdmit = !HeatTelemetry.thermalPressureCached || blinkAdmissionCounter % 5 == 0 || blinkBoosted
        if !snap.ambientOnly,snap.blink,blinkThermalAdmit,!blinkVisionInFlight {
            blinkVisionInFlight=true
            let captured=frame
            blinkVisionQueue.async {
                defer {self.frameQueue.async {self.blinkVisionInFlight=false}}
                guard self.snapshot().generation==captured.generation else {return}
                self.blinkWorker.multi=snap.multi == true   // set camera-wire-multi
                var result=self.blinkWorker.infer(pixelBuffer,frame:captured,log:self.mediaLog)
                if result==nil {var failed=captured;failed.delivery="blink";failed.processed=true;failed.visionFailed=true;result=failed}
                guard self.snapshot().generation==captured.generation,let result else {return}
                self.sink.send(CameraHelperIPC.Event(ev:"frame",frame:result))
            }
        }

        // Hand slot (set hand-gestures): admitted on its own clock (15 Hz, 5 Hz under thermal pressure) while the parent
        // has a hand consumer. A failed or timed-out inference still answers, as a failed "hand" frame, so the parent can
        // tell the owner the detector did not run instead of staying silent.
        let handSeenRecently = now - lastHandSeen < 1
        let handInterval = (HeatTelemetry.thermalPressureCached || !handSeenRecently) ? Self.handThermalInterval : Self.handInterval
        if !snap.ambientOnly,snap.hand == true,!handVisionInFlight,now-lastHandAdmit >= handInterval {
            handVisionInFlight=true;lastHandAdmit=now;statHandAdmits+=1
            let captured=frame
            handVisionQueue.async {
                defer {self.frameQueue.async {self.handVisionInFlight=false}}
                guard self.snapshot().generation==captured.generation else {return}
                self.handWorker.multi=snap.multi == true   // set camera-wire-multi
                var result=self.handWorker.infer(pixelBuffer,frame:captured,log:self.directLog)
                if result==nil {var failed=captured;failed.delivery="hand";failed.processed=true;failed.visionFailed=true;result=failed}
                guard self.snapshot().generation==captured.generation,let result else {return}
                if result.hand != nil {self.frameQueue.async {self.lastHandSeen=CACurrentMediaTime()}}
                self.sink.send(CameraHelperIPC.Event(ev:"frame",frame:result))
            }
        }

        // Single-slot admission, one slot per mode as in the in-process
        // code. A busy slot emits the minimal tick (scalar + settle only)
        // so the parent's fallback deadline and settle gate keep moving
        // while a Vision call is hung.
        // Set camera-live: a camera view without a head consumer runs no head pass (headPose false); the ambient reading
        // still gets its luma reading, as process() would give it.
        if !snap.ambientOnly && !snap.headPose {
            var tick: CameraHelperIPC.Frame = frame
            tick.lumaFull = tick.lumaFull ?? HeadTracker.averageLumaSingleRegion(of: pixelBuffer)
            sink.send(CameraHelperIPC.Event(ev: "frame", frame: tick))
            return
        }
        // dia-20261206-1830b C5: face/pose slot at 15 Hz (a gated frame answers with the same minimal tick as a busy slot, without the busy line).
        if !snap.ambientOnly, !visionInFlight, now - lastFaceAdmit < Self.faceInterval {
            sink.send(CameraHelperIPC.Event(ev: "frame", frame: frame))
            return
        }
        guard !(snap.ambientOnly ? ambientVisionInFlight : visionInFlight) else {
            if now - busyReceiptAt >= 1 {
                busyReceiptAt = now
                mediaLog("HEAD-CAPTURE vision busy generation=\(snap.generation)")
            }
            if frame.lumaFull != nil || !snap.ambientOnly { sink.send(CameraHelperIPC.Event(ev: "frame", frame: frame)) }
            return
        }
        if snap.ambientOnly { ambientVisionInFlight = true } else { visionInFlight = true; lastFaceAdmit = now; statFaceAdmits += 1 }
        noteVisionHz(now)
        let executor = snap.ambientOnly ? ambientVisionQueue : visionQueue
        executor.async {
            defer { self.frameQueue.async {
                if snap.ambientOnly { self.ambientVisionInFlight = false } else { self.visionInFlight = false }
            } }
            let current = self.snapshot()
            guard current.generation == snap.generation, current.generation > 0 else { return }
            self.headWorker.multi = current.multi == true   // set camera-wire-multi
            self.process(pixelBuffer, into: frame, blink: current.blink)
        }
    }

    private func process(_ pixelBuffer: CVPixelBuffer, into frame: CameraHelperIPC.Frame, blink: Bool) {
        var frame = frame
        if !frame.ambientOnly {
            guard let result=headWorker.infer(pixelBuffer,frame:frame,log:mediaLog),snapshot().generation==frame.generation else {return}
            sink.send(CameraHelperIPC.Event(ev:"frame",frame:result))
            return
        }
        // C5: ambient has its own capture-free CPU slot. Preserve the same
        // settle/window cadence and scalar fallback while face/room acceptance is pending.
        if frame.ambientOnly {
            guard let result=ambientWorker.infer(pixelBuffer,frame:frame,log:mediaLog),snapshot().generation==frame.generation else {return}
            sink.send(CameraHelperIPC.Event(ev:"frame",frame:result))
            return
        }
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        let started = CACurrentMediaTime()
        if frame.ambientOnly {
            // C2: CPU selection on the shared ambient request; no
            // watchdog here, same as the in-process processAmbientFrame.
            guard selectVisionCPU(ambientFaceRequest) else { return }
            do {
                try perform(handler, [ambientFaceRequest], label: "ambient-rectangles")
                if let face = ambientFaceRequest.results?.first as? VNFaceObservation {
                    frame.rect = Self.faceRect(face, count: ambientFaceRequest.results?.count ?? 0)
                    frame.lumaRectFace = HeadTracker.averageLumaTwoRegion(of: pixelBuffer, faceBox: face.boundingBox).map { CameraHelperIPC.Luma2(face: $0.faceLuma, room: $0.roomLuma, combined: $0.combined) }
                }
            } catch { frame.visionFailed = true }
        } else {
            let blinkRequest = makeBlinkRequest(), faceRequest = makeFaceRequest()
            guard selectVisionCPU(faceRequest), selectVisionCPU(blinkRequest) else { return }
            let visionToken = beginVisionWatchdog([blinkRequest, faceRequest])
            defer { endVisionWatchdog(visionToken) }
            frame.visionToken = visionToken
            do {
                // Separate CPU requests match E1, not a combined revision3 graph.
                try perform(handler, [faceRequest], label: "head-pose-cpu-default-revision")
                guard visionEpochIsCurrent(visionToken) else { return }
                try perform(handler, [blinkRequest], label: "blink-cpu-default-revision")
                // C2 token gate: a watchdog-expired perform delivers
                // nothing - the frame is dropped instead of sent.
                guard visionEpochIsCurrent(visionToken) else { return }
                frame.rect = (faceRequest.results?.first as? VNFaceObservation).map { Self.faceRect($0, count: faceRequest.results?.count ?? 0) }
                if let face = blinkRequest.results?.first as? VNFaceObservation {
                    frame.landmarks = Self.faceLandmarks(face, count: blinkRequest.results?.count ?? 0)
                    frame.lumaLandmarkFace = HeadTracker.averageLumaTwoRegion(of: pixelBuffer, faceBox: face.boundingBox).map { CameraHelperIPC.Luma2(face: $0.faceLuma, room: $0.roomLuma, combined: $0.combined) }
                }
                // Same selected-face rule as the parent: the landmark
                // box only when all three pose angles exist, else the
                // rectangle detection's box.
                let selectedBox: [Double]?
                if let lm = frame.landmarks, lm.yaw != nil, lm.pitch != nil, lm.roll != nil { selectedBox = lm.box }
                else { selectedBox = frame.rect?.box }
                if let box = selectedBox {
                    frame.lumaRectFace = HeadTracker.averageLumaTwoRegion(of: pixelBuffer, faceBox: CGRect(x: box[0], y: box[1], width: box[2], height: box[3])).map { CameraHelperIPC.Luma2(face: $0.faceLuma, room: $0.roomLuma, combined: $0.combined) }
                }
                frame.quality = Self.measureQuality(pixelBuffer, frame: frame)
            } catch { frame.visionFailed = true }
        }
        frame.lumaFull = frame.lumaFull ?? HeadTracker.averageLumaSingleRegion(of: pixelBuffer)
        frame.visionMS = (CACurrentMediaTime() - started) * 1000
        frame.processed = true
        sink.send(CameraHelperIPC.Event(ev: "frame", frame: frame))
    }

    /// dia-20261206-1830b C5: Vision runs on a copy whose longest side is `longest` px (640); the camera picture itself stays 720p30 and
    /// luma/quality keep reading the full buffer. Vision results are normalized, so nothing downstream rescales. A buffer already small
    /// enough, or any failure, returns the source unchanged.
    fileprivate static func visionCopy(_ src: CVPixelBuffer, longest: Int = 640) -> CVPixelBuffer {
        let w: Int = CVPixelBufferGetWidth(src), h: Int = CVPixelBufferGetHeight(src)
        let m: Int = max(w, h)
        guard m > longest, w > 0, h > 0 else { return src }
        let scale: Double = Double(longest) / Double(m)
        let dw: Int = max(1, Int((Double(w) * scale).rounded())), dh: Int = max(1, Int((Double(h) * scale).rounded()))
        var out: CVPixelBuffer?
        guard CVPixelBufferCreate(kCFAllocatorDefault, dw, dh, kCVPixelFormatType_32BGRA, nil, &out) == kCVReturnSuccess, let dst = out else { return src }
        CVPixelBufferLockBaseAddress(src, .readOnly)
        CVPixelBufferLockBaseAddress(dst, [])
        defer { CVPixelBufferUnlockBaseAddress(dst, []); CVPixelBufferUnlockBaseAddress(src, .readOnly) }
        guard let sb = CVPixelBufferGetBaseAddress(src), let db = CVPixelBufferGetBaseAddress(dst) else { return src }
        var sbuf = vImage_Buffer(data: sb, height: vImagePixelCount(h), width: vImagePixelCount(w), rowBytes: CVPixelBufferGetBytesPerRow(src))
        var dbuf = vImage_Buffer(data: db, height: vImagePixelCount(dh), width: vImagePixelCount(dw), rowBytes: CVPixelBufferGetBytesPerRow(dst))
        return vImageScale_ARGB8888(&sbuf, &dbuf, nil, vImage_Flags(kvImageNoFlags)) == kvImageNoError ? dst : src
    }

    fileprivate static func faceRect(_ face: VNFaceObservation, count: Int) -> CameraHelperIPC.FaceRect {
        CameraHelperIPC.FaceRect(box: [Double(face.boundingBox.minX), Double(face.boundingBox.minY), Double(face.boundingBox.width), Double(face.boundingBox.height)],
                                 yaw: face.yaw?.doubleValue, pitch: face.pitch?.doubleValue, roll: face.roll?.doubleValue,
                                 confidence: Double(face.confidence), faceCount: count)
    }
    fileprivate static func faceLandmarks(_ face: VNFaceObservation, count: Int) -> CameraHelperIPC.FaceLandmarks {
        CameraHelperIPC.FaceLandmarks(box: [Double(face.boundingBox.minX), Double(face.boundingBox.minY), Double(face.boundingBox.width), Double(face.boundingBox.height)],
                                      yaw: face.yaw?.doubleValue, pitch: face.pitch?.doubleValue, roll: face.roll?.doubleValue,
                                      confidence: Double(face.confidence),
                                      landmarksConfidence: Double(face.landmarks?.confidence ?? 0),
                                      faceCount: count,
                                      leftEye: pointList(face.landmarks?.leftEye), rightEye: pointList(face.landmarks?.rightEye),
                                      leftPupil: pointList(face.landmarks?.leftPupil), rightPupil: pointList(face.landmarks?.rightPupil),
                                      faceContour: pointList(face.landmarks?.faceContour),
                                      leftEyebrow: pointList(face.landmarks?.leftEyebrow), rightEyebrow: pointList(face.landmarks?.rightEyebrow),
                                      nose: pointList(face.landmarks?.nose), noseCrest: pointList(face.landmarks?.noseCrest),
                                      medianLine: pointList(face.landmarks?.medianLine),
                                      outerLips: pointList(face.landmarks?.outerLips), innerLips: pointList(face.landmarks?.innerLips))
    }
    /// Set hand-gestures: the first hand's 21 joints in HandJoint order (Camera/HeadPose.swift); a joint Vision did not
    /// return is [0, 0, 0], so the parent reads every frame with one shape.
    @available(macOS 11.0, *)
    fileprivate static func handPose(_ hand: VNHumanHandPoseObservation, count: Int) -> CameraHelperIPC.HandPose {
        let names: [VNHumanHandPoseObservation.JointName] = [.wrist, .thumbCMC, .thumbMP, .thumbIP, .thumbTip,
            .indexMCP, .indexPIP, .indexDIP, .indexTip, .middleMCP, .middlePIP, .middleDIP, .middleTip,
            .ringMCP, .ringPIP, .ringDIP, .ringTip, .littleMCP, .littlePIP, .littleDIP, .littleTip]
        let points = (try? hand.recognizedPoints(.all)) ?? [:]
        let joints = names.map { name -> [Double] in
            guard let p = points[name] else { return [0, 0, 0] }
            return [Double(p.location.x), Double(p.location.y), Double(p.confidence)]
        }
        return CameraHelperIPC.HandPose(joints: joints, confidence: Double(hand.confidence), handCount: count)
    }

    /// Eye centre in pixel space; the same formula the parent's
    /// processVisionFrame uses, duplicated here so quality sampling can
    /// happen where the pixels are. Box-scaled landmark points.
    private static func eyeCentre(_ points: [[Double]]?, box: [Double], lmConf: Double, width: Double, height: Double) -> (Double, Double)? {
        guard let points, !points.isEmpty, lmConf >= 0.65 else { return nil }
        let x = points.reduce(0.0) { $0 + $1[0] } / Double(points.count)
        let y = points.reduce(0.0) { $0 + $1[1] } / Double(points.count)
        return ((box[0] + x * box[2]) * width, (box[1] + y * box[3]) * height)
    }

    fileprivate static func measureQuality(_ pixelBuffer: CVPixelBuffer, frame: CameraHelperIPC.Frame) -> CameraHelperIPC.Quality? {
        guard let lm = frame.landmarks else { return nil }
        let selected = (lm.yaw != nil && lm.pitch != nil && lm.roll != nil) ? lm.box : (frame.rect?.box ?? lm.box)
        let width = Double(frame.pixelWidth), height = Double(frame.pixelHeight)
        let leftC = eyeCentre(lm.leftPupil, box: lm.box, lmConf: lm.landmarksConfidence, width: width, height: height)
            ?? eyeCentre(lm.leftEye, box: lm.box, lmConf: lm.landmarksConfidence, width: width, height: height)
        let rightC = eyeCentre(lm.rightPupil, box: lm.box, lmConf: lm.landmarksConfidence, width: width, height: height)
            ?? eyeCentre(lm.rightEye, box: lm.box, lmConf: lm.landmarksConfidence, width: width, height: height)
        let eyes = [leftC, rightC].compactMap { $0 }.map { CGPoint(x: $0.0 / width, y: $0.1 / height) }
        let box = CGRect(x: selected[0], y: selected[1], width: selected[2], height: selected[3])
        guard let q = PoseFrameQuality.measure(pixelBuffer, face: box, eyes: eyes) else { return nil }
        return CameraHelperIPC.Quality(mean: q.mean, contrast: q.contrast, clipped: q.clipped)
    }
}

/// Child-process entry: `gor --camera-helper --gor-owner-pid <pid>`.
/// Reads NDJSON commands on stdin, runs the engine, exits with the
/// parent (owner watch) or on the shutdown command. Returns 4 where the
/// camera stack cannot exist (non-Darwin), like PrepareWorker.cli.
enum CameraHelperCLI {
    static let flag = "--camera-helper"
    static func cli(arguments: [String]) -> Int32? {
        guard arguments.contains(flag) else { return nil }
        _ = setpgid(0, 0) // own group; the parent's kill set is this exact pid
        PrepareProcessLifetime.watchOwner(arguments: arguments)
        let sink = CameraHelperSink(out: FileHandle.standardOutput)
        let engine = CameraHelperEngine(sink: sink)
        // Set parent-heartbeat: checked twice a second against a 30 s window, so a busy Vision pass or a long legitimate
        // main-thread job never trips it; a stuck launch is an unbounded block and 30 s catches it with room.
        Thread.detachNewThread {
            while true {
                Thread.sleep(forTimeInterval: 0.5)
                if engine.silentFor > CameraHelperEngine.silentParentSeconds { engine.releaseForSilentParent() }
            }
        }
        sink.send(CameraHelperIPC.Event(ev: "hello", version: CameraHelperIPC.protocolVersion, pid: getpid()))
        FileHandle.standardInput.readabilityHandler = { handle in
            let data = handle.availableData
            if data.isEmpty { exit(0) } // parent closed the pipe
            engine.handleLines(data)
        }
        dispatchMain()
    }
}

extension CameraHelperEngine {
    /// stdin chunks are funneled through sessionQueue so splitting and
    /// command handling share one serial order (the LineSplitter is a
    /// value type; it must not be mutated from concurrent callbacks).
    func handleLines(_ data: Data) {
        sessionQueue.async {
            for line in self.commandSplitter.push(data) {
                if let command = CameraHelperIPC.decodeCommand(line) { self.apply(command) }
            }
        }
    }
}
#endif



// MARK: - HandInputChoice.swift

// HandInputChoice.swift (in2-26, D1). Pure, Foundation only. Vision returns 0
// hands on the 640-wide copy buffer while the owner log shows ~10 hand frames/s:
// decide which buffer the hand request uses next, and format the two log lines.
// Per worker: a result for the copy buffer and for the full-size buffer (hand
// observation count, width, height). A buffer that was not run this frame is nil.
// Rule (stated, PROPOSAL where marked):
//   switch off (fullSizeSwitch false): the copy buffer, always. Default ON.
//   full has n > 0 and copy has n == 0: use full (the packet's rule).
//   copy has n > 0 and full has n == 0: use copy (PROPOSAL: the cheaper buffer wins when it works).
//   both n > 0: keep the current buffer, no flip-flop (PROPOSAL).
//   both n == 0, or one result missing: keep the current buffer. The first choice is copy.
// Refusal: a buffer result whose width or height is non-finite or <= 0, or whose count is negative,
// is refused with a reason and not used to decide; the other buffer decides alone, and when that is
// not enough the current buffer stays. A refused size never produces a log line.
// Logs (strings, no printing here):
//   '[hand] input=<w>x<h> orient=<o> mirrored=<b>'  once per worker, for the first buffer used
//        with a valid size; w and h print as whole numbers when they are whole.
//   '[hand] buffer=<copy|full> <w>x<h> n=<count>'    when the buffer used differs from the last one
//        logged for that worker (so the first decision and every switch; not every frame). PROPOSAL.

struct HandInputChoice {
    enum Buffer: String, Equatable { case copy, full }

    struct BufferResult: Equatable {
        var count: Int            // hand observations Vision returned
        var width: Double
        var height: Double
    }

    struct Observation: Equatable {
        var worker: String
        var copy: BufferResult?
        var full: BufferResult?
        var orientation: String
        var mirrored: Bool
    }

    struct WorkerState: Equatable {
        var current: Buffer = .copy
        var inputLogged: Bool = false
        var lastBufferLogged: Buffer? = nil
    }
    struct State: Equatable { var workers: [String: WorkerState] = [:] }

    struct Decision: Equatable {
        let buffer: Buffer
        let reason: String
        let logs: [String]
        let refused: [String]
    }

    /// PROPOSAL default ON, as the packet asks.
    let fullSizeSwitch: Bool
    init(fullSizeSwitch: Bool = true) { self.fullSizeSwitch = fullSizeSwitch }

    static func validSize(_ r: BufferResult) -> Bool {
        r.width.isFinite && r.height.isFinite && r.width > 0 && r.height > 0 && r.count >= 0
    }

    static func fmt(_ v: Double) -> String {
        v == v.rounded() && abs(v) < 1e9 ? String(Int(v)) : String(v)
    }

    func decide(_ o: Observation, state: State) -> (Decision, State) {
        var st = state
        var w = st.workers[o.worker] ?? WorkerState()
        var refused: [String] = []
        var copy = o.copy, full = o.full
        if let c = copy, !Self.validSize(c) { refused.append("copy buffer refused: size \(Self.fmt(c.width))x\(Self.fmt(c.height)) n=\(c.count)"); copy = nil }
        if let f = full, !Self.validSize(f) { refused.append("full buffer refused: size \(Self.fmt(f.width))x\(Self.fmt(f.height)) n=\(f.count)"); full = nil }
        var choice = w.current
        var reason: String
        if !fullSizeSwitch {
            choice = .copy; reason = "switch off: copy buffer"
        } else if let c = copy, let f = full {
            if f.count > 0 && c.count == 0 { choice = .full; reason = "full n=\(f.count) and copy n=0: full" }
            else if c.count > 0 && f.count == 0 { choice = .copy; reason = "copy n=\(c.count) and full n=0: copy" }
            else if c.count > 0 && f.count > 0 { reason = "both buffers see hands: keep \(w.current.rawValue)" }
            else { reason = "neither buffer sees a hand: keep \(w.current.rawValue)" }
        } else {
            reason = "result missing or refused: keep \(w.current.rawValue)"
        }
        w.current = choice
        // The size of the buffer in use, from this observation, when valid.
        let used: BufferResult? = choice == .copy ? copy : full
        var logs: [String] = []
        if let u = used {
            if !w.inputLogged {
                logs.append("[hand] input=\(Self.fmt(u.width))x\(Self.fmt(u.height)) orient=\(o.orientation) mirrored=\(o.mirrored)")
                w.inputLogged = true
            }
            if w.lastBufferLogged != choice {
                logs.append("[hand] buffer=\(choice.rawValue) \(Self.fmt(u.width))x\(Self.fmt(u.height)) n=\(u.count)")
                w.lastBufferLogged = choice
            }
        }
        st.workers[o.worker] = w
        return (Decision(buffer: choice, reason: reason, logs: logs, refused: refused), st)
    }
}
