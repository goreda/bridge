// SubtitleRecord.swift (M1c): the subtitle line a presenter prints.
// Product seam: one session's cue schedule, emitting ONE record per cue. A 60 fps
// presenter asks on every frame; this prints only when the active cue changes, and
// a gap clears the memo so a re-entered cue prints again. The schedule and the
// parsers own the timing model; nothing here decides which cue is active.
import Foundation
import GorAVCore
import GorAVSubtitles

public struct SubtitleRecord: Sendable {
    public let schedule: SubtitleSchedule
    private var lastCueIndex: Int?

    public init(schedule: SubtitleSchedule) {
        self.schedule = schedule
    }

    /// The record for the cue active at `seconds`, or nil when there is nothing new
    /// to print (no cue, the same cue as last time, or a non-finite time).
    public mutating func line(at seconds: Double) -> String? {
        guard seconds.isFinite else { return nil }
        guard let cue = schedule.activeCue(at: seconds) else {
            lastCueIndex = nil
            return nil
        }
        if lastCueIndex == cue.index { return nil }
        lastCueIndex = cue.index
        return GorAVLogLines.subtitleLine(seconds: cue.startSeconds, text: cue.text)
    }

    /// Forget the last cue, so the next call prints even if the cue is unchanged.
    public mutating func reset() { lastCueIndex = nil }
}
