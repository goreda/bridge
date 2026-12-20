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
struct Frame0Poll: Equatable, Sendable {
    var tornDown: Bool          // pumpDidFinish/EOF teardown (STATUS:144)
    var cancelled: Bool
    var shown: Int              // frames PRESENTED since the seek
    var submitted: Int          // frames submitted to the presenter
    var nilSubmitIDs: Int
    var refusalCount: Int       // presenter refusals (e.g. noPixels)
    var stalePulls: Int
    init(tornDown: Bool, cancelled: Bool, shown: Int, submitted: Int,
                nilSubmitIDs: Int, refusalCount: Int, stalePulls: Int) {
        self.tornDown = tornDown; self.cancelled = cancelled; self.shown = shown
        self.submitted = submitted; self.nilSubmitIDs = nilSubmitIDs
        self.refusalCount = refusalCount; self.stalePulls = stalePulls
    }
}

enum SeekLegEvent: Equatable, Sendable {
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

enum SeekLegEffect: Equatable, Sendable {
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

enum SeekLegPhase: Equatable, Sendable {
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
enum GatePollComparison: Equatable, Sendable { case atLeast, greaterThan }

struct SeekLandingStateMachine: Equatable, Sendable {
    /// Grounded gate window (STATUS:13,:97). Injected for tests.
    var gateWindowSeconds: Double
    /// r5 (in2-39): strictness of the frame0 gate poll against the window. Default .atLeast (earlier behaviour).
    var gatePollComparison: GatePollComparison
    /// PARKED seek (video paused): the render-order gate is vacuous while the
    /// render path is quiesced (SeekComposition parkedVideo). Set at beginSeek.
    var parkedVideo: Bool
    private(set) var phase: SeekLegPhase = .idle
    private(set) var generation: UInt64 = 0
    /// 189k ordering state: the clock may start only after the generation's
    /// anchor (frame0) is presented. The machine never emits startClock before
    /// .landed; this flag is the witness.
    private(set) var anchorPresented = false
    private(set) var clockStarted = false
    /// The active generation's seek target, stored at beginSeek so the
    /// machine owns the post-commit ordering (r2.3).
    private(set) var targetSeconds: Double = 0

    init(gateWindowSeconds: Double = 10.0, parkedVideo: Bool = false,
                gatePollComparison: GatePollComparison = .atLeast) {
        self.gateWindowSeconds = gateWindowSeconds
        self.gatePollComparison = gatePollComparison
        self.parkedVideo = parkedVideo
    }

    /// r4 (in2-32): result of the exact-time landing tick.
    struct ExactTickResult: Equatable, Sendable {
        let effects: [SeekLegEffect]
        /// true when the elapsed value was refused (negative, not normalised, non-finite): no effect.
        let refused: Bool
    }

    /// r4: the window as an integer pair, from `gateWindowSeconds` (10.0 gives (10, 0)).
    /// nil when the injected window is not a usable non-negative finite value.
    var gateWindowExact: ExactElapsed? { ExactElapsed(double: gateWindowSeconds) }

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
    mutating func advanceExactTick(seconds: Int64, attoseconds: Int64,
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
    mutating func advance(_ event: SeekLegEvent,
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
    func postCommitAudioChain() -> [SeekLegEffect] {
        switch phase {
        case .awaitingAudioLanding, .rearmedLanding:
            return [.seekAudioProvider(targetSeconds: targetSeconds),
                    .resumeProducer(anchored: anchorPresented)]
        default:
            return []
        }
    }
}

// MARK: - ExactElapsed.swift

// ExactElapsed.swift (in2-32). Pure, Foundation only. An elapsed time as an integer
// (seconds, attoseconds) pair, so a strict deadline compare needs no Double. Same shape as
// Swift's Duration.components for a non-negative duration.
// Valid: seconds >= 0 and 0 <= attoseconds < 1_000_000_000_000_000_000. Anything else is
// refused (nil): negative durations, a non-normalised pair, and for a Double input a negative,
// non-finite or too-large (>= 2^63 s) value.

struct ExactElapsed: Equatable, Comparable, Sendable {
    static let attosPerSecond: Int64 = 1_000_000_000_000_000_000
    let seconds: Int64
    let attoseconds: Int64

    init?(seconds: Int64, attoseconds: Int64) {
        guard seconds >= 0, attoseconds >= 0, attoseconds < Self.attosPerSecond else { return nil }
        self.seconds = seconds; self.attoseconds = attoseconds
    }

    init?(_ d: Duration) {
        let c = d.components
        self.init(seconds: c.seconds, attoseconds: c.attoseconds)
    }

    /// Exact split of a Double: whole seconds by floor, attoseconds from the (exact) fraction, truncated.
    /// 10.0 gives (10, 0); the next Double above 10.0 gives (10, 1776), so a strict compare sees it.
    init?(double d: Double) {
        guard d.isFinite, d >= 0, d < 9.2e18 else { return nil }
        let whole = d.rounded(.down)
        var s = Int64(whole)
        var a = Int64(((d - whole) * 1e18).rounded(.down))
        if a >= Self.attosPerSecond { s += 1; a = 0 }          // fraction rounded up to a whole second
        self.seconds = s; self.attoseconds = a
    }

    static func < (l: ExactElapsed, r: ExactElapsed) -> Bool {
        l.seconds != r.seconds ? l.seconds < r.seconds : l.attoseconds < r.attoseconds
    }
}
