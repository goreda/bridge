// SeekTagAdapter.swift (in2-13, M1b r4; in2-18 r2 adds video feeds and an exact elapsed helper). Pure, Foundation only, plain structs.
// Sits between the shell and SeekLandingStateMachine (r3):
//  - mints ONE tag per seek (the shell's seekCounter semantics: +1 at each
//    seek that begins, never tracker.generation; TAG-SITES.md R1);
//  - snapshots the cumulative pump counters at seek begin and turns later
//    cumulative readings into per-seek deltas (Frame0Poll fields, R3);
//  - turns a late closure event into advance(_, taggedGeneration:) input, or
//    drops it with a reason (stale tag, counter went backwards, no seek).
// No shell types. The adapter does not call the machine; it returns the
// event plus the tag to pass, and the caller feeds the machine.
//
// Mapping assumption (tested against the real machine): the machine bumps its
// own generation by exactly 1 on every beginSeek it is fed, starting at 0.
// The adapter mirrors that count, so Tag.machineGeneration is what
// advance(_:taggedGeneration:) must receive. Feed EVERY beginSeek the adapter
// returns to the machine, in order, or the mirror drifts.
import Foundation

public struct SeekTagAdapter: Equatable {
    /// Cumulative pump counters (they never reset per seek in the shell).
    public struct Counters: Equatable {
        public var shown = 0, submitted = 0, nilSubmitIDs = 0, refusalCount = 0, stalePulls = 0
        public init(shown: Int = 0, submitted: Int = 0, nilSubmitIDs: Int = 0, refusalCount: Int = 0, stalePulls: Int = 0) {
            self.shown = shown; self.submitted = submitted; self.nilSubmitIDs = nilSubmitIDs
            self.refusalCount = refusalCount; self.stalePulls = stalePulls
        }
    }

    /// What a closure captures at seek begin and hands back with its late event.
    public struct Tag: Equatable {
        public let seek: UInt64               // the seekCounter value of that seek
        public let machineGeneration: UInt64  // what advance(_:taggedGeneration:) needs
    }

    /// What the shell's video seek closure reports (plain mirror of the
    /// shell outcome, no shell types). r2 (in2-18).
    public enum VideoOutcome: Equatable { case committedAndReset, noChange, other }

    public struct Begin: Equatable {
        public let tag: Tag
        public let event: SeekLegEvent        // .beginSeek(seconds:), feed to the machine untagged-exempt
    }

    /// Input for SeekLandingStateMachine.advance(_:taggedGeneration:).
    public struct Feed: Equatable {
        public let event: SeekLegEvent
        public let taggedGeneration: UInt64
    }

    public enum Drop: Equatable {
        case noSeekInFlight                                  // nothing has begun yet
        case outcomeHasNoMachineEvent(VideoOutcome)          // r2: the video outcome maps to no machine event
        case staleTag(eventSeek: UInt64, currentSeek: UInt64)
        case counterWentBackwards(field: String, was: Int, now: Int)
    }

    public enum Result: Equatable {
        case accepted(Feed)
        case dropped(Drop)
        public var feed: Feed? { if case .accepted(let f) = self { return f }; return nil }
        public var drop: Drop? { if case .dropped(let d) = self { return d }; return nil }
    }

    public private(set) var seekCounter: UInt64 = 0
    public private(set) var machineGeneration: UInt64 = 0
    public private(set) var baseline = Counters()
    public private(set) var lastSeen = Counters()
    /// Teardown (EOF / pumpDidFinish) is not generation scoped: once seen it
    /// stays true and rides on every later poll, for every generation.
    public private(set) var tornDown = false

    public init() {}

    public var currentTag: Tag? {
        seekCounter == 0 ? nil : Tag(seek: seekCounter, machineGeneration: machineGeneration)
    }

    /// New seek: mint the tag, take the baseline from the cumulative counters.
    public mutating func beginSeek(seconds: Double, cumulative: Counters) -> Begin {
        seekCounter &+= 1
        machineGeneration &+= 1
        baseline = cumulative
        lastSeen = cumulative
        return Begin(tag: Tag(seek: seekCounter, machineGeneration: machineGeneration),
                     event: .beginSeek(seconds: seconds))
    }

    /// A non-poll event from a closure that captured `tag` (videoCommitted,
    /// firstPresentedFrame, firstAudioLanding, tick, cancelRequested, ...).
    public func late(_ event: SeekLegEvent, capturedTag tag: Tag) -> Result {
        guard seekCounter != 0 else { return .dropped(.noSeekInFlight) }
        guard tag.seek == seekCounter else {
            return .dropped(.staleTag(eventSeek: tag.seek, currentSeek: seekCounter))
        }
        return .accepted(Feed(event: event, taggedGeneration: tag.machineGeneration))
    }

    /// r2.1: the video leg result as a tagged machine event.
    /// committedAndReset -> .videoCommitted; noChange (pre-mutation refusal,
    /// nothing mutated) -> .videoRefused; other -> no event, dropped with a
    /// reason (the caller keeps whatever it does today for that outcome).
    public func videoFeed(_ outcome: VideoOutcome, capturedTag tag: Tag) -> Result {
        switch outcome {
        case .committedAndReset: return late(.videoCommitted, capturedTag: tag)
        case .noChange:          return late(.videoRefused, capturedTag: tag)
        case .other:
            // Tag problems are reported first so a stale closure is never mistaken for an unmapped outcome.
            if case .dropped(let d) = late(.videoRefused, capturedTag: tag) { return .dropped(d) }
            return .dropped(.outcomeHasNoMachineEvent(.other))
        }
    }

    /// r2.2: elapsed time from Swift Duration components (whole seconds plus
    /// attoseconds) as a Double that keeps the sub-second part. Exact for any
    /// clock with nanosecond resolution or coarser (10 s + 1 ns -> 10.000000001,
    /// above 10.0). Below about 2 femtoseconds at 10 s a Double cannot tell
    /// the sum from 10.0; no shipping clock resolves that.
    /// Negative durations carry negative components and are returned negative.
    public static func elapsedSeconds(seconds: Int64, attoseconds: Int64) -> Double {
        Double(seconds) + Double(attoseconds) * 1e-18
    }

    public static func elapsedSeconds(_ d: Duration) -> Double {
        let c = d.components
        return elapsedSeconds(seconds: c.seconds, attoseconds: c.attoseconds)
    }

    /// A gate poll built from cumulative counters. Fields become deltas since
    /// the seek began. A counter lower than the last reading means the
    /// counters were reset: that poll is dropped with the reason, and the
    /// baseline restarts at zero (later polls count since the reset).
    public mutating func poll(cumulative c: Counters, cancelled: Bool, elapsedSeconds: Double,
                       capturedTag tag: Tag) -> Result {
        guard seekCounter != 0 else { return .dropped(.noSeekInFlight) }
        guard tag.seek == seekCounter else {
            return .dropped(.staleTag(eventSeek: tag.seek, currentSeek: seekCounter))
        }
        let pairs: [(String, Int, Int)] = [("shown", lastSeen.shown, c.shown), ("submitted", lastSeen.submitted, c.submitted),
                                           ("nilSubmitIDs", lastSeen.nilSubmitIDs, c.nilSubmitIDs),
                                           ("refusalCount", lastSeen.refusalCount, c.refusalCount),
                                           ("stalePulls", lastSeen.stalePulls, c.stalePulls)]
        if let bad = pairs.first(where: { $0.2 < $0.1 }) {
            baseline = Counters()
            lastSeen = c
            return .dropped(.counterWentBackwards(field: bad.0, was: bad.1, now: bad.2))
        }
        lastSeen = c
        let p = Frame0Poll(tornDown: tornDown, cancelled: cancelled,
                           shown: c.shown - baseline.shown, submitted: c.submitted - baseline.submitted,
                           nilSubmitIDs: c.nilSubmitIDs - baseline.nilSubmitIDs,
                           refusalCount: c.refusalCount - baseline.refusalCount,
                           stalePulls: c.stalePulls - baseline.stalePulls)
        return .accepted(Feed(event: .gatePoll(p, elapsedSeconds: elapsedSeconds), taggedGeneration: tag.machineGeneration))
    }

    /// Teardown signal. Never dropped as stale: it applies to every generation.
    /// Returns the poll for the CURRENT seek with tornDown set (nil before the
    /// first seek; the flag is still remembered for later seeks).
    public mutating func teardown(cumulative c: Counters, elapsedSeconds: Double) -> Result {
        tornDown = true
        guard let tag = currentTag else { return .dropped(.noSeekInFlight) }
        return poll(cumulative: c, cancelled: false, elapsedSeconds: elapsedSeconds, capturedTag: tag)
    }
}
