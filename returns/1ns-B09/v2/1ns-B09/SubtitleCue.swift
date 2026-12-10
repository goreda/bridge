import Foundation

/// One timed subtitle cue over the half-open interval [startSeconds, endSeconds).
/// Format-neutral: produced by the SRT (L5), ASS (L6) and VTT parsers and consumed
/// by the future presenter hook (trunk-owned wiring, block-78 L8 allocation:
/// Sources/GorAVSubtitles is a new path; no trunk files touched here).
public struct SubtitleCue: Equatable, Sendable {
    public let index: Int
    public let startSeconds: Double
    public let endSeconds: Double
    public let lines: [String]
    /// ASS Dialogue Style association, preserved for the future renderer.
    /// nil for SRT and for ASS events whose Format carries no Style field.
    /// This is an association record, not styling support.
    public let styleName: String?

    public init(index: Int, startSeconds: Double, endSeconds: Double, lines: [String], styleName: String? = nil) {
        self.index = index
        self.startSeconds = startSeconds
        self.endSeconds = endSeconds
        self.lines = lines
        self.styleName = styleName
    }

    /// Cue text with original line breaks.
    public var text: String { lines.joined(separator: "\n") }

    /// Membership test on the half-open interval; inverted cues hold nothing.
    public func contains(seconds t: Double) -> Bool {
        t >= startSeconds && t < endSeconds
    }
}

/// 1ns-223 (CUE-INTERVAL): why a cue's timing is refused. Zero-length and
/// negative-length are separate cases, never one generic invalid. The rule
/// never clamps: clamping would invent a time the author never wrote.
public enum CueTimingRefusal: String, Equatable, Sendable {
    /// endSeconds == startSeconds: the half-open interval is empty.
    case zeroLength
    /// endSeconds < startSeconds: the interval is inverted.
    case negativeLength
}

extension SubtitleCue {
    /// The parse-time timing rule for the half-open interval: nil accepts,
    /// otherwise the named defect. Callers are the format parsers, whose
    /// timestamps are finite by construction (digits-only timestamp grammar),
    /// so the three-way split over == and < is total for their inputs.
    /// Rejection with a reason and a count is the contract; nothing here
    /// repairs or clamps.
    public static func timingRefusal(startSeconds: Double, endSeconds: Double) -> CueTimingRefusal? {
        if endSeconds == startSeconds { return .zeroLength }
        if endSeconds < startSeconds { return .negativeLength }
        return nil
    }
}

/// 1ns-223: one refused cue on the load path, mirroring the SkippedStyle
/// pattern for ASS styles. The parser drops the cue from the schedule and
/// appends this record; the array on the track IS the count (its count
/// property) and carries each refusal's reason, visible at the loader entry
/// point instead of an invisible cue that takes an index.
public struct SkippedCue: Equatable, Sendable {
    /// The cue's own index line from the source file (not a schedule position).
    public let index: Int
    public let reason: CueTimingRefusal
    public init(index: Int, reason: CueTimingRefusal) {
        self.index = index
        self.reason = reason
    }
}

/// 1ns-B09 (PROP-sub-start and PROP-sub-end; LEDGER: mpv properties
/// sub-start and sub-end, snapshots/LATEST/gorav/docs/LEDGER.tsv:21 and
/// :18): ONE card for the cue-time property pair, the family rule applied
/// to two rows on one read path: both read paths report the SAME cue and
/// refuse the SAME way when no cue is active.
///
/// mpv reports these properties as unavailable when no subtitle line is
/// current; here that is the named case .noActiveCue, identical for both
/// ends, never a zero or a nil silently treated as zero.
public struct CueTimeRead: Equatable, Sendable {
    /// The cue both ends belong to (its own index line, not a schedule
    /// position).
    public let cueIndex: Int
    /// The cue time in seconds (mpv reports these properties in seconds).
    public let seconds: Double
    public init(cueIndex: Int, seconds: Double) {
        self.cueIndex = cueIndex
        self.seconds = seconds
    }
}

/// The outcomes of reading sub-start or sub-end. The refusal cases are
/// shared by both ends by construction (one type, one family rule).
public enum CueTimeReadResult: Equatable, Sendable {
    /// mpv reports the property unavailable when no cue is active: a named
    /// case, never a zero.
    case noActiveCue
    /// A non-finite report: reported, never coerced.
    case nonFinite
    /// A finite time for the active cue, with the cue named.
    case value(CueTimeRead)
}

extension SubtitleCue {
    /// Read sub-start: the active cue's start time with the cue named.
    /// nil cue is .noActiveCue, the same refusal sub-end returns.
    public static func readSubStart(activeCue: SubtitleCue?) -> CueTimeReadResult {
        guard let cue = activeCue else { return .noActiveCue }
        guard cue.startSeconds.isFinite else { return .nonFinite }
        return .value(CueTimeRead(cueIndex: cue.index, seconds: cue.startSeconds))
    }

    /// Read sub-end: the active cue's end time with the cue named.
    /// nil cue is .noActiveCue, the same refusal sub-start returns.
    public static func readSubEnd(activeCue: SubtitleCue?) -> CueTimeReadResult {
        guard let cue = activeCue else { return .noActiveCue }
        guard cue.endSeconds.isFinite else { return .nonFinite }
        return .value(CueTimeRead(cueIndex: cue.index, seconds: cue.endSeconds))
    }
}
