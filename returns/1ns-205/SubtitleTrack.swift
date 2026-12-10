import Foundation

/// Sidecar subtitle track loader (lanes L5/L6, unit u2): picks the parser by
/// file extension (.srt, .vtt, .ass, .ssa) and returns cues plus the optional ASS
/// style table. Unknown extensions and unreadable files are typed refusals,
/// never silent fallbacks. Pure loader; no playback or rendering here.
public enum SubtitleTrack {

    public enum LoadError: Error, Equatable {
        case unknownFormat(path: String)
        case unreadable(path: String)
    }

    public struct Track: Equatable, Sendable {
        public let format: String // "srt", "vtt" or "ass" (.ssa normalizes to "ass")
        public let cues: [SubtitleCue]
        public let styles: [ASSParser.Style]
        /// ASS override blocks detected during load: UNSUPPORTED rendering
        /// instructions, reported, never silently stripped. Empty for SRT.
        public let unsupportedOverrides: [ASSParser.OverrideReport]
        /// ASS Style rows that failed parsing during load: caller-visible at
        /// the loader entry point too, never dropped between parser and
        /// consumer. Empty for SRT.
        public let skippedStyles: [ASSParser.SkippedStyle]
        /// ASS PlayRes layout reference frame; nil for SRT or when absent.
        public let playResX: Int?
        public let playResY: Int?

        public init(format: String, cues: [SubtitleCue], styles: [ASSParser.Style],
                    unsupportedOverrides: [ASSParser.OverrideReport],
                    skippedStyles: [ASSParser.SkippedStyle], playResX: Int?, playResY: Int?) {
            self.format = format
            self.cues = cues
            self.styles = styles
            self.unsupportedOverrides = unsupportedOverrides
            self.skippedStyles = skippedStyles
            self.playResX = playResX
            self.playResY = playResY
        }
    }

    /// Default slang order (CONF-global-slang, 1ns-204): the row's list verbatim.
    public static let slangDefault: [String] = ["English", "english", "en", "eng", "enm", "ar", "ara"]

    /// A track's language claim: an ISO code, a display name, or both. Either
    /// may be nil; a track with neither can never match a slang entry.
    public struct LanguageHint: Equatable, Sendable {
        public let code: String?
        public let name: String?
        public init(code: String?, name: String?) {
            self.code = code
            self.name = name
        }
    }

    /// True when a slang entry matches the hint: case-insensitive equality on
    /// the ISO code OR on the track's name (CONF-global-slang, 1ns-204).
    public static func languageMatches(_ entry: String, _ hint: LanguageHint) -> Bool {
        if let code = hint.code, entry.compare(code, options: .caseInsensitive) == .orderedSame { return true }
        if let name = hint.name, entry.compare(name, options: .caseInsensitive) == .orderedSame { return true }
        return false
    }

    /// CONF-global-slang (1ns-204): the index of the automatically picked
    /// track. The FIRST slang entry that any track matches wins; among the
    /// tracks matching that entry the EARLIEST index wins (a tie keeps the
    /// earlier track). Returns nil when no track matches any entry.
    public static func preferredTrackIndex(hints: [LanguageHint], slang: [String] = slangDefault) -> Int? {
        for entry in slang {
            for (i, hint) in hints.enumerated() where languageMatches(entry, hint) {
                return i
            }
        }
        return nil
    }

    /// CONF-global-subs-with-matching-audio (1ns-205): with `yes`, the earliest
    /// track whose language matches the selected audio track's language wins;
    /// only when none matches does the slang order decide (that precedence,
    /// one line). Matching is languageMatches against the audio language.
    /// With `no`, or with a nil or unmatched audio language, the result is
    /// preferredTrackIndex(hints:slang:) unchanged.
    public static func preferredTrackIndex(hints: [LanguageHint], audioLanguage: String?, subsWithMatchingAudio: Bool, slang: [String] = slangDefault) -> Int? {
        if subsWithMatchingAudio, let audioLanguage {
            for (i, hint) in hints.enumerated() where languageMatches(audioLanguage, hint) {
                return i
            }
        }
        return preferredTrackIndex(hints: hints, slang: slang)
    }

    public static func load(path: String) throws -> Track {
        let ext = (path as NSString).pathExtension.lowercased()
        guard ext == "srt" || ext == "vtt" || ext == "ass" || ext == "ssa" else { throw LoadError.unknownFormat(path: path) }
        guard let data = FileManager.default.contents(atPath: path), let text = String(data: data, encoding: .utf8) else {
            throw LoadError.unreadable(path: path)
        }
        if ext == "srt" {
            return Track(format: "srt", cues: try SRTParser.parse(text), styles: [],
                         unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil)
        }
        if ext == "vtt" {
            return Track(format: "vtt", cues: try VTTParser.parseThrowing(text), styles: [],
                         unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil)
        }
        let doc = try ASSParser.parse(text)
        return Track(format: "ass", cues: doc.cues, styles: doc.styles,
                     unsupportedOverrides: doc.unsupportedOverrides, skippedStyles: doc.skippedStyles,
                     playResX: doc.playResX, playResY: doc.playResY)
    }
}
