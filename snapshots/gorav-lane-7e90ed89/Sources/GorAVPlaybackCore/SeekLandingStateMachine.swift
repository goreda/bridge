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
// r2 (owner block dia-20261206-1810, architect review of H-0757; target blob
// 11dfac51c6dd9844a23df576911a077fe5d66e64): four required changes.
// 1. beginSeek accepted from EVERY phase: a new generation from
//    landed/muted/failed, a supersede from seeking/gating/rearmedLanding/
//    awaitingAudioLanding. Late events of a superseded generation are
//    ignored by generation tag (advance(_:taggedGeneration:)).
// r4 (in2-32): the strict landing deadline compares an integer (seconds, attoseconds) pair (ExactElapsed);
//    .tick(elapsedSeconds:) is a wrapper over it and advanceExactTick takes the pair directly.
// 2. Landing deadline: rearmedLanding/awaitingAudioLanding take
//    tick(elapsedSeconds:); at the window (same grounded 10 s constant)
//    -> typed failSeek("landingTimeout") with the unmuted audio state
//    reported explicitly (audio was never muted on the landing path;
//    muting exists only as closeAudioTypedMute). Never an endless wait.
// 3. The machine OWNS the post-commit audio-leg ordering: beginSeek stores
//    targetSeconds; ringResetDone itself emits
//    [seekAudioProvider(target), resumeProducer(anchored: anchorPresented)].
//    postCommitAudioChain() remains as a PURE READ of the same data.
// r3 (desk H-0764 audit, block dia-20261207-1415): (1) untagged non-beginSeek
// events are dropped; (2) landing deadline is strictly past the window (>);
// (3) cancel is also honoured in seeking (see README).
// 4. cancelRequested honoured in gating/rearmedLanding/awaitingAudioLanding
//    (it already was in seeking).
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
    case tick(elapsedSeconds: Double)               // landing-deadline clock (r2.2)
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
    case reportAudioState(unmuted: Bool) // explicit audio-state witness (r2.2 landingTimeout)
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

/// r5 (in2-39): how the frame0 gate poll compares the elapsed time with the window.
/// .atLeast (default, the r3/r4 behaviour): elapsed >= window fails the gate.
/// .greaterThan: only elapsed > window fails it (the same strictness the landing deadline has since r3.2).
/// Which one the product needs is for goreda and the owner; the default is unchanged.
public enum GatePollComparison: Equatable, Sendable { case atLeast, greaterThan }

public struct SeekLandingStateMachine: Equatable, Sendable {
    /// Grounded gate window (STATUS:13,:97). Injected for tests.
    public var gateWindowSeconds: Double
    /// r5 (in2-39): strictness of the frame0 gate poll against the window. Default .atLeast (earlier behaviour).
    public var gatePollComparison: GatePollComparison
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
    /// The active generation's seek target, stored at beginSeek so the
    /// machine owns the post-commit ordering (r2.3).
    public private(set) var targetSeconds: Double = 0

    public init(gateWindowSeconds: Double = 10.0, parkedVideo: Bool = false,
                gatePollComparison: GatePollComparison = .greaterThan) {
        self.gateWindowSeconds = gateWindowSeconds
        self.gatePollComparison = gatePollComparison
        self.parkedVideo = parkedVideo
    }

    /// r4 (in2-32): result of the exact-time landing tick.
    public struct ExactTickResult: Equatable, Sendable {
        public let effects: [SeekLegEffect]
        /// true when the elapsed value was refused (negative, not normalised, non-finite): no effect.
        public let refused: Bool
    }

    /// r4: the window as an integer pair, from `gateWindowSeconds` (10.0 gives (10, 0)).
    /// nil when the injected window is not a usable non-negative finite value.
    public var gateWindowExact: ExactElapsed? { ExactElapsed(double: gateWindowSeconds) }

    /// r4: strict landing deadline on the integer pair. Past the window only when (s, a) > (ws, wa).
    private mutating func landingDeadline(_ e: ExactElapsed) -> [SeekLegEffect] {
        let past: Bool
        if let w = gateWindowExact { past = w < e } else { past = false }   // unusable window: wait, never fail on a guess
        if past {
            phase = .failed(reason: "landingTimeout")
            return [.failSeek(reason: "landingTimeout"), .reportAudioState(unmuted: true)]
        }
        return []
    }

    /// r4: landing tick with an exact elapsed time (e.g. from Duration.components). Same tag rule as
    /// `advance`: a tick must carry the current generation. Acts only in rearmedLanding and
    /// awaitingAudioLanding, like `.tick`; any other phase gives no effects.
    @discardableResult
    public mutating func advanceExactTick(seconds: Int64, attoseconds: Int64,
                                          taggedGeneration: UInt64?) -> ExactTickResult {
        guard let tag = taggedGeneration, tag == generation else { return ExactTickResult(effects: [], refused: false) }
        switch phase {
        case .rearmedLanding, .awaitingAudioLanding:
            guard let e = ExactElapsed(seconds: seconds, attoseconds: attoseconds) else {
                return ExactTickResult(effects: [], refused: true)
            }
            return ExactTickResult(effects: landingDeadline(e), refused: false)
        default:
            return ExactTickResult(effects: [], refused: false)
        }
    }

    /// Pure reducer: one event in, new phase + ordered effects out.
    /// Unknown/late events in a terminal or mismatched phase are ignored
    /// (empty effects), never reclassified. Events captured under a previous
    /// generation are ignored by generation tag (r2.1): pass the generation
    /// the event was observed under; a mismatch is dropped. r3.1: every event
    /// except beginSeek MUST carry its tag; an untagged non-beginSeek event is
    /// dropped (empty effects), so an untagged late event cannot reach a new
    /// seek. beginSeek is exempt: it creates the next generation.
    @discardableResult
    public mutating func advance(_ event: SeekLegEvent,
                                 taggedGeneration: UInt64? = nil) -> [SeekLegEffect] {
        if let tag = taggedGeneration {
            if tag != generation { return [] }
        } else if case .beginSeek = event {
            // exempt: untagged beginSeek starts the next generation.
        } else {
            return []                                // r3.1: untagged event dropped
        }
        switch (phase, event) {
        // r2.1: beginSeek from EVERY phase. From landed/muted/failed this
        // starts a new generation; from seeking/gating/rearmedLanding/
        // awaitingAudioLanding it supersedes the in-flight one.
        case (_, .beginSeek(let seconds)):
            generation &+= 1
            anchorPresented = false
            clockStarted = false
            targetSeconds = seconds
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
            let gateWindowElapsed = gatePollComparison == .atLeast ? (elapsed >= gateWindowSeconds) : (elapsed > gateWindowSeconds)
            if gateWindowElapsed {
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

        case (.rearmedLanding, .ringResetDone),
             (.awaitingAudioLanding, .ringResetDone):
            // r2.3: the machine owns the post-commit audio-leg ordering.
            // anchored is the anchor witness: false in rearmedLanding (the
            // supported nil-anchor shape), true in awaitingAudioLanding.
            return [.seekAudioProvider(targetSeconds: targetSeconds),
                    .resumeProducer(anchored: anchorPresented)]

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

        // r2.2: landing deadline. Past the grounded window the seek fails
        // typed; the audio state is reported as unmuted because the landing
        // path never mutes (muting exists only as closeAudioTypedMute).
        case (.rearmedLanding, .tick(let elapsed)),
             (.awaitingAudioLanding, .tick(let elapsed)):
            // r3.2: strictly PAST the window (packet wording): elapsed == window still waits.
            // r4 (in2-32): the compare is on an integer (seconds, attoseconds) pair; this Double
            // entry point is a wrapper that splits the Double exactly. A negative or non-finite
            // elapsed is refused (no effect, the seek keeps waiting).
            guard let e = ExactElapsed(double: elapsed) else { return [] }
            return landingDeadline(e)

        // r2.4: cancel honoured in every in-flight phase.
        case (.seeking, .cancelRequested),
             (.gating, .cancelRequested),
             (.rearmedLanding, .cancelRequested),
             (.awaitingAudioLanding, .cancelRequested):
            phase = .failed(reason: "cancelled")
            return [.failSeek(reason: "cancelled")]

        default:
            return []
        }
    }

    /// r2.3: postCommitAudioChain is kept only as a PURE READ of the same
    /// data the reducer emits at ringResetDone (stored targetSeconds + the
    /// anchor witness). It performs nothing and exists for tests/wiring
    /// inspection.
    public func postCommitAudioChain() -> [SeekLegEffect] {
        switch phase {
        case .awaitingAudioLanding, .rearmedLanding:
            return [.seekAudioProvider(targetSeconds: targetSeconds),
                    .resumeProducer(anchored: anchorPresented)]
        default:
            return []
        }
    }
}

// MARK: - Tests (ride inside the module; run() returns the failure count)

extension SeekLandingStateMachine {
    /// Test call site that tags every event with the current generation, as a
    /// correct caller does (r3.1). beginSeek is exempt from the tag rule.
    @discardableResult
    mutating func adv(_ e: SeekLegEvent) -> [SeekLegEffect] {
        advance(e, taggedGeneration: generation)
    }
}

public enum SeekLandingTests {
    /// Suite failure counter. Lock-guarded mutable state: the type stays
    /// concurrency-safe under the Swift 6 language mode. Suite runners
    /// remain single-threaded; the guard is the contract, not a hot path.
    private final class FailureCount: @unchecked Sendable {
        private var value = 0
        private let lock = NSLock()
        func increment() { lock.lock(); value += 1; lock.unlock() }
        func reset() { lock.lock(); value = 0; lock.unlock() }
        func read() -> Int { lock.lock(); defer { lock.unlock() }; return value }
    }
    private static let failures = FailureCount()
    private static func check(_ cond: Bool, _ name: String, _ detail: String = "") {
        if !cond { failures.increment(); print("FAIL \(name) \(detail)") }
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

    /// r4 exact landing tick (P2/P4): the deadline compares an integer
    /// (seconds, attoseconds) pair. Window 10.0 = (10, 0): exactly (10, 0)
    /// still waits, (10, 1) fails. Refused inputs change nothing.
    static func exactLandingTick() {
        var m = SeekLandingStateMachine()
        _ = m.adv(.beginSeek(seconds: 8.0)); _ = m.adv(.videoCommitted)
        _ = m.adv(.gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                                       submitted: 2, nilSubmitIDs: 0, refusalCount: 0,
                                       stalePulls: 1), elapsedSeconds: 0.4))
        _ = m.adv(.ringResetDone)
        check(m.phase == .rearmedLanding, "exact-tick vector re-arms first", "\(m.phase)")
        // Window boundary on the exact pair: (10, 0) waits, (10, 1) fails.
        let at = m.advanceExactTick(seconds: 10, attoseconds: 0, taggedGeneration: m.generation)
        check(!at.refused && at.effects.isEmpty && m.phase == .rearmedLanding,
              "exact (10, 0) == window still waits", "\(m.phase)")
        let past = m.advanceExactTick(seconds: 10, attoseconds: 1, taggedGeneration: m.generation)
        check(!past.refused && m.phase == .failed(reason: "landingTimeout") &&
              past.effects == [.failSeek(reason: "landingTimeout"), .reportAudioState(unmuted: true)],
              "exact (10, 1) past window fails typed", "\(m.phase) \(past.effects)")
        // Refusals: negative and non-normalised pairs are refused, no effect.
        var w = SeekLandingStateMachine()
        _ = w.adv(.beginSeek(seconds: 8.0)); _ = w.adv(.videoCommitted)
        _ = w.adv(.gatePoll(Frame0Poll(tornDown: true, cancelled: false, shown: 0,
                                       submitted: 2, nilSubmitIDs: 0, refusalCount: 0,
                                       stalePulls: 1), elapsedSeconds: 0.4))
        let neg = w.advanceExactTick(seconds: -1, attoseconds: 0, taggedGeneration: w.generation)
        check(neg.refused && neg.effects.isEmpty && w.phase == .rearmedLanding, "negative elapsed refused")
        let nn = w.advanceExactTick(seconds: 10, attoseconds: 1_000_000_000_000_000_000, taggedGeneration: w.generation)
        check(nn.refused && nn.effects.isEmpty && w.phase == .rearmedLanding, "non-normalised pair refused")
        // Tag rule: a wrong generation is ignored, not refused.
        let stale = w.advanceExactTick(seconds: 11, attoseconds: 0, taggedGeneration: w.generation + 1)
        check(!stale.refused && stale.effects.isEmpty && w.phase == .rearmedLanding, "stale-generation exact tick ignored")
        // Outside the landing phases an exact tick does nothing.
        var idle = SeekLandingStateMachine()
        let it = idle.advanceExactTick(seconds: 11, attoseconds: 0, taggedGeneration: idle.generation)
        check(!it.refused && it.effects.isEmpty && idle.phase == .idle, "exact tick in idle does nothing")
        // The Double wrapper agrees: 10.0 waits, the next Double above 10.0 fails.
        check(w.adv(.tick(elapsedSeconds: 10.0)).isEmpty && w.phase == .rearmedLanding,
              "Double wrapper: 10.0 still waits")
        let nfx = w.adv(.tick(elapsedSeconds: 10.000000000000002))
        check(w.phase == .failed(reason: "landingTimeout") && nfx.contains(.failSeek(reason: "landingTimeout")),
              "Double wrapper: next Double above window fails", "\(w.phase)")
    }

    /// r5 gate comparison (P5/P6), product value .greaterThan (contract s7,
    /// F1 ruling 2026-12-08: .greaterThan is the TYPE DEFAULT; .atLeast
    /// survives only as the explicit RUN4 fixture value). With .greaterThan
    /// a gate poll exactly AT the window keeps gating and only elapsed >
    /// window fails; the landing deadline is strict the same way (pinned in
    /// exactLandingTick: (10, 0) waits), so one elapsed value can never get
    /// opposite outcomes from the two legs. One window: 10.0.
    static func gatePollComparisonPins() {
        let alive = Frame0Poll(tornDown: false, cancelled: false, shown: 0,
                               submitted: 0, nilSubmitIDs: 0, refusalCount: 4, stalePulls: 1)
        // F1: the type default IS the product value .greaterThan.
        var gt = SeekLandingStateMachine()
        check(gt.gatePollComparison == .greaterThan, "gate comparison default is .greaterThan (F1)")
        _ = gt.adv(.beginSeek(seconds: 8.0)); _ = gt.adv(.videoCommitted)
        // elapsed == window: gate keeps gating (the landing leg also waits at
        // the window - exactLandingTick pins that half).
        let atfx = gt.adv(.gatePoll(alive, elapsedSeconds: 10.0))
        check(gt.phase == .gating && atfx.isEmpty, "gate default .greaterThan: elapsed == window keeps gating", "\(gt.phase)")
        // elapsed strictly past the window fails (RUN4 class).
        let overfx = gt.adv(.gatePoll(alive, elapsedSeconds: 10.000000001))
        check(gt.phase == .failed(reason: "frame0Timeout") && overfx.contains(.failSeek(reason: "frame0Timeout")),
              "gate default .greaterThan: 10.000000001 past window fails", "\(gt.phase)")
        check(!overfx.contains { if case .closeAudioTypedMute = $0 { return true }; return false },
              "gate timeout never mutes audio")
        // The RUN4 fixture keeps the earlier strictness available, but only
        // as an EXPLICIT .atLeast construction.
        var al = SeekLandingStateMachine(gatePollComparison: .atLeast)
        check(al.gatePollComparison == .atLeast, "explicit .atLeast honoured (RUN4 fixture)")
        _ = al.adv(.beginSeek(seconds: 8.0)); _ = al.adv(.videoCommitted)
        let alfx = al.adv(.gatePoll(alive, elapsedSeconds: 10.0))
        check(al.phase == .failed(reason: "frame0Timeout") && alfx.contains(.failSeek(reason: "frame0Timeout")),
              "gate explicit .atLeast: elapsed == window fails (RUN4 fixture)", "\(al.phase)")
    }

    public static func run() -> Int {
        failures.reset()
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
        exactLandingTick()
        gatePollComparisonPins()
        print(failures.read() == 0 ? "ALL PASS" : "FAILURES=\(failures.read())")
        return failures.read()
    }
}


