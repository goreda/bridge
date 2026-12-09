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
    /// Structural issues in the order the original loop produced them (per cue
    /// in file order: outOfOrder first, then overlaps with earlier cues in file
    /// order). Capped at `issueLimit`: when more exist, `issues` is exactly the
    /// first `issueLimit` entries of the full list and `issuesTruncated` is true.
    public let issues: [Issue]
    public let issuesTruncated: Bool

    public static let defaultIssueLimit = 10_000

    /// `issueLimit` below 0 is treated as 0 (no issues listed, `issuesTruncated`
    /// true when any exist); it is clamped, not an error. `Int.max` lists every issue.
    public init(cues: [SubtitleCue], issueLimit: Int = SubtitleSchedule.defaultIssueLimit) {
        let n = cues.count
        let limit = max(0, issueLimit)
        // Out-of-order vs the running maximum start, not just the previous cue
        // (unchanged rule, one linear pass).
        var ooo = [Bool](repeating: false, count: n)
        var oooPrefix = [Int](repeating: 0, count: n + 1)
        var maxStart = -Double.infinity
        for i in 0..<n {
            if cues[i].startSeconds < maxStart { ooo[i] = true }
            maxStart = max(maxStart, cues[i].startSeconds)
            oooPrefix[i + 1] = oooPrefix[i] + (ooo[i] ? 1 : 0)
        }
        // Overlap against EVERY earlier cue (unchanged predicate), found by a
        // sweep over cues sorted by start: for a cue a, only later-sorted cues
        // that start before a ends can overlap it, so the inner scan breaks at
        // the first one that starts at or after a's end. A cue with a NaN start
        // or end never satisfies the predicate and is left out of the sweep.
        let order = (0..<n).filter { !cues[$0].startSeconds.isNaN && !cues[$0].endSeconds.isNaN }
            .sorted { (cues[$0].startSeconds, $0) < (cues[$1].startSeconds, $1) }
        // Pairs (later file index, earlier file index) among cues with file index < m,
        // stopping once `stopAt` pairs are found.
        func pairs(prefix m: Int, stopAt: Int, store: Bool) -> (count: Int, found: [(Int, Int)]) {
            let sub = m == n ? order : order.filter { $0 < m }
            var count = 0
            var found: [(Int, Int)] = []
            var p = 0
            while p < sub.count {
                let a = sub[p]
                let ea = cues[a].endSeconds
                var q = p + 1
                while q < sub.count, cues[sub[q]].startSeconds < ea {
                    let b = sub[q]
                    let (lo, hi) = a < b ? (a, b) : (b, a)
                    if cues[lo].startSeconds < cues[hi].endSeconds && cues[hi].startSeconds < cues[lo].endSeconds {
                        count += 1
                        if store { found.append((hi, lo)) }
                        if count >= stopAt { return (count, found) }
                    }
                    q += 1
                }
                p += 1
            }
            return (count, found)
        }
        // Does the issue list of the first m cues reach `target` entries?
        func reaches(_ m: Int, _ target: Int) -> Bool {
            let need = target - oooPrefix[m]
            if need <= 0 { return true }
            return pairs(prefix: m, stopAt: need, store: false).count >= need
        }
        // limit == Int.max can never be exceeded, and limit + 1 would overflow.
        let truncated = limit < Int.max && reaches(n, limit + 1)
        var m = n
        if truncated {
            if limit == 0 { self.cues = cues; self.issues = []; self.issuesTruncated = true; return }
            // The issue list of a prefix of the cues is a prefix of the full
            // list, so the smallest prefix holding `limit` issues is enough.
            var lo = 1, hi = n
            while lo < hi {
                let mid = (lo + hi) / 2
                if reaches(mid, limit) { hi = mid } else { lo = mid + 1 }
            }
            m = lo
        }
        var found = pairs(prefix: m, stopAt: Int.max, store: true).found
        found.sort { ($0.0, $0.1) < ($1.0, $1.1) }
        var out: [Issue] = []
        var ptr = 0
        scan: for i in 0..<m {
            if ooo[i] { if out.count == limit { break scan }; out.append(.outOfOrder(index: cues[i].index)) }
            while ptr < found.count && found[ptr].0 == i {
                if out.count == limit { break scan }
                out.append(.overlap(index: cues[i].index, previous: cues[found[ptr].1].index))
                ptr += 1
            }
        }
        self.cues = cues
        self.issues = out
        self.issuesTruncated = truncated
    }

    /// Number of structural issues in the FULL list (the length `issues` has with
    /// `issueLimit: Int.max`), counted without building it: out-of-order cues in
    /// one pass, overlapping pairs by an offline Fenwick-tree count over the
    /// same predicate (a.start < b.end && b.start < a.end), O(n log n) time and
    /// O(n) memory whatever the number of pairs. Cues with a NaN time never overlap.
    public var issueCount: Int {
        var ooo = 0
        var maxStart = -Double.infinity
        for c in cues { if c.startSeconds < maxStart { ooo += 1 }; maxStart = max(maxStart, c.startSeconds) }
        let valid = cues.filter { !$0.startSeconds.isNaN && !$0.endSeconds.isNaN }
        if valid.isEmpty { return ooo }
        // distinct sorted end values; rank = 1-based position
        var vals = valid.map { $0.endSeconds }.sorted()
        var w = 0
        for v in vals where w == 0 || vals[w - 1] != v { vals[w] = v; w += 1 }
        vals.removeLast(vals.count - w)
        func countLE(_ x: Double) -> Int { var lo = 0, hi = vals.count; while lo < hi { let m = (lo + hi) / 2; if vals[m] <= x { lo = m + 1 } else { hi = m } }; return lo }
        func rank(_ x: Double) -> Int { countLE(x) }          // x is one of vals, so this is its 1-based rank
        var tree = [Int](repeating: 0, count: vals.count + 1)
        func add(_ r: Int) { var i = r; while i <= vals.count { tree[i] += 1; i += i & -i } }
        func prefix(_ r: Int) -> Int { var i = r, s = 0; while i > 0 { s += tree[i]; i -= i & -i }; return s }
        let byStart = valid.sorted { $0.startSeconds < $1.startSeconds }
        let byEnd = valid.sorted { $0.endSeconds < $1.endSeconds }
        var p = 0, inserted = 0, ordered = 0, selfPairs = 0
        for j in byEnd {
            // insert every cue i with start_i < end_j
            while p < byStart.count && byStart[p].startSeconds < j.endSeconds { add(rank(byStart[p].endSeconds)); inserted += 1; p += 1 }
            // count inserted i with end_i > start_j
            ordered += inserted - prefix(countLE(j.startSeconds))
            if j.startSeconds < j.endSeconds { selfPairs += 1 }
        }
        return ooo + (ordered - selfPairs) / 2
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
