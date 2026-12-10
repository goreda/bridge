// SeekLegDriver.swift - RUN5 seek contract (docs/dossiers/run5-seek-contract.md)
// section 1 wiring: the ONE driver between the shell's seek path and
// SeekLandingStateMachine + SeekTagAdapter.
//
// Rule S1: no code outside the seek entry's forward may start a seek leg.
// One begin per user seek, through SeekTagAdapter.beginSeek (here:
// seekBegan). Relative seeks are resolved to an absolute target by the
// caller before seekBegan.
//
// The machine DECIDES (section 3 gate classification, L1-L3 landing
// deadline, T1-T4 tags); the performer it is given performs the returned
// effects in order (O1-O4). The driver holds no policy of its own: every
// decision is the machine's, every tag is the adapter's.
//
// Closure captures: the shell captures the Tag that seekBegan returns and
// hands it back with late events and polls, exactly like the canonical
// caller (gor Tests/SeekLanding/main.swift). A stale capture is dropped by
// the adapter with its reason and never reaches the machine.
//
// Counters (T3): pump counters are cumulative in the shell; the driver
// takes cumulative readings and the adapter turns them into per-seek
// deltas. gatePoll's tornDown comes from the real pump teardown signal
// (pumpTeardown), never guessed: the RUN5 classification rests on it.
//
// Product gate comparison (contract section 7, F1 ruling 2026-12-08):
// .greaterThan is the machine TYPE DEFAULT and the driver default. .atLeast
// survives only as an explicit construction, kept for the RUN4 fixture.

import Foundation

/// Performs the machine's effects, in the order given. Ordering is the
/// machine's; the performer only executes (O1-O4).
public protocol SeekLegEffectPerformer {
    func performSeekLegEffects(_ effects: [SeekLegEffect])
}

public struct SeekLegDriver {
    /// One driver call's outcome: the effects the machine emitted (already
    /// handed to the performer, in order), or the adapter's drop reason
    /// when the input never reached the machine.
    public struct Step: Equatable {
        public let effects: [SeekLegEffect]
        public let drop: SeekTagAdapter.Drop?
    }

    public private(set) var adapter = SeekTagAdapter()
    public private(set) var machine: SeekLandingStateMachine
    private let performer: any SeekLegEffectPerformer

    /// Product wiring (F1): gatePollComparison defaults to .greaterThan and
    /// is ALWAYS passed to the machine explicitly.
    public init(performer: any SeekLegEffectPerformer,
                gateWindowSeconds: Double = 10.0,
                gatePollIntervalSeconds: Double = 0.02,
                parkedVideo: Bool = false,
                gatePollComparison: GatePollComparison = .greaterThan) {
        self.performer = performer
        self.gatePollIntervalSeconds = gatePollIntervalSeconds
        self.machine = SeekLandingStateMachine(gateWindowSeconds: gateWindowSeconds,
                                               parkedVideo: parkedVideo,
                                               gatePollComparison: gatePollComparison)
    }

    public var phase: SeekLegPhase { machine.phase }
    public var currentTag: SeekTagAdapter.Tag? { adapter.currentTag }
    /// The machine's gate window in seconds. The shell derives its gate-loop
    /// and landing-watch wall bounds from this (window + 2 poll intervals),
    /// never from session-side literals (D2/D4).
    public var gateWindowSeconds: Double { machine.gateWindowSeconds }
    /// The gate loop's poll cadence in seconds. The shell reads its gate
    /// sleep interval and its wall bound (window + 2 poll intervals) from
    /// this, never from a session-side literal.
    public let gatePollIntervalSeconds: Double

    /// The one seek entry (S1). Mint the tag, take the counter baseline,
    /// feed the begin to the machine untagged-exempt (T1), perform the
    /// effects. Returns the Begin so the shell can capture tag in its
    /// closures.
    @discardableResult
    public mutating func seekBegan(seconds: Double,
                                   cumulative: SeekTagAdapter.Counters) -> SeekTagAdapter.Begin {
        let begin = adapter.beginSeek(seconds: seconds, cumulative: cumulative)
        // beginSeek is the T1-exempt event: it creates the next generation.
        let effects = machine.advance(begin.event)
        performer.performSeekLegEffects(effects)
        return begin
    }

    /// The shell's video leg result (committedAndReset / noChange / other).
    public mutating func videoOutcome(_ outcome: SeekTagAdapter.VideoOutcome,
                                      capturedTag: SeekTagAdapter.Tag? = nil) -> Step {
        feed(adapter.videoFeed(outcome, capturedTag: tag(capturedTag)))
    }

    /// A gate poll from cumulative pump counters. Deltas and the reset
    /// discipline are the adapter's (T3).
    public mutating func gatePoll(cumulative: SeekTagAdapter.Counters,
                                  cancelled: Bool,
                                  elapsedSeconds: Double,
                                  capturedTag: SeekTagAdapter.Tag? = nil) -> Step {
        feed(adapter.poll(cumulative: cumulative, cancelled: cancelled,
                          elapsedSeconds: elapsedSeconds, capturedTag: tag(capturedTag)))
    }

    /// The real pump teardown (EOF / pumpDidFinish). Not generation scoped
    /// (T4): rides on every later poll until a seek lands.
    public mutating func pumpTeardown(cumulative: SeekTagAdapter.Counters,
                                      elapsedSeconds: Double) -> Step {
        feed(adapter.teardown(cumulative: cumulative, elapsedSeconds: elapsedSeconds))
    }

    /// A non-poll event from a shell closure (ringResetDone, audioSeekReady,
    /// audioSeekRefused, ringResetRefused, resumeRefused, firstPresentedFrame,
    /// firstAudioLanding, cancelRequested, ...).
    public mutating func event(_ event: SeekLegEvent,
                               capturedTag: SeekTagAdapter.Tag? = nil) -> Step {
        feed(adapter.late(event, capturedTag: tag(capturedTag)))
    }

    /// Landing-deadline tick as a Double (L2/L3 wrapper).
    public mutating func tick(elapsedSeconds: Double,
                              capturedTag: SeekTagAdapter.Tag? = nil) -> Step {
        event(.tick(elapsedSeconds: elapsedSeconds), capturedTag: capturedTag)
    }

    /// Landing-deadline tick on the exact (seconds, attoseconds) pair (L3).
    public mutating func exactTick(seconds: Int64, attoseconds: Int64) -> Step {
        let t = adapter.currentTag
        let result = machine.advanceExactTick(seconds: seconds, attoseconds: attoseconds,
                                              taggedGeneration: t?.machineGeneration)
        performer.performSeekLegEffects(result.effects)
        return Step(effects: result.effects, drop: nil)
    }

    private func tag(_ captured: SeekTagAdapter.Tag?) -> SeekTagAdapter.Tag {
        // A closure that captured no tag is treated as the current seek;
        // the adapter still drops it when no seek is in flight.
        captured ?? adapter.currentTag ?? SeekTagAdapter.Tag(seek: 0, machineGeneration: 0)
    }

    private mutating func feed(_ result: SeekTagAdapter.Result) -> Step {
        guard let f = result.feed else {
            return Step(effects: [], drop: result.drop)
        }
        let effects = machine.advance(f.event, taggedGeneration: f.taggedGeneration)
        performer.performSeekLegEffects(effects)
        return Step(effects: effects, drop: nil)
    }
}

// MARK: - Tests (ride inside the module; run() returns the failure count)

public enum SeekLegDriverTests {
    private nonisolated(unsafe) static var failures = 0
    private static func check(_ cond: Bool, _ name: String, _ detail: String = "") {
        if !cond { failures += 1; print("FAIL \(name) \(detail)") }
        else { print("PASS \(name)") }
    }

    /// Fake performer: records every effect in the order the driver handed
    /// them over.
    private final class EffectRecorder: SeekLegEffectPerformer {
        private(set) var recorded: [SeekLegEffect] = []
        func performSeekLegEffects(_ effects: [SeekLegEffect]) { recorded += effects }
    }

    private typealias C = SeekTagAdapter.Counters

    /// RUN4 witness shape (machine header, archive/STATUS.md:36): the gate
    /// stayed ALIVE, no frame ever became presentable (uploads=0/submits=0,
    /// refusals noPixels:4), the window elapsed -> frame0Timeout. Replayed
    /// through the driver.
    static func run4Vector() {
        let rec = EffectRecorder()
        var d = SeekLegDriver(performer: rec)
        let b = d.seekBegan(seconds: 8.0, cumulative: C(shown: 40, submitted: 40,
                                                        nilSubmitIDs: 0, refusalCount: 10, stalePulls: 1))
        check(d.phase == .seeking && rec.recorded == [.stopAndJoinProducer],
              "run4 begin: seeking, stopAndJoinProducer", "\(d.phase) \(rec.recorded)")
        let v = d.videoOutcome(.committedAndReset, capturedTag: b.tag)
        check(v.effects == [.awaitFrame0Gate] && d.phase == .gating,
              "run4 commit: gating, awaitFrame0Gate", "\(d.phase)")
        // Gate alive, nothing presentable, refusals accrue, window not yet
        // elapsed: keep gating, no effects.
        let p1 = d.gatePoll(cumulative: C(shown: 40, submitted: 40, nilSubmitIDs: 0,
                                          refusalCount: 14, stalePulls: 2),
                            cancelled: false, elapsedSeconds: 0.5, capturedTag: b.tag)
        check(p1.effects.isEmpty && d.phase == .gating, "run4 first poll keeps gating", "\(d.phase)")
        // Product strictness (C1, contract section 7): elapsed == window
        // still gates under .greaterThan.
        let p2 = d.gatePoll(cumulative: C(shown: 40, submitted: 40, nilSubmitIDs: 0,
                                          refusalCount: 14, stalePulls: 2),
                            cancelled: false, elapsedSeconds: 10.0, capturedTag: b.tag)
        check(p2.effects.isEmpty && d.phase == .gating,
              "run4 gate poll exactly at window keeps gating (.greaterThan)")
        // Strictly past the window: the genuine RUN4 timeout refusal.
        let p3 = d.gatePoll(cumulative: C(shown: 40, submitted: 40, nilSubmitIDs: 0,
                                          refusalCount: 14, stalePulls: 2),
                            cancelled: false, elapsedSeconds: 10.000000001, capturedTag: b.tag)
        check(p3.effects == [.failSeek(reason: "frame0Timeout")] &&
              d.phase == .failed(reason: "frame0Timeout"),
              "run4 past window: frame0Timeout", "\(d.phase) \(p3.effects)")
        // C4 / G1: a gate timeout NEVER mutes audio.
        check(!rec.recorded.contains { if case .closeAudioTypedMute = $0 { return true }; return false },
              "run4 recorded effects carry no typed mute (C4)")
        check(rec.recorded == [.stopAndJoinProducer, .awaitFrame0Gate, .failSeek(reason: "frame0Timeout")],
              "run4 full effect order", "\(rec.recorded)")
    }

    /// RUN5 witness shape (machine header, archive/STATUS.md:45): gate
    /// returned NIL with tornDown=true cancelled=false while frames HAD
    /// entered the pipeline (uploads=2, submits=2, nilUploadIDs=0,
    /// refusals=[:]), none shown yet. Replayed through the driver: re-arm,
    /// no mute, landed frame, clock starts.
    static func run5Vector() {
        let rec = EffectRecorder()
        var d = SeekLegDriver(performer: rec)
        let b = d.seekBegan(seconds: 8.0, cumulative: C(shown: 50, submitted: 60,
                                                        nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0))
        _ = d.videoOutcome(.committedAndReset, capturedTag: b.tag)
        // Real pump teardown (C3), cumulative counters: +2 submits, +1 stale pull.
        let t = d.pumpTeardown(cumulative: C(shown: 50, submitted: 62, nilSubmitIDs: 0,
                                             refusalCount: 0, stalePulls: 1),
                               elapsedSeconds: 0.4)
        check(t.effects == [.resetRingForSeek] && d.phase == .rearmedLanding,
              "run5 teardown-nil re-arms through the driver", "\(d.phase) \(t.effects)")
        check(!rec.recorded.contains { if case .closeAudioTypedMute = $0 { return true }; return false },
              "run5 NO typed mute (G1)")
        let r = d.event(.ringResetDone, capturedTag: b.tag)
        check(r.effects == [.seekAudioProvider(targetSeconds: 8.0), .resumeProducer(anchored: false)],
              "run5 ringResetDone emits the ordered chain", "\(r.effects)")
        check(d.event(.audioSeekReady, capturedTag: b.tag).effects.isEmpty,
              "run5 audioSeekReady noted, no effects")
        check(d.event(.firstPresentedFrame, capturedTag: b.tag).effects.isEmpty &&
              d.machine.anchorPresented && d.phase == .awaitingAudioLanding,
              "run5 first accepted present lands the anchor", "\(d.phase)")
        let l = d.event(.firstAudioLanding, capturedTag: b.tag)
        check(l.effects == [.unmuteAudio, .startClock] && d.phase == .landed && d.machine.clockStarted,
              "run5 first audio landing: landed, clock starts", "\(d.phase)")
        check(rec.recorded == [.stopAndJoinProducer, .awaitFrame0Gate, .resetRingForSeek,
                               .seekAudioProvider(targetSeconds: 8.0), .resumeProducer(anchored: false),
                               .unmuteAudio, .startClock],
              "run5 full effect order (O1-O4)", "\(rec.recorded)")
    }

    /// C1 (F1): the driver's machine carries the product gate comparison.
    static func productGateComparison() {
        var d = SeekLegDriver(performer: EffectRecorder())
        check(d.machine.gatePollComparison == .greaterThan,
              "driver constructs the machine with .greaterThan (C1)")
        let b = d.seekBegan(seconds: 8.0, cumulative: C())
        _ = d.videoOutcome(.committedAndReset, capturedTag: b.tag)
        let at = d.gatePoll(cumulative: C(), cancelled: false, elapsedSeconds: 10.0, capturedTag: b.tag)
        check(at.effects.isEmpty && d.phase == .gating,
              "C1 live: gate poll at the window keeps gating")
        // An explicit .atLeast stays available for source compatibility.
        var legacy = SeekLegDriver(performer: EffectRecorder(), gatePollComparison: .atLeast)
        check(legacy.machine.gatePollComparison == .atLeast, "explicit .atLeast honoured")
        let lb = legacy.seekBegan(seconds: 8.0, cumulative: C())
        _ = legacy.videoOutcome(.committedAndReset, capturedTag: lb.tag)
        let lf = legacy.gatePoll(cumulative: C(), cancelled: false, elapsedSeconds: 10.0, capturedTag: lb.tag)
        check(lf.effects == [.failSeek(reason: "frame0Timeout")],
              "explicit .atLeast: gate poll at the window fails (earlier behaviour)")
    }

    /// T3: cumulative counters become per-seek deltas across two seeks; a
    /// counter reset drops the poll with its reason and the machine is not
    /// fed.
    static func counterDeltas() {
        let rec = EffectRecorder()
        var d = SeekLegDriver(performer: rec)
        let b1 = d.seekBegan(seconds: 1.0, cumulative: C(shown: 100, submitted: 120,
                                                         nilSubmitIDs: 1, refusalCount: 3, stalePulls: 4))
        _ = d.videoOutcome(.committedAndReset, capturedTag: b1.tag)
        let p1 = d.gatePoll(cumulative: C(shown: 103, submitted: 125, nilSubmitIDs: 1,
                                          refusalCount: 3, stalePulls: 6),
                            cancelled: false, elapsedSeconds: 0.1, capturedTag: b1.tag)
        check(p1.drop == nil, "seek 1 poll accepted", "\(String(describing: p1.drop))")
        // The machine saw deltas since seek 1: shown 3, submitted 5,
        // stalePulls 2 (its shown>0 classification took the anchor).
        check(d.phase == .awaitingAudioLanding && p1.effects == [.resetRingForSeek],
              "seek 1 delta poll: shown 3 > 0 lands the anchor", "\(d.phase)")
        let b2 = d.seekBegan(seconds: 2.0, cumulative: C(shown: 180, submitted: 200,
                                                         nilSubmitIDs: 2, refusalCount: 9, stalePulls: 7))
        check(b2.tag.seek == 2 && b2.tag.machineGeneration == d.machine.generation,
              "second seek mints tag 2, mirror equals the machine")
        _ = d.videoOutcome(.committedAndReset, capturedTag: b2.tag)
        let p2 = d.gatePoll(cumulative: C(shown: 181, submitted: 204, nilSubmitIDs: 2,
                                          refusalCount: 12, stalePulls: 7),
                            cancelled: false, elapsedSeconds: 0.1, capturedTag: b2.tag)
        // Delta since seek 2: shown 1 -> anchor presented again.
        check(p2.effects == [.resetRingForSeek] && d.phase == .awaitingAudioLanding,
              "seek 2 delta uses the seek 2 baseline", "\(d.phase)")
        // Counter reset: a field going backwards drops the poll, machine untouched.
        let before = rec.recorded.count
        let pr = d.gatePoll(cumulative: C(shown: 5, submitted: 7), cancelled: false,
                            elapsedSeconds: 0.2, capturedTag: b2.tag)
        check(pr.drop == .counterWentBackwards(field: "shown", was: 181, now: 5) &&
              pr.effects.isEmpty && rec.recorded.count == before,
              "counter reset: dropped with field and values, machine not fed", "\(String(describing: pr.drop))")
    }

    /// T1/T2: a stale closure capture is dropped by the adapter and never
    /// reaches the machine; teardown applies to every generation (T4).
    static func tagsAndTeardown() {
        let rec = EffectRecorder()
        var d = SeekLegDriver(performer: rec)
        let b1 = d.seekBegan(seconds: 1.0, cumulative: C(shown: 10, submitted: 12))
        _ = d.videoOutcome(.committedAndReset, capturedTag: b1.tag)
        let b2 = d.seekBegan(seconds: 2.0, cumulative: C(shown: 10, submitted: 12))
        let late = d.event(.videoCommitted, capturedTag: b1.tag)
        check(late.drop == .staleTag(eventSeek: 1, currentSeek: 2) && late.effects.isEmpty &&
              d.phase == .seeking,
              "stale closure capture dropped, machine in the new seek", "\(d.phase)")
        // Teardown before the current seek still marks its polls (T4).
        _ = d.pumpTeardown(cumulative: C(shown: 10, submitted: 15), elapsedSeconds: 0.3)
        _ = d.videoOutcome(.committedAndReset, capturedTag: b2.tag)
        let p = d.gatePoll(cumulative: C(shown: 10, submitted: 15), cancelled: false,
                           elapsedSeconds: 0.3, capturedTag: b2.tag)
        check(p.effects == [.resetRingForSeek] && d.phase == .rearmedLanding,
              "poll after teardown carries tornDown: re-arm, no timeout", "\(d.phase)")
        // No seek in flight: dropped, performer untouched.
        var fresh = SeekLegDriver(performer: rec)
        let none = fresh.event(.videoCommitted)
        check(none.drop == .noSeekInFlight && none.effects.isEmpty,
              "event before any seek: noSeekInFlight")
    }

    /// L2/L3 through the driver: the exact landing deadline at the window
    /// boundary, and the Double wrapper agreement.
    static func landingDeadline() {
        let rec = EffectRecorder()
        var d = SeekLegDriver(performer: rec, parkedVideo: true)
        let b = d.seekBegan(seconds: 8.0, cumulative: C())
        _ = d.videoOutcome(.committedAndReset, capturedTag: b.tag)
        _ = d.event(.ringResetDone, capturedTag: b.tag)
        check(d.phase == .rearmedLanding, "parked vector re-arms first", "\(d.phase)")
        let at = d.exactTick(seconds: 10, attoseconds: 0)
        check(at.effects.isEmpty && d.phase == .rearmedLanding,
              "exact (10, 0) == window still waits (L2)")
        let past = d.exactTick(seconds: 10, attoseconds: 1)
        check(past.effects == [.failSeek(reason: "landingTimeout"), .reportAudioState(unmuted: true)] &&
              d.phase == .failed(reason: "landingTimeout"),
              "exact (10, 1) past window fails typed (L1)", "\(d.phase)")
        check(!rec.recorded.contains { if case .closeAudioTypedMute = $0 { return true }; return false },
              "landing path never mutes (L1)")
        // Double wrapper through the driver agrees at the boundary.
        var w = SeekLegDriver(performer: rec, parkedVideo: true)
        let wb = w.seekBegan(seconds: 8.0, cumulative: C())
        _ = w.videoOutcome(.committedAndReset, capturedTag: wb.tag)
        _ = w.event(.ringResetDone, capturedTag: wb.tag)
        check(w.tick(elapsedSeconds: 10.0).effects.isEmpty && w.phase == .rearmedLanding,
              "wrapper 10.0 waits")
        check(w.tick(elapsedSeconds: 10.000000000000002).effects.contains(.failSeek(reason: "landingTimeout")),
              "wrapper next Double above window fails")
    }

    /// Review blocker 1 pin: after a REAL pump teardown with frames
    /// submitted but none shown, the machine sits in rearmedLanding; a later
    /// gate poll, even one carrying cancelled, must not pull it out of the
    /// re-arm. The session gate loop reads the phase BEFORE returning a
    /// cancelled verdict, so RUN5's teardown-nil resolves to rearmNilAnchor,
    /// never to cancelled.
    static func teardownGateOrder() {
        let rec = EffectRecorder()
        var d = SeekLegDriver(performer: rec)
        let b = d.seekBegan(seconds: 8.0, cumulative: C(shown: 50, submitted: 60,
                                                        nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0))
        _ = d.videoOutcome(.committedAndReset, capturedTag: b.tag)
        let t = d.pumpTeardown(cumulative: C(shown: 50, submitted: 62, nilSubmitIDs: 0,
                                             refusalCount: 0, stalePulls: 0),
                               elapsedSeconds: 0.4)
        check(t.effects == [.resetRingForSeek] && d.phase == .rearmedLanding,
              "teardown re-arms before any later poll", "\(d.phase) \(t.effects)")
        let p = d.gatePoll(cumulative: C(shown: 50, submitted: 62, nilSubmitIDs: 0,
                                         refusalCount: 0, stalePulls: 0),
                           cancelled: true, elapsedSeconds: 0.5, capturedTag: b.tag)
        check(d.phase == .rearmedLanding && p.effects.isEmpty,
              "cancelled poll after teardown does not preempt the re-arm",
              "\(d.phase) \(p.effects)")
    }

    /// Review blocker 2 pin: the landing deadline must fire from the watch's
    /// own feed pattern - 50ms ticks whose elapsed values run PAST the
    /// window. Replayed through the driver's Double wrapper.
    static func landingDeadlineViaWatchCadence() {
        let rec = EffectRecorder()
        var d = SeekLegDriver(performer: rec)
        let b = d.seekBegan(seconds: 8.0, cumulative: C(shown: 50, submitted: 60,
                                                        nilSubmitIDs: 0, refusalCount: 0, stalePulls: 0))
        _ = d.videoOutcome(.committedAndReset, capturedTag: b.tag)
        _ = d.pumpTeardown(cumulative: C(shown: 50, submitted: 62, nilSubmitIDs: 0,
                                         refusalCount: 0, stalePulls: 0),
                           elapsedSeconds: 0.4)
        check(d.phase == .rearmedLanding, "watch-cadence setup: rearmedLanding", "\(d.phase)")
        var last: [SeekLegEffect] = []
        var ticked = 0
        while ticked < 220 && d.phase == .rearmedLanding {
            last = d.tick(elapsedSeconds: 0.05 * Double(ticked + 1), capturedTag: b.tag).effects
            ticked += 1
        }
        check(d.phase == .failed(reason: "landingTimeout") &&
              last == [.failSeek(reason: "landingTimeout"), .reportAudioState(unmuted: true)],
              "watch cadence past the window fires landingTimeout, unmuted",
              "\(d.phase) \(last)")
        check(!rec.recorded.contains { if case .closeAudioTypedMute = $0 { return true }; return false },
              "watch-cadence landing path never mutes")
    }

    public static func run() -> Int {
        failures = 0
        run4Vector()
        run5Vector()
        productGateComparison()
        counterDeltas()
        tagsAndTeardown()
        landingDeadline()
        teardownGateOrder()
        landingDeadlineViaWatchCadence()
        print(failures == 0 ? "ALL PASS" : "FAILURES=\(failures)")
        return failures
    }
}


