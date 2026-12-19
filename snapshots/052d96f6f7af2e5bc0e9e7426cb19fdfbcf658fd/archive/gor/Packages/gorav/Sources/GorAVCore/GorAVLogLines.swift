// GorAVLogLines.swift (in2-15, M1a; in2-19 r2: placeholder parameter and basename helper). Pure, Foundation only. No logger, no
// AppKit, no gorav types. Three one-line formatters plus a rolling 10 s p95
// window. Placement of the three lines: returns/1ns-6/M1A-PLACEMENT.md.
//
// Lines:
//   [gorav] open [<basename>]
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

public enum GorAVLogLines {
    public static let windowSeconds: Double = 10

    public static func openLine() -> String { "[gorav] open" }

    /// r2: open line with the file's last path component. No component
    /// (nil, empty, only slashes) prints the plain open line.
    public static func openLine(path: String?) -> String {
        let name = path.map(basename) ?? ""
        return name.isEmpty ? openLine() : "[gorav] open \(name)"
    }

    /// r2: last path component of a POSIX-style string, no Foundation path
    /// APIs. "/a/b.mkv" -> "b.mkv"; "a/b/" -> "b" (trailing slashes ignored);
    /// "b.mkv" -> "b.mkv"; "" -> ""; "/" or "///" -> "" (no component; POSIX
    /// basename would give "/", the log has no use for it). Only "/" splits;
    /// spaces, dots and backslashes are kept as they are.
    public static func basename(_ path: String) -> String {
        var end = path.endIndex
        while end > path.startIndex, path[path.index(before: end)] == "/" { end = path.index(before: end) }
        var start = end
        while start > path.startIndex, path[path.index(before: start)] != "/" { start = path.index(before: start) }
        return String(path[start..<end])
    }

    /// M1c subtitle record: one line per cue, carrying the cue's own start time and
    /// its text. A record is one line, so the cue's line breaks collapse to single
    /// spaces; text that is empty after that prints nothing. `t` is the cue's start,
    /// not the moment the caller asked, so the same cue always prints the same line.
    public static func subtitleLine(seconds: Double?, text: String?) -> String? {
        guard let t = seconds, t.isFinite, t >= 0 else { return nil }
        guard let raw = text else { return nil }
        let collapsed = raw
            .replacingOccurrences(of: "\r\n", with: " ")
            .replacingOccurrences(of: "\n", with: " ")
            .replacingOccurrences(of: "\r", with: " ")
            .trimmingCharacters(in: .whitespaces)
        guard !collapsed.isEmpty else { return nil }
        return "[gorav] subtitle t=\(String(format: "%.1f", t)) text=\(collapsed)"
    }

    /// M1a open record for the product decoder seam: the file's basename and the
    /// decoder candidate the open actually admitted. The shape is the one STATE.md
    /// records for gor's writer (`[gorav] open file=.. candidate=..`); the token
    /// vocabulary is this decoder's own (vt = a VideoToolbox attach was attempted
    /// and admitted, sw = software) because gor's writer at 2abaff4b is not
    /// reachable from this workspace. The Mac shell keeps its own
    /// `openLine(path:)` shape; the two are deliberately not merged here.
    /// No component (nil, empty, only slashes) prints the "-" placeholder.
    public static func openLine(path: String?, candidate: String) -> String {
        let name = path.map(basename) ?? ""
        return "[gorav] open file=\(name.isEmpty ? "-" : name) candidate=\(candidate)"
    }

    /// M1b live time: one record with the playhead and the source duration.
    /// `seconds` nil, non-finite or negative prints nothing (no invented zero).
    /// An unknown or unusable duration prints `dur=-`, never a guess. Seconds,
    /// one decimal each, the same unit as the other [gorav] records.
    public static func positionLine(seconds: Double?, durationSeconds: Double?) -> String? {
        guard let t = seconds, t.isFinite, t >= 0 else { return nil }
        var dur = "-"
        if let d = durationSeconds, d.isFinite, d >= 0 { dur = String(format: "%.1f", d) }
        return "[gorav] position t=\(String(format: "%.1f", t)) dur=\(dur)"
    }

    /// `reason` is passed through unchanged (placement tokens such as
    /// vt-unavailable-platform, vt-native-payload-refused). nil prints the
    /// `placeholder` (default "none", the in2-15 choice; returns/1ns-12 uses
    /// "-"; goreda picks): the ordinary software path, not a fallback. The
    /// placeholder is printed as given, not trimmed. The caller supplies
    /// single-line tokens; nothing is trimmed or escaped here.
    public static func decodeLine(zeroCopy: Bool, reason: String?, placeholder: String = "none") -> String {
        "[gorav] decode vt zero-copy=\(zeroCopy ? "yes" : "no") reason=\(reason ?? placeholder)"
    }

    /// nil when the window has no sample (no line is printed).
    public static func presentLine(window: P95Window, now: Double) -> String? {
        guard let ms = window.p95Milliseconds(now: now) else { return nil }
        return "[gorav] present p95=\(String(format: "%.1f", ms)) over 10 s"
    }

    public struct P95Window: Equatable {
        public private(set) var samples: [(timestamp: Double, duration: Double)] = []
        public private(set) var droppedCount = 0

        public static func == (l: P95Window, r: P95Window) -> Bool {
            l.droppedCount == r.droppedCount && l.samples.count == r.samples.count
                && zip(l.samples, r.samples).allSatisfy { $0.0 == $1.0 && $0.1 == $1.1 }
        }

        public init() {}

        /// Returns false (and counts a drop) for a non-finite or negative sample.
        @discardableResult
        public mutating func add(timestamp: Double, duration: Double) -> Bool {
            guard timestamp.isFinite, duration.isFinite, duration >= 0 else {
                droppedCount += 1
                return false
            }
            samples.append((timestamp, duration))
            return true
        }

        /// Frees samples that can never be in a window at `now` or later.
        public mutating func expire(now: Double) {
            guard now.isFinite else { return }
            samples.removeAll { now - $0.timestamp >= GorAVLogLines.windowSeconds }
        }

        public func inWindow(now: Double) -> [Double] {
            guard now.isFinite else { return [] }
            return samples.filter { now - $0.timestamp < GorAVLogLines.windowSeconds && $0.timestamp <= now }
                          .map { $0.duration }
        }

        /// Nearest-rank p95 in milliseconds, nil for an empty window.
        public func p95Milliseconds(now: Double) -> Double? {
            let d = inWindow(now: now).sorted()
            guard !d.isEmpty else { return nil }
            let rank = (95 * d.count + 99) / 100          // ceil(0.95 n), integers only
            return d[rank - 1] * 1000
        }
    }
}

