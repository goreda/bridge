import Foundation

/// Minimal strict ASS/SSA parser (lane L6, unit u1): text subtitles with a
/// style table. Parses [Script Info] (PlayRes only), [V4+ Styles] (Style rows
/// via their own Format), [Events] (Format + Dialogue; Comment rows skipped).
/// Cue text: override blocks "{...}" are detected, reported as UNSUPPORTED
/// (Document.unsupportedOverrides, per-cue tag list) and removed from the
/// plain-text cue lines only. "\N"/"\n" are converted to line breaks, "\h"
/// to a non-breaking space. Karaoke timing, vector drawing and every other
/// rendering semantic inside override blocks are NOT interpreted or rendered:
/// unsupported means unsupported, never silently dropped without record.
/// Typed refusals on malformed structure; a malformed Style row is skipped
/// (cosmetic) while a malformed Dialogue row refuses (content).
public enum ASSParser {

    public enum ParseError: Error, Equatable {
        case missingEventsSection
        case missingEventsFormat(line: Int)
        case dialogueBeforeFormat(line: Int)
        case badTimestamp(line: Int)
        case endNotAfterStart(line: Int)
        case badDialogueFieldCount(line: Int)
        case missingText(line: Int)
        /// The event's text is ONLY override blocks: after (reported) removal
        /// nothing renderable remains. Typed refusal so the event is an
        /// explicit not-rendered record, never silently erased.
        case overrideOnlyText(line: Int)
    }

    public struct Style: Equatable, Sendable {
        public let name: String
        public let fontName: String
        public let fontSize: Double
        /// ASS stores &HAABBGGRR; this is the decoded AARRGGBB value.
        public let primaryColourARGB: UInt32
        /// 1ns-215 (CONF-global-sub-border-color): the style's border colour
        /// (ASS OutlineColour) in the module's ONE colour type (1ns-214's
        /// SubtitleColour); nil when the style carries none. Never a second
        /// colour type.
        public let borderColour: SubtitleColour?

        /// 1ns-414: why the style's OutlineColour field was refused, when it was
        /// present and malformed. nil when the field parsed or the style does not
        /// carry the field at all - an absent field is not a refusal.
        public let borderColourRefusal: ASSColourRefusal?

        public init(name: String, fontName: String, fontSize: Double, primaryColourARGB: UInt32, borderColour: SubtitleColour? = nil, borderColourRefusal: ASSColourRefusal? = nil) {
            self.name = name
            self.fontName = fontName
            self.fontSize = fontSize
            self.primaryColourARGB = primaryColourARGB
            self.borderColour = borderColour
            self.borderColourRefusal = borderColourRefusal
        }
    }

    /// One cue's unsupported rendering instructions: the override tag names
    /// (e.g. "\\pos", "\\fad") found in its "{...}" blocks. tags is empty when
    /// the block carried no backslash tag (e.g. a drawing-only block).
    public struct OverrideReport: Equatable, Sendable {
        public let cueIndex: Int
        public let tags: [String]

        public init(cueIndex: Int, tags: [String]) {
            self.cueIndex = cueIndex
            self.tags = tags
        }
    }

    /// A Style row that failed to parse: caller-visible, never a silent drop.
    /// reason: "field count", "missing required field", "bad fontsize",
    /// "bad colour". A PlayResX or PlayResY line that failed to parse is recorded here too
    /// (reason "bad PlayResX" or "bad PlayResY"; line = that line).
    public struct SkippedStyle: Equatable, Sendable {
        public let line: Int
        public let reason: String

        public init(line: Int, reason: String) {
            self.line = line
            self.reason = reason
        }
    }

}

/// Typed refusal of mpv's `r/g/b/a` colour syntax (1ns-214). The payload is
/// the 1-based component index where one applies.
public enum MpvColourRefusal: Error, Equatable, Sendable {
    /// The value is empty (or whitespace only).
    case empty
    /// Not exactly four `/`-separated components; payload is the count found.
    case wrongComponentCount(Int)
    /// A component does not parse as a decimal number at all.
    case nonNumeric(Int)
    /// A component parses but is NaN or infinite.
    case nonFinite(Int)
    /// A component is finite but outside 0...1.
    case outOfRange(Int)
}

extension ASSParser {
    /// Why an ASS `&H` colour field was refused (1ns-414). The parser answered nil
    /// for an absent field and for a malformed one alike, so a caller could not tell
    /// "this style carries no colour here" from "this style's colour is garbage".
    public enum ASSColourRefusal: Error, Equatable, Sendable, CustomStringConvertible {
        /// The field is empty (or whitespace only).
        case empty
        /// The field does not start with `&H` (case-insensitive). Payload is the field.
        case missingPrefix(String)
        /// The digits after `&H` are not 6 (`&HBBGGRR`) or 8 (`&HAABBGGRR`).
        case wrongLength(Int)
        /// The digits after `&H` contain a character that is not a hex digit.
        case nonHex(String)
        public var description: String {
            switch self {
            case .empty: return "empty"
            case .missingPrefix(let s): return "no &H prefix in \"\(s)\""
            case .wrongLength(let n): return "\(n) hex digits (6 or 8 expected)"
            case .nonHex(let s): return "not hex: \"\(s)\""
            }
        }
    }
}

/// The module's ONE colour type (1ns-214): RGBA, each channel a Double in
/// 0...1, alpha as OPACITY (1 = opaque), matching mpv's `r/g/b/a` syntax.
/// Added here once; every later card that needs a colour uses this type
/// instead of adding a second. The ASS encoding (Style.primaryColourARGB,
/// AARRGGBB with alpha 0 = opaque) is the same colour in another encoding;
/// both conversions live on this type.
public struct SubtitleColour: Equatable, Sendable {
    public let r: Double
    public let g: Double
    public let b: Double
    public let a: Double

    public init(r: Double, g: Double, b: Double, a: Double) {
        self.r = r; self.g = g; self.b = b; self.a = a
    }

    /// The same colour decoded from ASS AARRGGBB (alpha 0 = opaque).
    public init(argb: UInt32) {
        let aa = Double((argb >> 24) & 0xff)
        self.r = Double((argb >> 16) & 0xff) / 255
        self.g = Double((argb >> 8) & 0xff) / 255
        self.b = Double(argb & 0xff) / 255
        self.a = 1 - aa / 255
    }

    /// The same colour in ASS AARRGGBB (alpha 0 = opaque). Each channel is
    /// clamped to 0...1 and rounded to the nearest 8-bit step.
    public var argb: UInt32 {
        func byte(_ v: Double) -> UInt32 { UInt32((min(max(v, 0), 1) * 255).rounded()) }
        let aa: UInt32 = byte(1 - a)
        return (aa << 24) | (byte(r) << 16) | (byte(g) << 8) | byte(b)
    }

    /// Parse mpv's `r/g/b/a` syntax (four decimals in 0...1) with typed
    /// refusals. Whitespace around components is allowed; nothing else is.
    public static func parseMpv(_ value: String) -> Result<SubtitleColour, MpvColourRefusal> {
        guard !value.trimmingCharacters(in: .whitespaces).isEmpty else { return .failure(.empty) }
        let parts = value.split(separator: "/", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return .failure(.wrongComponentCount(parts.count)) }
        var channels: [Double] = []
        for (i, part) in parts.enumerated() {
            let text = part.trimmingCharacters(in: .whitespaces)
            guard let v = Double(text) else { return .failure(.nonNumeric(i + 1)) }
            guard v.isFinite else { return .failure(.nonFinite(i + 1)) }
            guard v >= 0, v <= 1 else { return .failure(.outOfRange(i + 1)) }
            channels.append(v)
        }
        return .success(SubtitleColour(r: channels[0], g: channels[1], b: channels[2], a: channels[3]))
    }
}

extension ASSParser {
    /// CONF-global-sub-font (1ns-213): the outcome of resolving the configured
    /// family against the families the renderer has. Pure name resolution: no
    /// font file, no font bytes, no download.
    public struct FontFamilyResolution: Equatable, Sendable {
        public enum Reason: String, Equatable, Sendable {
            /// The configured family matched an available family (case-insensitive).
            case matched
            /// No available family matched; the default family is used.
            case fallbackAbsent
            /// The configuration was empty; the default family is used.
            case fallbackEmptyConfig
        }
        /// The family that will be used (the matched available family's own
        /// casing on a match, otherwise the default).
        public let family: String
        public let reason: Reason
        public init(family: String, reason: Reason) {
            self.family = family
            self.reason = reason
        }
    }

    /// Resolve the configured family (the LEDGER row's value) against an
    /// injected list of available families. An exact case-insensitive match
    /// wins, returning the available entry's own casing; otherwise the default
    /// family is used, with the reason recorded (fallbackAbsent, or
    /// fallbackEmptyConfig when the configured value is empty).
    public static func resolveFontFamily(configured: String, available: [String], default defaultFamily: String) -> FontFamilyResolution {
        let wanted = configured.trimmingCharacters(in: .whitespaces)
        guard !wanted.isEmpty else { return FontFamilyResolution(family: defaultFamily, reason: .fallbackEmptyConfig) }
        if let hit = available.first(where: { $0.lowercased() == wanted.lowercased() }) {
            return FontFamilyResolution(family: hit, reason: .matched)
        }
        return FontFamilyResolution(family: defaultFamily, reason: .fallbackAbsent)
    }

    public struct Document: Equatable, Sendable {
        public let styles: [Style]
        public let cues: [SubtitleCue]
        public let playResX: Int?
        public let playResY: Int?
        /// Every cue that carried override blocks; unsupported, reported.
        public let unsupportedOverrides: [OverrideReport]
        /// Style rows that failed parsing (cosmetic, but on record).
        public let skippedStyles: [SkippedStyle]
    }

    public static func parse(_ content: String) throws -> Document {
        var text = content
        if text.hasPrefix("\u{FEFF}") { text.removeFirst() }
        let normalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let lines = normalized.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)

        var section = ""
        var sawEvents = false
        var styleFields: [String] = []
        var eventFields: [String] = []
        var haveEventFormat = false
        var styles: [Style] = []
        var cues: [SubtitleCue] = []
        var overrideReports: [OverrideReport] = []
        var skippedStyles: [SkippedStyle] = []
        var playResX: Int? = nil
        var playResY: Int? = nil

        for (idx, raw) in lines.enumerated() {
            let lineNo = idx + 1
            let line = raw.trimmingCharacters(in: .whitespaces)
            if line.isEmpty || line.hasPrefix(";") { continue }
            if line.hasPrefix("[") && line.hasSuffix("]") {
                section = String(line.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces).lowercased()
                if section == "events" { sawEvents = true }
                continue
            }
            let lowered = line.lowercased()
            switch section {
            case "script info":
                if let v = infoValue(line, key: "PlayResX") {
                    if let n = parsePlayRes(v) { playResX = n } else { skippedStyles.append(SkippedStyle(line: lineNo, reason: "bad PlayResX")) }
                }
                if let v = infoValue(line, key: "PlayResY") {
                    if let n = parsePlayRes(v) { playResY = n } else { skippedStyles.append(SkippedStyle(line: lineNo, reason: "bad PlayResY")) }
                }
            case "v4+ styles", "v4 styles":
                if lowered.hasPrefix("format:") {
                    styleFields = splitFields(String(line.dropFirst(7)))
                } else if lowered.hasPrefix("style:") {
                    switch parseStyle(String(line.dropFirst(6)), fields: styleFields) {
                    case .ok(let s): styles.append(s)
                    case .skipped(let reason): skippedStyles.append(SkippedStyle(line: lineNo, reason: reason))
                    }
                }
            case "events":
                if lowered.hasPrefix("format:") {
                    eventFields = splitFields(String(line.dropFirst(7)))
                    guard eventFields.contains("start"), eventFields.contains("end"), eventFields.contains("text") else {
                        throw ParseError.missingEventsFormat(line: lineNo)
                    }
                    haveEventFormat = true
                } else if lowered.hasPrefix("dialogue:") {
                    guard haveEventFormat else { throw ParseError.dialogueBeforeFormat(line: lineNo) }
                    // A Dialogue row is split with maxSplits = fields - 1, so only a LAST Text field can hold commas; with Text elsewhere the text is cut at the first comma.
                    // Text must also appear exactly once (1ns-97 f): "Format: Start, End, Text, Text" ends in Text but the first Text slice still gets cut at a comma.
                    guard eventFields.last == "text", eventFields.filter({ $0 == "text" }).count == 1 else { throw ParseError.missingEventsFormat(line: lineNo) }
                    let (cue, report) = try parseDialogue(String(line.dropFirst(9)), fields: eventFields, line: lineNo, index: cues.count + 1)
                    cues.append(cue)
                    if let report { overrideReports.append(report) }
                } else if lowered.hasPrefix("comment:") {
                    continue
                }
            default:
                continue
            }
        }
        guard sawEvents else { throw ParseError.missingEventsSection }
        return Document(styles: styles, cues: cues, playResX: playResX, playResY: playResY,
                        unsupportedOverrides: overrideReports, skippedStyles: skippedStyles)
    }

    static func infoValue(_ line: String, key: String) -> String? {
        guard line.lowercased().hasPrefix(key.lowercased() + ":") else { return nil }
        return String(line.dropFirst(key.count + 1)).trimmingCharacters(in: .whitespaces)
    }

    static func splitFields(_ s: String) -> [String] {
        s.split(separator: ",", omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
    }

    enum StyleResult {
        case ok(Style)
        case skipped(reason: String)
    }

    /// 1ns-215 (CONF-global-sub-border-color): the resolved border colour and
    /// where it came from.
    public struct BorderColourResolution: Equatable, Sendable {
        public enum Source: String, Equatable, Sendable {
            /// The style itself carries a border colour (ASS OutlineColour).
            case styleProvided
            /// The style carries none; the configured row default is used.
            case configuredDefault
        }
        public let colour: SubtitleColour
        public let source: Source
        public init(colour: SubtitleColour, source: Source) {
            self.colour = colour
            self.source = source
        }
    }

    /// Resolve the border colour for a style: the style's own border colour
    /// wins; otherwise the configured mpv `r/g/b/a` value (the row's
    /// sub-border-color) is parsed by 214's rule and used as the default.
    /// Refusals are the parser's own (MpvColourRefusal), passed through.
    public static func resolveBorderColour(style: Style, configured: String) -> Result<BorderColourResolution, MpvColourRefusal> {
        if let c = style.borderColour {
            return .success(BorderColourResolution(colour: c, source: .styleProvided))
        }
        return SubtitleColour.parseMpv(configured).map { BorderColourResolution(colour: $0, source: .configuredDefault) }
    }

    static func parseStyle(_ body: String, fields: [String]) -> StyleResult {
        guard !fields.isEmpty else { return .skipped(reason: "no style Format") }
        let values = body.split(separator: ",", maxSplits: fields.count - 1, omittingEmptySubsequences: false)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        guard values.count == fields.count else { return .skipped(reason: "field count") }
        guard let ni = fields.firstIndex(of: "name"),
              let fi = fields.firstIndex(of: "fontname"),
              let si = fields.firstIndex(of: "fontsize"),
              let ci = fields.firstIndex(of: "primarycolour") else { return .skipped(reason: "missing required field") }
        guard let size = parseFontSize(values[si]) else { return .skipped(reason: "bad fontsize") }
        guard let argb = parseColour(values[ci]) else { return .skipped(reason: "bad colour") }
        // Border colour (1ns-215): the style's OutlineColour field, decoded via
        // 214's ASS conversion. A missing or unparsable field leaves it nil
        // (the resolution then falls back to the configured default); it never
        // skips the style. 1ns-414: an empty field and a malformed one are now
        // different answers - the malformed one is recorded on the style, so a
        // reader can tell the default applied because the field was absent from
        // the default applying because the field was garbage.
        var border: SubtitleColour? = nil
        var borderRefusal: ASSColourRefusal? = nil
        if let bi = fields.firstIndex(of: "outlinecolour") {
            switch parseColourOutcome(values[bi]) {
            case .success(let bargb):
                border = SubtitleColour(argb: bargb)
            case .failure(.empty):
                break   // the style carries no border colour: the configured default applies
            case .failure(let why):
                borderRefusal = why   // present and malformed: recorded, never silently dropped
            }
        }
        return .ok(Style(name: values[ni], fontName: values[fi], fontSize: size, primaryColourARGB: argb, borderColour: border, borderColourRefusal: borderRefusal))
    }

    private static func isDigits(_ s: Substring) -> Bool {
        !s.isEmpty && s.unicodeScalars.allSatisfy { $0.value >= 0x30 && $0.value <= 0x39 }
    }

    /// Fontsize: ASCII digits with an optional ".digits" part, finite and greater than 0.
    /// No sign, exponent, hex float, "nan", "inf", ".5" or "48." (Swift's Double(String) takes all of those).
    static func parseFontSize(_ s: String) -> Double? {
        let parts = s.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        guard let whole = parts.first, isDigits(whole), parts.count == 1 || isDigits(parts[1]) else { return nil }
        guard let v = Double(s), v.isFinite, v > 0 else { return nil }
        return v
    }

    /// PlayResX / PlayResY: a positive integer, or a decimal whose fraction is all zeros ("1920.0").
    /// Anything else ("1920.5", "abc", "-5", "0", "", "1920.", overflow) is refused and recorded by the caller.
    static func parsePlayRes(_ s: String) -> Int? {
        let parts = s.split(separator: ".", maxSplits: 1, omittingEmptySubsequences: false)
        guard let whole = parts.first, isDigits(whole) else { return nil }
        if parts.count == 2 { guard isDigits(parts[1]), parts[1].unicodeScalars.allSatisfy({ $0.value == 0x30 }) else { return nil } }
        guard let n = Int(whole), n > 0 else { return nil }
        return n
    }

    /// "&HAABBGGRR" (8 hex digits) or "&HBBGGRR" (6) -> AARRGGBB.
    static func parseColour(_ s: String) -> UInt32? {
        if case .success(let v) = parseColourOutcome(s) { return v }
        return nil
    }

    /// The same conversion, naming why a field was refused instead of answering
    /// nil for every cause (1ns-414). `parseColour` is this function's value case
    /// and answers exactly as it always did.
    public static func parseColourOutcome(_ s: String) -> Result<UInt32, ASSColourRefusal> {
        let t0 = s.trimmingCharacters(in: .whitespaces)
        guard !t0.isEmpty else { return .failure(.empty) }
        guard t0.lowercased().hasPrefix("&h") else { return .failure(.missingPrefix(t0)) }
        let t = String(t0.dropFirst(2))
        // Exactly 6 (&HBBGGRR) or 8 (&HAABBGGRR) hex digits; any other length
        // refuses instead of misdecoding positionally.
        guard t.count == 6 || t.count == 8 else { return .failure(.wrongLength(t.count)) }
        guard t.allSatisfy({ $0.isHexDigit }), let v = UInt32(t, radix: 16) else { return .failure(.nonHex(t)) }
        let aa: UInt32 = t.count <= 6 ? 0 : (v >> 24) & 0xff
        let bb = (v >> 16) & 0xff
        let gg = (v >> 8) & 0xff
        let rr = v & 0xff
        return .success((aa << 24) | (rr << 16) | (gg << 8) | bb)
    }

    static func parseDialogue(_ body: String, fields: [String], line: Int, index: Int) throws -> (SubtitleCue, OverrideReport?) {
        let parts = body.split(separator: ",", maxSplits: fields.count - 1, omittingEmptySubsequences: false).map(String.init)
        guard parts.count == fields.count else { throw ParseError.badDialogueFieldCount(line: line) }
        func field(_ name: String) -> String { parts[fields.firstIndex(of: name)!] }
        guard let start = parseTimestamp(field("start").trimmingCharacters(in: .whitespaces)) else { throw ParseError.badTimestamp(line: line) }
        guard let end = parseTimestamp(field("end").trimmingCharacters(in: .whitespaces)) else { throw ParseError.badTimestamp(line: line) }
        guard end > start else { throw ParseError.endNotAfterStart(line: line) }
        let rawText = field("text")
        let (cleaned, tags) = cleanText(rawText)
        if cleaned.isEmpty {
            // Distinguish an empty text field from a pure override-only event:
            // the override-only case keeps its tags in the refusal's line
            // context instead of vanishing into a generic missingText.
            if rawText.contains("{") { throw ParseError.overrideOnlyText(line: line) }
            throw ParseError.missingText(line: line)
        }
        // Per-cue style association is preserved, never discarded: it is the
        // link a future renderer needs between cue text and the style table.
        let styleName = fields.contains("style") ? field("style").trimmingCharacters(in: .whitespaces) : nil
        let cue = SubtitleCue(index: index, startSeconds: start, endSeconds: end,
                              lines: cleaned.split(separator: "\n", omittingEmptySubsequences: false).map(String.init),
                              styleName: styleName?.isEmpty == true ? nil : styleName)
        return (cue, tags.isEmpty ? nil : OverrideReport(cueIndex: index, tags: tags))
    }

    /// "H:MM:SS.cc" - hours any non-negative integer, mm/ss two digits < 60,
    /// centiseconds exactly two digits.
    static func parseTimestamp(_ s: String) -> Double? {
        let hms = s.split(separator: ":", omittingEmptySubsequences: false)
        guard hms.count == 3 else { return nil }
        guard !hms[0].isEmpty, hms[0].allSatisfy({ $0 >= "0" && $0 <= "9" }), let hh = Int(hms[0]) else { return nil }
        guard hms[1].count == 2, hms[1].allSatisfy({ $0 >= "0" && $0 <= "9" }), let mm = Int(hms[1]), mm >= 0, mm < 60 else { return nil }
        let sc = hms[2].split(separator: ".", omittingEmptySubsequences: false)
        guard sc.count == 2 else { return nil }
        guard sc[0].count == 2, sc[0].allSatisfy({ $0 >= "0" && $0 <= "9" }), let ss = Int(sc[0]), ss >= 0, ss < 60 else { return nil }
        guard sc[1].count == 2, sc[1].allSatisfy({ $0 >= "0" && $0 <= "9" }), let cs = Int(sc[1]) else { return nil }
        return Double(hh) * 3600 + Double(mm) * 60 + Double(ss) + Double(cs) / 100
    }

    /// Removes "{...}" override blocks (non-nested, unterminated block drops to
    /// end of text), converts "\N"/"\n" to line breaks and "\h" to NBSP.
    /// Returns the cleaned text plus the sorted unique override tag names found
    /// inside the blocks (reported UNSUPPORTED by the caller; a block with no
    /// backslash tag contributes "block").
    static func cleanText(_ s: String) -> (String, [String]) {
        var out = ""
        var tags = Set<String>()
        var depth = 0
        var blockStart = String.Index?.none
        var i = s.startIndex
        while i < s.endIndex {
            let c = s[i]
            if c == "{" { if depth == 0 { blockStart = i }; depth += 1; i = s.index(after: i); continue }
            if c == "}", depth > 0 {
                depth -= 1
                if depth == 0, let b = blockStart {
                    let content = s[s.index(after: b)..<i]
                    let found = extractTags(String(content))
                    tags.formUnion(found.isEmpty ? ["block"] : found)
                    blockStart = nil
                }
                i = s.index(after: i); continue
            }
            // A "}" at depth 0 has no matching block: it is ordinary text and
            // is preserved, not silently dropped.
            if depth == 0 {
                if c == "\\" {
                    let n = s.index(after: i)
                    if n < s.endIndex {
                        let d = s[n]
                        if d == "N" || d == "n" { out.append("\n"); i = s.index(after: n); continue }
                        if d == "h" { out.append("\u{00A0}"); i = s.index(after: n); continue }
                    }
                }
                out.append(c)
            }
            i = s.index(after: i)
        }
        if depth > 0, let b = blockStart {
            // Unterminated block: content to end of text is still reported.
            let content = s[s.index(after: b)..<s.endIndex]
            let found = extractTags(String(content))
            tags.formUnion(found.isEmpty ? ["block"] : found)
        }
        // Trim only space and tab: .whitespaces also holds U+00A0, which "\\h" produces, so a leading or trailing "\\h" was lost.
        return (out.trimmingCharacters(in: CharacterSet(charactersIn: " \t")), tags.sorted())
    }

    /// Backslash tag names inside one override block, e.g. "\\pos(1,2)\\fad(0,0)"
    /// -> ["\\fad", "\\pos"]. Stops each tag at the first non-letter character.
    static func extractTags(_ block: String) -> [String] {
        var found = Set<String>()
        var i = block.startIndex
        while i < block.endIndex {
            if block[i] == "\\" {
                var j = block.index(after: i)
                var name = "\\"
                while j < block.endIndex, block[j].isLetter {
                    name.append(block[j])
                    j = block.index(after: j)
                }
                if name.count > 1 { found.insert(name) }
                i = j
            } else {
                i = block.index(after: i)
            }
        }
        return found.sorted()
    }
}
