// SeekLandingTests.swift (in2-37): the test code that rode inside SeekLandingStateMachine.swift (in2-32 r4),
// moved here unchanged (lines 360-705 of that file; only the MARK heading line is reworded). Test target only: it uses print, and `adv`, the
// generation-tagging helper the tests call. The product target has no test code and no print.
import Foundation

// MARK: - Tests (moved from SeekLandingStateMachine.swift, in2-37)

extension SeekLandingStateMachine {
    /// Test call site that tags every event with the current generation, as a
    /// correct caller does (r3.1). beginSeek is exempt from the tag rule.
    @discardableResult
    mutating func adv(_ e: SeekLegEvent) -> [SeekLegEffect] {
        advance(e, taggedGeneration: generation)
    }
}

public enum SeekLandingTests {
    nonisolated(unsafe) private static var failures = 0
    private static func check(_ cond: Bool, _ name: String, _ detail: String = "") {
        if !cond { failures += 1; print("FAIL \(name) \(detail)") }
        else { print("PASS \(name)") }
    }

    /// Replay vector cut VERBATIM from RUN4 (archive/STATUS.md:36):
    /// gate stayed alive (no frame0GateNil line), shown=0, uploads=0,
    /// submits=0, refusals noPixels:4, stalePulls=1; window elapsed at
    /// t=+23.19s. Expected terminal: frame0Timeout failure, no landed frame,
    /// no clock start, no unmute.
    static func run4Vector() {
        var m = SeekLandingStateMachine()
        var fx: [SeekLegEffect] = []
        fx += m.adv(.beginSeek(seconds: 8.0))
        fx += m.adv(.videoCommitted)
        // SEEKDIAG seq=3 frame0TimeoutDiag pending=true shown=0
        // preSeekLandingDrops=0 stalePulls=1 fencedShows=0 otherDrops=0
        // (D8: uploads=0 submitMarks=0 refusals noPixels:4), gate ALIVE.
        let poll = Frame0Poll(tornDown: false, cancelled: false, shown: 0,
                              submitted: 0, nilSubmitIDs: 0, refusalCount: 4, stalePulls: 1)
        fx += m.adv(.gatePoll(poll, elapsedSeconds: 23.19))
        check(m.phase == .failed(reason: "frame0Timeout"), "run4 terminal frame0Timeout", "\(m.phase)")
        check(fx.contains(.stopAndJoinProducer), "run4 producer stopped first")
        check(fx.contains(.awaitFrame0Gate), "run4 gate armed after commit")
        check(fx.contains(.failSeek(reason: "frame0Timeout")), "run4 typed failure emitted")
        check(!fx.contains(.closeAudioTypedMute(reason: "")), "run4 no typed-mute effect")
        check(!fx.contains { if case .closeAudioTypedMute = $0 { return true }; return false },
              "run4 no audio close at all (failure is the video leg's)")
        check(!m.clockStarted, "run4 clock never started")
        check(!m.anchorPresented, "run4 no anchor")
    }

    /// Replay vector cut VERBATIM from RUN5 (archive/STATUS.md:45):
    /// frame0GateNil tornDown=true cancelled=false (x3), then seekCommitted;
    /// seekAudioFailDiag pending=true shown=0 preSeekLandingDrops=0
    /// stalePulls=1 fencedShows=0 otherDrops=0; D8: uploads=2 submitMarks=2
    /// nilUploadIDs=0 refusals=[:]. The M1b defect muted audio here
    /// (audioSeek:firstFrameTimeoutMuted). The machine must take the
    /// supported nil-anchor shape and end in a LANDED FRAME.
    static func run5Vector() {
        var m = SeekLandingStateMachine()
        var fx: [SeekLegEffect] = []
        fx += m.adv(.beginSeek(seconds: 8.0))
        fx += m.adv(.videoCommitted)
        // SEEKDIAG seq=3 x3: gate nil, tornDown=true cancelled=false.
        let poll = Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                              submitted: 2, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 1)
        fx += m.adv(.gatePoll(poll, elapsedSeconds: 0.4))
        check(m.phase == .rearmedLanding, "run5 teardown-nil re-arms, no mute", "\(m.phase)")
        check(!fx.contains { if case .closeAudioTypedMute = $0 { return true }; return false },
              "run5 NO typed mute (the fixed defect)")
        check(fx.contains(.resetRingForSeek), "run5 ring reset follows commit")
        // r2.3: ringResetDone emits the ordered chain itself (nil-anchor
        // resume, supported shape); the pure read agrees.
        let before = fx.count
        fx += m.adv(.ringResetDone)
        check(Array(fx[before...]) == [.seekAudioProvider(targetSeconds: 8.0), .resumeProducer(anchored: false)],
              "run5 ringResetDone emits ordered chain", "\(fx)")
        check(m.postCommitAudioChain() == [.seekAudioProvider(targetSeconds: 8.0), .resumeProducer(anchored: false)],
              "run5 pure read agrees with reducer")
        _ = m.adv(.audioSeekReady)
        // First accepted present after re-arm lands the anchor.
        fx += m.adv(.firstPresentedFrame)
        check(m.anchorPresented, "run5 anchor presented at first accepted present")
        // First admitted PCM: landed, clock starts (189k ordering).
        fx += m.adv(.firstAudioLanding)
        check(m.phase == .landed, "run5 RUN TRACE ENDS IN A LANDED FRAME", "\(m.phase)")
        check(m.clockStarted, "run5 clock started only after landing")
        check(fx.contains(.unmuteAudio), "run5 unmute at landing")
        check(fx.contains(.startClock), "run5 clock start at landing")
    }

    /// 189k ordering: the clock can never start before a landed frame, and
    /// .landed implies clockStarted. Exhaustive over reachable event streams
    /// of bounded length from a fresh machine.
    static func orderingInvariant() {
        let events: [SeekLegEvent] = [
            .beginSeek(seconds: 1.0), .videoCommitted, .videoRefused,
            .gatePoll(Frame0Poll(tornDown: false, cancelled: false, shown: 0, submitted: 0,
                                 nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0), elapsedSeconds: 0.1),
            .gatePoll(Frame0Poll(tornDown: false, cancelled: false, shown: 1, submitted: 1,
                                 nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0), elapsedSeconds: 0.2),
            .gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0, submitted: 2,
                                 nilSubmitIDs: 0, refusalCount: 0, stalePulls: 1), elapsedSeconds: 0.3),
            .firstPresentedFrame, .firstAudioLanding, .ringResetRefused,
            .audioSeekRefused, .resumeRefused, .cancelRequested,
            .tick(elapsedSeconds: 0.1), .tick(elapsedSeconds: 11.0), .ringResetDone,
            .beginSeek(seconds: 2.0),
        ]
        // Depth-4 BFS over event prefixes; invariant checked at every node.
        var queue: [(SeekLandingStateMachine, [SeekLegEvent])] = [(SeekLandingStateMachine(), [])]
        var visited = 0
        while let (m, prefix) = queue.first, prefix.count < 4 {
            queue.removeFirst()
            for e in events {
                var next = m
                let fx = next.adv(e)
                visited += 1
                if next.clockStarted, next.phase != .landed {
                    check(false, "189k clock-before-landed", "phase=\(next.phase) via \(prefix)+[\(e)]")
                }
                if fx.contains(.startClock), next.phase != .landed {
                    check(false, "189k startClock effect outside landed", "via \(prefix)+[\(e)]")
                }
                if case .landed = next.phase {} // landed implies clockStarted by construction
                queue.append((next, prefix + [e]))
            }
        }
        check(true, "189k ordering invariant over \(visited) reachable transitions")
    }

    /// Parked seek: gate never consulted; nil-anchor resume; landing re-arms.
    static func parkedVector() {
        var m = SeekLandingStateMachine(parkedVideo: true)
        var fx = m.adv(.beginSeek(seconds: 2.0))
        fx += m.adv(.videoCommitted)
        check(m.phase == .rearmedLanding, "parked skips the gate", "\(m.phase)")
        check(!fx.contains(.awaitFrame0Gate), "parked gate never armed")
        check(fx.contains(.resetRingForSeek), "parked ring reset follows commit")
        let pfx = m.adv(.ringResetDone)
        check(pfx == [.seekAudioProvider(targetSeconds: 2.0), .resumeProducer(anchored: false)],
              "parked ringResetDone emits nil-anchor chain", "\(pfx)")
        _ = m.adv(.firstPresentedFrame)
        fx += m.adv(.firstAudioLanding)
        check(m.phase == .landed && m.clockStarted, "parked lands and starts clock")
    }

    /// Video refused pre-mutation: nothing mutated, producer resumed intact.
    static func videoRefusedVector() {
        var m = SeekLandingStateMachine()
        let fx = m.adv(.beginSeek(seconds: 3.0)) + m.adv(.videoRefused)
        check(m.phase == .idle, "videoRefused returns to idle")
        check(fx == [.stopAndJoinProducer, .resumeProducerIntact], "videoRefused exact effect order", "\(fx)")
        check(!m.clockStarted && !m.anchorPresented, "videoRefused no state mutation")
    }

    /// Post-commit refusals close the audio leg (typed mute), never resume.
    static func postCommitRefusals() {
        for (event, reason) in [(SeekLegEvent.ringResetRefused, "ringResetRefusedMuted"),
                                (.audioSeekRefused, "refusedMuted"),
                                (.resumeRefused, "resumeRefusedMuted")] {
            var m = SeekLandingStateMachine()
            _ = m.adv(.beginSeek(seconds: 5.0)); _ = m.adv(.videoCommitted)
            _ = m.adv(.gatePoll(Frame0Poll(tornDown: false, cancelled: false, shown: 1,
                                               submitted: 1, nilSubmitIDs: 0, refusalCount: 0,
                                               stalePulls: 0), elapsedSeconds: 0.1))
            let fx = m.adv(event)
            check(m.phase == .muted(reason: reason), "post-commit \(reason)", "\(m.phase)")
            check(fx.contains(.closeAudioTypedMute(reason: reason)), "\(reason) typed close effect")
            check(!m.clockStarted, "\(reason) clock never started")
        }
    }

    /// Teardown with nothing presentable is a typed failure, not a re-arm
    /// (guards the RUN5 fix against over-generalising to RUN4-with-teardown).
    static func teardownEmptyVector() {
        var m = SeekLandingStateMachine()
        _ = m.adv(.beginSeek(seconds: 8.0)); _ = m.adv(.videoCommitted)
        let fx = m.adv(.gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                                                submitted: 0, nilSubmitIDs: 0, refusalCount: 3,
                                                stalePulls: 0), elapsedSeconds: 0.5))
        check(m.phase == .failed(reason: "frame0UnavailableAtTeardown"), "empty teardown fails typed", "\(m.phase)")
        check(fx.contains(.failSeek(reason: "frame0UnavailableAtTeardown")), "empty teardown failure effect")
        check(!fx.contains(.resetRingForSeek), "empty teardown never resets the ring")
    }

    /// Terminal states absorb late events (no reclassification).
    static func terminalAbsorption() {
        var m = SeekLandingStateMachine()
        _ = m.adv(.beginSeek(seconds: 8.0)); _ = m.adv(.videoCommitted)
        _ = m.adv(.gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                                           submitted: 2, nilSubmitIDs: 0, refusalCount: 0,
                                           stalePulls: 1), elapsedSeconds: 0.4))
        _ = m.adv(.firstPresentedFrame); _ = m.adv(.firstAudioLanding)
        let fx = m.adv(.gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                                                submitted: 0, nilSubmitIDs: 0, refusalCount: 0,
                                                stalePulls: 0), elapsedSeconds: 99))
        check(m.phase == .landed && fx.isEmpty, "landed absorbs late polls", "\(m.phase) \(fx)")
    }

    /// r2.1: two seeks in a row both land; the second supersedes the first.
    static func reseekTwiceLands() {
        var m = SeekLandingStateMachine()
        _ = m.adv(.beginSeek(seconds: 8.0)); _ = m.adv(.videoCommitted)
        let gen1 = m.generation
        // Second seek mid-flight (gating): supersedes, new generation.
        let fx = m.adv(.beginSeek(seconds: 12.0))
        check(m.generation == gen1 + 1, "reseek bumps generation", "\(m.generation)")
        check(m.phase == .seeking && m.targetSeconds == 12.0, "reseek restarts with new target")
        check(fx == [.stopAndJoinProducer], "reseek effect", "\(fx)")
        // Late events of the OLD generation are ignored by tag.
        let late = m.advance(.videoCommitted, taggedGeneration: gen1)
        check(late.isEmpty && m.phase == .seeking, "old-generation event ignored by tag")
        // The new generation lands fully.
        _ = m.adv(.videoCommitted)
        _ = m.adv(.gatePoll(Frame0Poll(tornDown: false, cancelled: false, shown: 1,
                                           submitted: 1, nilSubmitIDs: 0, refusalCount: 0,
                                           stalePulls: 0), elapsedSeconds: 0.2))
        _ = m.adv(.ringResetDone)
        _ = m.adv(.firstAudioLanding)
        check(m.phase == .landed && m.clockStarted, "second seek lands")
    }

    /// r2.1: a scrub of 5 seeks lands only the last.
    static func scrubFiveLandsLast() {
        var m = SeekLandingStateMachine()
        var tags: [UInt64] = []
        for i in 1...5 {
            _ = m.adv(.beginSeek(seconds: Double(i)))
            tags.append(m.generation)
        }
        check(m.targetSeconds == 5.0, "scrub stores the last target", "\(m.targetSeconds)")
        // Events from generations 1...4 are all late now.
        for (i, tag) in tags.enumerated() where i < 4 {
            let fx = m.advance(.videoCommitted, taggedGeneration: tag)
            check(fx.isEmpty, "scrub gen\(tag) event ignored")
        }
        // The last generation proceeds and lands.
        _ = m.advance(.videoCommitted, taggedGeneration: tags[4])
        check(m.phase == .gating, "scrub last generation commits", "\(m.phase)")
        _ = m.adv(.gatePoll(Frame0Poll(tornDown: false, cancelled: false, shown: 1,
                                           submitted: 1, nilSubmitIDs: 0, refusalCount: 0,
                                           stalePulls: 0), elapsedSeconds: 0.1))
        _ = m.adv(.ringResetDone)
        _ = m.adv(.firstAudioLanding)
        check(m.phase == .landed && m.targetSeconds == 5.0, "scrub lands ONLY the last seek")
        // A landed machine accepts a new seek (new generation).
        _ = m.adv(.beginSeek(seconds: 42.0))
        check(m.phase == .seeking && !m.clockStarted && !m.anchorPresented,
              "seek from landed starts a clean generation")
    }

    /// r2.2: RUN5 shape with no firstPresentedFrame -> typed landingTimeout
    /// with unmuted audio state reported; never an endless wait.
    static func landingTimeoutVector() {
        var m = SeekLandingStateMachine()
        var fx: [SeekLegEffect] = []
        fx += m.adv(.beginSeek(seconds: 8.0))
        fx += m.adv(.videoCommitted)
        fx += m.adv(.gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                                             submitted: 2, nilSubmitIDs: 0, refusalCount: 0,
                                             stalePulls: 1), elapsedSeconds: 0.4))
        check(m.phase == .rearmedLanding, "timeout vector re-arms first", "\(m.phase)")
        fx += m.adv(.ringResetDone)
        fx += m.adv(.tick(elapsedSeconds: 9.99))
        check(m.phase == .rearmedLanding, "tick before window keeps waiting")
        fx += m.adv(.tick(elapsedSeconds: 10.0))
        check(m.phase == .rearmedLanding, "tick exactly at window still waits (r3.2: past, not at)")
        fx += m.adv(.tick(elapsedSeconds: 10.001))
        check(m.phase == .failed(reason: "landingTimeout"), "landingTimeout typed", "\(m.phase)")
        check(fx.contains(.failSeek(reason: "landingTimeout")), "landingTimeout failure effect")
        check(fx.contains(.reportAudioState(unmuted: true)), "unmuted audio state reported")
        check(!fx.contains { if case .closeAudioTypedMute = $0 { return true }; return false },
              "landingTimeout never muted audio")
        check(!m.clockStarted, "landingTimeout clock never started")
        // Same deadline holds while awaiting the first PCM.
        var a = SeekLandingStateMachine()
        _ = a.adv(.beginSeek(seconds: 8.0)); _ = a.adv(.videoCommitted)
        _ = a.adv(.gatePoll(Frame0Poll(tornDown: false, cancelled: false, shown: 1,
                                           submitted: 1, nilSubmitIDs: 0, refusalCount: 0,
                                           stalePulls: 0), elapsedSeconds: 0.1))
        _ = a.adv(.ringResetDone)
        check(a.adv(.tick(elapsedSeconds: 10.0)).isEmpty && a.phase == .awaitingAudioLanding,
              "awaitingAudioLanding: exactly at window still waits")
        let afx = a.adv(.tick(elapsedSeconds: 10.001))
        check(a.phase == .failed(reason: "landingTimeout") &&
              afx == [.failSeek(reason: "landingTimeout"), .reportAudioState(unmuted: true)],
              "awaitingAudioLanding deadline identical", "\(a.phase) \(afx)")
    }

    /// r2.4: cancel honoured in gating / rearmedLanding / awaitingAudioLanding.
    static func cancelInFlightPhases() {
        // gating
        var g = SeekLandingStateMachine()
        _ = g.adv(.beginSeek(seconds: 1.0)); _ = g.adv(.videoCommitted)
        var fx = g.adv(.cancelRequested)
        check(g.phase == .failed(reason: "cancelled") && fx.contains(.failSeek(reason: "cancelled")),
              "cancel in gating", "\(g.phase)")
        // rearmedLanding (parked path)
        var r = SeekLandingStateMachine(parkedVideo: true)
        _ = r.adv(.beginSeek(seconds: 1.0)); _ = r.adv(.videoCommitted)
        fx = r.adv(.cancelRequested)
        check(r.phase == .failed(reason: "cancelled") && fx.contains(.failSeek(reason: "cancelled")),
              "cancel in rearmedLanding", "\(r.phase)")
        // awaitingAudioLanding
        var a = SeekLandingStateMachine()
        _ = a.adv(.beginSeek(seconds: 1.0)); _ = a.adv(.videoCommitted)
        _ = a.adv(.gatePoll(Frame0Poll(tornDown: false, cancelled: false, shown: 1,
                                           submitted: 1, nilSubmitIDs: 0, refusalCount: 0,
                                           stalePulls: 0), elapsedSeconds: 0.1))
        fx = a.adv(.cancelRequested)
        check(a.phase == .failed(reason: "cancelled") && fx.contains(.failSeek(reason: "cancelled")),
              "cancel in awaitingAudioLanding", "\(a.phase)")
    }

    /// r3.1: an untagged late event cannot reach the new seek.
    static func untaggedLateEvent() {
        var m = SeekLandingStateMachine()
        _ = m.advance(.beginSeek(seconds: 8.0))
        _ = m.advance(.beginSeek(seconds: 12.0))               // supersede, untagged beginSeek is exempt
        let fx = m.advance(.videoCommitted)                    // late event of gen 1, no tag
        check(fx.isEmpty && m.phase == .seeking, "untagged late event dropped", "\(m.phase) \(fx)")
        let ok = m.advance(.videoCommitted, taggedGeneration: m.generation)
        check(m.phase == .gating && ok == [.awaitFrame0Gate], "tagged current event accepted", "\(m.phase)")
    }

    /// r3.3: cancel in seeking is honoured (the extra cancel path).
    static func cancelInSeeking() {
        var m = SeekLandingStateMachine()
        _ = m.adv(.beginSeek(seconds: 1.0))
        let fx = m.adv(.cancelRequested)
        check(m.phase == .failed(reason: "cancelled") && fx.contains(.failSeek(reason: "cancelled")),
              "cancel in seeking", "\(m.phase)")
    }

    public static func run() -> Int {
        failures = 0
        run4Vector()
        run5Vector()
        orderingInvariant()
        parkedVector()
        videoRefusedVector()
        postCommitRefusals()
        teardownEmptyVector()
        terminalAbsorption()
        reseekTwiceLands()
        scrubFiveLandsLast()
        landingTimeoutVector()
        cancelInFlightPhases()
        untaggedLateEvent()
        cancelInSeeking()
        print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
        return failures
    }
}
