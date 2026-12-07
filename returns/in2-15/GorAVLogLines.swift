// GorAVLogLines.swift (in2-15, M1a). Pure, Foundation only. No logger, no
// AppKit, no gorav types. Three one-line formatters plus a rolling 10 s p95
// window. Placement of the three lines: returns/1ns-6/M1A-PLACEMENT.md.
//
// Lines:
//   [gorav] open
//   [gorav] decode vt zero-copy=<yes|no> reason=<token|none>
//   [gorav] present p95=<ms> over 10 s
//
// p95 rule: NEAREST-RANK on the samples inside the window. Sort ascending,
// n samples, rank = ceil(0.95 * n) computed in integers as (95 * n + 99) / 100,
// value = sorted[rank - 1]. n = 1 gives that sample; n = 10 gives the maximum;
// n = 100 gives the 95th smallest. No interpolation.
//
// Window rule: a sample is in the window when  now - 10 < timestamp <= now
// (seconds). A sample whose age is EXACTLY 10 s is expired (excluded); age
// 9.999 s is still in. A sample stamped after `now` is not counted at that
// query (and is not pruned, so a later query counts it).
//
// Units: timestamps and durations are seconds (Double). The line prints
// milliseconds with one decimal.
//
// Dropped samples: non-finite timestamp, non-finite duration, and (my call,
// the packet named only non-finite) a negative duration.
import Foundation

enum GorAVLogLines {
    static let windowSeconds: Double = 10

    static func openLine() -> String { "[gorav] open" }

    /// `reason` is passed through unchanged (placement tokens such as
    /// vt-unavailable-platform, vt-native-payload-refused). nil prints
    /// reason=none: the ordinary software path, not a fallback. The caller
    /// supplies single-line tokens; nothing is trimmed or escaped here.
    static func decodeLine(zeroCopy: Bool, reason: String?) -> String {
        "[gorav] decode vt zero-copy=\(zeroCopy ? "yes" : "no") reason=\(reason ?? "none")"
    }

    /// nil when the window has no sample (no line is printed).
    static func presentLine(window: P95Window, now: Double) -> String? {
        guard let ms = window.p95Milliseconds(now: now) else { return nil }
        return "[gorav] present p95=\(String(format: "%.1f", ms)) over 10 s"
    }

    struct P95Window: Equatable {
        private(set) var samples: [(timestamp: Double, duration: Double)] = []
        private(set) var droppedCount = 0

        static func == (l: P95Window, r: P95Window) -> Bool {
            l.droppedCount == r.droppedCount && l.samples.count == r.samples.count
                && zip(l.samples, r.samples).allSatisfy { $0.0 == $1.0 && $0.1 == $1.1 }
        }

        init() {}

        /// Returns false (and counts a drop) for a non-finite or negative sample.
        @discardableResult
        mutating func add(timestamp: Double, duration: Double) -> Bool {
            guard timestamp.isFinite, duration.isFinite, duration >= 0 else {
                droppedCount += 1
                return false
            }
            samples.append((timestamp, duration))
            return true
        }

        /// Frees samples that can never be in a window at `now` or later.
        mutating func expire(now: Double) {
            guard now.isFinite else { return }
            samples.removeAll { now - $0.timestamp >= GorAVLogLines.windowSeconds }
        }

        func inWindow(now: Double) -> [Double] {
            guard now.isFinite else { return [] }
            return samples.filter { now - $0.timestamp < GorAVLogLines.windowSeconds && $0.timestamp <= now }
                          .map { $0.duration }
        }

        /// Nearest-rank p95 in milliseconds, nil for an empty window.
        func p95Milliseconds(now: Double) -> Double? {
            let d = inWindow(now: now).sorted()
            guard !d.isEmpty else { return nil }
            let rank = (95 * d.count + 99) / 100          // ceil(0.95 n), integers only
            return d[rank - 1] * 1000
        }
    }
}
