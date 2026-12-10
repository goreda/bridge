import Foundation

/// Sidecar subtitle track loader (lanes L5/L6, unit u2): picks the parser by
/// file extension (.srt, .vtt, .ass, .ssa) and returns cues plus the optional ASS
/// style table. Unknown extensions and unreadable files are typed refusals,
/// never silent fallbacks. Pure loader; no playback or rendering here.
public enum SubtitleTrack {

    public enum LoadError: Error, Equatable {
        case unknownFormat(path: String)
        case unreadable(path: String)
        /// 1ns-219 (SUB-CODEPAGE): the file was readable but its bytes did not
        /// decode. Carries the encodings actually attempted, in order, so the
        /// failure stays visible and is told apart from a missing file.
        case undecodable(path: String, attempted: [String])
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

    /// 1ns-219 (SUB-CODEPAGE): decode sidecar bytes to text. A UTF-8,
    /// UTF-16LE or UTF-16BE BOM is detected and honoured BEFORE the codepage
    /// is consulted. The codepage is caller-specified, never guessed; there
    /// is no fallback to a guessed encoding (a silent guess loads the file
    /// with wrong text, which is worse than a refusal that names what was
    /// tried). Pure: no FileManager inside, so tests drive it with bytes.
    /// The LoadError path field is empty here (no path at this seam); the
    /// loader re-throws with the real path.
    public static func decode(data: Data, codepage: String.Encoding = .utf8) -> Result<String, LoadError> {
        var attempted: [String] = []
        var bom: (enc: String.Encoding, name: String, bytes: Int)? = nil
        if data.starts(with: [0xEF, 0xBB, 0xBF]) { bom = (.utf8, "utf-8 (BOM)", 3) }
        else if data.starts(with: [0xFF, 0xFE]) { bom = (.utf16LittleEndian, "utf-16le (BOM)", 2) }
        else if data.starts(with: [0xFE, 0xFF]) { bom = (.utf16BigEndian, "utf-16be (BOM)", 2) }
        if let b = bom {
            attempted.append(b.name)
            let body = Data(data.dropFirst(b.bytes))
            // Revision (desk run 2026-12-11 00:45, RED D6b): UTF-16 with an
            // odd byte count is malformed; refuse it here instead of relying
            // on String(data:encoding:), which accepts it leniently on some
            // platforms and never reaches the codepage fallback.
            let oddUTF16 = (b.enc == .utf16LittleEndian || b.enc == .utf16BigEndian) && body.count % 2 != 0
            if !oddUTF16, let s = String(data: body, encoding: b.enc) { return .success(s) }
        }
        // Consult the codepage after any BOM; skip a second attempt when the
        // BOM already named the same encoding.
        if bom?.enc != codepage {
            attempted.append(encodingName(codepage))
            if codepage == .windowsCP1254 {
                // Revision (desk run RED D5): decode windows-1254 through
                // the table below, not through String(data:encoding:), so
                // the result does not depend on the platform's encoding
                // support.
                if let s = decodeWindows1254(data) { return .success(s) }
            } else if let s = String(data: data, encoding: codepage) { return .success(s) }
        }
        return .failure(.undecodable(path: "", attempted: attempted))
    }

    /// windows-1254 high half (0x80-0xFF), as Unicode scalar values; 0 marks
    /// an undefined byte, which refuses the decode (a guess would load wrong
    /// text). Table generated from the cp1254 codec definition and verified
    /// against the card's own fixture bytes this revision.
    static let windows1254HighHalf: [UInt32] = [
        0x20AC, 0, 0x201A, 0x0192, 0x201E, 0x2026, 0x2020, 0x2021,
        0x02C6, 0x2030, 0x0160, 0x2039, 0x0152, 0, 0, 0,
        0, 0x2018, 0x2019, 0x201C, 0x201D, 0x2022, 0x2013, 0x2014,
        0x02DC, 0x2122, 0x0161, 0x203A, 0x0153, 0, 0, 0x0178,
        0x00A0, 0x00A1, 0x00A2, 0x00A3, 0x00A4, 0x00A5, 0x00A6, 0x00A7,
        0x00A8, 0x00A9, 0x00AA, 0x00AB, 0x00AC, 0x00AD, 0x00AE, 0x00AF,
        0x00B0, 0x00B1, 0x00B2, 0x00B3, 0x00B4, 0x00B5, 0x00B6, 0x00B7,
        0x00B8, 0x00B9, 0x00BA, 0x00BB, 0x00BC, 0x00BD, 0x00BE, 0x00BF,
        0x00C0, 0x00C1, 0x00C2, 0x00C3, 0x00C4, 0x00C5, 0x00C6, 0x00C7,
        0x00C8, 0x00C9, 0x00CA, 0x00CB, 0x00CC, 0x00CD, 0x00CE, 0x00CF,
        0x011E, 0x00D1, 0x00D2, 0x00D3, 0x00D4, 0x00D5, 0x00D6, 0x00D7,
        0x00D8, 0x00D9, 0x00DA, 0x00DB, 0x00DC, 0x0130, 0x015E, 0x00DF,
        0x00E0, 0x00E1, 0x00E2, 0x00E3, 0x00E4, 0x00E5, 0x00E6, 0x00E7,
        0x00E8, 0x00E9, 0x00EA, 0x00EB, 0x00EC, 0x00ED, 0x00EE, 0x00EF,
        0x011F, 0x00F1, 0x00F2, 0x00F3, 0x00F4, 0x00F5, 0x00F6, 0x00F7,
        0x00F8, 0x00F9, 0x00FA, 0x00FB, 0x00FC, 0x0131, 0x015F, 0x00FF
    ]

    static func decodeWindows1254(_ data: Data) -> String? {
        var view = String.UnicodeScalarView()
        for byte in data {
            if byte < 0x80 {
                view.append(Unicode.Scalar(UInt32(byte))!)
            } else {
                let scalar = windows1254HighHalf[Int(byte) - 0x80]
                guard scalar != 0, let uni = Unicode.Scalar(scalar) else { return nil }
                view.append(uni)
            }
        }
        return String(view)
    }

    /// Display name for the attempted-encodings list; covers the encodings
    /// this loader's callers use, falls back to the raw value, never guesses.
    static func encodingName(_ enc: String.Encoding) -> String {
        switch enc {
        case .utf8: return "utf-8"
        case .utf16LittleEndian: return "utf-16le"
        case .utf16BigEndian: return "utf-16be"
        case .windowsCP1254: return "windows-1254"
        default: return "encoding-\(enc.rawValue)"
        }
    }

    /// 1ns-219: the pre-1ns-219 signature, kept as a wrapper meaning .utf8 so
    /// existing callers compile unchanged.
    public static func load(path: String) throws -> Track {
        try load(path: path, codepage: .utf8)
    }

    public static func load(path: String, codepage: String.Encoding) throws -> Track {
        let ext = (path as NSString).pathExtension.lowercased()
        guard ext == "srt" || ext == "vtt" || ext == "ass" || ext == "ssa" else { throw LoadError.unknownFormat(path: path) }
        guard let data = FileManager.default.contents(atPath: path) else {
            throw LoadError.unreadable(path: path)
        }
        let text: String
        switch decode(data: data, codepage: codepage) {
        case .success(let t): text = t
        case .failure(.undecodable(_, let attempted)): throw LoadError.undecodable(path: path, attempted: attempted)
        case .failure(let e): throw e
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
