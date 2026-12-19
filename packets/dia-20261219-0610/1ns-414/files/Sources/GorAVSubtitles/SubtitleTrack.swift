import Foundation

/// Sidecar subtitle track loader (lanes L5/L6, unit u2): picks the parser by
/// file extension (.srt, .vtt, .ass, .ssa) and returns cues plus the optional ASS
/// style table. Unknown extensions and unreadable files are typed refusals,
/// never silent fallbacks. Pure loader; no playback or rendering here.
public enum SubtitleTrack {

    public enum LoadError: Error, Equatable {
        case unknownFormat(path: String)
        case unreadable(path: String)
        /// The sidecar is larger than this loader will read at all. Refused before the read, so the
        /// allocation the caller never asked for does not happen: in2-185 loaded a 48 MiB input whole.
        case oversized(path: String, bytes: Int, limit: Int)
        /// One line longer than a cue line can be. A 4 MiB "line" is not text a viewer reads, and
        /// accepting it as one cue was in2-185's second finding.
        case overlongLine(path: String, characters: Int, limit: Int)
        /// The format parser refused the file. `detail` carries the parser's own error, line number
        /// included, so the caller keeps ONE error type at the loader boundary: a raw ParseError
        /// escaping `load` is what the same case reported.
        case malformed(path: String, detail: String)
    }

    /// The loader's ceilings are the VTT parser's, not new numbers: `VTTParser.Limits.default`
    /// already refuses input above 16 MiB, a line above 65,536 scalars, more than a million lines and
    /// more than 200,000 cues. SRT and ASS had no bound at all, which is why one format refused a
    /// 4 MiB line and the other loaded it. One rule, one place, every format.
    static let limits = VTTParser.Limits.default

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

    public static func load(path: String) throws -> Track {
        let ext = (path as NSString).pathExtension.lowercased()
        guard ext == "srt" || ext == "vtt" || ext == "ass" || ext == "ssa" else { throw LoadError.unknownFormat(path: path) }
        // Size first, from the file's own attributes: `contents(atPath:)` allocates the whole file, so
        // a bound checked after the read measures the damage instead of preventing it.
        if let attributes = try? FileManager.default.attributesOfItem(atPath: path),
           let size = (attributes[.size] as? NSNumber)?.intValue,
           size > limits.maxBytes {
            throw LoadError.oversized(path: path, bytes: size, limit: limits.maxBytes)
        }
        guard let data = FileManager.default.contents(atPath: path), let text = String(data: data, encoding: .utf8) else {
            throw LoadError.unreadable(path: path)
        }
        // One line longer than a cue line can be refuses the file for every format, the same way the
        // VTT parser already refuses it for its own. Substrings, so no line is copied to measure it.
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let scalars = line.unicodeScalars.count
            if scalars > limits.maxLineScalars {
                throw LoadError.overlongLine(path: path, characters: scalars, limit: limits.maxLineScalars)
            }
        }
        if ext == "srt" {
            do {
                return Track(format: "srt", cues: try SRTParser.parse(text), styles: [],
                             unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil)
            } catch let error as SRTParser.ParseError {
                throw LoadError.malformed(path: path, detail: String(describing: error))
            }
        }
        if ext == "vtt" {
            do {
                return Track(format: "vtt", cues: try VTTParser.parseThrowing(text), styles: [],
                             unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil)
            } catch let error as VTTParser.VTTError {
                switch error {
                case .inputTooLarge(let limit): throw LoadError.oversized(path: path, bytes: data.count, limit: limit)
                case .lineTooLong(_, let limit): throw LoadError.overlongLine(path: path, characters: limits.maxLineScalars, limit: limit)
                default: throw LoadError.malformed(path: path, detail: String(describing: error))
                }
            }
        }
        do {
            let doc = try ASSParser.parse(text)
            return Track(format: "ass", cues: doc.cues, styles: doc.styles,
                         unsupportedOverrides: doc.unsupportedOverrides, skippedStyles: doc.skippedStyles,
                         playResX: doc.playResX, playResY: doc.playResY)
        } catch let error as ASSParser.ParseError {
            throw LoadError.malformed(path: path, detail: String(describing: error))
        }
    }
}
