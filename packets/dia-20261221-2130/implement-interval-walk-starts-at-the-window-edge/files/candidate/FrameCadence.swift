import Foundation

/// C2 card (architect inbox line 4766): the two cadence lines the gate reads.
///
///   FRAME-INTERVAL p95=<=1.10 cadences, no interval > 2.0 cadences
///   FRAME-WORK     p95=<=0.50 cadence,  longest block <= 1 frame
///
/// The ratios need a cadence. There is no producer-truth frame period in this
/// tree: `SourceFrame.durationSeconds` is fed from `ShellFrameSource.frameDuration`,
/// whose default 0.04 is declared contract-blocked ("do not treat as producer
/// truth", ShellFrameSource.swift:273-279). So the cadence is MEASURED here from
/// the source pts the frames carry - the median positive inter-frame pts delta
/// over the window - and the line names it `cadence_src=pts`. When the window
/// holds too few usable deltas the ratios are not computed at all: the line says
/// `cadence_src=none` with 0.000 ratios, and the gate refuses it by rule rather
/// than passing a number computed against a constant.
public struct FrameCadence {

    /// The gate wants a window of at least one minute; below that the lines are
    /// still emitted (a short run must not be silently absent) and carry short=yes.
    public static let windowSeconds: Double = 60

    /// A pts delta outside this band is not a frame period: a seek, a gap, a
    /// repeated pts. Bounds are 240 fps and 2 fps.
    static let minCadenceSeconds = 1.0 / 240.0
    static let maxCadenceSeconds = 0.5

    /// Fewer than this many usable deltas and the median is not a cadence yet.
    static let minCadenceSamples = 8

    private var intervalSamples: [Double] = []   // completed-to-completed seconds
    private var workSamples: [Double] = []       // completed - issued, seconds
    /// Each delta carries the completion time it was accepted at, so the window is walked on ONE clock.
    private var ptsSamples: [(delta: Double, completed: Double)] = []
    private var lastCompleted: Double?
    private var lastPts: Double?
    private var firstCompleted: Double?

    public init() {}

    /// One accepted present. `issued` and `completed` are on one clock
    /// (CACurrentMediaTime); `pts` is the source presentation time of the frame,
    /// nil when the caller has none.
    public mutating func note(issued: Double, completed: Double, pts: Double?) {
        if firstCompleted == nil { firstCompleted = completed }
        let work = completed - issued
        if work.isFinite, work >= 0 { workSamples.append(work) }
        if let prev = lastCompleted {
            let dt = completed - prev
            if dt.isFinite, dt > 0 { intervalSamples.append(dt) }
        }
        lastCompleted = completed
        if let pts, pts.isFinite {
            if let prevPts = lastPts {
                let d = pts - prevPts
                if d >= Self.minCadenceSeconds, d <= Self.maxCadenceSeconds { ptsSamples.append((delta: d, completed: completed)) }
            }
            lastPts = pts
        }
    }

    /// Drops samples that fell out of the window so a long session does not
    /// average its whole history into a one-minute claim.
    public mutating func expire(now: Double) {
        guard let first = firstCompleted, now - first > Self.windowSeconds else { return }
        let cutoff = now - Self.windowSeconds
        // The window is measured back from NOW, not from the session's first present: after the first expiry
        // `intervalSamples` no longer begins at that origin, and the newest completion may already be older than
        // now, so the gap between them is part of the budget. A gap of a full window leaves no interval in it, and
        // the interval that straddles the edge is kept once. The cutoff above stays for the pts-delta filter: that
        // filter compares a completion time with the window, it does not walk this budget.
        var keepIntervals: [Double] = []
        var walked = max(0, now - (lastCompleted ?? now))
        if walked < Self.windowSeconds {
            for dt in intervalSamples.reversed() {
                keepIntervals.append(dt)
                walked += dt
                if walked >= Self.windowSeconds { break }
            }
        }
        intervalSamples = Array(keepIntervals.reversed())
        if workSamples.count > intervalSamples.count + 1 {
            workSamples = Array(workSamples.suffix(intervalSamples.count + 1))
        }
        // The cadence is measured from pts deltas, but the window is the presenter's clock: a delta is kept or
        // dropped by the completion time it was accepted at, never by adding source pts onto that clock.
        ptsSamples = ptsSamples.filter { $0.completed >= cutoff }
    }

    /// Seconds of accepted presents since the first one; 0 before any.
    public func windowAge(now: Double) -> Double {
        guard let first = firstCompleted else { return 0 }
        return max(0, now - first)
    }

    public var count: Int { intervalSamples.count + (firstCompleted == nil ? 0 : 1) }

    /// Median positive pts delta, when the window holds enough of them.
    public func measuredCadence() -> Double? {
        let deltas = ptsSamples.map { $0.delta }
        guard deltas.count >= Self.minCadenceSamples else { return nil }
        let sorted = deltas.sorted()
        let mid = sorted.count / 2
        return sorted.count % 2 == 1 ? sorted[mid] : (sorted[mid - 1] + sorted[mid]) / 2
    }

    /// Nearest-rank p95 of a sample set, nil when empty.
    static func p95(_ values: [Double]) -> Double? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let rank = (95 * sorted.count + 99) / 100
        return sorted[min(max(rank, 1), sorted.count) - 1]
    }

    static func maximum(_ values: [Double]) -> Double? {
        values.max()
    }

    /// The two lines, formatted exactly as frame_cadence_gate.py parses them.
    /// `interval` and `work` are nil when the window holds no samples.
    public func lines(now: Double) -> (interval: String?, work: String?) {
        let age = windowAge(now: now)
        let short = age < Self.windowSeconds ? " short=yes" : ""
        let cadence = measuredCadence()
        let src = cadence == nil ? "none" : "pts"
        let cadenceMs = (cadence ?? 0) * 1000
        let ratio: (Double?) -> Double = { v in
            guard let v, let cadence, cadence > 0 else { return 0 }
            return v / cadence
        }

        var intervalLine: String?
        if let p95 = Self.p95(intervalSamples), let mx = Self.maximum(intervalSamples) {
            // Built as format + concatenation so no %@ bridging is involved.
            intervalLine = String(format:
                "FRAME-INTERVAL p95=%.3fc max=%.3fc p95_ms=%.1f max_ms=%.1f win=%.1fs n=%d cadence_ms=%.3f",
                ratio(p95), ratio(mx), p95 * 1000, mx * 1000, age, count, cadenceMs)
                + " cadence_src=" + src + short
        }

        var workLine: String?
        if let p95 = Self.p95(workSamples), let mx = Self.maximum(workSamples) {
            workLine = String(format:
                "FRAME-WORK p95=%.3fc max=%.3fc max_block=%.3ff p95_ms=%.1f max_ms=%.1f win=%.1fs n=%d cadence_ms=%.3f",
                ratio(p95), ratio(mx), ratio(mx), p95 * 1000, mx * 1000, age, workSamples.count, cadenceMs)
                + " cadence_src=" + src + short
        }
        return (intervalLine, workLine)
    }
}
