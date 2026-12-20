// Core station: source units below retain their complete non-lifted bytes.
import AVFoundation
import AppKit
import CoreFoundation
import CoreGraphics
import CoreImage
import Darwin
import Foundation
import IOKit
import IOKit.ps
import QuartzCore
import Vision

// MARK: - Diag.swift


/// Build-time switch: enabled. Runtime off: stop(). Thread names may carry app data, so review before sending this log outside.
/// Diagnostic only. Measures which gor thread uses the CPU.
/// Costs one thread_info call per thread and one ps snapshot every 10 s; gor diagnostics append to this player's admitted gor_diag.log session sink (20MiB per-player cap with sink-side head+tail truncation, one native owner).
/// Limits: only threads alive at both samples are counted, short-lived threads are missed,
/// thread ids are Mach port names (can be reused), and the top list can miss spread-out load
/// (total= still shows the sum over counted threads). Uncompiled, Mac-pending.
/// Flip to false to turn it off. Writes only to the session gor_diag.log sink; never a shared /tmp file; rows are dropped when the capture is unavailable or drained.
enum ThreadCpuDiag {
    static let enabled = true
    private static let intervalSeconds = 10.0
    static var vrMode = false  // set on main by the VR controller; read by the 10 s sample
    private static var timer: DispatchSourceTimer?
    private static var lastCpu: [UInt32: Double] = [:]
    private static var lastWall = ProcessInfo.processInfo.systemUptime
    private static var mainPort: thread_t?
    private static let queue = DispatchQueue(label: "gor.diag.threadcpu", qos: .utility)

    // All mutable state (timer, lastCpu, lastWall) is touched only on `queue`.
    // start()/stop() hop onto it, so they serialize with an in-flight sample().
    static func start() {
        guard enabled else { return }
        // Borrowed port name only, no mach_thread_self send right to release.
        let callerMainPort: thread_t? = Thread.isMainThread ? pthread_mach_thread_np(pthread_self()) : nil
        queue.async {
            guard timer == nil else { return }
            rotateIfFull()
            mainPort = callerMainPort
            lastCpu = [:]
            lastWall = ProcessInfo.processInfo.systemUptime
            let t = DispatchSource.makeTimerSource(queue: queue)
            t.schedule(deadline: .now() + intervalSeconds, repeating: intervalSeconds)
            t.setEventHandler { sample() }
            timer = t
            t.resume()
        }
    }

    /// Runtime off: call stop(). Setting `enabled = false` is a build-time switch only.
    static func stop() {
        queue.async {
            timer?.cancel()
            timer = nil
            lastCpu = [:]
        }
    }

    /// Kept as a startup hook, but no automatic legacy rotation is permitted.
    private static func rotateIfFull() {
        // The shared file is append-stop. Never rename/delete legacy diagnostics
        // or race descriptors held by another process at startup.
    }

    private static func cpuSeconds(_ info: thread_basic_info) -> Double {
        Double(info.user_time.seconds) + Double(info.user_time.microseconds) / 1e6
            + Double(info.system_time.seconds) + Double(info.system_time.microseconds) / 1e6
    }

    private static func processCPU() {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/bin/ps")
        process.arguments = ["-axo", "pid=,ppid=,%cpu=,comm="]
        process.standardOutput = pipe; process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return }
        let bytes = pipe.fileHandleForReading.readDataToEndOfFile(); process.waitUntilExit()
        guard let text = String(data: bytes, encoding: .utf8) else { return }
        let result = PlaybackProcessCPU.parse(text, rootPID: getpid())
        append(String(format: "playback-cost gor=%.1f mpv=%.1f ffmpeg=%.1f otherChildren=%.1f ffmpegWorkers=%d vr=%d sampleEvery_s=10 metric=ps_cpu_percent thermal=%d", result.gor, result.mpv, result.ffmpeg, result.other, result.workers, vrMode ? 1 : 0, ProcessInfo.processInfo.thermalState.rawValue) + " " + HeatShadow.drain())
    }

    static func recordPlaybackDecode(_ line: String) { print(line); queue.async { append(line) } }

    private static func sample() {
        processCPU()
        var list: thread_act_array_t?
        var count: mach_msg_type_number_t = 0
        guard task_threads(mach_task_self_, &list, &count) == KERN_SUCCESS, let threads = list else { return }
        defer {
            vm_deallocate(mach_task_self_, vm_address_t(UInt(bitPattern: threads)),
                          vm_size_t(Int(count) * MemoryLayout<thread_t>.size))
        }
        let now = ProcessInfo.processInfo.systemUptime  // monotonic
        let wall = now - lastWall
        lastWall = now
        var rows: [(pct: Double, name: String, id: UInt32, isMain: Bool)] = []
        var seen: [UInt32: Double] = [:]
        for i in 0..<Int(count) {
            let th = threads[i]
            defer { mach_port_deallocate(mach_task_self_, th) }  // every send right, on every path
            var info = thread_basic_info()
            var n = mach_msg_type_number_t(MemoryLayout<thread_basic_info>.size / MemoryLayout<integer_t>.size)
            let kr = withUnsafeMutablePointer(to: &info) {
                $0.withMemoryRebound(to: integer_t.self, capacity: Int(n)) {
                    thread_info(th, thread_flavor_t(THREAD_BASIC_INFO), $0, &n)
                }
            }
            guard kr == KERN_SUCCESS else { continue }
            let cpu = cpuSeconds(info)
            seen[th] = cpu
            if let prev = lastCpu[th], wall > 0.5 {
                var nameBuf = [Int8](repeating: 0, count: 64)
                if let p = pthread_from_mach_thread_np(th) { pthread_getname_np(p, &nameBuf, 64) }
                let name = String(cString: nameBuf)
                rows.append((max(0, (cpu - prev) / wall * 100), th == mainPort ? "gor.main" : (name.isEmpty ? "-" : name), th, th == mainPort))
            }
        }
        lastCpu = seen
        // Print-only memory line (crash forensics): this process's footprint every sampling window, same bounded diag writer.
        var vm = task_vm_info_data_t()
        var vmCount = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let vmKr = withUnsafeMutablePointer(to: &vm) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(vmCount)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &vmCount)
            }
        }
        if vmKr == KERN_SUCCESS {
            // A6: fixed-shape mem: line (counters from DiagMemSources, `-` when a source is absent) and the early-warning line.
            // Both are mirrored into the ring by RunForensics; the warn threshold logic lives here only (one writer).
            let fpMB = Double(vm.phys_footprint) / 1_048_576, rsMB = Double(vm.resident_size) / 1_048_576, vsMB = Double(vm.virtual_size) / 1_048_576
            let memLine = DiagMemSources.line(footprintMB: fpMB, residentMB: rsMB, virtualMB: vsMB)
            append(memLine)
            RunForensics.noteMem(line: memLine)
            // Set 3d-disk (owner 2026-12-06 13:45/13:47 item 8): where RAM spills to disk while camera 3D runs. Measurement only.
            append(ThreeDDiskLine.sample(footprintMB: fpMB))
            if let warn = memWarn.sample(footprintMB: fpMB, residentMB: rsMB, virtualMB: vsMB, now: ProcessInfo.processInfo.systemUptime) {
                append(warn)
                RunForensics.noteMem(line: warn, isMem: false)
            }
        }
        guard !rows.isEmpty else { return }
        rows.sort { $0.pct > $1.pct }
        let total = rows.reduce(0) { $0 + $1.pct }
        let top = rows.prefix(8).map { String(format: "%@#%u=%.0f%%(main=%@)", $0.name, $0.id, $0.pct, $0.isMain ? "true" : "false") }.joined(separator: " ")
        append(String(format: "thread-cpu: win=%.1fs threads=%d total=%.0f%% top[%@]", wall, rows.count, total, top))
    }

    private static let memWarn = DiagMemWarn(physicalRAMMB: Double(ProcessInfo.processInfo.physicalMemory) / 1_048_576)

    private static func append(_ line: String) {
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss"
        let prefix = "\(f.string(from: Date())) "
        let marker = "...[truncated]"
        var text = line.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
        let budget = 4096 - prefix.utf8.count - 1
        if text.utf8.count > budget {
            while text.utf8.count + marker.utf8.count > budget { text.removeLast() }
            text += marker
        }
        let data = Data((prefix + text + "\n").utf8)
        _ = DiagSessionSink.append(data)
    }
}


/// Bounded per-name timing for the main-thread diag: at most `maxNames` distinct names (the rest fold into "other"),
/// names cut to `maxNameLength`, and a drained summary of the `topN` names by total time. Memory and log size stay fixed.
struct TimedSectionAccumulator {
    static let maxNames = 48
    static let maxNameLength = 64
    static let topN = 8
    private var entries: [String: (count: Int, seconds: Double)] = [:]
    var isEmpty: Bool { entries.isEmpty }
    mutating func add(_ name: String, seconds: Double) {
        guard seconds.isFinite, seconds >= 0 else { return }
        var key = String(name.prefix(Self.maxNameLength))
        if entries[key] == nil, entries.count >= Self.maxNames { key = "other" }
        var e = entries[key] ?? (0, 0)
        e.count += 1; e.seconds += seconds
        entries[key] = e
    }
    /// "name=12.3ms/45 ..." sorted by total time (ties by name), then clears.
    mutating func drain() -> String {
        let top = entries.sorted { $0.value.seconds != $1.value.seconds ? $0.value.seconds > $1.value.seconds : $0.key < $1.key }
            .prefix(Self.topN)
            .map { "\($0.key)=\(String(format: "%.1f", $0.value.seconds * 1000))ms/\($0.value.count)" }
        entries.removeAll(keepingCapacity: true)
        return top.joined(separator: " ")
    }
}

/// Diagnostic only. Shows how busy the main thread's run loop is and which counted callbacks fire.
/// Build-time switch: enabled. Runtime off: stop(). Costs two run-loop observer calls per loop
/// iteration plus one log line every 10 s. The session sink enforces a hard 20MiB per-player cap
/// with head+tail truncation; rows past it compact with a TRUNCATED note.
/// Limits: busy% is how long the main run loop was awake (it includes time blocked inside callbacks
/// and nested loops in modes that are not observed), so it is NOT main-thread CPU use and cannot by
/// itself explain a thread's CPU. Counters only cover call sites that call count(_:).
/// Counting only happens between start() and stop(); start()/stop() hop to the main thread.
/// All time values use the monotonic ProcessInfo.systemUptime clock.
/// Stop/restart and logging are not strictly serialized: a report that already took its snapshot may
/// still write one line after stop() or a restart, and the timer's generation is read when its setup
/// block runs, not when start() was called. Treat lines near a stop/start as approximate.
/// Uncompiled, Mac-pending.
enum MainThreadDiag {
    static let enabled = true
    private static let intervalSeconds = 10.0
    private static let lock = NSLock()
    private static var counters: [String: Int] = [:]
    private static var timed = TimedSectionAccumulator()
    private static var loopIterations = 0
    private static var busySeconds = 0.0
    private static var busyStart: TimeInterval = 0
    // Whole run-loop iteration (.entry to .exit), so work that runs in .beforeWaiting AFTER this observer -
    // Core Animation's commit is the big one - is counted here even though `busy` cannot see it.
    private static var spanStart: TimeInterval = 0
    private static var spanCount = 0
    private static var spanSeconds = 0.0
    private static var active = false
    private static var generation = 0
    private static var lastReport = ProcessInfo.processInfo.systemUptime
    private static var observer: CFRunLoopObserver?
    private static var timer: DispatchSourceTimer?
    private static let queue = DispatchQueue(label: "gor.diag.mainthread", qos: .utility)

    /// Call from a callback you want counted (cheap: one lock, one dictionary add).
    static func count(_ name: String) {
        guard enabled else { return }
        lock.lock(); if active { counters[name, default: 0] += 1 }; lock.unlock()
    }

    /// Time `body` on the calling thread under `name`; a no-op wrapper while the diag is off. Reported as timed[name=ms/calls] (top 8 per window).
    @inline(__always) static func time<T>(_ name: String, _ body: () -> T) -> T {
        guard enabled else { return body() }
        lock.lock(); let on = active; lock.unlock()
        guard on else { return body() }
        let t0 = ProcessInfo.processInfo.systemUptime
        let r = body()
        let dt = ProcessInfo.processInfo.systemUptime - t0
        lock.lock(); if active { timed.add(name, seconds: dt) }; lock.unlock()
        return r
    }

    /// Safe to call from any thread: the work runs on the main thread.
    static func start() {
        guard enabled else { return }
        if !Thread.isMainThread { DispatchQueue.main.async { start() }; return }
        guard observer == nil else { return }
        lock.lock(); counters = [:]; timed = TimedSectionAccumulator(); loopIterations = 0; busySeconds = 0; busyStart = 0; active = true; generation += 1; lastReport = ProcessInfo.processInfo.systemUptime; lock.unlock()
        let activities: CFRunLoopActivity = [.entry, .exit, .afterWaiting, .beforeWaiting]
        let obs = CFRunLoopObserverCreateWithHandler(kCFAllocatorDefault, activities.rawValue, true, 0) { _, activity in
            lock.lock()
            if activity.contains(.afterWaiting) {
                busyStart = ProcessInfo.processInfo.systemUptime
                loopIterations += 1
            } else if activity.contains(.beforeWaiting), busyStart > 0 {
                busySeconds += ProcessInfo.processInfo.systemUptime - busyStart
                busyStart = 0
            } else if activity.contains(.entry) {
                spanStart = ProcessInfo.processInfo.systemUptime
                spanCount += 1
            } else if activity.contains(.exit), spanStart > 0 {
                spanSeconds += ProcessInfo.processInfo.systemUptime - spanStart
                spanStart = 0
            }
            lock.unlock()
        }
        observer = obs
        CFRunLoopAddObserver(CFRunLoopGetMain(), obs, .commonModes)
        queue.async {
            guard timer == nil else { return }
            let t = DispatchSource.makeTimerSource(queue: queue)
            t.schedule(deadline: .now() + intervalSeconds, repeating: intervalSeconds)
            let gen = generation_snapshot()
            t.setEventHandler { report(generation: gen) }
            timer = t
            t.resume()
        }
    }

    /// Runtime off. Safe to call from any thread: the work runs on the main thread.
    static func stop() {
        if !Thread.isMainThread { DispatchQueue.main.async { stop() }; return }
        lock.lock(); active = false; generation += 1; counters = [:]; timed = TimedSectionAccumulator(); loopIterations = 0; busySeconds = 0; busyStart = 0; lock.unlock()
        if let obs = observer { CFRunLoopRemoveObserver(CFRunLoopGetMain(), obs, .commonModes) }
        observer = nil
        queue.async { timer?.cancel(); timer = nil }
    }

    private static func generation_snapshot() -> Int { lock.lock(); defer { lock.unlock() }; return generation }

    private static func report(generation gen: Int) {
        lock.lock()
        // Decided under the lock: a stopped or restarted instance logs nothing, and `now` is read
        // after the observer can no longer move busyStart past it.
        guard active, gen == generation else { lock.unlock(); return }
        let now = ProcessInfo.processInfo.systemUptime
        let wall = now - lastReport
        lastReport = now
        let snapshot = counters; counters = [:]
        let timedSummary = timed.drain()
        let loops = loopIterations; loopIterations = 0
        let spans = spanCount; spanCount = 0
        var span = spanSeconds
        if spanStart > 0 { span += now - spanStart; spanStart = now }
        spanSeconds = 0
        // Every main-queue timer callback counts itself as wake.<name>; the remainder is NOT a source, it is what
        // no counted timer explains (main-queue async blocks from the other threads, event sources, observers).
        let timerWakes = snapshot.filter { $0.key.hasPrefix("wake.") }.values.reduce(0, +)
        // Time spent inside the current, unfinished loop iteration counts too.
        var busy = busySeconds
        if busyStart > 0 { busy += now - busyStart; busyStart = now }
        busySeconds = 0
        lock.unlock()
        guard wall > 0.5 else { return }
        let counts = snapshot.sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " ")
        let unattributed = max(0, loops - timerWakes)
        // The three conditional main-queue timers, so a capture says which mode the player was in without the reader
        // correlating timestamps: 1 = ticked in this window. Sensing runs at 30 Hz, VR at 1 Hz, screen capture at
        // 0.5 Hz, so a zero in a 10 s window means the gate was off rather than that the timer happened not to fire.
        let gate: (String) -> Int = { (snapshot["wake." + $0] ?? 0) > 0 ? 1 : 0 }
        append(String(format: "main-thread: win=%.1fs busy=%.0f%% loops=%d spans=%d entry_to_exit=%.0f%% timer_wakes=%d unattributed=%d gates[sensing=%d screencap=%d vr=%d] counts[%@] timed[%@]",
                      wall, min(100, busy / wall * 100), loops, spans, min(100, span / wall * 100), timerWakes, unattributed,
                      gate("sensing"), gate("screencap"), gate("vr"), counts, timedSummary))
    }

    private static func append(_ line: String) {
        let f = DateFormatter(); f.dateFormat = "HH:mm:ss"
        let prefix = "\(f.string(from: Date())) "
        let marker = "...[truncated]"
        var text = line.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ")
        let budget = 4096 - prefix.utf8.count - 1
        if text.utf8.count > budget {
            while text.utf8.count + marker.utf8.count > budget { text.removeLast() }
            text += marker
        }
        let data = Data((prefix + text + "\n").utf8)
        _ = DiagSessionSink.append(data)
    }
}

/// Numeric/backend-only live-caption diagnostics. Never records audio, decoded text,
/// model paths or arbitrary stderr. Append-only to this player's admitted gor diagnostic sink; dropped when the capture is unavailable.
final class LiveCaptionDiagnostics {
    let session = UUID().uuidString
    private let lock=NSRecursiveLock()
    private var pending=Data()
    private let sink:(String)->Void
    init(sink:@escaping (String)->Void = LiveCaptionDiagnostics.append) {self.sink=sink}
    func begin(model:String,threads:Int,window:Double,step:Double,language:String,vad:Bool) {
        let safeModel=String(model.filter{$0.isLetter || $0.isNumber || "-_.".contains($0)}.prefix(64))
        let safeLanguage=String(language.filter{$0.isLetter || $0=="-"}.prefix(16))
        sink("live-caption session=\(session) model=\(safeModel) threads=\(threads) window_s=\(window) step_s=\(step) language=\(safeLanguage) vad=\(vad)")
    }
    func ingest(_ data:Data) {
        lock.lock();defer{lock.unlock()}
        for byte in data {
            if byte==10 {
                let line=String(data:pending,encoding:.utf8)
                pending.removeAll(keepingCapacity:true)
                if let line {record(line)}
            } else if pending.count<4096 {pending.append(byte)}
        }
    }
    private func record(_ line:String) {
        // Numeric timing line only. Raw text/language/status lines are intentionally excluded.
        if line.hasPrefix("[dbg] whisper_full returned ") {
            let pattern = #"^\[dbg\] whisper_full returned -?[0-9]+ \(window\.size\(\)=[0-9]+, took [0-9]+ms, wf_ms_ema=-?[0-9]+ms, current_step=[0-9]+ms, tick=[0-9]+, wall=[0-9.]+s\)$"#
            if line.range(of:pattern,options:.regularExpression) != nil {
                sink("live-caption session=\(session) \(line)")
            }
        } else {
            // Reduce backend-init lines to fixed labels, no paths/device names.
            let low=line.lowercased()
            if low.contains("core ml model loaded") {sink("live-caption session=\(session) backend=coreml-loaded")}
            else if low.contains("metal"),low.contains("using") || low.contains("found device") || low.contains("loaded") {
                sink("live-caption session=\(session) backend=metal-init-observed")
            } else if low.hasPrefix("system_info:") {
                for token in ["COREML = 1","COREML = 0","METAL = 1","METAL = 0","NEON = 1"] where line.contains(token) {
                    sink("live-caption session=\(session) build-feature=\(token)")
                }
            }
        }
    }
    private static let queue=DispatchQueue(label:"gor.diag.livecaption",qos:.utility)
    private static func append(_ line:String) {
        queue.async {
            let data=Data(("\(Date().timeIntervalSince1970) \(line)\n").utf8)
            _ = DiagSessionSink.append(data)
        }
    }
}

/// Read-only display headroom diagnostics. No video or UI state is changed.
enum DisplayHeadroomDiag {
    private static var observers:[NSObjectProtocol]=[]
    static func line(reason:String,index:Int,potential:Double,current:Double)->String {
        String(format:"display-edr reason=%@ screen=%d potential=%.3f current=%.3f",reason,index,potential,current)
    }
    static func start() {
        guard observers.isEmpty else {return}
        record("launch")
        for name in [NSApplication.didChangeScreenParametersNotification,NSWindow.didChangeScreenNotification] {
            observers.append(NotificationCenter.default.addObserver(forName:name,object:nil,queue:.main) {_ in record("screen-change")})
        }
    }
    private static func record(_ reason:String) {
        for (index,screen) in NSScreen.screens.enumerated() {
            NSLog("[gor] %@",line(reason:reason,index:index,
                potential:Double(screen.maximumPotentialExtendedDynamicRangeColorComponentValue),
                current:Double(screen.maximumExtendedDynamicRangeColorComponentValue)))
        }
    }
}

// MARK: - Session traces

/// Normal-session numeric A/V diagnostics only. No paths, titles, device names or media content.
final class AVSessionTrace {
    static let shared=AVSessionTrace()
    private var samples:[[String:Any]]=[]
    private var lastAt=0.0
    func sample(_ props:[String:Any],stereo:Bool) {
        PlaybackCacheTrace.sample(props); let now=ProcessInfo.processInfo.systemUptime
        guard now-lastAt>=1 else {return};lastAt=now
        var row:[String:Any] = ["t":now,"stereo":stereo]
        for key in ["avsync","total-avsync-change","frame-drop-count","decoder-frame-drop-count",
                    "vo-delayed-frame-count","mistimed-frame-count","time-pos","audio-delay","speed",
                    "estimated-vf-fps","display-fps","paused-for-cache","pause","seeking"] {
            if let n=props[key] as? NSNumber {row[key]=n}
        }
        // Only known nonprivate enum states, never an arbitrary returned string.
        if let sync=props["video-sync"] as? String,["audio","display-resample","display-resample-vdrop","display-resample-desync","display-tempo","display-vdrop","display-adrop","display-desync","desync"].contains(sync) {row["video-sync"]=sync}
        samples.append(row)
        if samples.count>300 {samples.removeFirst(samples.count-300)}
    }
    /// 199bi aux admission: the trace lands in this player's OWN admitted
    /// av-session.jsonl via the context's allowlisted writeAux (one sink per
    /// name, helper-enforced cap). No Application Support fallback and no file
    /// at all without admission; each JSON row carries the existing player id.
    @discardableResult func writeOnQuit()->URL? {
        guard !samples.isEmpty,let context=PlayerSessionContext.shared else{return nil}
        do {
            let pid=context.rawRoot.lastPathComponent
            let text=try samples.map {row->String in
                var tagged=row;tagged["player"]=pid
                return String(data:try JSONSerialization.data(withJSONObject:tagged,options:.sortedKeys),encoding:.utf8)!
            }.joined(separator:"\n")+"\n"
            guard context.writeAux(name:"av-session.jsonl",data:Data(text.utf8)) else{return nil}
            return context.rawRoot.appendingPathComponent("av-session.jsonl")
        } catch{return nil}
    }
}

final class CommandLatencyTrace {
    static let shared=CommandLatencyTrace()
    private let lock=NSLock()
    private var rows:[[String:Any]]=[]
    func record(kind:String,queuedMS:Double,sendMS:Double) {
        lock.lock();defer{lock.unlock()}
        rows.append(["t":ProcessInfo.processInfo.systemUptime,"kind":kind,"queueMS":queuedMS,"sendMS":sendMS])
        if rows.count>9000 {rows.removeFirst(rows.count-9000)}
    }
    func writeOnQuit() {
        lock.lock();let captured=rows;lock.unlock()
        guard !captured.isEmpty,let context=PlayerSessionContext.shared else{return}
        do {
            let pid=context.rawRoot.lastPathComponent
            let text=try captured.map {row->String in
                var tagged=row;tagged["player"]=pid
                return String(data:try JSONSerialization.data(withJSONObject:tagged,options:.sortedKeys),encoding:.utf8)!
            }.joined(separator:"\n")+"\n"
            _=context.writeAux(name:"input-session.jsonl",data:Data(text.utf8))
        } catch {}
    }
}

// Pure numeric aggregation. ps %cpu is the OS estimate, not a 10-second delta;
// short-lived children between samples are not measured. Never log comm/arguments.
enum PlaybackProcessCPU {
    static func parse(_ text: String, rootPID: Int32) -> (gor: Double, mpv: Double, ffmpeg: Double, workers: Int, other: Double) {
        var rows: [(Int32, Int32, Double, String)] = []
        for line in text.split(separator: "\n") {
            let fields = line.split(maxSplits: 3, whereSeparator: { $0 == " " || $0 == "\t" })
            if fields.count == 4, let pid = Int32(fields[0]), let parent = Int32(fields[1]), let cpu = Double(fields[2]), cpu.isFinite, cpu >= 0 {
                rows.append((pid, parent, cpu, (String(fields[3]) as NSString).lastPathComponent))
            }
        }
        var children: [Int32: [Int32]] = [:]
        for row in rows { children[row.1, default: []].append(row.0) }
        var owned: Set<Int32> = [rootPID]
        var pending: [Int32] = [rootPID]
        var cursor = 0
        while cursor < pending.count {
            let parent = pending[cursor]
            cursor += 1
            for child in children[parent] ?? [] where owned.insert(child).inserted {
                pending.append(child)
            }
        }
        // CPU percentages are nonnegative. Saturate only at Double's actual
        // representation limit so malformed huge rows never produce infinity.
        func finiteSum(_ selected: [(Int32, Int32, Double, String)]) -> Double {
            selected.reduce(0) { total, row in
                let next = total + row.2
                return next.isFinite ? next : Double.greatestFiniteMagnitude
            }
        }
        let gor = finiteSum(rows.filter { $0.0 == rootPID })
        let mpv = finiteSum(rows.filter { owned.contains($0.0) && $0.3 == "mpv" })
        // The child is matched by name, not by an exact string: a vendored or versioned binary
        // (ffmpeg-7.1, ffmpeg-gor) was invisible in this bucket and read as zero CPU while it ran at
        // 146% (owner 2026-12-11). Every other owned child is summed instead of dropped, so no owned
        // process can disappear from playback-cost.
        let ffmpegRows = rows.filter { owned.contains($0.0) && $0.3.lowercased().contains("ffmpeg") }
        let ffmpeg = finiteSum(ffmpegRows)
        let workers = ffmpegRows.count
        let otherRows = rows.filter { owned.contains($0.0) && $0.3 != "mpv" && !$0.3.lowercased().contains("ffmpeg") }
        let other = finiteSum(otherRows)
        return (gor, mpv, ffmpeg, workers, other)
    }
}

// MARK: - Vision request diagnostics (observational only)
// No compute selection, request revision, camera effect or frame cadence changes.
@available(macOS 12.0, *)
enum VisionRequestDiag {
    private static let lock = NSLock()
    private static var nextID: UInt64 = 0
    private final class WeakRequest {
        weak var value: VNRequest?
        init(_ value: VNRequest) { self.value = value }
    }
    // Bounded diagnostic identity cache. Eviction can repeat an inventory log,
    // but must never retain requests or confuse a reused object address.
    private static var inventoried: [ObjectIdentifier: WeakRequest] = [:]
    private static var inventoryOrder: [ObjectIdentifier?] = Array(repeating: nil, count: 256)
    private static var inventoryCursor = 0
    private static func firstInventory(_ request: VNRequest) -> Bool {
        let key = ObjectIdentifier(request)
        if inventoried[key]?.value === request { return false }
        if let evicted = inventoryOrder[inventoryCursor] { inventoried.removeValue(forKey: evicted) }
        inventoried[key] = WeakRequest(request)
        inventoryOrder[inventoryCursor] = key
        inventoryCursor = (inventoryCursor + 1) % inventoryOrder.count
        return true
    }
    private static var pending: [UInt64: (String, Double, Bool)] = [:]
    private static var timer: DispatchSourceTimer?
    private static func clock() -> Double { ProcessInfo.processInfo.systemUptime }
    private static func emit(_ text: String) { Diag.mediaRecord("VISION-DIAG " + text) }
    static func perform(_ handler: VNImageRequestHandler, _ requests: [VNRequest], label: String) throws {
        let started = clock()
        lock.lock(); nextID &+= 1; let id = nextID
        pending[id] = (label, started, false)
        if timer == nil {
            let t = DispatchSource.makeTimerSource(queue: DispatchQueue(label: "gor.vision.diagnostic"))
            t.schedule(deadline: .now() + 1, repeating: 1)
            t.setEventHandler { checkSlow() }; timer = t; t.resume()
        }
        let newRequests = requests.filter { firstInventory($0) }
        lock.unlock()
        emit("start id=\(id) label=\(label) uptime=\(started) count=\(requests.count)")
        for request in newRequests { inventory(request, label: label) }
        var result = "ok"
        defer {
            let ended = clock()
            lock.lock()
            pending.removeValue(forKey: id)
            if pending.isEmpty {
                timer?.cancel()
                timer = nil
            }
            lock.unlock()
            emit("end id=\(id) label=\(label) uptime=\(ended) elapsed_s=\(ended-started) result=\(result)")
        }
        do { try handler.perform(requests) }
        catch { result = "error-\((error as NSError).domain)-\((error as NSError).code)"; throw error }
    }
    private static func checkSlow() {
        let now = clock(); var rows: [String] = []
        lock.lock()
        for (id, item) in pending where !item.2 && now-item.1 >= 2 {
            rows.append("slow id=\(id) label=\(item.0) elapsed_s=\(now-item.1) threshold_s=2")
            pending[id] = (item.0, item.1, true)
        }
        lock.unlock(); for row in rows { emit(row) }
    }
    private static func inventory(_ request: VNRequest, label: String) {
        emit("request label=\(label) type=\(type(of:request)) revision=\(request.revision) cpuOnly=\(request.usesCPUOnly) background=\(request.preferBackgroundProcessing)")
        if #available(macOS 14.0, *) {
            do {
                let stages = try request.supportedComputeStageDevices
                for (stage, devices) in stages {
                    let configured = request.computeDevice(for: stage).map { String(describing: $0) } ?? "system-default-not-observable"
                    emit("compute label=\(label) stage=\(stage) supported=\(devices.map { String(describing:$0) }.joined(separator:",")) configured=\(configured) executed_device=not-exposed")
                }
            } catch { emit("compute label=\(label) supported-query-error=\((error as NSError).code)") }
        } else { emit("compute label=\(label) stage-query=unavailable-before-macOS14 executed_device=not-exposed") }
    }
    static func camera(_ device: AVCaptureDevice) {
        let dimensions = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
        let centerStage: String; if #available(macOS 12.3, *) { centerStage = String(device.isCenterStageActive) } else { centerStage = "unavailable-before-macOS12.3" }
        emit("camera type=\(device.deviceType.rawValue) model=\(device.modelID) format=\(dimensions.width)x\(dimensions.height) minDuration=\(CMTimeGetSeconds(device.activeVideoMinFrameDuration)) maxDuration=\(CMTimeGetSeconds(device.activeVideoMaxFrameDuration)) portraitActive=\(device.isPortraitEffectActive) portraitSupported=\(device.activeFormat.isPortraitEffectSupported) centerStageActive=\(centerStage) face_attributes=private-system-request-not-observable")
    }
}


/// Lua emits these already-bounded records through mpv's existing stdout pipe.
/// All actual shared-file writes then use the same flock-protected descriptor
/// path as native diagnostics. No shell helper or per-record process is used.
enum SharedDiagnosticRecord {
    static let cap: UInt64 = 20 * 1024 * 1024
    static let marker = "GOR_DIAG_RECORD "
    static func payload(from line: String) -> Data? {
        guard let range = line.range(of: marker) else { return nil }
        let text = line[range.upperBound...].replacingOccurrences(of: "\r", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
        return Data((String(text.prefix(4096)) + "\n").utf8.prefix(16385))
    }
}


///195t B: original shared raw paths, with the existing in-place byte caps.
/// ZIP reads never delete these shared logs. StagedRunPaths owns test isolation.
enum SessionLogPaths {
    static let names: Set<String> = ["gor_diag.log","gor_direct.log","gor_sample.txt","gor_mpv_sample.txt","gor_camera_helper_sample.txt","wt_full.log","photon-grain-size.log","photon-grain-doc.log","gor-quit-debug.log"]
    static let root = URL(fileURLWithPath:"/tmp",isDirectory:true)
    static func path(_ original:String)->String { original }

    /// App-wide row seam (199bi item 2): app-level records (session marker,
    /// engine route rows) enter here exactly once — never copied twice and
    /// never written to a global shared file. The row carries THIS player's
    /// existing id (trailing field; rawRoot.lastPathComponent == allocate()'s
    /// player_id) and the core helper fans it out to app.log in every open
    /// player's dir; per-target attribution is the helper's job.
    @discardableResult
    static func appendAppRow(_ data: Data) -> Bool {
        PlayerSessionContext.appendAppRow(DiagSessionSink.tagged(data))
    }

    /// Final-close entry for the player capture: drains the per-player
    /// diagnostic sink (fsync, helper status commit, queue-drained barrier).
    /// Matches the ()throws->Void drainDiagnostics closure of
    /// PlayerSessionContext.finishAfterProducerShutdown. After return, appends
    /// are refused. Throws on a retryable drain failure; with no capture it is
    /// a no-op success, so a nil capture never stops playback or close.
    static func drainPlayerCapture() throws { try DiagSessionSink.drain() }
}


/// Session wiring (199bi): every gor diagnostic append goes to the ONE
/// admitted native sink ("gor_diag.log", 20MiB per player with sink-side
/// head+tail truncation) under the exact PlayerSessionContext.rawRoot,
/// through the context's already-registered diagnostic producer — no
/// duplicate registration, no second owner of the admitted file. There is NO
/// global shared-log fallback: when the capture is unavailable (nil
/// context), the admission is refused, or the sink is drained, the row is
/// dropped and playback is never affected. Admission is lazy-once and
/// sticky: the helper is contacted at the first append, never per row.
enum DiagSessionSink {
    static let name = "gor_diag.log"
    private static let lock = NSLock()
    private enum State {
        case pending                        // no append and no drain yet
        case ready(PlayerSessionNativeSink) // admitted, accepting rows
        case refused                        // nil capture or refused admission; sticky
        case drained                        // final close ran; all appends refused
    }
    nonisolated(unsafe) private static var state: State = .pending

    /// 199bi row ownership: structured diag rows carry this player's existing
    /// deterministic id — rawRoot.lastPathComponent is allocate()'s
    /// player_id (the session dir identity, verified in
    /// player_session_logs.py: path=parent/identity, root=str(path)). No new
    /// id or allocator. Raw mpv/WT byte chunks never pass through here, so no
    /// binary/UTF8 framing is touched. The tag is a trailing key=value field
    /// so prefix-based cutters (timestamps at column 0) keep working.
    static func tagged(_ data: Data) -> Data {
        guard let context = PlayerSessionContext.shared else { return data }
        let tag = Data(" player=\(context.rawRoot.lastPathComponent)".utf8)
        var out = data
        if out.last == 0x0A { out.insert(contentsOf: tag, at: out.count - 1) }
        else { out.append(tag) }
        return out
    }

    /// Serialized state resolution only; the sink's own serial queue owns the
    /// write. The lock is never held across a disk write.
    @discardableResult
    static func append(_ data: Data) -> Bool {
        lock.lock()
        switch state {
        case .refused, .drained:
            lock.unlock()
            return false
        case .pending:
            guard let context = PlayerSessionContext.shared else {
                state = .refused
                lock.unlock()
                return false
            }
            let producer = context.adapter.diagnostic
            do {
                let sink = try context.makeSink(name: name, producer: producer, acknowledgeDrain: {
                    try context.observe("queue-drained", producer: producer)
                })
                state = .ready(sink)
            } catch {
                state = .refused
                lock.unlock()
                return false
            }
        case .ready:
            break
        }
        guard case .ready(let sink) = state else { lock.unlock(); return false }
        lock.unlock()
        // .capReached means this row landed in the sink's bounded head+tail
        // compaction, not as a full row; a drained/closed sink throws. Both
        // are a dropped row for the caller, never a playback failure.
        return (try? sink.append(tagged(data))) == .accepted
    }

    /// Final close (SessionLogPaths.drainPlayerCapture): fsync the admitted
    /// file, commit cap/io status to the helper, then acknowledge the
    /// queue-drained barrier. After a successful drain every later append is
    /// refused and no new sink is created. A failed drain throws and stays
    /// retryable; the sink itself already refuses further appends once its
    /// close began. With no capture or a never-used sink the drain is
    /// vacuous: the barrier is still acknowledged so the session can finish.
    static func drain() throws {
        lock.lock()
        switch state {
        case .drained:
            lock.unlock()
            return
        case .refused, .pending:
            // Admission never happened or no row was ever appended: no sink is
            // created just to drain; the barrier is acknowledged vacuously so
            // the session can finish.
            state = .drained
            lock.unlock()
            if let context = PlayerSessionContext.shared {
                try? context.observe("queue-drained", producer: context.adapter.diagnostic)
            }
            return
        case .ready(let sink):
            lock.unlock()
            try sink.drain()
            lock.lock()
            state = .drained
            lock.unlock()
        }
    }
}

#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

/// Byte guards for diagnostic/cache writers. Existing legacy files are never
/// rotated or deleted here. An oversized old log simply receives no new bytes.
enum BoundedDiskWriter {
    static let logCap:UInt64=10*1024*1024
    @discardableResult static func append(_ data:Data,to url:URL,cap:UInt64=logCap)->Bool {
        guard UInt64(data.count)<=cap else {return false}
        let fd=open(url.path,O_CREAT|O_WRONLY|O_APPEND|O_NOFOLLOW|O_NONBLOCK,mode_t(0o600));guard fd>=0 else {return false}
        defer {_ = flock(fd,LOCK_UN);close(fd)}
        guard flock(fd,LOCK_EX)==0 else {return false}
        var s=stat();guard fstat(fd,&s)==0,s.st_nlink==1,(s.st_mode & S_IFMT)==S_IFREG,UInt64(max(0,s.st_size))+UInt64(data.count)<=cap else {return false}
        return data.withUnsafeBytes {raw in
            var at=0
            while at<raw.count {
                let n=write(fd,raw.baseAddress!.advanced(by:at),raw.count-at)
                if n<0 && errno==EINTR {continue};if n<=0 {return false};at+=n
            }
            return true
        }
    }
    /// New versioned subdirectory only; legacy siblings remain untouched. No
    /// pruning: full stores stop accepting diagnostic/cache copies. Successful
    /// callers still hold the original bytes in memory, so rendering is intact.
    @discardableResult static func save(_ data:Data,name:String,under parent:URL,cap:UInt64,entries:Int=256)->URL? {
        guard entries >= 0,!name.isEmpty,name==URL(fileURLWithPath:name).lastPathComponent,!name.hasPrefix("."),UInt64(data.count)<=cap else {return nil}
        let fm=FileManager.default,root=parent.appendingPathComponent("bounded-v1",isDirectory:true)
        let existed=fm.fileExists(atPath:root.path)
        if !existed {
            do {try fm.createDirectory(at:root,withIntermediateDirectories:true);try Data("gor-bounded-v1".utf8).write(to:root.appendingPathComponent(".owner"),options:.withoutOverwriting)}catch {return nil}
        }
        guard DepthCacheBudget.plainDirectory(root),DepthCacheBudget.plainFile(root.appendingPathComponent(".owner")),(try? String(contentsOf:root.appendingPathComponent(".owner"),encoding:.utf8))=="gor-bounded-v1" else {return nil}
        return try? DepthCacheBudget.withLock(root) {
            let all=try fm.contentsOfDirectory(at:root,includingPropertiesForKeys:nil)
            let dest=root.appendingPathComponent(name)
            guard !fm.fileExists(atPath:dest.path),max(0,all.count-2)<entries,try DepthCacheBudget.bytes(root)+UInt64(data.count)<=cap else {throw DepthCacheBudget.Failure.quota}
            let fd=open(dest.path,O_CREAT|O_EXCL|O_WRONLY|O_NOFOLLOW,mode_t(0o600));guard fd>=0 else {throw DepthCacheBudget.Failure.unsafe}
            // Keep the exclusive O_NOFOLLOW descriptor through the write. Reopening
            // its pathname would allow a rename/symlink race after validation.
            do {let h=FileHandle(fileDescriptor:fd,closeOnDealloc:false);defer {try? h.close()};try h.write(contentsOf:data)}catch {try? fm.removeItem(at:dest);throw error}
            return dest
        }
    }
}


// Called on the poll consumer's main queue. One numeric record/second at most.
// These are observed cache samples, not the configured cache target.
enum PlaybackCacheTrace {
    private static var lastAt = -Double.infinity
    static func sample(_ props: [String: Any], now: Double = ProcessInfo.processInfo.systemUptime) {
        guard now - lastAt >= 1,
              let cache = props["demuxer-cache-duration"] as? NSNumber,
              cache.doubleValue.isFinite, cache.doubleValue >= 0 else { return }
        lastAt = now
        let position = (props["time-pos"] as? NSNumber)?.doubleValue ?? -1
        let paused = (props["paused-for-cache"] as? NSNumber)?.intValue ?? -1
        let state = props["demuxer-cache-state"] as? [String: Any]
        let totalBytes = (state?["total-bytes"] as? NSNumber)?.int64Value ?? -1
        let fwBytes = (state?["fw-bytes"] as? NSNumber)?.int64Value ?? -1
        if totalBytes >= 0 { RunForensics.setGauge("mpv_demux_bytes", totalBytes) }
        let utcMS = Int64(Date().timeIntervalSince1970 * 1000)
        ThreadCpuDiag.recordPlaybackDecode(String(format: "[playback-cache] utc_ms=%lld position_s=%.3f cache_s=%.3f paused_for_cache=%d cache_total_bytes=%lld cache_fw_bytes=%lld", utcMS, position.isFinite ? position : -1, cache.doubleValue, paused, totalBytes, fwBytes))
    }
}

/// Engine route record: one bounded row per player open and per engine switch, fanned out through the app-row
/// seam to every open player's app.log so collection can show requested/active at every transition. Typed fields only.
enum GorEngineRecord {
    static let engines: Set<String> = ["mpv", "gorav"]
    static let events: Set<String> = ["open", "switch"]
    static let origins: Set<String> = ["menu", "environment", "saved", "default"]
    /// Returns nil for an unknown event, engine or origin: a malformed record is refused, never guessed.
    /// Raw selection inputs as recorded (nil -> "none"); anything outside [a-z0-9_-] or longer than 16 becomes "invalid".
    static func value(_ raw: String?) -> String {
        guard let raw, !raw.isEmpty else { return "none" }
        let ok = raw.count <= 16 && raw.allSatisfy { ($0.isLowercase && $0.isLetter && $0.isASCII) || ($0.isNumber && $0.isASCII) || $0 == "_" || $0 == "-" }
        return ok ? raw : "invalid"
    }
    static func line(event: String, requested: String, active: String, origin: String? = nil, env: String? = nil, saved: String? = nil, menuOverride: String? = nil, fallback: String? = nil, at date: Date = Date()) -> String? {
        guard events.contains(event), engines.contains(requested), engines.contains(active) else { return nil }
        if let origin, !origins.contains(origin) { return nil }
        let formatter = DateFormatter(); formatter.dateFormat = "HH:mm:ss.SSS"
        var text = "\(formatter.string(from: date)) [GOR-ENGINE] event=\(event) requested=\(requested) active=\(active)"
        if let origin { text += " origin=" + origin }
        if origin != nil { text += " env=" + value(env) + " saved=" + value(saved) + " override=" + value(menuOverride) }
        if let fallback, !fallback.isEmpty {
            let safe = fallback.map { $0.isLetter || $0.isNumber ? $0 : "_" }
            text += " fallback=" + String(safe.prefix(64))
        }
        return text
    }
    @discardableResult
    static func write(event: String, requested: String, active: String, origin: String? = nil, env: String? = nil, saved: String? = nil, menuOverride: String? = nil, fallback: String? = nil) -> Bool {
        GorSessionMarker.reemit()
        guard let text = line(event: event, requested: requested, active: active, origin: origin, env: env, saved: saved, menuOverride: menuOverride, fallback: fallback) else { return false }
        return SessionLogPaths.appendAppRow(Data((text + "\n").utf8))
    }
}

/// Session marker: written at launch through the app-row seam (fanned out to per-player app.log, mirrored to gor_direct.log by the caller's print)
/// and re-emitted before every engine record, so a cut or trim of the shared file keeps it findable.
/// Collection binds a cut to the marker whose pid and launch time match the real process and whose
/// build matches the installed build-id.
enum GorSessionMarker {
    private static let lock = NSLock()
    // Every read and write of `current` is protected by lock; the disk append is not under the lock (re-entrancy, see write()).
    nonisolated(unsafe) private static var current: String?
    private static func isHex(_ value: String, _ count: Int) -> Bool {
        value.count == count && value.allSatisfy { $0.isHexDigit && !$0.isUppercase }
    }
    static func line(pid: Int32, launchEpoch: Int, launchID: String, build: String, tree: String) -> String? {
        guard pid > 0, launchEpoch > 0, isHex(launchID, 32),
              build == "unknown" || isHex(build, 64), tree == "unknown" || isHex(tree, 40) else { return nil }
        return "[GOR-SESSION] pid=\(pid) launch_epoch=\(launchEpoch) launch_id=\(launchID) build=\(build) tree=\(tree)"
    }
    private static func append(_ text: String) -> Bool {
        SessionLogPaths.appendAppRow(Data((text + "\n").utf8))
    }
    /// Returns the line that was written so the caller can mirror it to stdout (gor_direct.log).
    static func write(build: String, tree: String, at date: Date = Date()) -> String? {
        let id = UUID().uuidString.replacingOccurrences(of: "-", with: "").lowercased()
        guard let text = line(pid: getpid(), launchEpoch: Int(date.timeIntervalSince1970), launchID: id,
                              build: isHex(build, 64) ? build : "unknown", tree: isHex(tree, 40) ? tree : "unknown") else { return nil }
        lock.lock(); current = text; lock.unlock()   // never held across the append (owner hang report 2026-12-06 22:49: the append runs a helper process and waits on the main thread, a nested reemit on the same thread then deadlocked on this lock)
        _ = append(text); return text
    }
    /// Same launch_id, same line: the cut starts at the earliest copy, so re-emission never shortens it.
    static func reemit() {
        lock.lock(); let text = current; lock.unlock()   // the lock is not held across the append, see write()
        if let text { _ = append(text) }
    }
}

// MARK: - GeomTrace.swift
/// Opt-in geometry trace for fullscreen root diagnosis. Off unless env GOR_TRACE_GEOM=1.
/// Writes only sizes/counts (never titles, URLs or keys) to Application Support/gor/geom_trace.log.
enum GeomTrace {
    static let on = ProcessInfo.processInfo.environment["GOR_TRACE_GEOM"] == "1"
    private static let q = DispatchQueue(label: "gor.geomtrace")
    // Change-gated variant for 4 Hz call sites (HUD layout/crop bounds): logs
    // only when the rendered message for a tag differs from the last logged one.
    // Call sites are main-thread only (applyVideoFrame, layoutPhotonHUD, scroll).
    private static var lastLogged = [String: String]()
    static func logChanged(_ tag: String, _ message: String) {
        guard on, lastLogged[tag] != message else { return }
        lastLogged[tag] = message
        log(tag, message)
    }
    /// Blink measurement output. Unlike log(), it does not need the GOR_TRACE_GEOM environment variable: a normal
    /// launch never sets it, so Shift+E measured nothing for the owner. It only runs while the owner has turned
    /// the blink measurement on, and writes its own file next to geom_trace.log.
    private static var blinkLogStopped = false // accessed only on q
    /// `session` is the blink session id of this opt-in. Lines enqueued while it is current carry it; a failure of an
    /// older session neither stops the newer log nor reaches the controller as a current failure (the controller also
    /// re-checks the id under the tracker lock before it turns anything off).
    private static let genLock = NSLock()
    private static var currentGen: UInt64 = 0          // guarded by genLock; read at enqueue time
    static func beginBlinkLog(session: UInt64, onFailure: @escaping (UInt64, String) -> Void) {
        genLock.lock(); currentGen = session; genLock.unlock()
        q.async { blinkQGen = session; blinkLogStopped = false; blinkLogFailure = onFailure }
    }
    private static var blinkQGen: UInt64 = 0          // accessed only on q
    private static var blinkLogFailure: ((UInt64, String) -> Void)? // accessed only on q
    private static func stopBlinkLog(_ reason: String, gen: UInt64) {
        guard gen == blinkQGen else { return }          // stale line of an older session: ignore
        blinkLogStopped = true
        let callback = blinkLogFailure
        DispatchQueue.main.async { callback?(gen, reason) }
    }
    /// Appends one line to blink_trace.log (append only, 8 MiB cap, no truncation). Returns nil on success or the
    /// failure reason. Must run on q.
    private static func appendBlinkLine(_ line: String) -> String? {
        guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?.appendingPathComponent("gor") else {
            return "blink measurement unavailable: no log directory"
        }
        do {
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let p = dir.appendingPathComponent("blink_trace.log")
            // Append only, bounded across sessions. No truncation, rotation or deletion.
            if !FileManager.default.fileExists(atPath: p.path) {
                guard FileManager.default.createFile(atPath: p.path, contents: nil) else {
                    return "blink measurement unavailable: cannot create log"
                }
            }
            let attributes = try FileManager.default.attributesOfItem(atPath: p.path)
            let size = (attributes[.size] as? NSNumber)?.intValue ?? 0
            guard size + line.utf8.count <= 8 * 1024 * 1024 else {
                return "blink measurement stopped: log full (8 MiB), existing samples preserved"
            }
            let h = try FileHandle(forWritingTo: p)
            defer { try? h.close() }
            try h.seekToEnd()
            try h.write(contentsOf: Data(line.utf8))
        } catch {
            return "blink measurement unavailable: log write failed; existing samples preserved"
        }
        return nil
    }
    static func logBlink(_ f: @autoclosure () -> String) {
        let line = String(format: "%.3f blinkTrace %@\n", Date().timeIntervalSince1970, f())
        genLock.lock(); let gen = currentGen; genLock.unlock()
        q.async {
            guard gen == blinkQGen, !blinkLogStopped else { return }   // a line of an older session is dropped, not written into the new one
            if let reason = appendBlinkLine(line) { stopBlinkLog(reason, gen: gen) }
        }
    }
    /// Session summary row. Unlike logBlink it never stops the log and never calls the failure callback (no recursion):
    /// if the log is stopped, full or failing it reports "unavailable" instead, otherwise "written".
    static func logBlinkSummary(_ f: @autoclosure () -> String, unavailable: @escaping (String) -> Void, written: @escaping () -> Void) {
        let line = String(format: "%.3f blinkTrace %@\n", Date().timeIntervalSince1970, f())
        q.async {
            if blinkLogStopped {
                DispatchQueue.main.async { unavailable("unavailable (blink log stopped or full)") }
                return
            }
            if let reason = appendBlinkLine(line) {
                DispatchQueue.main.async { unavailable("unavailable (\(reason))") }
            } else {
                DispatchQueue.main.async { written() }
            }
        }
    }
    static func log(_ tag: String, _ f: @autoclosure () -> String) {
        guard on else { return }
        let line = String(format: "%.3f %@ %@\n", Date().timeIntervalSince1970, tag, f())
        q.async {
            guard let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?.appendingPathComponent("gor") else { return }
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let p = dir.appendingPathComponent("geom_trace.log")
            _ = BoundedDiskWriter.append(Data(line.utf8),to:p)
        }
    }
}
// MARK: - DiagHardeningCore.swift

// A6 log hardening, pure core (Foundation only, no Darwin APIs). Formats follow the A6 spec relayed by main
// (a6-log-hardening-spec-f7c6a2d8.md). Items the spec leaves open are marked "design" below.

// MARK: - DiagSessionJournal
/// `[GOR-SESSION]` journal lines in app.log. The launch line keeps its existing shape; the clean-exit line is new.
public enum DiagSessionJournal {
    public static let tag = "[GOR-SESSION]"
    public static func cleanExitLine(pid: Int32, epoch: Int64) -> String { "\(tag) pid=\(pid) clean-exit epoch=\(epoch)" }

    private static func field(_ key: String, in line: String) -> String? {
        for part in line.split(separator: " ") where part.hasPrefix(key + "=") { return String(part.dropFirst(key.count + 1)) }
        return nil
    }
    public struct Previous: Equatable { public let pid: Int32; public let launchEpoch: String?; public let launchLineIndex: Int }

    /// The last launch line of a pid other than `currentPid` that has no clean-exit line for that pid anywhere after its launch line.
    /// nil when the previous session exited cleanly or no earlier session exists.
    public static func previousUnclean(appLog: [String], currentPid: Int32) -> Previous? {
        var launches: [(Int, Int32, String?)] = []
        var clean = Set<Int32>()
        for (i, l) in appLog.enumerated() where l.hasPrefix(tag) {
            guard let p = field("pid", in: l).flatMap({ Int32($0) }) else { continue }
            if l.contains(" clean-exit") { clean.insert(p) }
            else if field("launch_epoch", in: l) != nil { launches.append((i, p, field("launch_epoch", in: l))) }
        }
        guard let last = launches.last(where: { $0.1 != currentPid }) else { return nil }
        return clean.contains(last.1) ? nil : Previous(pid: last.1, launchEpoch: last.2, launchLineIndex: last.0)
    }

    /// The last `mem:` line written between the previous session's launch line and the next launch line (design: lines carry no pid, so the
    /// session is delimited by journal launch lines). nil when none.
    public static func lastMemLine(appLog: [String], previous: Previous) -> String? {
        var end = appLog.count
        for i in (previous.launchLineIndex + 1)..<max(previous.launchLineIndex + 1, appLog.count)
        where appLog[i].hasPrefix(tag) && field("launch_epoch", in: appLog[i]) != nil { end = i; break }
        guard previous.launchLineIndex + 1 < end else { return nil }
        return appLog[(previous.launchLineIndex + 1)..<end].last(where: { $0.contains("mem:") })
    }
}

// MARK: - DiagMemLine
/// The `mem:` line: fixed field order, a missing value prints `-`, the key is never dropped.
public enum DiagMemLine {
    public static let keys = ["footprint_mb", "resident_mb", "virtual_mb", "cap_count", "cap_bytes_cum", "cap_drops", "sink_bytes",
                              "vjson_count", "vjson_bytes", "drain_iters", "sampler_ring", "tap_bytes", "cache_bytes", "mpv_demux_bytes"]
    /// `caches` renders as name=bytes pairs joined by commas, sorted by name (design: sort for a diff-able line); empty prints `-`.
    public static func render(_ values: [String: String], caches: [String: Int64] = [:]) -> String {
        var v = values
        if !caches.isEmpty { v["cache_bytes"] = caches.keys.sorted().map { "\($0)=\(caches[$0]!)" }.joined(separator: ",") }
        return "mem: " + keys.map { "\($0)=\(v[$0].flatMap { $0.isEmpty ? nil : $0 } ?? "-")" }.joined(separator: " ")
    }
}

// MARK: - DiagMemWarn
/// Early warning. Fires while footprint > 15% of physical RAM or > 2x the post-warmup baseline (median of the first 6 samples).
/// One `mem-warn` line per minute while above; one `mem-warn cleared` line on the way down.
public final class DiagMemWarn: @unchecked Sendable {
    private let physicalMB: Double
    private var first: [Double] = []
    private var baseline: Double?
    private var above = false
    private var lastWarnAt: Double?
    private let lock = NSLock()
    public init(physicalRAMMB: Double) { physicalMB = physicalRAMMB }

    public func sample(footprintMB: Double, residentMB: Double, virtualMB: Double, now: Double) -> String? {
        lock.lock(); defer { lock.unlock() }
        if baseline == nil {
            first.append(footprintMB)
            if first.count == 6 { let s = first.sorted(); baseline = (s[2] + s[3]) / 2 }
        }
        var fired: [String] = []
        if footprintMB > physicalMB * 0.15 { fired.append("ram15pct") }
        if let b = baseline, footprintMB > 2 * b { fired.append("baseline2x") }
        let nums = "footprint_mb=\(Int(footprintMB)) resident_mb=\(Int(residentMB)) virtual_mb=\(Int(virtualMB))"
        if fired.isEmpty {
            guard above else { return nil }
            above = false; lastWarnAt = nil
            return "mem-warn cleared \(nums)"
        }
        above = true
        if let l = lastWarnAt, now - l < 60 { return nil }
        lastWarnAt = now
        return "mem-warn \(nums) threshold=\(fired.joined(separator: "+"))"
    }
}

// MARK: - DiagLineFile
/// Append-only line file. Each line is one write(2) call (no user-space buffering, so a kill loses at most the line in flight).
/// At the cap the oldest whole lines are dropped. Design: the drop writes a temp file of the kept whole lines and renames it over
/// the original, so a kill mid-drop leaves either the old or the new file, never a cut line.
public final class DiagLineFile: @unchecked Sendable {
    public let url: URL
    public let capBytes: Int
    public let maxLines: Int?
    private let lock = NSLock()
    public init(url: URL, capBytes: Int, maxLines: Int? = nil) { self.url = url; self.capBytes = capBytes; self.maxLines = maxLines }

    @discardableResult public func append(_ line: String) -> Bool {
        lock.lock(); defer { lock.unlock() }
        let one = line.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "\r", with: " ") + "\n"
        let data = Array(one.utf8)
        guard data.count <= capBytes else { return false }
        trimIfNeeded(adding: data.count)
        let fd = open(url.path, O_CREAT | O_WRONLY | O_APPEND | O_NOFOLLOW, 0o600)
        guard fd >= 0 else { return false }
        defer { close(fd) }
        return data.withUnsafeBytes { write(fd, $0.baseAddress, data.count) } == data.count
    }

    public func lines() -> [String] {
        lock.lock(); defer { lock.unlock() }
        return readLines()
    }
    private func readLines() -> [String] {
        guard let d = try? Data(contentsOf: url), var s = String(data: d, encoding: .utf8) else { return [] }
        if s.hasSuffix("\n") { s.removeLast() } else if let i = s.lastIndex(of: "\n") { s = String(s[..<i]) } else { return [] }  // drop an unterminated tail
        return s.isEmpty ? [] : s.components(separatedBy: "\n")
    }
    private func trimIfNeeded(adding n: Int) {
        let size = ((try? FileManager.default.attributesOfItem(atPath: url.path)[.size]) as? Int) ?? 0
        let existing = size > 0 ? readLines() : []
        let overBytes = size + n > capBytes
        let overLines = maxLines.map { existing.count + 1 > $0 } ?? false
        guard overBytes || overLines else { return }
        var kept = existing
        var bytes = kept.reduce(0) { $0 + $1.utf8.count + 1 }
        while !kept.isEmpty && (bytes + n > capBytes || (maxLines.map { kept.count + 1 > $0 } ?? false)) {
            bytes -= kept.removeFirst().utf8.count + 1
        }
        let tmp = url.appendingPathExtension("tmp")
        let out = kept.isEmpty ? Data() : Data((kept.joined(separator: "\n") + "\n").utf8)
        guard (try? out.write(to: tmp)) != nil else { return }
        _ = rename(tmp.path, url.path)
    }
}

// MARK: - DiagHeadTail
/// Head+tail cap for the death-evidence file: keeps the first and last whole lines, with one marker line for the cut.
public enum DiagHeadTail {
    public static func trim(_ lines: [String], capBytes: Int) -> [String] {
        func size(_ a: [String]) -> Int { a.reduce(0) { $0 + $1.utf8.count + 1 } }
        guard size(lines) > capBytes else { return lines }
        var head: [String] = [], tail: [String] = []
        var used = 0
        var i = 0, j = lines.count - 1
        let marker = { (n: Int) in "... \(n) lines cut ..." }
        let budget = capBytes - marker(lines.count).utf8.count - 1
        while i <= j {
            let hl = lines[i].utf8.count + 1
            if used + hl > budget / 2 + (used == 0 ? 0 : 0) { break }
            head.append(lines[i]); used += hl; i += 1
        }
        var tused = 0
        while j >= i {
            let tl = lines[j].utf8.count + 1
            if tused + tl > budget - used { break }
            tail.insert(lines[j], at: 0); tused += tl; j -= 1
        }
        return head + [marker(lines.count - head.count - tail.count)] + tail
    }
}

// MARK: - DiagDeathEvidence
public enum DiagLayerResult: Equatable {
    case content([String])
    case empty(permission: Bool, detail: String)   // permission denial is an empty result, never an error
}
public struct DiagEvidenceLayer {
    public let name: String
    public let run: () -> DiagLayerResult
    public init(name: String, run: @escaping () -> DiagLayerResult) { self.name = name; self.run = run }
}

/// Layered collection for a previous session that has no clean-exit record. Layers run in the given order (spec: OSLogStore, MetricKit,
/// DiagnosticReports .ips, floor). Always emits: previous pid, "clean-exit absent", the last mem: line, a per-layer note, and the first
/// non-empty layer's content. Nothing is invented: an empty layer is noted as permission vs no-record.
public enum DiagDeathEvidence {
    public static func collect(previous: DiagSessionJournal.Previous, lastMemLine: String?, layers: [DiagEvidenceLayer]) -> [String] {
        var out = ["death-evidence previous_pid=\(previous.pid) clean-exit absent",
                   "death-evidence last_mem " + (lastMemLine ?? "none found for pid \(previous.pid)")]
        var firstContent: (String, [String])?
        for (n, layer) in layers.enumerated() {
            switch layer.run() {
            case .content(let c) where !c.isEmpty:
                out.append("death-evidence layer\(n + 1) \(layer.name): \(c.count) lines")
                if firstContent == nil { firstContent = (layer.name, c) }
            case .content:
                out.append("death-evidence layer\(n + 1) \(layer.name): empty, no record")
            case .empty(let perm, let detail):
                out.append("death-evidence layer\(n + 1) \(layer.name): unavailable: \(detail) (\(perm ? "permission" : "no record"))")
            }
        }
        if let (name, c) = firstContent {
            out.append("death-evidence first non-empty layer: \(name)")
            out.append(contentsOf: c.map { "death-evidence \($0)" })
        } else {
            out.append("death-evidence no layer returned evidence")
        }
        return out
    }
}

// MARK: - DiagMemSources
/// Registry of the counter sources that feed the `mem:` line. A subsystem registers one closure per key (design: closures are read at
/// each 10 s sample on the diag queue, so they must be cheap and lock-safe). A key with no source, or a source returning nil, prints `-`.
public enum DiagMemSources {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var providers: [String: () -> String?] = [:]
    nonisolated(unsafe) private static var cacheProviders: [String: () -> Int64?] = [:]
    public static func register(_ key: String, _ provider: @escaping () -> String?) {
        precondition(DiagMemLine.keys.contains(key) && key != "cache_bytes", "unknown mem key")
        lock.lock(); providers[key] = provider; lock.unlock()
    }
    public static func registerCache(_ name: String, _ provider: @escaping () -> Int64?) {
        lock.lock(); cacheProviders[name] = provider; lock.unlock()
    }
    public static func unregisterAll() { lock.lock(); providers = [:]; cacheProviders = [:]; lock.unlock() }
    /// Renders the full line. Provider closures run outside the lock.
    public static func line(footprintMB: Double, residentMB: Double, virtualMB: Double) -> String {
        lock.lock(); let p = providers; let c = cacheProviders; lock.unlock()
        var v: [String: String] = ["footprint_mb": String(format: "%.0f", footprintMB), "resident_mb": String(format: "%.0f", residentMB),
                                   "virtual_mb": String(format: "%.0f", virtualMB)]
        for (k, f) in p { if let s = f() { v[k] = s } }
        var caches: [String: Int64] = [:]
        for (k, f) in c { if let n = f() { caches[k] = n } }
        return DiagMemLine.render(v, caches: caches)
    }
}

// MARK: - DiagForensicsNotes
/// Pure notes for the previous-run report (no Darwin).
public enum DiagForensicsNotes {
    /// Exit-status layer. A dead non-child process has no collectable wait status, so this layer states what the pid probe shows and nothing more.
    /// `killErrno` is errno from kill(pid, 0): 0 alive, 3 (ESRCH) gone, 1 (EPERM) exists but not ours.
    public static func exitStatus(pid: Int32, killErrno: Int32) -> DiagLayerResult {
        switch killErrno {
        case 3: return .content(["pid \(pid) is gone (ESRCH); exit status unavailable: not a child of this process"])
        case 0, 1: return .empty(permission: killErrno == 1, detail: "pid \(pid) still exists, so it did not die")
        default: return .empty(permission: false, detail: "pid probe returned errno \(killErrno)")
        }
    }
    /// `.ips` first line (the JSON header) plus the termination-related lines, each cut to 200 characters, at most `limit` lines in all.
    public static func ipsLines(text: String, keys: [String], limit: Int = 12) -> [String] {
        let all = text.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
        guard let first = all.first else { return [] }
        var out = ["header " + String(first.trimmingCharacters(in: .whitespaces).prefix(200))]
        for line in all.dropFirst() where keys.contains(where: { line.contains($0) }) {
            out.append(String(line.trimmingCharacters(in: .whitespaces).prefix(200)))
            if out.count >= limit { break }
        }
        return out
    }
    /// Whether the previous session had its exit hook installed (from its run-state record). nil = the record predates the field.
    public static func atexitNote(_ installed: Bool?) -> String {
        "atexit_handler=" + (installed.map { $0 ? "installed" : "absent" } ?? "unknown (record predates the field)")
    }
    /// quit-debug.log lines written by `pid` at or after `since` (epoch seconds), newest `limit` kept, original order. Line shape: `ts=<epoch> pid=<pid> ...`.
    public static func quitDebugTail(lines: [String], pid: Int32, since: Double, limit: Int = 20) -> [String] {
        var out: [String] = []
        for l in lines {
            let parts = l.split(separator: " ", maxSplits: 3, omittingEmptySubsequences: true)
            guard parts.count >= 2, parts[0].hasPrefix("ts="), parts[1] == "pid=\(pid)",
                  let ts = Double(parts[0].dropFirst(3)), ts >= since else { continue }
            out.append(String(l.prefix(300)))
        }
        return Array(out.suffix(limit))
    }
    /// First `ts=` of the tail, for ordering against other events. nil when the tail is empty.
    public static func firstTs(_ tail: [String]) -> Double? {
        tail.first.flatMap { $0.split(separator: " ").first }.flatMap { $0.hasPrefix("ts=") ? Double($0.dropFirst(3)) : nil }
    }
    /// Order of the torrent node's exit against the gor quit, from `[torrent-start-diag] ... PROCESS_TERMINATED` as noted by the dead session.
    public static func nodeOrder(nodeTerminatedAt: Double?, firstQuitTs: Double?) -> String {
        guard let n = nodeTerminatedAt else { return "torrent-node PROCESS_TERMINATED: absent (the dead session never saw the node exit)" }
        guard let q = firstQuitTs else { return "torrent-node PROCESS_TERMINATED: present, no quit began first: node died while gor was running" }
        return n < q ? "torrent-node PROCESS_TERMINATED: present, before the first quit-debug line: node died first"
                     : "torrent-node PROCESS_TERMINATED: present, at or after the first quit-debug line: gor was already quitting"
    }
    public static func wtRouteNote(_ active: Bool?) -> String {
        "wt_route_active=" + (active.map { $0 ? "true" : "false" } ?? "unknown (record predates the field)")
    }
}
// MARK: - RunForensics.swift
// Previous-run forensics: if the last gor run left no clean-quit mark, this run writes why into its own
// session diag log (previous pid, last mem: line, system memorystatus/jetsam/kill/ReportCrash lines and
// DiagnosticReports for that pid), so a systemic death arrives inside the next capture zip with no owner command.
// Also keeps a mem ring file and prints early-warning lines when the footprint crosses a share of physical RAM
// or grows fast. Observation only: nothing here changes playback, quit or update decisions; every failure is silent.

// MARK: - pure logic (Foundation only; checked by a standalone harness)
struct RunForensicsState: Codable, Equatable {
    var pid: Int32
    var startedAt: Double
    var lastMemAt: Double
    var lastMem: String
    var clean: Bool
    var bootTime: Double
    /// A6: whether this run installed its exit hook (nil in records written before the field existed).
    var atexitInstalled: Bool? = nil
    /// A6: whether the WT (webtorrent) route was active when the record was last written; nil in older records.
    var wtRouteActive: Bool? = nil
    /// A6: epoch seconds of the first `[torrent-start-diag] ... PROCESS_TERMINATED` this run saw (node exit); nil = none seen.
    var nodeTerminatedAt: Double? = nil
}

enum RunForensicsLogic {
    static let ringCapacity = 2000
    static let warnShare = 0.15
    static let baselineMultiple = 2.0
    static let warnEverySeconds = 60.0

    static func memLine(footprintMB: Double, residentMB: Double, virtualMB: Double) -> String {
        String(format: "mem: footprint_mb=%.0f resident_mb=%.0f virtual_mb=%.0f", footprintMB, residentMB, virtualMB)
    }

    /// Ring of the newest lines; never grows past `ringCapacity`.
    static func pushed(_ ring: [String], _ line: String, capacity: Int = ringCapacity) -> [String] {
        var out = ring
        out.append(line)
        if out.count > capacity { out.removeFirst(out.count - capacity) }
        return out
    }

    /// Threshold: the smaller of 15% of physical RAM and 2x the session baseline (first sample after warm-up),
    /// never below 512 MB. Above it, one mem-warn line per minute.
    static func threshold(physicalMB: Double, baselineMB: Double?) -> Double {
        var t = physicalMB > 0 ? physicalMB * warnShare : Double.greatestFiniteMagnitude
        if let b = baselineMB, b > 0 { t = min(t, b * baselineMultiple) }
        return max(t, 512)
    }

    static func warning(footprintMB: Double, physicalMB: Double, baselineMB: Double?, now: Double, lastWarnAt: Double) -> String? {
        let t = threshold(physicalMB: physicalMB, baselineMB: baselineMB)
        guard footprintMB >= t, now - lastWarnAt >= warnEverySeconds else { return nil }
        return String(format: "mem-warn: footprint_mb=%.0f threshold_mb=%.0f physical_mb=%.0f baseline_mb=%.0f", footprintMB, t, physicalMB, baselineMB ?? 0)
    }

    /// Keeps only system log lines that are about the dead pid or the memory/kill machinery; capped.
    static func relevant(_ lines: [String], pid: Int32, limit: Int = 60) -> [String] {
        let tags = ["[\(pid)]", "pid \(pid)", "pid=\(pid)", "(\(pid))"]
        let words = ["memorystatus", "jetsam", "killing", "ReportCrash", "SIGKILL", "exited", "crashed", "runningboardd", "assertion", "Sandbox", "deny"]
        var out: [String] = []
        for line in lines {
            let byPid = tags.contains { line.contains($0) }
            let byWord = words.contains { line.contains($0) } && line.contains("gor")
            if byPid || byWord { out.append(String(line.prefix(400))) }
            if out.count >= limit { break }
        }
        return out
    }

    /// Verdict from what was found. Order: explicit memory kill, crash report, reboot, else unknown.
    static func verdict(systemLines: [String], reports: [String], rebooted: Bool) -> String {
        if systemLines.contains(where: { $0.contains("memorystatus") && $0.contains("killing") }) || reports.contains(where: { $0.contains("JetsamEvent") }) { return "jetsam" }
        if reports.contains(where: { $0.hasPrefix("report gor") || $0.contains(".ips") && !$0.contains("JetsamEvent") }) { return "crash-report" }
        if rebooted { return "system-restart" }
        return "no-clean-quit-cause-not-found"
    }
}
// MARK: - end pure logic

enum RunForensics {
    private static let counterLock = NSLock()
    private static var counters: [String: Int64] = [:]
    /// Cumulative counter (thread-safe, O(1)); printed in the mem-counters line every 10 s.
    static func bump(_ key: String, _ by: Int = 1) {
        counterLock.lock(); counters[key, default: 0] += Int64(by); counterLock.unlock()
    }
    private static func countersLine() -> String {
        counterLock.lock(); let snap = counters; counterLock.unlock()
        return "mem-counters: " + snap.keys.sorted().map { "\($0)=\(snap[$0] ?? 0)" }.joined(separator: " ")
    }
    private static let queue = DispatchQueue(label: "gor.run-forensics", qos: .utility)
    private static var ring: [String] = []
    private static let ringFile = DiagLineFile(url: ringURL, capBytes: 2 * 1_048_576, maxLines: RunForensicsLogic.ringCapacity)
    private static var state: RunForensicsState?
    nonisolated(unsafe) private static var gauges: [String: Int64] = [:]
    /// Last-value gauge (thread-safe), for sources that are a level and not a running count (mpv demuxer cache bytes).
    static func setGauge(_ key: String, _ value: Int64) {
        counterLock.lock(); gauges[key] = value; counterLock.unlock()
    }
    private static func counter(_ key: String) -> String? {
        counterLock.lock(); defer { counterLock.unlock() }
        return counters[key].map(String.init)
    }
    private static func gauge(_ key: String) -> String? {
        counterLock.lock(); defer { counterLock.unlock() }
        return gauges[key].map(String.init)
    }
    /// A6 spec §5: the mem: line keys fed from the counters this build has. Keys with no producer print `-` (face sampler ring, audio tap,
    /// drain loops and named caches have no counter in this build).
    static func registerMemSources() {
        DiagMemSources.register("cap_count") { counter("capture_count") }
        DiagMemSources.register("cap_bytes_cum") { counter("capture_bytes_cumulative") }
        DiagMemSources.register("cap_drops") { counter("capture_drop_count") }
        DiagMemSources.register("sink_bytes") { counter("sink_bytes_read") }
        DiagMemSources.register("vjson_count") { counter("validate_json_count") }
        DiagMemSources.register("vjson_bytes") { counter("validate_json_bytes") }
        DiagMemSources.register("mpv_demux_bytes") { gauge("mpv_demux_bytes") }
    }

    private static var directory: URL {
        let fm = FileManager.default
        return StagedRunPaths.home(fm.homeDirectoryForCurrentUser).appendingPathComponent("Library/Logs/gor", isDirectory: true)
    }
    private static var stateURL: URL { directory.appendingPathComponent("run-state.json") }
    private static var ringURL: URL { directory.appendingPathComponent("mem-ring.log") }
    private static var reportURL: URL { directory.appendingPathComponent("previous-run.log") }

    private static func bootTime() -> Double {
        var tv = timeval(); var size = MemoryLayout<timeval>.size
        guard sysctlbyname("kern.boottime", &tv, &size, nil, 0) == 0 else { return 0 }
        return Double(tv.tv_sec)
    }

    private static func say(_ line: String) { ThreadCpuDiag.recordPlaybackDecode("prev-run: " + line) }

    /// Call once at launch. Reads the previous mark, reports in the background, then claims the mark for this run.
    static func start() {
        queue.async {
            try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let previous = (try? Data(contentsOf: stateURL)).flatMap { try? JSONDecoder().decode(RunForensicsState.self, from: $0) }
            ring = ringFile.lines()
            registerMemSources()
            let me = RunForensicsState(pid: getpid(), startedAt: Date().timeIntervalSince1970, lastMemAt: 0, lastMem: "", clean: false, bootTime: bootTime(), atexitInstalled: true)
            state = me
            writeState()
            let info = Bundle.main.infoDictionary
            let exeMtime = (try? FileManager.default.attributesOfItem(atPath: Bundle.main.executablePath ?? "")[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0
            ThreadCpuDiag.recordPlaybackDecode("session: pid=\(getpid()) started=\(fmt(me.startedAt)) bundle_version=\(info?["CFBundleShortVersionString"] as? String ?? "?") exe_mtime=\(exeMtime > 0 ? fmt(exeMtime) : "?") physical_mb=\(Int(Double(ProcessInfo.processInfo.physicalMemory) / 1_048_576)) previous_clean=\(previous.map { String($0.clean) } ?? "none")")
            atexit { RunForensics.markCleanQuit() }
            if let previous, !previous.clean, previous.pid != getpid(), kill(previous.pid, 0) != 0 {
                // log show can take many seconds: never on the serial queue the quit path waits on.
                let ringCopy = ring
                DispatchQueue.global(qos: .utility).async { report(previous, ring: ringCopy) }
            }
        }
    }

    /// Clean quit. Synchronous and bounded so it is safe from atexit and applicationWillTerminate.
    static func markCleanQuit() {
        queue.sync {
            guard var s = state else { return }
            if !s.clean {
                // A6 spec §1: the authoritative clean-exit record in the session journal (app.log), written once; best effort at exit.
                _ = SessionLogPaths.appendAppRow(Data((DiagSessionJournal.cleanExitLine(pid: s.pid, epoch: Int64(Date().timeIntervalSince1970)) + "\n").utf8))
            }
            s.clean = true
            state = s
            if let data = try? JSONEncoder().encode(s) { try? data.write(to: stateURL, options: .atomic) }
        }
    }

    /// Called with every mem: sample (10 s) with the finished spec-shape `mem:` line, and with each mem-warn line (`isMem` false).
    /// Keeps the ring file (whole-line appends, byte and line caps), the state file and the counter/children lines.
    static func noteMem(line memLine: String, isMem: Bool = true) {
        queue.async {
            let now = Date().timeIntervalSince1970
            let stamped = String(format: "%.0f ", now) + memLine
            ringFile.append(stamped)
            guard isMem else { return }
            if var s = state { s.lastMemAt = now; s.lastMem = stamped; state = s; writeState() }
            let counts = countersLine()
            ringFile.append(String(format: "%.0f ", now) + counts)
            ThreadCpuDiag.recordPlaybackDecode(counts)
            let kids = childrenLine()
            ringFile.append(String(format: "%.0f ", now) + kids)
            ThreadCpuDiag.recordPlaybackDecode(kids)
        }
    }

    /// Footprint of every direct child (mpv, ffmpeg, wt...), so gor-vs-child is visible each window. Best effort.
    private static func childrenLine() -> String {
        var pids = [pid_t](repeating: 0, count: 64)
        let bytes = proc_listchildpids(getpid(), &pids, Int32(pids.count * MemoryLayout<pid_t>.size))
        guard bytes > 0 else { return "mem-children: none" }
        var parts: [String] = []
        for pid in pids.prefix(Int(bytes) / MemoryLayout<pid_t>.size) where pid > 0 {
            var name = [CChar](repeating: 0, count: 64); proc_name(pid, &name, 64)
            var info = rusage_info_v4()
            let ok = withUnsafeMutablePointer(to: &info) { $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V4, $0) } }
            parts.append("\(String(cString: name))#\(pid)=" + (ok == 0 ? String(format: "%.0fMB", Double(info.ri_phys_footprint) / 1_048_576) : "?"))
        }
        return "mem-children: " + parts.joined(separator: " ")
    }

    /// Call when the WT route turns on or off. Observation only.
    static func setWTRouteActive(_ active: Bool) {
        queue.async { guard var s = state, s.wtRouteActive != active else { return }; s.wtRouteActive = active; state = s; writeState() }
    }
    /// Call where `[torrent-start-diag] PROCESS_TERMINATED` is printed (node exit). Keeps the first one only.
    static func noteNodeTerminated() {
        queue.async { guard var s = state, s.nodeTerminatedAt == nil else { return }; s.nodeTerminatedAt = Date().timeIntervalSince1970; state = s; writeState() }
    }
    private static var quitDebugURL: URL { directory.appendingPathComponent("quit-debug.log") }
    /// Newest bytes of quit-debug.log only (hard read cap 256 KiB), as whole lines.
    private static func quitDebugLines() -> [String] {
        guard let h = FileHandle(forReadingAtPath: quitDebugURL.path) else { return [] }
        defer { h.closeFile() }
        let size = h.seekToEndOfFile()
        let cap: UInt64 = 262_144
        h.seek(toFileOffset: size > cap ? size - cap : 0)
        var lines = String(decoding: h.readData(ofLength: Int(cap)), as: UTF8.self).split(separator: "\n").map(String.init)
        if size > cap, !lines.isEmpty { lines.removeFirst() }   // first line may be cut
        return lines
    }

    private static func writeState() {
        if let s = state, let data = try? JSONEncoder().encode(s) { try? data.write(to: stateURL, options: .atomic) }
    }

    private static func fmt(_ t: Double) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return f.string(from: Date(timeIntervalSince1970: t))
    }

    private static func report(_ p: RunForensicsState, ring: [String]) {
        var out: [String] = []
        let rebooted = p.bootTime > 0 && bootTime() > p.bootTime + 1
        out.append("pid=\(p.pid) started=\(fmt(p.startedAt)) last_mem_at=\(p.lastMemAt > 0 ? fmt(p.lastMemAt) : "none") clean_quit=false rebooted_since=\(rebooted)")
        out.append("last " + (p.lastMem.isEmpty ? "mem: none recorded" : p.lastMem))
        out.append(DiagForensicsNotes.atexitNote(p.atexitInstalled))
        out.append(DiagForensicsNotes.wtRouteNote(p.wtRouteActive))
        // Our own quit watchdog (_exit 70/71) versus an external SIGKILL: the dead pid's quit-debug lines after its start, newest 20.
        let quitTail = DiagForensicsNotes.quitDebugTail(lines: quitDebugLines(), pid: p.pid, since: p.startedAt)
        out.append("quit-debug lines for pid=\(p.pid) since start: \(quitTail.count)" + (quitTail.isEmpty ? " (none: no quit began, which fits an external kill or crash)" : ""))
        out.append(contentsOf: quitTail.map { "quit-debug " + $0 })
        out.append(DiagForensicsNotes.nodeOrder(nodeTerminatedAt: p.nodeTerminatedAt, firstQuitTs: DiagForensicsNotes.firstTs(quitTail)))
        for l in ring.suffix(12) { out.append("ring " + l) }
        let anchor = p.lastMemAt > 0 ? p.lastMemAt : p.startedAt
        let systemLines = systemLog(pid: p.pid, from: anchor - 60, to: anchor + 600)
        let reports = diagnosticReports(pid: p.pid, since: p.startedAt - 60)
        out.append("system log lines matched=\(systemLines.count) reports=\(reports.count)")
        out.append(contentsOf: systemLines.map { "syslog " + $0 })
        out.append(contentsOf: reports.map { "diag " + $0 })
        errno = 0
        let probe = kill(p.pid, 0); let probeErrno = probe == 0 ? Int32(0) : errno
        let exitLayer = DiagForensicsNotes.exitStatus(pid: p.pid, killErrno: probeErrno)
        var exitLines: [String] = []
        if case .content(let c) = exitLayer { exitLines = c }
        out.append(contentsOf: exitLines.map { "exit-status " + $0 })
        let layers = ["system-log": !systemLines.isEmpty, "diagnostic-reports": !reports.isEmpty, "exit-status": !exitLines.isEmpty]
        let order = ["system-log", "diagnostic-reports", "metrickit", "exit-status"]
        let filled = order.filter { layers[$0] == true }
        out.append("layers filled=\(filled.isEmpty ? "none" : filled.joined(separator: ",")) empty=\(order.filter { !filled.contains($0) }.joined(separator: ",")) (metrickit is not collected by this build: no subscriber; exit-status is only the pid probe)")
        let v = RunForensicsLogic.verdict(systemLines: systemLines, reports: reports, rebooted: rebooted)
        out.append("verdict=\(v)")
        for l in out { say(l) }
        let capped = DiagHeadTail.trim(out, capBytes: 1_048_576)
        try? (capped.joined(separator: "\n") + "\n").write(to: reportURL, atomically: true, encoding: .utf8)
    }

    /// Best effort: unified log for the dead pid and memory-kill lines. Bounded by a 25 s kill timer.
    private static func systemLog(pid: Int32, from: Double, to: Double) -> [String] {
        let process = Process(), pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/log")
        let predicate = "eventMessage CONTAINS \"memorystatus\" OR eventMessage CONTAINS \"[\(pid)]\" OR eventMessage CONTAINS \"jetsam\" OR process == \"ReportCrash\" OR (process == \"runningboardd\" AND eventMessage CONTAINS \"gor\") OR (process == \"launchd\" AND eventMessage CONTAINS \"gor\") OR (process == \"kernel\" AND eventMessage CONTAINS \"Sandbox\" AND eventMessage CONTAINS \"gor\") OR (process == \"kernel\" AND (eventMessage CONTAINS \"killing\" OR eventMessage CONTAINS \"killing_process\" OR eventMessage CONTAINS \"memorystatus\"))"
        process.arguments = ["show", "--style", "compact", "--start", fmt(from), "--end", fmt(to), "--predicate", predicate]
        process.standardOutput = pipe; process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return ["log show unavailable (could not launch)"] }
        DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 25) { if process.isRunning { process.terminate() } }
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        let text = String(decoding: data.prefix(8_000_000), as: UTF8.self)
        let lines = RunForensicsLogic.relevant(text.split(separator: "\n").map(String.init), pid: pid)
        return lines.isEmpty && process.terminationStatus != 0 ? ["log show exit=\(process.terminationStatus) (no access or timed out)"] : lines
    }

    /// Crash and jetsam reports written since the dead run started, in both DiagnosticReports folders.
    private static func diagnosticReports(pid: Int32, since: Double) -> [String] {
        let fm = FileManager.default
        let dirs = ["/Library/Logs/DiagnosticReports", fm.homeDirectoryForCurrentUser.path + "/Library/Logs/DiagnosticReports"]
        var out: [String] = []
        for dir in dirs {
            guard let names = try? fm.contentsOfDirectory(atPath: dir) else { continue }
            for name in names where (name.hasPrefix("gor") || name.hasPrefix("JetsamEvent")) && (name.hasSuffix(".ips") || name.hasSuffix(".crash")) {
                let path = dir + "/" + name
                guard let attrs = try? fm.attributesOfItem(atPath: path), let m = attrs[.modificationDate] as? Date, m.timeIntervalSince1970 >= since else { continue }
                out.append((name.hasPrefix("gor") ? "report " : "") + "\(name) mtime=\(fmt(m.timeIntervalSince1970))")
                guard let h = FileHandle(forReadingAtPath: path) else { continue }
                let text = String(decoding: h.readData(ofLength: 3_000_000), as: UTF8.self); h.closeFile()
                let keys = ["largestProcess", "\"reason\"", "\"pid\" : \(pid)", "\"termination\"", "\"signal\"", "\"exception\"", "\"namespace\"", "\"indicator\""]
                out.append(contentsOf: DiagForensicsNotes.ipsLines(text: text, keys: keys).map { "  " + $0 })
            }
        }
        return Array(out.prefix(60))
    }
}
// MARK: - CropFitEvidenceEncoder.swift
// Session/CropFitEvidenceEncoder.swift
// Pure crop/fit evidence event encoder: fixed numeric schema, staged rows, landing verdict computed here, row/byte/line caps; no I/O.
// Uses: Foundation
// Engine: none

/// Pure event encoder. Owner injects UTC/monotonic clocks and sends the returned
/// data to its existing bounded per-player DiagSessionSink, never a new file.
/// One instance per player/load. This object deliberately does no I/O.
struct CropFitEvidenceEncoder {
    enum Stage: String {
        case requested, readRequested, readCompleted, consensus, fitGated
        case fitTarget, dispatched, commandACK, landing
    }
    struct Identity {
        let player: String, window: Int, load: UInt64, scan: UInt64
    }
    struct Event {
        let stage: Stage
        let utcMilliseconds: Int64, monotonicSeconds: Double
        /// Fixed numeric schema only. No source URLs, names, command bodies or stderr.
        var numbers: [String: Double] = [:]
        var reason: String = "none"
    }
    private static let allowedNumbers: Set<String> = [
        "request_bytes", "actual_bytes", "deadline_s", "elapsed_s", "samples",
        "supporters", "x", "y", "w", "h", "source_aspect", "target_aspect",
        "observed_aspect", "tolerance", "ack", "gate", "observed", "matched",
        "target_x", "target_y", "target_w", "target_h", "observed_x", "observed_y", "observed_w", "observed_h"
    ]
    private(set) var emitted = 0
    private(set) var bytes = 0
    static let maxRows = 2048
    static let maxBytes = 1048576
    static let maxLineBytes = 2048

    mutating func encode(_ event: Event, identity: Identity) -> Data? {
        guard emitted < Self.maxRows, event.monotonicSeconds.isFinite,
              event.monotonicSeconds >= 0, identity.window > 0,
              !identity.player.isEmpty else { return nil }
        // Never permit an ACK or a target to masquerade as physical success.
        let expected = event.numbers["target_aspect"] ?? 0
        let actual = event.numbers["observed_aspect"] ?? 0
        let tolerance = event.numbers["tolerance"] ?? 0
        let frameMatches = ["x", "y", "w", "h"].allSatisfy { axis in
            guard let a = event.numbers["target_" + axis],
                  let b = event.numbers["observed_" + axis], a.isFinite, b.isFinite else { return false }
            if axis == "w" || axis == "h" { guard a > 0, b > 0 else { return false } }
            return abs(a - b) <= 1.5
        }
        let landed = event.stage == .landing && frameMatches
            && event.numbers["observed"] == 1
            && expected.isFinite && actual.isFinite && expected > 0 && actual > 0
            && tolerance.isFinite && tolerance > 0 && tolerance <= 0.01
            && abs(actual / expected - 1) <= tolerance
        var row: [String: Any] = [
            "kind": "crop-fit-v1", "player": String(identity.player.prefix(64)),
            "window": identity.window, "load": String(identity.load),
            "scan": String(identity.scan), "stage": event.stage.rawValue,
            "utc_ms": event.utcMilliseconds, "mono_s": event.monotonicSeconds,
            "reason": String(event.reason.filter { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-" || $0 == "_") }.prefix(64)),
            "physical_fit": landed ? "observed_match" : "unproven"
        ]
        for (key, value) in event.numbers where Self.allowedNumbers.contains(key) && value.isFinite {
            row[key] = value
        }
        guard var data = try? JSONSerialization.data(withJSONObject: row, options: [.sortedKeys]),
              data.count + 1 <= Self.maxLineBytes,
              bytes + data.count + 1 <= Self.maxBytes else { return nil }
        data.append(0x0A)
        emitted += 1; bytes += data.count
        return data
    }
}


/// Set 3d-disk: one fixed-shape line per sampling window, `[3d-disk] free_gb=.. swap_used_mb=.. swap_total_mb=.. depth_cache_mb=.. gor_footprint_mb=..`
/// (`-` where a source is absent). Free disk is the home volume, swap is vm.swapusage, depth cache is the bounded cache directory
/// (the only 3D disk writer), footprint is the same phys_footprint the mem: line reports. Reads only; writes nothing.
enum ThreeDDiskLine {
    static func format(freeGB: Double?, swapUsedMB: Double?, swapTotalMB: Double?, depthCacheMB: Double?, footprintMB: Double) -> String {
        func f(_ v: Double?, _ fmt: String) -> String { v.map { String(format: fmt, $0) } ?? "-" }
        return "[3d-disk] free_gb=\(f(freeGB, "%.2f")) swap_used_mb=\(f(swapUsedMB, "%.0f")) swap_total_mb=\(f(swapTotalMB, "%.0f")) depth_cache_mb=\(f(depthCacheMB, "%.1f")) gor_footprint_mb=\(String(format: "%.0f", footprintMB))"
    }
    static func sample(footprintMB: Double) -> String {
        let home = URL(fileURLWithPath: NSHomeDirectory())
        let free: Double? = (try? home.resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey]))?.volumeAvailableCapacityForImportantUsage.map { Double($0) / 1_073_741_824 }
        var swap = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        let swapOK = sysctlbyname("vm.swapusage", &swap, &size, nil, 0) == 0
        let cache: Double? = (try? DepthCacheBudget.bytes(DepthCachePaths.root)).map { Double($0) / 1_048_576 }
        return format(freeGB: free, swapUsedMB: swapOK ? Double(swap.xsu_used) / 1_048_576 : nil, swapTotalMB: swapOK ? Double(swap.xsu_total) / 1_048_576 : nil, depthCacheMB: cache, footprintMB: footprintMB)
    }
}
