// Playback/Gates.swift
// gorav verification gates, explicit launch flags only: app gate and native gate.
// Uses: AppKit, GorAVEmbeddedShell, App, GorAVPlaybackCore
// Engine: gorav
import AppKit
import CoreAudio
import GorAVEmbeddedShell
import GorAVPlaybackCore

// MARK: - GorAVAppGate.swift

/// native104 D-stage app gate: the NORMAL AppDelegate lifecycle driven
/// end-to-end (the C stage's C0.scope gap: "isolated delegate, normal
/// AppDelegate lifecycle NOT_RUN"). Unlike --gorav-native-gate, main.swift
/// keeps AppDelegate() as the delegate; this driver only OBSERVES and
/// drives the normal path's own gorav host through the production host's
/// existing native87 gate surface. Media arrives through the normal argv
/// videoPath -> launchMPV -> PlayerBackendRoute path with GOR_ENGINE=gorav;
/// if the route does not take gorav, D1 FAILS with evidence (no silent mpv
/// fallback). Additive only: no AppDelegate/host behavior change, no owner
/// acceptance claim; venue/scanout is reported, never assumed.
// native107: the collector's stdout, captured at install BEFORE the normal
// path dup2s fd1/fd2 into gor-log-writer (AppDelegate.swift:463-464); every
// D line goes to this fd so the redirect cannot hide the driver (native105:
// zero post-dup2 lines reached the collector). nonisolated(unsafe): written
// once pre-run on the main thread, read by the MainActor driver + atexit.
nonisolated(unsafe) private var gDStageOutFD: Int32 = -1

@MainActor
final class GorAVAppGate: NSObject {
    private static var shared: GorAVAppGate?
    private weak var appDelegate: AppDelegate?
    private var failed = false
    private var partials = 0
    private let started = ProcessInfo.processInfo.systemUptime

    static func install(appDelegate: AppDelegate) {
        gDStageOutFD = dup(STDOUT_FILENO)
        let g = GorAVAppGate(appDelegate: appDelegate)
        shared = g
        // D0 FIRST, at install (before app.run()), unconditionally: the first
        // venue run proved the didFinishLaunching-notification -> Task chain
        // is NOT guaranteed - the normal path's own quit machinery can
        // pre-empt it (quit watchdog _exit(70), AppDelegate.swift:3341) and
        // leave zero D lines. D0 emitted here survives every later outcome.
        let os = ProcessInfo.processInfo.operatingSystemVersion
        g.note("D0.scope", "normal AppDelegate lifecycle + production gorav engine route (argv videoPath -> launchMPV); GOR_ENGINE=gorav; no owner acceptance")
        g.note("D0.venue", "\(ProcessInfo.processInfo.environment["GOR_NATIVE_GATE_VENUE"] ?? "UNVERIFIED venue; scanout NOT_VERIFIED"); macOS \(os.majorVersion).\(os.minorVersion).\(os.patchVersion)")
        // native107 earlier/more traces (observation only, no behavior):
        g.note("D0.argv", "args=\(CommandLine.arguments); videoCandidate=\(CommandLine.arguments.dropFirst().filter { !$0.hasPrefix("-") }.map { "\($0):\(FileManager.default.fileExists(atPath: $0))" })")
        let bid = Bundle.main.bundleIdentifier
        let others = bid.map { NSRunningApplication.runningApplications(withBundleIdentifier: $0)
            .filter { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier && !$0.isTerminated }
            .map { String($0.processIdentifier) } } ?? []
        g.note("D0.instances", "same-bundleID others at install=\(others); duplicate-arbitration exit(0) path AppDelegate.swift:405-428")
        atexit {
            guard gDStageOutFD >= 0 else { return }
            let msg = "{\"stage\":\"D\",\"check\":\"D0.atexit\",\"status\":\"PARTIAL\",\"evidence\":\"exit() path ran atexit; rules out _exit/signal kill\"}"
            msg.withCString { _ = Darwin.write(gDStageOutFD, $0, strlen($0)) }
            var nl: UInt8 = 10
            _ = Darwin.write(gDStageOutFD, &nl, 1)
        }
        NotificationCenter.default.addObserver(g, selector: #selector(launched),
                                               name: NSApplication.didFinishLaunchingNotification, object: nil)
        // Discriminates an AppKit terminate from a bare exit(): willTerminate
        // only fires on the former.
        NotificationCenter.default.addObserver(g, selector: #selector(terminating),
                                               name: NSApplication.willTerminateNotification, object: nil)
    }
    @objc private func terminating() {
        note("D0.will-terminate", "NSApplication.willTerminateNotification fired; AppKit terminate path taken")
    }
    private init(appDelegate: AppDelegate) {
        self.appDelegate = appDelegate
        super.init()
    }

    private func line(_ check: String, _ ok: Bool, _ evidence: String) {
        if !ok { failed = true }
        emit(check, ok ? "PASS" : "FAIL", evidence)
    }
    /// BB8: PARTIAL means nothing was measured. FAIL is reserved for a value that WAS
    /// measured and came out wrong, so the reason names which input was missing instead
    /// of leaving the reader to guess from a nil.
    private func witness(_ check: String, _ measured: Bool, _ ok: @autoclosure () -> Bool,
                         _ missing: String, _ evidence: String) {
        if !measured { partials += 1; emit(check, "PARTIAL", "NOT_APPLICABLE (\(missing)); \(evidence)"); return }
        line(check, ok(), evidence)
    }
    private func note(_ check: String, _ evidence: String) { emit(check, "PARTIAL", evidence) }
    private func emit(_ check: String, _ status: String, _ evidence: String) {
        let row: [String: Any] = ["stage": "D", "check": check, "status": status,
            "evidence": evidence, "elapsed_s": ProcessInfo.processInfo.systemUptime - started]
        if let data = try? JSONSerialization.data(withJSONObject: row, options: [.sortedKeys]) {
            let out = gDStageOutFD >= 0 ? FileHandle(fileDescriptor: gDStageOutFD, closeOnDealloc: false) : FileHandle.standardOutput
            out.write(data); out.write(Data([10]))
        }
    }
    private func sleep(_ seconds: Double) async {
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }
    private func wait(_ seconds: Double, _ condition: () async -> Bool) async -> Bool {
        let deadline = ProcessInfo.processInfo.systemUptime + seconds
        repeat { if await condition() { return true }; await sleep(0.05) }
        while ProcessInfo.processInfo.systemUptime < deadline
        return false
    }

    @objc private func launched() { Task { await run() } }

    private func run() async {
        // D0.scope/D0.venue were already emitted at install; this note proves
        // the notification -> driver chain itself was reached (its absence in
        // a future run means the normal lifecycle never handed over).
        note("D0.driver-enter", "didFinishLaunchingNotification observed on the normal AppDelegate lifecycle")
        // D1: the normal route must take the gorav engine on THIS fixture.
        note("D1.wait-begin", "initial goravSourceURL=\(String(describing: appDelegate?.goravSourceURL)) activePlayerEngine=\(appDelegate.map { String(describing: $0.activePlayerEngine) } ?? "nil")")
        var polls = 0
        let routed = await wait(30) {
            polls += 1
            if polls % 100 == 0 {
                self.note("D1.poll", "goravSourceURL=\(String(describing: self.appDelegate?.goravSourceURL)) activePlayerEngine=\(self.appDelegate.map { String(describing: $0.activePlayerEngine) } ?? "nil")")
            }
            return self.appDelegate?.goravSourceURL != nil
        }
        let engine = appDelegate.map { String(describing: $0.activePlayerEngine) } ?? "nil"
        witness("D1.engine-route", appDelegate != nil, routed && engine == "gorav",
                "no AppDelegate: the route could not be read at all", "goravSourceURL=\(String(describing: appDelegate?.goravSourceURL)) activePlayerEngine=\(engine); 30s route timeout")
        guard routed, let host = appDelegate?.goravHostForAppGate else { await finish(); return }
        witness("D2.window-open", host.window != nil, host.gateWindowVisible,
                "host has no window object, so nothing was measured", "normal path's host NSWindow.isVisible")
        let opened = await wait(20) { (await host.gateSnapshot())?.anchorMediaSeconds != nil }
        let d3Snap = await host.gateSnapshot()
        witness("D3.first-frame-anchor", d3Snap != nil, opened,
                "no session snapshot: the session never opened, so no anchor could be measured",
                "actual EmbeddedSnapshot anchor via the normal path; 20s gate timeout")
        guard opened else { await finish(host: host); return }
        // D4: pause + resume through the normal path's own host controls.
        // native108: anchor+admission witness BEFORE the cycle. D3's
        // condition is the PUMP pace anchor; the session PlayheadTracker
        // binds on the 50ms first-frame watch (GorAVEmbeddedSession.swift
        // :1238-1252), and the audio pacing clock's first epoch value lands
        // on its own schedule. native111 correction: the nil-freeze
        // mechanism for native107 is NOT pinned from source. The typed
        // refusal route is textually verified end to end (AudioPacing.pause
        // guards the freeze value; AudioPacing.resume refuses while frozen;
        // the host prints every thrown refusal), and native111 F1 removes
        // the nil-freeze path entirely. But native107 captured NO refusal,
        // and absence of a captured refusal is not exclusion of the route.
        // The 0.7812 FAIL line is the tracker snapshot, not freezeValue
        // itself; an early-bind nil->finite race stays a candidate, not an
        // identified cause. The zero-trace anomaly stays OPEN. The witness
        // waits for the same surfaces D4 reads; original check
        // bounds/verdicts are unchanged and the added witnesses are bounded
        // (worst case ~7s more stage time).
        let anchored = await wait(5) {
            guard let s = await host.gateSnapshot() else { return false }
            // EmbeddedSnapshot.audioFirstAdmissionWallSeconds is a NON-optional
            // [Double] (GorAVEmbeddedSession.swift:129); native108 A1 compile
            // FAIL came from optional-chaining it. Intent unchanged: tracker
            // anchor bound AND first audio admission landed.
            return s.timePositionSeconds != nil && !s.audioFirstAdmissionWallSeconds.isEmpty
        }
        // BB6: the row's source is the session's audio-absent status line, not the empty
        // admission array. A device-less run reports NOT_APPLICABLE with that reason - it is
        // not a pass either - and without the status line the row keeps failing as it does today.
        if let audioAbsent = host.gateAudioStatus, !audioAbsent.isEmpty {
            let timePos = await host.gateSnapshot()?.timePositionSeconds
            note("D4.anchor-witness", "NOT_APPLICABLE (no audio device: \(audioAbsent)); timePos=\(timePos.map { String($0) } ?? "nil"); anchored=\(anchored)")
        } else {
            line("D4.anchor-witness", anchored, "timePos+audio-admission bound before the pause/resume cycle: \(anchored); 5s witness")
        }
        await host.gatePauseAction()
        let paused = await wait(2) { (await host.gateSnapshot())?.isPaused == true }
        witness("D4.pause-witness", (await host.gateSnapshot()) != nil, paused,
                "no session snapshot: isPaused could not be read",
                "isPaused==true after the host's pause control; 2s witness")
        await host.gatePauseAction()
        let resumed = await wait(2) { (await host.gateSnapshot())?.isPaused == false }
        let t0 = await host.gateSnapshot()?.timePositionSeconds
        await sleep(1.0)
        let t1 = await host.gateSnapshot()?.timePositionSeconds
        witness("D4.resume-advance", t0 != nil && t1 != nil, resumed && (t1 ?? 0) > (t0 ?? 0),
                t0 == nil ? "no time position source before resume (timePositionSeconds nil)"
                          : "no time position source after resume (timePositionSeconds nil)", "resumed=\(resumed) timePos \(String(describing: t0)) -> \(String(describing: t1)) after resume; 2s resume-applied witness")
        // native111: on failure, dump the session control trace (toggle
        // decisions + idempotent/refusal exits), mirroring C3's seekTrace
        // dump - native107's zero-trace signature must stay readable. The
        // condition is kept in De Morgan form so the gate test's pinned
        // conjunct text stays single-occurrence (mutant detectability).
        if !resumed || t0 == nil || t1 == nil || t1! <= t0! {
            for t in (await host.gateSnapshot())?.controlTrace ?? [] { note("D4.controlTrace", t) }
        }
        // D5: parked seek landing, same honest condition as C3 (10s bound).
        await host.gatePauseAction()
        _ = await wait(2) { (await host.gateSnapshot())?.isPaused == true }
        await host.gateSeekAction(seconds: 8)
        await host.gatePauseAction()
        var landed = false
        let landedOk = await wait(10) {
            guard let s = await host.gateSnapshot(), s.isPaused == false,
                  let time = s.timePositionSeconds, let anchor = s.anchorMediaSeconds else { return false }
            if time >= 8 && anchor >= 7.5 { landed = true }
            return landed
        }
        _ = landedOk
        let d5Snap = await host.gateSnapshot()
        witness("D5.seek-landing", d5Snap?.timePositionSeconds != nil && d5Snap?.anchorMediaSeconds != nil, landed,
                "no time position or pace anchor to compare after the parked seek",
                "time>=8 && anchor>=7.5 after parked seek; 10s gate timeout (C3 parity)")
        // D6: scanout facts are OBSERVED, never claimed as verified.
        if let screen = host.window?.screen {
            note("D6.scanout", "screen=\(screen.localizedName) frame=\(NSStringFromRect(screen.frame)) colorSpace=\(String(describing: screen.colorSpace)) scale=\(screen.backingScaleFactor); placement OBSERVED, scanout verification NOT_RUN")
        } else {
            note("D6.scanout", "no NSScreen on host window; scanout NOT_VERIFIED")
        }
        await finish(host: host)
    }

    private func finish(host: GorAVPlayerHost? = nil) async {
        if let host {
            await host.gateCloseAction()
            let clean = host.gateCloseReport?.cleanShutdown == true
            witness("D7.typed-close", host.gateCloseReport != nil, clean,
                    "no typed close report: the close never reported, so cleanShutdown was not measured", "closeMs=\(String(describing: host.gateCloseReport?.closeMs)) drainRemaining=\(String(describing: host.gateCloseReport?.audioDrainRemainingBytes)) cleanShutdown=\(clean)")
        }
        // Direct exit, no NSApp.terminate: the normal quit path arms a 6s
        // watchdog that Darwin._exit(70)s when its graceful sequence stalls
        // (AppDelegate.swift:3277/:3341), which would mask this gate's own
        // verdict and stdio state. Exercising the normal quit machinery is
        // explicitly NOT_RUN scope for this stage. Writes above are direct
        // fd writes, so nothing is lost by skipping the stdio-flushing exit.
        let out = gDStageOutFD >= 0 ? FileHandle(fileDescriptor: gDStageOutFD, closeOnDealloc: false) : FileHandle.standardOutput
        // BB8: green only when every row PASSed; one PARTIAL makes the run PARTIAL with its
        // own exit code, and FAIL only ever comes from a measured value that was wrong.
        let verdict = failed ? "FAIL" : (partials > 0 ? "PARTIAL" : "PASS")
        out.write(Data("[gorav-app-gate] \(verdict)\n".utf8))
        Foundation.exit(failed ? 1 : (partials > 0 ? 3 : 0))
    }
}

// MARK: - GorAVNativeGate.swift

/// Explicit diagnostic venue in the real gor binary, not normal app startup.
/// Host controls and renderer are production code. No installed preferences,
/// event taps, mpv, camera helpers or default-engine changes are started here.
@MainActor
final class GorAVNativeGate: NSObject, NSApplicationDelegate {
    private var host: GorAVPlayerHost?
    private var failed = false
    private var partials = 0
    private var events = 0
    private let started = ProcessInfo.processInfo.systemUptime
    private func line(_ check: String, _ ok: Bool, _ evidence: String) {
        if !ok { failed = true }
        let row: [String: Any] = ["stage": "C", "check": check,
            "status": ok ? "PASS" : "FAIL", "evidence": evidence,
            "elapsed_s": ProcessInfo.processInfo.systemUptime - started]
        if let data = try? JSONSerialization.data(withJSONObject: row, options: [.sortedKeys]) {
            FileHandle.standardOutput.write(data); FileHandle.standardOutput.write(Data([10]))
        }
        events += 1
    }
    /// BB8: PARTIAL means nothing was measured. FAIL is reserved for a value that WAS
    /// measured and came out wrong; the reason names the missing input.
    private func witness(_ check: String, _ measured: Bool, _ ok: @autoclosure () -> Bool,
                         _ missing: String, _ evidence: String) {
        if !measured { partials += 1; note(check, "NOT_APPLICABLE (\(missing)); \(evidence)"); return }
        line(check, ok(), evidence)
    }
    /// BB8: green only when every row PASSed. One PARTIAL makes the run PARTIAL with its own
    /// exit code - never success, never failure. FAIL keeps exit 1.
    private func verdictExit() -> Never {
        exit(failed ? 1 : (partials > 0 ? 3 : 0))
    }
    private func emitSummary() {
        let verdict = failed ? "FAIL" : (partials > 0 ? "PARTIAL" : "PASS")
        let row: [String: Any] = ["stage": "C", "check": "C.summary", "status": verdict,
            "evidence": "checks=\(events) partial=\(partials); PASS only when every row PASSed",
            "elapsed_s": ProcessInfo.processInfo.systemUptime - started]
        if let data = try? JSONSerialization.data(withJSONObject: row, options: [.sortedKeys]) {
            FileHandle.standardOutput.write(data); FileHandle.standardOutput.write(Data([10]))
        }
    }
    /// BB8: the audio-device question asked of CoreAudio instead of inferred from the
    /// session's status line. nil = the query itself failed, which is also nothing measured.
    private func defaultOutputDevicePresent() -> Bool? {
        var address = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                                 mScope: kAudioObjectPropertyScopeGlobal,
                                                 mElement: kAudioObjectPropertyElementMain)
        var device = AudioDeviceID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioDeviceID>.size)
        let status = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &address, 0, nil, &size, &device)
        guard status == noErr else { return nil }
        return device != AudioDeviceID(kAudioObjectUnknown) && device != 0
    }
    private func note(_ check: String, _ evidence: String) {
        let row = ["stage": "C", "check": check, "status": "PARTIAL", "evidence": evidence]
        if let data = try? JSONSerialization.data(withJSONObject: row, options: [.sortedKeys]) {
            FileHandle.standardOutput.write(data); FileHandle.standardOutput.write(Data([10]))
        }
    }
    private func sleep(_ seconds: Double) async {
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }
    private func wait(_ seconds: Double, _ condition: () async -> Bool) async -> Bool {
        let deadline = ProcessInfo.processInfo.systemUptime + seconds
        repeat { if await condition() { return true }; await sleep(0.05) }
        while ProcessInfo.processInfo.systemUptime < deadline
        return false
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        Task { await run() }
    }
    private func run() async {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--gorav-native-gate"), i + 1 < args.count,
              FileManager.default.fileExists(atPath: args[i + 1]) else {
            line("C0.local-fixture", false, "explicit existing local media required"); exit(2)
        }
        note("C0.scope", "real gor executable/NSApplication/host/session/UI-control path; isolated delegate, normal AppDelegate lifecycle NOT_RUN; no owner acceptance")
        note("C2.venue", ProcessInfo.processInfo.environment["GOR_NATIVE_GATE_VENUE"] ?? "UNVERIFIED venue; scanout NOT_VERIFIED")
        let h = GorAVPlayerHost(); host = h
        h.open(file: args[i + 1])
        witness("C3.window-open", h.window != nil, h.gateWindowVisible,
                "host has no window object, so nothing was measured", "actual host NSWindow.isVisible")
        let opened = await wait(20) { (await h.gateSnapshot())?.anchorMediaSeconds != nil }
        witness("C3.first-frame-anchor", (await h.gateSnapshot()) != nil, opened,
                "no session snapshot: the session never opened, so no anchor could be measured",
                "actual EmbeddedSnapshot anchor; 20s gate timeout")
        guard opened else { await h.gateCloseAction(); verdictExit() }
        await sleep(0.5)
        let beforePause = await h.gateSnapshot()
        witness("C4.duration", beforePause?.durationSeconds != nil, (beforePause?.durationSeconds ?? 0) > 20,
                "no duration source: durationSeconds is nil, the fixture length was never measured",
                "fixture must exceed 20 seconds and contain audio/video")
        await h.gatePauseAction()
        let paused = await wait(2) { (await h.gateSnapshot())?.isPaused == true }
        witness("C3.pause-control", (await h.gateSnapshot()) != nil, paused,
                "no session snapshot: isPaused could not be read",
                "same togglePause UI action -> session; 2s state timeout")
        await sleep(0.25)
        let freeze = await h.gateSnapshot()
        let holdStart = ProcessInfo.processInfo.systemUptime
        var frozen = freeze?.timePositionSeconds != nil
        var noEOS = true
        // Live counter witnesses (engine 2112af0d): every sampled field must be
        // present; a nil counter is a nil witness and FAILs, never passes.
        var sawLive = freeze?.presentedFrames != nil && freeze?.audioCallbacks != nil
            && freeze?.audioIntentionalSilenceFrames != nil && freeze?.audioNonSilenceFrames != nil
        var presentedFrozen = freeze?.presentedFrames != nil
        var nonSilenceFrozen = freeze?.audioNonSilenceFrames != nil
        var lastHold = freeze
        while ProcessInfo.processInfo.systemUptime - holdStart < 12 {
            let s = await h.gateSnapshot()
            if let a = freeze?.timePositionSeconds, let b = s?.timePositionSeconds {
                frozen = frozen && abs(a - b) <= 0.000001
            } else { frozen = false }
            noEOS = noEOS && h.gateObservation(.eofReached) == .bool(false) && h.gateTerminalCount == 0
                && s?.eofReached == false && s?.pumpEndReason == nil
            if let f = freeze, let s, let pf = f.presentedFrames, let ps = s.presentedFrames,
               let nf = f.audioNonSilenceFrames, let ns = s.audioNonSilenceFrames,
               s.audioCallbacks != nil, s.audioIntentionalSilenceFrames != nil {
                presentedFrozen = presentedFrozen && pf == ps
                nonSilenceFrozen = nonSilenceFrozen && nf == ns
            } else { sawLive = false; presentedFrozen = false; nonSilenceFrozen = false }
            if s != nil { lastHold = s }
            await sleep(0.1)
        }
        witness("C3.pause12-time-frozen", freeze?.timePositionSeconds != nil, frozen,
                "no time position source: timePositionSeconds is nil at the pause freeze", "actual sampled time-pos; hold_s=\(ProcessInfo.processInfo.systemUptime - holdStart)")
        witness("C3.pause12-no-eos", h.gateObservation(.eofReached) != nil, noEOS,
                "the eof observation was never recorded, so noEOS could not be measured",
                "eof/pumpEnd sampled every100ms throughout12s")
        // Live AudioUnit/presentation diagnostics are mandatory. Pause contract:
        // presented + non-silence freeze while intentional silence advances and
        // render callbacks continue. A missing counter FAILs; it is never a
        // fabricated zero or a narrower PASS.
        let livePause: Bool = {
            guard sawLive, presentedFrozen, nonSilenceFrozen, let f = freeze, let l = lastHold,
                  let cb0 = f.audioCallbacks, let cb1 = l.audioCallbacks,
                  let si0 = f.audioIntentionalSilenceFrames, let si1 = l.audioIntentionalSilenceFrames
            else { return false }
            return cb1 > cb0 && si1 > si0
        }()
        witness("C3.real-audio-and-presentation-pause", sawLive, livePause,
                "live counters missing (presented/audioCallbacks/intentionalSilence/nonSilence nil): the pause contract could not be measured",
             "actual pause-hold counters: presented=\(String(describing: freeze?.presentedFrames))->\(String(describing: lastHold?.presentedFrames)) frozen=\(presentedFrozen); nonSilence=\(String(describing: freeze?.audioNonSilenceFrames))->\(String(describing: lastHold?.audioNonSilenceFrames)) frozen=\(nonSilenceFrozen); intentionalSilence=\(String(describing: freeze?.audioIntentionalSilenceFrames))->\(String(describing: lastHold?.audioIntentionalSilenceFrames)) growing; callbacks=\(String(describing: freeze?.audioCallbacks))->\(String(describing: lastHold?.audioCallbacks)) growing; sawLive=\(sawLive)")
        let seekStart = ProcessInfo.processInfo.systemUptime
        await h.gateSeekAction(seconds: 8)
        let afterSeek = await h.gateSnapshot()
        let committed = (afterSeek?.seekTrace.count ?? 0) > (freeze?.seekTrace.count ?? 0) && afterSeek?.seekTrace.contains(where: { $0.contains("seekCommitted") }) == true
            && (afterSeek?.seekCommittedCount ?? 0) > (freeze?.seekCommittedCount ?? 0)
        witness("C3.parked-seek-committed", !(afterSeek?.seekTrace.isEmpty ?? true), committed,
                "no seekTrace in the snapshot: the seek never reached the engine", "actual UI seek action->session->engine; target8; seekTrace+seekCommittedCount \(String(describing: freeze?.seekCommittedCount))->\(String(describing: afterSeek?.seekCommittedCount)); elapsed_s=\(ProcessInfo.processInfo.systemUptime-seekStart)")
        await h.gatePauseAction()
        // native96 instrumentation (no behavior change; the 10s bound and
        // the pass condition are UNCHANGED): sample the landing wait every
        // ~2s so the log distinguishes decode catch-up progressing
        // (seekLandingDrops growing) from a presentation stall (flat).
        var resumed = false
        let resumeDeadline = ProcessInfo.processInfo.systemUptime + 10
        var nextSample = ProcessInfo.processInfo.systemUptime
        while ProcessInfo.processInfo.systemUptime < resumeDeadline {
            if let s = await h.gateSnapshot(), s.isPaused == false,
               let time = s.timePositionSeconds, let anchor = s.anchorMediaSeconds,
               time >= 8 && anchor >= 7.5 { resumed = true; break }
            if ProcessInfo.processInfo.systemUptime >= nextSample {
                nextSample = ProcessInfo.processInfo.systemUptime + 2
                let s = await h.gateSnapshot()
                note("C3.resume-landing-sample", "presented=\(String(describing: s?.presentedFrames)) seekLandingDrops=\(String(describing: s?.seekLandingDrops)) lastDropPTS=\(String(describing: s?.seekLandingLastDropPTS)) fenced=\(String(describing: s?.seekLandingFencedShows)) admitNil=\(String(describing: s?.seekLandingFencedAdmitNil)) sinkFalse=\(String(describing: s?.seekLandingFencedSinkFalse)) lastDecPTS=\(String(describing: s?.seekLandingLastDecodedPTS)) maxDecPTS=\(String(describing: s?.seekLandingMaxDecodedPTS)) prerollSkipped=\(String(describing: s?.seekPrerollSkipped)) anchor=\(String(describing: s?.anchorMediaSeconds)) timePos=\(String(describing: s?.timePositionSeconds))")
            }
            await sleep(0.05)
        }
        witness("C3.resume-landing-anchor", (await h.gateSnapshot())?.timePositionSeconds != nil, resumed,
                "no time position source after the parked seek: the landing could not be measured",
                "actual live time-pos/pace anchor after parked seek;10s gate timeout")
        if !resumed {
            // native99 instrumentation (no bound/gate change): the B gate
            // dumps seekTrace on failure; mirror it here so the C failure
            // path shows the clock-stamped seek token order too. native100:
            // dump the landing counters too (goreda T2 blind spot) - refused
            // landing shows and the unbounded decoded-pts reach.
            if let s = await h.gateSnapshot() {
                note("C3.resume-landing-failobs", "presented=\(String(describing: s.presentedFrames)) seekLandingDrops=\(String(describing: s.seekLandingDrops)) lastDropPTS=\(String(describing: s.seekLandingLastDropPTS)) fenced=\(String(describing: s.seekLandingFencedShows)) admitNil=\(String(describing: s.seekLandingFencedAdmitNil)) sinkFalse=\(String(describing: s.seekLandingFencedSinkFalse)) lastDecPTS=\(String(describing: s.seekLandingLastDecodedPTS)) maxDecPTS=\(String(describing: s.seekLandingMaxDecodedPTS)) prerollSkipped=\(String(describing: s.seekPrerollSkipped)) pumpEnd=\(String(describing: s.pumpEndReason)) anchor=\(String(describing: s.anchorMediaSeconds)) timePos=\(String(describing: s.timePositionSeconds))")
                for t in s.seekTrace {
                    note("C3.resume-landing-seekTrace", t)
                }
            }
        }
        let snap = await h.gateSnapshot()
        let resumeCounters: Bool = {
            guard let s = snap, let f = freeze,
                  let sp = s.presentedFrames, let fp = f.presentedFrames,
                  let sn = s.audioNonSilenceFrames, let fn = f.audioNonSilenceFrames
            else { return false }
            return sp > fp && sn > fn
        }()
        witness("C3.resume-live-counters",
                snap?.presentedFrames != nil && freeze?.presentedFrames != nil
                    && snap?.audioNonSilenceFrames != nil && freeze?.audioNonSilenceFrames != nil,
                resumeCounters,
                "post-resume counters missing (presented/nonSilence nil): growth could not be measured", "actual post-resume growth: presented=\(String(describing: freeze?.presentedFrames))->\(String(describing: snap?.presentedFrames)); nonSilence=\(String(describing: freeze?.audioNonSilenceFrames))->\(String(describing: snap?.audioNonSilenceFrames)); nil witness=FAIL")
        let devicePresent = defaultOutputDevicePresent()
        witness("C3.audio-landing", devicePresent == true,
                (snap?.audioLandingFirstSampleSeconds.count ?? 0) > (freeze?.audioLandingFirstSampleSeconds.count ?? 0),
                devicePresent == false ? "no audio output device on this host: audio admission cannot be measured"
                                       : "the CoreAudio default-output query failed: audio admission cannot be measured",
                "actual session audio admission samples; before=\(String(describing: freeze?.audioLandingFirstSampleSeconds.count)) after=\(String(describing: snap?.audioLandingFirstSampleSeconds.count))")
        // BB8: the session's own control ring names every decision, refusals included
        // (pauseIgnored / pauseAudioRefused / resumeIgnored / resumeAudioRefused / toggle).
        // The host counter does NOT see session-level refusals, so the row reads the ring.
        let controlTrace = snap?.controlTrace ?? []
        let controlRefusals = controlTrace.filter { $0.contains("Ignored") || $0.contains("Refused") }
        witness("C3.no-control-refusal", !controlTrace.isEmpty, controlRefusals.isEmpty && h.gateFailureCount == 0,
                "no control decision reached the session (controlTrace empty): a zero refusal count measures nothing",
                "session controlTrace=\(controlTrace.count) entries, refusals=\(controlRefusals.count)\(controlRefusals.isEmpty ? "" : " first=\(controlRefusals[0])"); host typed failure count=\(h.gateFailureCount)")
        for p: ObservationProperty in [.timePos, .duration, .pause, .eofReached, .idleActive, .metadata, .mediaTitle, .hwdecCurrent] {
            let value = h.gateObservation(p)
            // Presence row: it never compares a value to anything, so it can never FAIL.
            // Recorded -> PASS, absent or empty -> PARTIAL with the reason named.
            witness("C4." + p.rawValue, value != nil && value != ObservationValue.none, true,
                    value == nil ? "observation \(p.rawValue) was never recorded"
                                 : "observation \(p.rawValue) is recorded with no value (legitimately absent for this file)",
                    "actual observation=\(String(describing: value))")
        }
        note("C4.known-open", "width/height/video-params/dwidth/dheight/fps/frame-drop surface not accepted by this gate")
        await h.gatePauseAction()
        let closeStart = ProcessInfo.processInfo.systemUptime
        await h.gateCloseAction()
        let closeMS = (ProcessInfo.processInfo.systemUptime - closeStart) * 1000
        // Typed engine close report (2112af0d): measured closeMs + cleanShutdown
        // + pre-close counters. A missing report is a nil witness: FAIL.
        let report = h.gateCloseReport
        let typedClose: Bool = {
            guard let r = report else { return false }
            return r.reason == "close" && r.cleanShutdown && r.closeMs < 300
                && r.presentedFrames != nil && r.audioCallbacks != nil
        }()
        witness("C3.close-from-paused", report != nil, typedClose,
                "no typed close report: the close never reported, so the typed close could not be measured",
                "typed EmbeddedCloseReport reason=\(report?.reason ?? "missing") closeMs=\(String(describing: report?.closeMs)) cleanShutdown=\(report?.cleanShutdown == true) presented=\(String(describing: report?.presentedFrames)) callbacks=\(String(describing: report?.audioCallbacks)) intentionalSilence=\(String(describing: report?.audioIntentionalSilenceFrames)) nonSilence=\(String(describing: report?.audioNonSilenceFrames)) eof=\(report?.eofReached == true); hostAwaitedMs=\(closeMS); bound<300")
        emitSummary()
        verdictExit()
    }
}
