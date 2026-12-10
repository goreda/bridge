import Foundation

/// Time-ordered cue schedule with structural validation (lanes L5/L6, u2).
/// Pure model: the presenter hook (peer lane, interface pin pending) consumes
/// activeCue(at:). File order is preserved; structural issues are reported,
/// not silently repaired.
public struct SubtitleSchedule: Equatable, Sendable {

    public enum Issue: Equatable, Sendable {
        case outOfOrder(index: Int)          // start earlier than the previous cue's start
        case overlap(index: Int, previous: Int) // starts inside the previous cue's interval
    }

    public let cues: [SubtitleCue]
    /// First 64 witnesses in original document order.
    public let issues: [Issue]
    /// Exact count, including witnesses beyond the bounded list.
    public let issueTotal: Int
    /// Cues dropped by the timing fix (CONF-global-sub-fix-timing, 1ns-207):
    /// each cue that would have become empty after trimming, in file order,
    /// with its ORIGINAL times. Empty when the key is off.
    public let droppedByTimingFix: [SubtitleCue]

    /// Coordinate-compressed Fenwick index of earlier cue (start,end) pairs.
    /// Each prefix node contains a second Fenwick tree over its end values.
    private struct OverlapIndex {
        var starts: [Double]
        var ends: [[Double]]
        var counts: [[Int]]

        static func lowerBound(_ values: [Double], _ value: Double) -> Int {
            var lo = 0, hi = values.count
            while lo < hi {
                let mid = lo + (hi - lo) / 2
                if values[mid] < value { lo = mid + 1 } else { hi = mid }
            }
            return lo
        }
        static func upperBound(_ values: [Double], _ value: Double) -> Int {
            var lo = 0, hi = values.count
            while lo < hi {
                let mid = lo + (hi - lo) / 2
                if values[mid] <= value { lo = mid + 1 } else { hi = mid }
            }
            return lo
        }
        static func unique(_ values: [Double]) -> [Double] {
            var result: [Double] = []
            for value in values.sorted() where result.last != value { result.append(value) }
            return result
        }
        init(_ cues: [SubtitleCue]) {
            starts = Self.unique(cues.filter { !$0.startSeconds.isNaN && !$0.endSeconds.isNaN }.map(\.startSeconds))
            ends = Array(repeating: [], count: starts.count + 1)
            counts = []
            for cue in cues where !cue.startSeconds.isNaN && !cue.endSeconds.isNaN {
                var node = Self.lowerBound(starts, cue.startSeconds) + 1
                while node < ends.count {
                    ends[node].append(cue.endSeconds)
                    node += node & -node
                }
            }
            for node in ends.indices { ends[node] = Self.unique(ends[node]) }
            counts = ends.map { Array(repeating: 0, count: $0.count + 1) }
        }
        mutating func insert(_ cue: SubtitleCue) {
            guard !cue.startSeconds.isNaN, !cue.endSeconds.isNaN else { return }
            var node = Self.lowerBound(starts, cue.startSeconds) + 1
            while node < ends.count {
                var position = Self.lowerBound(ends[node], cue.endSeconds) + 1
                while position < counts[node].count {
                    counts[node][position] += 1
                    position += position & -position
                }
                node += node & -node
            }
        }
        func overlaps(_ cue: SubtitleCue) -> Int {
            guard !cue.startSeconds.isNaN, !cue.endSeconds.isNaN else { return 0 }
            // start < current.end AND end > current.start, exactly as before.
            var node = Self.lowerBound(starts, cue.endSeconds)
            var result = 0
            while node > 0 {
                func prefix(_ limit: Int) -> Int {
                    var position = limit, sum = 0
                    while position > 0 {
                        sum += counts[node][position]
                        position -= position & -position
                    }
                    return sum
                }
                result += prefix(ends[node].count) - prefix(Self.upperBound(ends[node], cue.startSeconds))
                node -= node & -node
            }
            return result
        }
    }

    public init(cues: [SubtitleCue]) {
        self.init(cues: cues, fixTiming: false)
    }

    /// With fixTiming YES (CONF-global-sub-fix-timing, 1ns-207) the cues are
    /// first passed through SubtitleSchedule.fixTiming (overlap trim, empty
    /// cues dropped and reported); with NO the original times are untouched,
    /// today's behaviour. Issues are computed on the resulting list.
    public init(cues: [SubtitleCue], fixTiming: Bool) {
        let fixed = fixTiming ? SubtitleSchedule.fixTiming(cues) : (kept: cues, dropped: [])
        let cues = fixed.kept
        self.droppedByTimingFix = fixed.dropped
        var found: [Issue] = []
        var total = 0
        var index = OverlapIndex(cues)
        var maxStart = -Double.infinity
        for i in cues.indices {
            if cues[i].startSeconds < maxStart {
                total += 1
                if found.count < 64 { found.append(.outOfOrder(index: cues[i].index)) }
            }
            maxStart = max(maxStart, cues[i].startSeconds)
            let overlaps = index.overlaps(cues[i])
            total += overlaps
            // A scan is needed only while recovering bounded witnesses and
            // only on a row known to contain an overlap. At most 64 rows scan.
            if found.count < 64 && overlaps > 0 {
                for j in 0..<i where cues[j].startSeconds < cues[i].endSeconds
                        && cues[i].startSeconds < cues[j].endSeconds {
                    found.append(.overlap(index: cues[i].index, previous: cues[j].index))
                    if found.count == 64 { break }
                }
            }
            index.insert(cues[i])
        }
        self.cues = cues
        self.issues = found
        self.issueTotal = total
    }

    /// CONF-global-sub-fix-timing (1ns-207), pure: walks the cues in file
    /// order. A cue that starts before the previous KEPT cue ends is trimmed
    /// at its start so the two no longer overlap; a cue that would become
    /// empty (its trimmed start at or past its end) is dropped and reported
    /// in `dropped`, with its original times. Trimming never moves an end, so
    /// one pass suffices. A cue with a non-finite start or end compares false
    /// on every test and passes through untouched: never trimmed, never
    /// dropped. Rebuilt cues keep the original index, lines and styleName.
    public static func fixTiming(_ cues: [SubtitleCue]) -> (kept: [SubtitleCue], dropped: [SubtitleCue]) {
        var kept: [SubtitleCue] = []
        var dropped: [SubtitleCue] = []
        var previousEnd = -Double.infinity
        for cue in cues {
            // A cue with a non-finite bound passes through untouched: never
            // trimmed, never dropped, and it never becomes the trim
            // reference for later cues.
            guard cue.startSeconds.isFinite, cue.endSeconds.isFinite else {
                kept.append(cue)
                continue
            }
            var start = cue.startSeconds
            if start < previousEnd { start = previousEnd }
            if start >= cue.endSeconds {
                dropped.append(cue)
                continue
            }
            if start != cue.startSeconds {
                kept.append(SubtitleCue(index: cue.index, startSeconds: start, endSeconds: cue.endSeconds, lines: cue.lines, styleName: cue.styleName))
            } else {
                kept.append(cue)
            }
            previousEnd = cue.endSeconds
        }
        return (kept, dropped)
    }

    /// The active cue with the LATEST start whose half-open interval holds t,
    /// or nil. File order is irrelevant to the result (overlapping cues resolve
    /// to the latest-starting one; stacked rendering is a presenter decision,
    /// not a model one).
    public func activeCue(at t: Double) -> SubtitleCue? {
        var best: SubtitleCue? = nil
        for cue in cues where cue.contains(seconds: t) {
            if best == nil || cue.startSeconds > best!.startSeconds { best = cue }
        }
        return best
    }
}
