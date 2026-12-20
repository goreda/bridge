// GorAVFirstFrameLine.swift (M1a): the first-frame line and its one-shot rule.
// Pure, Foundation only. Observation only: nothing here decides, delays or
// refuses a decode.
//
//   [gorav] first-frame ms=<one decimal>
//
// The number is the wall time from the open call's own start to the first frame
// the decoder DELIVERS to its caller. It is not the first frame decoded: a seek
// preroll decodes frames it never delivers, and a line counting those would
// report the film as faster than it is. One line per open; a reopened film
// prints it again. Nothing is printed when there is no honest number (no open
// mark, a reading that went backwards, non-finite or negative): silence beats
// an invented 0.0.
import Foundation

public enum GorAVFirstFrameLine {
    public static let prefix = "[gorav] first-frame ms="

    /// The one-shot rule: the line belongs to an open, not to a frame. The
    /// decoder re-arms this when an open begins and takes it on the first
    /// delivered frame. Value type, no lock: the decoder touches it only inside
    /// its own serial queue turn.
    public struct Gate: Equatable, Sendable {
        private var emitted = false
        public init() {}
        /// True exactly once per armed open.
        public mutating func take() -> Bool {
            if emitted { return false }
            emitted = true
            return true
        }
        /// A new open begins.
        public mutating func rearm() { emitted = false }
        public var hasEmitted: Bool { emitted }
    }

    /// Milliseconds between two monotonic uptime readings, in the order the
    /// caller observed them. A reading that went backwards is not a duration.
    public static func milliseconds(fromUptime start: UInt64, toUptime end: UInt64) -> Double? {
        guard end >= start else { return nil }
        return Double(end - start) / 1_000_000
    }

    /// The line, or nil when there is no honest number to print.
    public static func line(milliseconds: Double?) -> String? {
        guard let ms = milliseconds, ms.isFinite, ms >= 0 else { return nil }
        return prefix + String(format: "%.1f", ms)
    }
}
