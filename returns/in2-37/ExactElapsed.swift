// ExactElapsed.swift (in2-32). Pure, Foundation only. An elapsed time as an integer
// (seconds, attoseconds) pair, so a strict deadline compare needs no Double. Same shape as
// Swift's Duration.components for a non-negative duration.
// Valid: seconds >= 0 and 0 <= attoseconds < 1_000_000_000_000_000_000. Anything else is
// refused (nil): negative durations, a non-normalised pair, and for a Double input a negative,
// non-finite or too-large (>= 2^63 s) value.
import Foundation

public struct ExactElapsed: Equatable, Comparable, Sendable {
    public static let attosPerSecond: Int64 = 1_000_000_000_000_000_000
    public let seconds: Int64
    public let attoseconds: Int64

    public init?(seconds: Int64, attoseconds: Int64) {
        guard seconds >= 0, attoseconds >= 0, attoseconds < Self.attosPerSecond else { return nil }
        self.seconds = seconds; self.attoseconds = attoseconds
    }

    public init?(_ d: Duration) {
        let c = d.components
        self.init(seconds: c.seconds, attoseconds: c.attoseconds)
    }

    /// Exact split of a Double: whole seconds by floor, attoseconds from the (exact) fraction, truncated.
    /// 10.0 gives (10, 0); the next Double above 10.0 gives (10, 1776), so a strict compare sees it.
    public init?(double d: Double) {
        guard d.isFinite, d >= 0, d < 9.2e18 else { return nil }
        let whole = d.rounded(.down)
        var s = Int64(whole)
        var a = Int64(((d - whole) * 1e18).rounded(.down))
        if a >= Self.attosPerSecond { s += 1; a = 0 }          // fraction rounded up to a whole second
        self.seconds = s; self.attoseconds = a
    }

    public static func < (l: ExactElapsed, r: ExactElapsed) -> Bool {
        l.seconds != r.seconds ? l.seconds < r.seconds : l.attoseconds < r.attoseconds
    }
}
