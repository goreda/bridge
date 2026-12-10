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

/// 1ns-B07 (PROP-sub-scale; LEDGER: mpv property sub-scale,
/// snapshots/LATEST/gorav/docs/LEDGER.tsv:20): the sub-scale property read
/// path, same shape as 1ns-B06's sub-pos read, with the launch sub-scale
/// value as the fallback and the SOURCE of the value reported on every read.
/// The launch value is the caller's: gor's launch line is
/// --sub-scale=\(SubtitleSizePreference.restored() ?? 1)
/// (LAUNCH-sub-scale, LEDGER.tsv:60), so the launch default factor is 1
/// when no preference was restored; this module takes it as an input and
/// never invents it.
///
/// UNIT: sub-scale is a font-size multiplier (mpv manual), default 1. No
/// re-clamp or reinterpretation here: a present but non-finite report is
/// .nonFinite and does NOT silently fall back.
public struct SubScale: Equatable, Sendable {
    /// Font-size multiplier (mpv unit, default 1).
    public let factor: Double
    public init(factor: Double) {
        self.factor = factor
    }
}

/// Where a reported sub-scale value came from.
public enum SubScaleSource: String, Equatable, Sendable {
    /// libmpv reported the property.
    case property
    /// The property was unset; the launch sub-scale value was used.
    case launchFallback
}

/// The outcomes of reading the sub-scale property with its launch fallback.
public enum SubScaleRead: Equatable, Sendable {
    /// A non-finite report (or a non-finite fallback): reported, never coerced.
    case nonFinite
    /// A finite value with its source named.
    case value(SubScale, source: SubScaleSource)
}

extension SubtitleCue {
    /// Read the sub-scale property: a finite reported value carries with
    /// source .property; an unset property falls back to the caller's launch
    /// sub-scale value with source .launchFallback; a non-finite report is
    /// .nonFinite and never silently falls back.
    public static func readSubScale(raw: Double?, launchFallback: Double) -> SubScaleRead {
        if let raw {
            guard raw.isFinite else { return .nonFinite }
            return .value(SubScale(factor: raw), source: .property)
        }
        guard launchFallback.isFinite else { return .nonFinite }
        return .value(SubScale(factor: launchFallback), source: .launchFallback)
    }
}
