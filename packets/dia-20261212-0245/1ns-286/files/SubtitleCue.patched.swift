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

    /// The cue's own window, or a refusal that says the cue is inverted.
    ///
    /// `contains` answers `false` for an inverted cue at every instant, which is
    /// the same answer it gives for an instant outside a healthy cue. A caller
    /// cannot tell "this cue never shows" from "this instant is not in it", and a
    /// parser that produced `start > end` is a fault worth naming rather than a
    /// cue that quietly holds nothing. Non-finite bounds are refused too: they
    /// would make every comparison false for a different reason.
    public var window: Result<CueWindow, CueWindowRefusal> {
        guard startSeconds.isFinite, endSeconds.isFinite else {
            return .failure(.nonFinite(start: startSeconds, end: endSeconds))
        }
        guard startSeconds <= endSeconds else {
            return .failure(.inverted(start: startSeconds, end: endSeconds))
        }
        return .success(CueWindow(startSeconds: startSeconds, endSeconds: endSeconds))
    }
}

/// A cue's half-open interval once it has been shown to be a real one.
public struct CueWindow: Equatable, Sendable {
    public let startSeconds: Double
    public let endSeconds: Double
    public init(startSeconds: Double, endSeconds: Double) {
        self.startSeconds = startSeconds
        self.endSeconds = endSeconds
    }
    public var durationSeconds: Double { endSeconds - startSeconds }
    public func contains(seconds t: Double) -> Bool { t >= startSeconds && t < endSeconds }
}

public enum CueWindowRefusal: Error, Equatable, Sendable, CustomStringConvertible {
    case inverted(start: Double, end: Double)
    case nonFinite(start: Double, end: Double)
    public var description: String {
        switch self {
        case .inverted(let s, let e):
            return "cue window is inverted: start \(s) is after end \(e)"
        case .nonFinite(let s, let e):
            return "cue window is not finite: start \(s), end \(e)"
        }
    }
}
