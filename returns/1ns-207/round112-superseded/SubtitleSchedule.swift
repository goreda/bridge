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
    /// Cues dropped by the timing fix (CONF-global-sub-fix-timing, 1ns-207):
    /// each cue that would have become empty after trimming, in file order,
    /// with its ORIGINAL times. Empty when the key is off.
    public let droppedByTimingFix: [SubtitleCue]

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
        var maxStart = -Double.infinity
        for i in 0..<cues.count {
            // Out-of-order vs the running maximum start, not just the previous
            // cue: an early cue after several later ones is still flagged.
            if cues[i].startSeconds < maxStart {
                found.append(.outOfOrder(index: cues[i].index))
            }
            maxStart = max(maxStart, cues[i].startSeconds)
            // Overlap against EVERY earlier cue, not only the adjacent one:
            // out-of-order input can hide non-adjacent interval intersections.
            for j in 0..<i where cues[j].startSeconds < cues[i].endSeconds
                    && cues[i].startSeconds < cues[j].endSeconds {
                found.append(.overlap(index: cues[i].index, previous: cues[j].index))
            }
        }
        self.cues = cues
        self.issues = found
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
