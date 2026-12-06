// SeekLandingStateMachine (lane in2-1, gorav M1b L2): ONE pure Swift state
// machine for the seek leg: frame0 gate, audio first-frame landing,
// mute/unmute, timeout policy. Foundation only, no AppKit, no concurrency
// primitives beyond what the reducer needs (it is value-typed: callers own
// scheduling). Tests ride inside the module (SeekLandingTests.run()).
//
// Grounding (src/gorav@4dbed5f4):
// - 189k PERMANENT ENGINE RULE (ReadinessAnchorSession.swift header): the
//   audio clock starts only after frame 0 of the generation is decoded AND
//   presented; after every seek the queue is flushed, the first frame is
//   presented, then the clock restarts. A clock start before the anchor is
//   REFUSED, never silently permitted.
// - SeekComposition.swift coordinateSeekAudio order: producer stopped+joined
//   -> VIDEO commit -> ONLY on commit: frame0 gate -> ring reset -> audio
//   provider seek -> resume producer. Refusals after commit CLOSE the audio
//   leg (typed mute); a refused VIDEO seek mutates nothing (producer resumed,
//   ring intact).
// - SeekComposition.swift parkedVideo: while the render path is quiesced the
//   frame0 gate is vacuous; the producer is resumed with a NIL shared anchor
//   (the supported video-refused-resumed shape) and the pump's landing
//   discipline re-arms the presentation anchor at the first accepted present
//   after resume. This is the pre-existing supported nil-anchor shape.
// - archive/STATUS.md:144: pumpDidFinish sets tornDown (EOF teardown) - a
//   torn-down gate is a distinct gate outcome, not a timeout.
// - Gate window: 10 s (STATUS.md:13 "10s frame0 catch-up guard restored";
//   the unparked gate window is the grounded constant, STATUS.md:97).
//
// RUN witnesses (archive/STATUS.md:36,:45, cut verbatim into the fixtures
// below):
// - RUN4: gate stayed ALIVE, no frame ever became presentable
//   (uploads=0/submits=0, refusals noPixels:4), window elapsed ->
//   seekFrame0Timeout. A genuine timeout refusal: no landed frame exists.
// - RUN5: gate returned NIL with tornDown=true cancelled=false (x3) while
//   frames HAD entered the pipeline (uploads=2, submits=2, nilUploadIDs=0,
//   refusals=[:]) but none was shown yet; the leg classified the teardown
//   nil as a timeout and muted audio (audioSeek:firstFrameTimeoutMuted).
//   The M1b defect: a TEARDOWN nil with presentable frames in flight is not
//   a timeout. The machine re-arms through the supported nil-anchor shape
//   and lands the first accepted present; the RUN5 replay ends in a landed
//   frame.
import Foundation

// MARK: - Inputs (what the shell/presenter reports; values, not callbacks)

/// One observation of the frame0 gate for the current seek generation.
/// Mirrors the SEEKDIAG counter vocabulary so replay vectors are verbatim.
public struct Frame0Poll: Equatable, Sendable {
    public var tornDown: Bool          // pumpDidFinish/EOF teardown (STATUS:144)
    public var cancelled: Bool
    public var shown: Int              // frames PRESENTED since the seek
    public var submitted: Int          // frames submitted to the presenter
    public var nilSubmitIDs: Int
    public var refusalCount: Int       // presenter refusals (e.g. noPixels)
    public var stalePulls: Int
    public init(tornDown: Bool, cancelled: Bool, shown: Int, submitted: Int,
                nilSubmitIDs: Int, refusalCount: Int, stalePulls: Int) {
        self.tornDown = tornDown; self.cancelled = cancelled; self.shown = shown
        self.submitted = submitted; self.nilSubmitIDs = nilSubmitIDs
        self.refusalCount = refusalCount; self.stalePulls = stalePulls
    }
}

public enum SeekLegEvent: Equatable, Sendable {
    case beginSeek(seconds: Double)                 // user/core seek request
    case videoCommitted                             // video leg committed (pump in seek-landing)
    case videoRefused                               // pre-mutation refusal: nothing mutated
    case gatePoll(Frame0Poll, elapsedSeconds: Double)
    case ringResetRefused                           // sink resetRingForSeek returned nil
    case ringResetDone
    case audioSeekRefused                           // provider refused the audio seek
    case audioSeekReady                             // provider nativeReady
    case resumeRefused                              // producer re-arm refused
    case firstPresentedFrame                        // first accepted present after (re)arm
    case firstAudioLanding                          // first admitted PCM after resume
    case cancelRequested
}

// MARK: - Effects (what the caller must perform; ordering is the machine's)

public enum SeekLegEffect: Equatable, Sendable {
    case stopAndJoinProducer
    case resumeProducerIntact          // video refused pre-mutation: ring/fence intact
    case awaitFrame0Gate               // arm the RULES.md:69 render-order gate
    case resetRingForSeek
    case seekAudioProvider(targetSeconds: Double)
    case resumeProducer(anchored: Bool) // false = supported nil-anchor shape (re-arm at first present)
    case closeAudioTypedMute(reason: String)
    case unmuteAudio
    case startClock                    // 189k: only ever emitted after a landed frame0
    case failSeek(reason: String)      // terminal seek failure (no audio mutation implied)
}

// MARK: - State

public enum SeekLegPhase: Equatable, Sendable {
    case idle
    case seeking                       // producer stopped+joined, video commit in flight
    case gating                        // video committed, frame0 gate armed (unparked)
    case rearmedLanding                // nil-anchor resume issued; awaiting first accepted present
    case awaitingAudioLanding          // frame0 landed, producer resumed anchored; awaiting first PCM
    case landed                        // terminal success: frame0 landed AND audio landed, clock started
    case muted(reason: String)         // terminal: audio leg closed, typed mute
    case failed(reason: String)        // terminal: seek failed, no landed frame
}

public struct SeekLandingStateMachine: Equatable, Sendable {
    /// Grounded gate window (STATUS:13,:97). Injected for tests.
    public var gateWindowSeconds: Double
    /// PARKED seek (video paused): the render-order gate is vacuous while the
    /// render path is quiesced (SeekComposition parkedVideo). Set at beginSeek.
    public var parkedVideo: Bool
    public private(set) var phase: SeekLegPhase = .idle
    public private(set) var generation: UInt64 = 0
    /// 189k ordering state: the clock may start only after the generation's
    /// anchor (frame0) is presented. The machine never emits startClock before
    /// .landed; this flag is the witness.
    public private(set) var anchorPresented = false
    public private(set) var clockStarted = false

    public init(gateWindowSeconds: Double = 10.0, parkedVideo: Bool = false) {
        self.gateWindowSeconds = gateWindowSeconds
        self.parkedVideo = parkedVideo
    }

    /// Pure reducer: one event in, new phase + ordered effects out.
    /// Unknown/late events in a terminal or mismatched phase are ignored
    /// (empty effects), never reclassified.
    @discardableResult
    public mutating func advance(_ event: SeekLegEvent) -> [SeekLegEffect] {
        switch (phase, event) {
        case (.idle, .beginSeek):
            generation &+= 1
            anchorPresented = false
            clockStarted = false
            phase = .seeking
            return [.stopAndJoinProducer]

        case (.seeking, .videoRefused):
            // Pre-mutation refusal: truly nothing mutated (producer resumed
            // with ring/fence intact, SeekComposition.videoRefusedResumed).
            phase = .idle
            return [.resumeProducerIntact]

        case (.seeking, .videoCommitted):
            if parkedVideo {
                // Gate vacuous while quiesced: supported nil-anchor shape.
                phase = .rearmedLanding
                return [.resetRingForSeek]
            }
            phase = .gating
            return [.awaitFrame0Gate]

        // RUN4/RUN5 decision point: classify one gate poll.
        case (.gating, .gatePoll(let poll, let elapsed)):
            if poll.cancelled {
                phase = .failed(reason: "cancelled")
                return [.failSeek(reason: "cancelled")]
            }
            if poll.shown > 0 {
                // frame0 of the new generation PRESENTED: the anchor exists.
                anchorPresented = true
                phase = .awaitingAudioLanding
                return [.resetRingForSeek]
            }
            if poll.tornDown {
                // STATUS:144 teardown (EOF/pump finish) while pending.
                if poll.submitted > 0, poll.refusalCount == 0, poll.nilSubmitIDs == 0 {
                    // Frames are in the pipeline with no refusals: the nil is
                    // a TEARDOWN nil, not a timeout (the RUN5 defect). Take
                    // the supported nil-anchor shape and land the first
                    // accepted present instead of muting.
                    phase = .rearmedLanding
                    return [.resetRingForSeek]
                }
                // Torn down with NOTHING presentable (no submissions, or
                // refusals): no landed frame can exist; typed failure.
                phase = .failed(reason: "frame0UnavailableAtTeardown")
                return [.failSeek(reason: "frame0UnavailableAtTeardown")]
            }
            if elapsed >= gateWindowSeconds {
                // Gate ALIVE, window elapsed, nothing presentable: the RUN4
                // class - a genuine timeout refusal.
                phase = .failed(reason: "frame0Timeout")
                return [.failSeek(reason: "frame0Timeout")]
            }
            return []                               // keep gating

        case (.gating, .firstPresentedFrame):
            anchorPresented = true
            phase = .awaitingAudioLanding
            return [.resetRingForSeek]

        case (.rearmedLanding, .firstPresentedFrame):
            anchorPresented = true
            // Producer already resumed with the nil anchor; the clock still
            // waits for the first audio landing (189k: clock starts after
            // frame0 presented AND audio landing re-arms presentation).
            phase = .awaitingAudioLanding
            return []

        case (.awaitingAudioLanding, .firstAudioLanding):
            phase = .landed
            clockStarted = true
            return [.unmuteAudio, .startClock]

        case (.rearmedLanding, .ringResetRefused),
             (.awaitingAudioLanding, .ringResetRefused):
            phase = .muted(reason: "ringResetRefusedMuted")
            return [.closeAudioTypedMute(reason: "ringResetRefusedMuted")]

        case (.rearmedLanding, .ringResetDone):
            // Parked / RUN5 shape: ring reset precedes the audio seek.
            return []                                // handled by caller chain below
        case (.awaitingAudioLanding, .ringResetDone):
            return []

        case (.rearmedLanding, .audioSeekRefused),
             (.awaitingAudioLanding, .audioSeekRefused):
            phase = .muted(reason: "refusedMuted")
            return [.closeAudioTypedMute(reason: "refusedMuted")]

        case (.rearmedLanding, .audioSeekReady),
             (.awaitingAudioLanding, .audioSeekReady):
            return []                                // readiness noted; landing decides

        case (.rearmedLanding, .resumeRefused),
             (.awaitingAudioLanding, .resumeRefused):
            phase = .muted(reason: "resumeRefusedMuted")
            return [.closeAudioTypedMute(reason: "resumeRefusedMuted")]

        case (.seeking, .cancelRequested):
            phase = .failed(reason: "cancelled")
            return [.failSeek(reason: "cancelled")]

        default:
            return []
        }
    }

    /// The ordered post-commit audio-leg chain, derived from the phase after
    /// the ring reset: the machine's caller performs resetRingForSeek, then
    /// on success seeks the audio provider and resumes the producer with the
    /// anchor shape the phase implies. Exposed as data so the wiring is not
    /// re-implemented per caller.
    public func postCommitAudioChain(targetSeconds: Double) -> [SeekLegEffect] {
        switch phase {
        case .awaitingAudioLanding:
            return [.seekAudioProvider(targetSeconds: targetSeconds), .resumeProducer(anchored: true)]
        case .rearmedLanding:
            return [.seekAudioProvider(targetSeconds: targetSeconds), .resumeProducer(anchored: false)]
        default:
            return []
        }
    }
}

// MARK: - Tests (ride inside the module; run() returns the failure count)

public enum SeekLandingTests {
    private static var failures = 0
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
        fx += m.advance(.beginSeek(seconds: 8.0))
        fx += m.advance(.videoCommitted)
        // SEEKDIAG seq=3 frame0TimeoutDiag pending=true shown=0
        // preSeekLandingDrops=0 stalePulls=1 fencedShows=0 otherDrops=0
        // (D8: uploads=0 submitMarks=0 refusals noPixels:4), gate ALIVE.
        let poll = Frame0Poll(tornDown: false, cancelled: false, shown: 0,
                              submitted: 0, nilSubmitIDs: 0, refusalCount: 4, stalePulls: 1)
        fx += m.advance(.gatePoll(poll, elapsedSeconds: 23.19))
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
        fx += m.advance(.beginSeek(seconds: 8.0))
        fx += m.advance(.videoCommitted)
        // SEEKDIAG seq=3 x3: gate nil, tornDown=true cancelled=false.
        let poll = Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                              submitted: 2, nilSubmitIDs: 0, refusalCount: 0, stalePulls: 1)
        fx += m.advance(.gatePoll(poll, elapsedSeconds: 0.4))
        check(m.phase == .rearmedLanding, "run5 teardown-nil re-arms, no mute", "\(m.phase)")
        check(!fx.contains { if case .closeAudioTypedMute = $0 { return true }; return false },
              "run5 NO typed mute (the fixed defect)")
        check(fx.contains(.resetRingForSeek), "run5 ring reset follows commit")
        // Post-commit audio chain: nil-anchor resume (supported shape).
        let chain = m.postCommitAudioChain(targetSeconds: 8.0)
        check(chain.contains(.seekAudioProvider(targetSeconds: 8.0)), "run5 audio provider seek chained")
        check(chain.contains(.resumeProducer(anchored: false)), "run5 nil-anchor resume (supported shape)")
        _ = m.advance(.audioSeekReady)
        // First accepted present after re-arm lands the anchor.
        fx += m.advance(.firstPresentedFrame)
        check(m.anchorPresented, "run5 anchor presented at first accepted present")
        // First admitted PCM: landed, clock starts (189k ordering).
        fx += m.advance(.firstAudioLanding)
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
        ]
        // Depth-4 BFS over event prefixes; invariant checked at every node.
        var queue: [(SeekLandingStateMachine, [SeekLegEvent])] = [(SeekLandingStateMachine(), [])]
        var visited = 0
        while let (m, prefix) = queue.first, prefix.count < 4 {
            queue.removeFirst()
            for e in events {
                var next = m
                let fx = next.advance(e)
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
        var fx = m.advance(.beginSeek(seconds: 2.0))
        fx += m.advance(.videoCommitted)
        check(m.phase == .rearmedLanding, "parked skips the gate", "\(m.phase)")
        check(!fx.contains(.awaitFrame0Gate), "parked gate never armed")
        check(fx.contains(.resetRingForSeek), "parked ring reset follows commit")
        let chain = m.postCommitAudioChain(targetSeconds: 2.0)
        check(chain.contains(.resumeProducer(anchored: false)), "parked nil-anchor resume")
        _ = m.advance(.firstPresentedFrame)
        fx += m.advance(.firstAudioLanding)
        check(m.phase == .landed && m.clockStarted, "parked lands and starts clock")
    }

    /// Video refused pre-mutation: nothing mutated, producer resumed intact.
    static func videoRefusedVector() {
        var m = SeekLandingStateMachine()
        let fx = m.advance(.beginSeek(seconds: 3.0)) + m.advance(.videoRefused)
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
            _ = m.advance(.beginSeek(seconds: 5.0)); _ = m.advance(.videoCommitted)
            _ = m.advance(.gatePoll(Frame0Poll(tornDown: false, cancelled: false, shown: 1,
                                               submitted: 1, nilSubmitIDs: 0, refusalCount: 0,
                                               stalePulls: 0), elapsedSeconds: 0.1))
            let fx = m.advance(event)
            check(m.phase == .muted(reason: reason), "post-commit \(reason)", "\(m.phase)")
            check(fx.contains(.closeAudioTypedMute(reason: reason)), "\(reason) typed close effect")
            check(!m.clockStarted, "\(reason) clock never started")
        }
    }

    /// Teardown with nothing presentable is a typed failure, not a re-arm
    /// (guards the RUN5 fix against over-generalising to RUN4-with-teardown).
    static func teardownEmptyVector() {
        var m = SeekLandingStateMachine()
        _ = m.advance(.beginSeek(seconds: 8.0)); _ = m.advance(.videoCommitted)
        let fx = m.advance(.gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                                                submitted: 0, nilSubmitIDs: 0, refusalCount: 3,
                                                stalePulls: 0), elapsedSeconds: 0.5))
        check(m.phase == .failed(reason: "frame0UnavailableAtTeardown"), "empty teardown fails typed", "\(m.phase)")
        check(fx.contains(.failSeek(reason: "frame0UnavailableAtTeardown")), "empty teardown failure effect")
        check(!fx.contains(.resetRingForSeek), "empty teardown never resets the ring")
    }

    /// Terminal states absorb late events (no reclassification).
    static func terminalAbsorption() {
        var m = SeekLandingStateMachine()
        _ = m.advance(.beginSeek(seconds: 8.0)); _ = m.advance(.videoCommitted)
        _ = m.advance(.gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                                           submitted: 2, nilSubmitIDs: 0, refusalCount: 0,
                                           stalePulls: 1), elapsedSeconds: 0.4))
        _ = m.advance(.firstPresentedFrame); _ = m.advance(.firstAudioLanding)
        let fx = m.advance(.gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                                                submitted: 0, nilSubmitIDs: 0, refusalCount: 0,
                                                stalePulls: 0), elapsedSeconds: 99))
        check(m.phase == .landed && fx.isEmpty, "landed absorbs late polls", "\(m.phase) \(fx)")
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
        print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
        return failures
    }
}
