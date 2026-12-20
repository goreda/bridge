import Foundation

/// A delivery unit, fenced by source session and seek generation. Reset is an
/// unconditional clear, even when the helper has no remembered active cue.
public struct SubtitleCueBatch: Equatable, Sendable {
    public let session: UInt64
    public let generation: UInt64
    public let sequence: UInt64
    public let reset: Bool
    public let closed: Bool
    public let events: [CueOutputEvent]
    public init(session: UInt64, generation: UInt64, sequence: UInt64, reset: Bool,
                closed: Bool = false, events: [CueOutputEvent]) {
        self.session = session; self.generation = generation; self.sequence = sequence
        self.reset = reset; self.closed = closed; self.events = events
    }
}

/// Producer used by the embedded session's real film-clock observer. Calls are
/// serialized by that session; an await must capture and recheck generation.
public struct SubtitleCueProducer: Sendable {

    /// Why one producer sample carried no batch. Five conditions used to share a
    /// single `nil`: the producer's own close, another session's clock, a stale
    /// seek generation, a non-finite film clock, and an exhausted batch sequence.
    public enum CueSampleRefusal: Equatable, Sendable, CustomStringConvertible {
        /// close() already ran; every later sample is refused.
        case closed
        /// The sample carried another session's identity.
        case foreignSession(UInt64)
        /// The sample carried a generation the producer has already left.
        case staleGeneration(expected: UInt64, actual: UInt64)
        /// The film clock was NaN or infinite: no frame time to sample at.
        case nonFiniteFilmTime(Double)
        /// The batch sequence reached UInt64.max; a further batch would wrap.
        case sequenceExhausted
        public var description: String {
            switch self {
            case .closed: return "closed"
            case .foreignSession(let s): return "foreignSession(\(s))"
            case .staleGeneration(let e, let a): return "staleGeneration(expected: \(e), actual: \(a))"
            case .nonFiniteFilmTime(let t): return "nonFiniteFilmTime(\(t))"
            case .sequenceExhausted: return "sequenceExhausted"
            }
        }
    }

    /// What one sample did: delivered a batch, sampled a steady frame, or refused.
    public enum CueSampleOutcome: Equatable, Sendable {
        case delivered(SubtitleCueBatch)
        /// The clock was sampled and nothing changed, so there is nothing to deliver.
        case steady
        case refused(CueSampleRefusal)
        /// The batch this outcome carries, or nil - the value `sample` returns.
        public var batch: SubtitleCueBatch? {
            if case .delivered(let b) = self { return b }
            return nil
        }
    }

    /// What this producer's samples did, counted where the fault happens. The output's own
    /// skippedNonFiniteClock and fencedSamples counters cannot see these faults: the producer
    /// refuses both conditions above its call to output.sample, and the producer is the output's
    /// only caller, so those two counters read zero on every path a session can take.
    public struct CueSampleCounters: Equatable, Sendable {
        public var delivered = 0
        public var steady = 0
        public var closed = 0
        public var foreignSession = 0
        public var staleGeneration = 0
        public var nonFiniteFilmTime = 0
        public var sequenceExhausted = 0
        public init() {}
        /// Every outcome that carried no batch and was not a quiet frame.
        public var refused: Int {
            closed + foreignSession + staleGeneration + nonFiniteFilmTime + sequenceExhausted
        }
        /// Every outcome that carried no batch: the refusals and the quiet frames together.
        public var withoutBatch: Int { refused + steady }
    }
    /// Counted on every sample, including the ones `sample` answers nil for.
    public private(set) var sampleCounters = CueSampleCounters()

    public let session: UInt64
    public private(set) var generation: UInt64 = 0
    private var output: SubtitleCueOutput
    private var sequence: UInt64 = 0
    private var closed = false
    public init(session: UInt64) { self.session = session; output = SubtitleCueOutput(session: session) }

    /// The named form of `sample`: the same batch, or the reason there is none.
    @discardableResult
    public mutating func sampleOutcome(session: UInt64, generation: UInt64, filmTime: Double,
                                       controller: SubtitleController) -> CueSampleOutcome {
        guard !closed else {
            sampleCounters.closed += 1
            return .refused(.closed)
        }
        guard session == self.session else {
            sampleCounters.foreignSession += 1
            return .refused(.foreignSession(session))
        }
        guard generation == self.generation else {
            sampleCounters.staleGeneration += 1
            return .refused(.staleGeneration(expected: self.generation, actual: generation))
        }
        guard filmTime.isFinite else {
            sampleCounters.nonFiniteFilmTime += 1
            return .refused(.nonFiniteFilmTime(filmTime))
        }
        // The sequence check comes before output.sample, not after it: sample() mutates the output's
        // primary/secondary identity and returns the events for that change, so a batch that cannot be
        // numbered would leave the output already advanced with its events dropped. The output would then
        // never re-emit them (its next sample sees the same identity and returns nothing), and the consumer
        // would keep showing the previous cue for the rest of the session with no counter to show it.
        guard sequence < UInt64.max else {
            sampleCounters.sequenceExhausted += 1
            return .refused(.sequenceExhausted)
        }
        let events = output.sample(session: session, clock: filmTime, controller: controller)
        guard !events.isEmpty else {
            sampleCounters.steady += 1
            return .steady
        }
        guard let delivered = batch(reset: false, events: events) else {
            sampleCounters.sequenceExhausted += 1
            return .refused(.sequenceExhausted)
        }
        sampleCounters.delivered += 1
        return .delivered(delivered)
    }

    public mutating func sample(session: UInt64, generation: UInt64, filmTime: Double,
                                controller: SubtitleController) -> SubtitleCueBatch? {
        sampleOutcome(session: session, generation: generation, filmTime: filmTime,
                      controller: controller).batch
    }
    /// Seek/reset/replace clears are returned for immediate delivery, not discarded.
    /// Refuses generation exhaustion rather than wrapping into a stale identity.
    public mutating func advance() -> SubtitleCueBatch? {
        // sequence is in the guard for the same reason it is in sampleOutcome: without it, an exhausted
        // sequence advanced the generation while output.reset()'s clears were dropped, and the consumer then
        // rejects every later non-reset batch of that generation (it accepts a new generation only with a
        // reset), so the session goes dark with no batch and no counter to say why.
        guard !closed, generation < UInt64.max, sequence < UInt64.max else { return nil }
        generation += 1
        return batch(reset: true, events: output.reset())
    }
    /// one batch for embedded-subtitle events routed from the demux tap (EmbeddedCueSession).
    /// Fenced by this session and the current generation like a sampled batch; the sampled cue-output
    /// state is untouched, so sidecar cues keep their own appear/disappear cycle.
    public mutating func embedded(_ events: [CueOutputEvent]) -> SubtitleCueBatch? {
        guard !closed, !events.isEmpty else { return nil }
        return batch(reset: false, events: events)
    }
    /// Deliberately not guarded on sequence: an exhausted sequence still has to stop the producer, so this
    /// marks the session closed and runs the reset even when the terminal batch cannot be numbered. The
    /// consumer is torn down with the session, so a lost terminal batch cannot leave it showing a live cue.
    public mutating func close() -> SubtitleCueBatch? {
        guard !closed else { return nil }
        let events = output.reset(); closed = true
        return batch(reset: true, events: events, terminal: true)
    }
    private mutating func batch(reset: Bool, events: [CueOutputEvent], terminal: Bool = false) -> SubtitleCueBatch? {
        guard sequence < UInt64.max else { return nil }
        sequence += 1
        return SubtitleCueBatch(session: session, generation: generation, sequence: sequence,
                                reset: reset, closed: terminal, events: events)
    }
}

/// Render-side state, used directly by MetalPresenter before its text-view update.
/// Future generations must begin with a reset clear. Stale disappear events never
/// clear a newer cue with a different identity. Close permanently fences a session.
public struct SubtitleCueConsumer: Sendable {
    public struct Active: Equatable, Sendable {
        public let identity: SubtitleController.CueIdentity
        public let cue: SubtitleCue
    }
    public let session: UInt64
    public private(set) var generation: UInt64 = 0
    public private(set) var primary: Active?
    public private(set) var secondary: Active?
    private var sequence: UInt64 = 0
    private var closed = false
    public init(session: UInt64) { self.session = session }
    @discardableResult
    public mutating func consume(_ batch: SubtitleCueBatch) -> Bool {
        guard !closed, batch.session == session, batch.generation >= generation,
              batch.sequence > sequence, batch.generation == generation || batch.reset else { return false }
        if batch.reset { primary = nil; secondary = nil }
        generation = batch.generation; sequence = batch.sequence
        for event in batch.events {
            switch event {
            case .appeared(let slot, let id, let cue):
                let value = Active(identity: id, cue: cue)
                if slot == .primary { primary = value } else { secondary = value }
            case .disappeared(let slot, let id):
                if slot == .primary, primary?.identity == id { primary = nil }
                if slot == .secondary, secondary?.identity == id { secondary = nil }
            }
        }
        if batch.closed { primary = nil; secondary = nil; closed = true }
        return true
    }
}
