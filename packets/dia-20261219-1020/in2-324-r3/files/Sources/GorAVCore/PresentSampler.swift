// PresentSampler.swift (in2-56, backlog G-003, M1a counter 2). Pure, Foundation only.
// One latency sample per accepted present, and the heartbeat line built from them.
//
// Rule: noteSubmit(issued:completed:) adds one sample to a P95Window with
//   duration  = completed - issued   (seconds)
//   timestamp = completed            (seconds; the moment the present finished)
// so the 10 s window, the nearest-rank p95 and the exact-age-10 s expiry are the
// formatter's own (GorAVLogLines.P95Window). A sample whose duration is negative or
// not finite, or whose completed time is not finite, is not added and is counted in
// droppedCount (P95Window does the dropping and counting).
// heartbeatLine(now:) is GorAVLogLines.presentLine on that window: nil when no
// sample is inside the window.
// Memory: samples are kept until expire(now:) is called; the caller should call it
// now and then (once per heartbeat is enough).
import Foundation

public struct PresentSampler {
    public private(set) var window = GorAVLogLines.P95Window()

    /// Every note this sampler has taken, dropped ones included (in2-316). The window keeps only
    /// the samples it accepted, so without this count an empty window cannot say whether nothing
    /// was ever noted or everything that was noted aged out.
    public private(set) var notedCount = 0

    public init() {}

    public var droppedCount: Int { window.droppedCount }

    /// One sample per accepted present. Both times in seconds on one clock.
    public mutating func noteSubmit(issued: Double, completed: Double) {
        notedCount += 1
        window.add(timestamp: completed, duration: completed - issued)
    }

    /// Frees samples that can never be in a window at `now` or later.
    public mutating func expire(now: Double) {
        window.expire(now: now)
    }

    /// "[gorav] present p95=<ms> over 10 s", or nil when there is no line to print.
    public func heartbeatLine(now: Double) -> String? {
        if case .success(let line) = heartbeatOutcome(now: now) { return line }
        return nil
    }

    /// The same line, naming why there is none (in2-316). `heartbeatLine` answered nil for four
    /// different silences: nothing noted yet, every sample aged out, every note dropped as
    /// invalid, and a `now` that is not a time at all.
    public func heartbeatOutcome(now: Double) -> Result<String, PresentHeartbeatRefusal> {
        guard now.isFinite else { return .failure(.nonFiniteNow) }
        if let line = GorAVLogLines.presentLine(window: window, now: now) { return .success(line) }
        if notedCount == 0 { return .failure(.noSample) }
        if notedCount == window.droppedCount { return .failure(.allDropped(window.droppedCount)) }
        return .failure(.allAgedOut)
    }
}

/// Why the present heartbeat has no line right now (in2-316).
public enum PresentHeartbeatRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    /// Nothing has been noted since this sampler was made.
    case noSample
    /// Notes were taken and none of their samples is inside the window at `now`.
    case allAgedOut
    /// Every note was dropped as invalid, so the window never held a sample. Payload is the count.
    case allDropped(Int)
    /// `now` is NaN or infinite: no window can be measured against it.
    case nonFiniteNow
    public var description: String {
        switch self {
        case .noSample: return "no sample noted yet"
        case .allAgedOut: return "every sample aged out of the window"
        case .allDropped(let n): return "all \(n) note(s) dropped as invalid"
        case .nonFiniteNow: return "now is not a finite time"
        }
    }
}

/// The M1a present line's emission rule, and nothing else: at most one line per window, and a
/// nil line never arms the period. It owns no sampler on purpose - the presenter's own
/// PresentSampler is the single truth for the samples, and a second one here could disagree
/// with it. The line itself is the formatter's (GorAVLogLines.presentLine).
///
/// The duration this line reports is the present callback's, completed minus issued as the
/// presenter records it, so the line is present-callback latency, NOT scanout or on-glass
/// latency. Say that wherever it is displayed.
public enum PresentEmitGate {
    public static let periodSeconds: Double = GorAVLogLines.windowSeconds

    /// Whether the period has elapsed. Cheap, so a caller can check this first and only ask
    /// the presenter for a line when a line could actually be emitted.
    public static func isDue(now: Double, lastEmit: Double?) -> Bool {
        guard now.isFinite else { return false }
        guard let last = lastEmit else { return true }
        return now - last >= periodSeconds
    }

    /// The decision and the new stored time. A nil line never arms the period, so an empty
    /// window cannot silence the first real line behind it.
    public static func due(line: String?, now: Double, lastEmit: Double?) -> (emit: Bool, lastEmit: Double?) {
        guard isDue(now: now, lastEmit: lastEmit), line != nil else { return (false, lastEmit) }
        return (true, now)
    }

    /// The same decision, carrying why no line went out (in2-316): a caller that stayed silent
    /// can now tell "the period has not elapsed" from "the window had nothing to say", and name
    /// the silence when it was a refusal rather than an empty window.
    public static func due(outcome: Result<String, PresentHeartbeatRefusal>, now: Double, lastEmit: Double?) -> (emit: Bool, lastEmit: Double?, refusal: PresentHeartbeatRefusal?) {
        guard isDue(now: now, lastEmit: lastEmit) else { return (false, lastEmit, nil) }
        switch outcome {
        case .success:
            return (true, now, nil)
        case .failure(let why):
            return (false, lastEmit, why)
        }
    }
}

/// The source-transition fence for the present line. The sampler is a single truth per
/// presenter, so a source switch does not merely re-arm the emission period: samples that
/// belong to the previous source must not be reported as the new one's.
///
/// A sample belongs to the previous source when its present STARTED before the fence. The
/// sampler stores the completion time and the duration, so the start is recovered as
/// completion minus duration. That catches the case a timestamp test cannot: a callback from
/// the old source that lands after the switch still carries a start from before it.
///
/// If any sample in the window started before the fence, the window is mixed and no line is
/// produced at all: the honest answer is silence until a clean window, never a number that
/// averages two sources.
public enum PresentWindowFence {
    /// The samples the window would count at `now`, in the sampler's own rule.
    public static func liveSamples(window: GorAVLogLines.P95Window, now: Double)
        -> [(timestamp: Double, duration: Double)] {
        window.samples.filter { now - $0.timestamp < GorAVLogLines.windowSeconds && $0.timestamp <= now }
    }

    /// Whether every sample still in the window started at or after `since`.
    /// A nil fence means the caller has no transition to fence against.
    public static func isClean(window: GorAVLogLines.P95Window, since fence: Double?, now: Double) -> Bool {
        guard let fence else { return true }
        let live = liveSamples(window: window, now: now)
        guard !live.isEmpty else { return false }
        return live.allSatisfy { ($0.timestamp - $0.duration) >= fence }
    }

    /// The line, or nil while the window is mixed or empty.
    public static func line(window: GorAVLogLines.P95Window, since fence: Double?, now: Double) -> String? {
        guard isClean(window: window, since: fence, now: now) else { return nil }
        return GorAVLogLines.presentLine(window: window, now: now)
    }
}
