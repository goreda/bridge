// PlaybackPosition.swift (M1b): the live time record a UI reads.
// Product seam: one session's playhead plus the source duration, composed into the
// [gorav] position line. The arithmetic lives in PlayheadPosition; this type only
// decides WHICH anchor and duration a session uses, and that a committed seek
// restarts the clock on the landed target - the pre-seek position is never carried
// across a seek. Linux runnable; no clock reads, no I/O.
import Foundation
import GorAVCore

public struct PlaybackPosition: Sendable {
    public private(set) var tracker = PlayheadTracker()
    public let durationSeconds: Double?

    public init(durationSeconds: Double?) {
        self.durationSeconds = durationSeconds
    }

    /// First delivered frame of the current generation: that frame's media time is
    /// the anchor. A late first frame from before a seek is refused by the tracker's
    /// own generation check.
    @discardableResult
    public mutating func firstFrame(anchor: Double, clockNow: Double) -> Bool {
        tracker.firstFrame(anchor: anchor, clockNow: clockNow, generation: tracker.generation)
    }

    /// A committed seek. `anchor` is the landed target; nil means nothing is read
    /// until the next first frame of the new generation.
    public mutating func seekLanded(anchor: Double?, clockNow: Double, wasPaused: Bool) {
        tracker.seekCommitted(anchor: anchor, clockNow: clockNow, wasPaused: wasPaused)
    }

    public mutating func pause(clockNow: Double) { tracker.pause(clockNow: clockNow) }
    public mutating func resume(clockNow: Double) { tracker.resume(clockNow: clockNow) }

    /// The record, or nil when there is no honest position yet.
    public mutating func line(clockNow: Double) -> String? {
        GorAVLogLines.positionLine(
            seconds: tracker.read(clockNow: clockNow, durationSeconds: durationSeconds),
            durationSeconds: durationSeconds)
    }
}
