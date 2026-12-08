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
    public let issues: [Issue]

    public init(cues: [SubtitleCue]) {
        var found: [Issue] = []
        var maxStart = -Double.infinity
        // Overlap search: the old code compared every cue with every earlier cue (O(n^2)).
        // OverlapIndex returns the same earlier cues, in the same order, in O((1 + k) log n)
        // per cue (k = the overlaps found). nil when a time is not finite: then the old loop runs.
        let index = OverlapIndex(cues)
        for i in 0..<cues.count {
            // Out-of-order vs the running maximum start, not just the previous
            // cue: an early cue after several later ones is still flagged.
            if cues[i].startSeconds < maxStart {
                found.append(.outOfOrder(index: cues[i].index))
            }
            maxStart = max(maxStart, cues[i].startSeconds)
            // Overlap against EVERY earlier cue, not only the adjacent one:
            // out-of-order input can hide non-adjacent interval intersections.
            if let index {
                for j in index.earlierOverlaps(of: i) {
                    found.append(.overlap(index: cues[i].index, previous: cues[j].index))
                }
            } else {
                for j in 0..<i where cues[j].startSeconds < cues[i].endSeconds
                        && cues[i].startSeconds < cues[j].endSeconds {
                    found.append(.overlap(index: cues[i].index, previous: cues[j].index))
                }
            }
        }
        self.cues = cues
        self.issues = found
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

    /// Max-end segment tree over the cues sorted by start. earlierOverlaps(of: i) lists, in
    /// ascending order, every j < i with start_j < end_i and start_i < end_j (the old test).
    private struct OverlapIndex {
        let starts: [Double]
        let ends: [Double]
        let sortedStarts: [Double]
        let order: [Int]          // sorted position -> cue index
        let size: Int             // leaf count, a power of two
        var tree: [Double]        // max end per node, -infinity for padding

        init?(_ cues: [SubtitleCue]) {
            guard !cues.isEmpty else { return nil }
            for c in cues where !(c.startSeconds.isFinite && c.endSeconds.isFinite) { return nil }
            starts = cues.map { $0.startSeconds }
            ends = cues.map { $0.endSeconds }
            let s = starts
            order = Array(cues.indices).sorted { s[$0] < s[$1] || (s[$0] == s[$1] && $0 < $1) }
            sortedStarts = order.map { s[$0] }
            var n = 1
            while n < cues.count { n <<= 1 }
            size = n
            var t = [Double](repeating: -Double.infinity, count: 2 * n)
            for (pos, j) in order.enumerated() { t[n + pos] = ends[j] }
            var node = n - 1
            while node >= 1 { t[node] = max(t[2 * node], t[2 * node + 1]); node -= 1 }
            tree = t
        }

        func earlierOverlaps(of i: Int) -> [Int] {
            // Cues whose start is below end_i form a prefix of the sorted order.
            var lo = 0, hi = sortedStarts.count
            while lo < hi { let mid = (lo + hi) / 2; if sortedStarts[mid] < ends[i] { lo = mid + 1 } else { hi = mid } }
            let prefix = lo
            var found: [Int] = []
            collect(node: 1, from: 0, to: size, prefix: prefix, above: starts[i], earlierThan: i, into: &found)
            found.sort()
            return found
        }

        private func collect(node: Int, from: Int, to: Int, prefix: Int, above: Double, earlierThan i: Int, into found: inout [Int]) {
            if from >= prefix || !(tree[node] > above) { return }
            if to - from == 1 {
                let j = order[from]
                if j < i { found.append(j) }
                return
            }
            let mid = (from + to) / 2
            collect(node: 2 * node, from: from, to: mid, prefix: prefix, above: above, earlierThan: i, into: &found)
            collect(node: 2 * node + 1, from: mid, to: to, prefix: prefix, above: above, earlierThan: i, into: &found)
        }
    }
}
