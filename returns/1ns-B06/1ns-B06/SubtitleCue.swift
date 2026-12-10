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

/// 1ns-B06 (PROP-sub-pos; LEDGER: mpv property sub-pos,
/// snapshots/LATEST/gorav/docs/LEDGER.tsv:19): the sub-pos property read
/// path returns the position with its own type, and an UNSET property is a
/// named case, never a zero. Zero is a real position (top of the screen)
/// and must stay distinguishable from "no value reported".
///
/// UNIT (verified against the mpv manual, master): sub-pos is the vertical
/// position in percent of the screen height, declared range <0-150>, 100 is
/// the original position. The option input is clamped upstream by mpv; this
/// read path carries what libmpv reports and does NOT re-clamp or reinterpret
/// out-of-range values (range enforcement belongs to the caller's property
/// guard, per the LEDGER row's bounded property guard references).
public struct SubPosition: Equatable, Sendable {
    /// Vertical position in percent of the screen height (mpv unit).
    public let percentOfScreenHeight: Double
    public init(percentOfScreenHeight: Double) {
        self.percentOfScreenHeight = percentOfScreenHeight
    }
}

/// The three outcomes of reading the sub-pos property.
public enum SubPosRead: Equatable, Sendable {
    /// The property reported no value: a named case, not a zero.
    case unset
    /// The property reported a non-finite value: reported, never coerced.
    case nonFinite
    /// The property reported a position, carried unmodified.
    case set(SubPosition)
}

extension SubtitleCue {
    /// Read the sub-pos property: nil is .unset (a named case, not a zero),
    /// non-finite is .nonFinite, anything else carries unmodified.
    public static func readSubPos(raw: Double?) -> SubPosRead {
        guard let raw else { return .unset }
        guard raw.isFinite else { return .nonFinite }
        return .set(SubPosition(percentOfScreenHeight: raw))
    }
}
