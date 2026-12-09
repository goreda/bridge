import Foundation

/// Pure packet-to-cue decoder for embedded subtitle streams (G-060a).
/// Foundation only; reuses ASSParser, SRTParser and VTTParser; no FFmpeg module.
///
/// Packet shapes assumed (Matroska style, as demuxers hand them over):
/// - srt:    payload = cue text only (no index, no timing line).
/// - webvtt: payload = cue text only (no identifier, no timing line); header ignored.
/// - ass:    payload = "ReadOrder,Layer,Style,Name,MarginL,MarginR,MarginV,Effect,Text"
///           (no timing); header = the stream header (extradata): the full
///           [Script Info]/[V4+ Styles]/[Events] text with the Events Format line.
/// The parsers only take whole-document text, so the decoder wraps each packet
/// in a synthetic one-cue document with fixed timing, lets the real parser
/// decide, then sets the cue times to pts and pts+duration exactly.
/// Any failure (bad UTF-8, parser refusal, bad pts/duration) returns [].
public struct EmbeddedCueDecoder: Sendable {

    public enum Codec: Equatable, Sendable { case srt, ass, webvtt }

    public let codec: Codec
    public let header: Data?
    public let slot: SubtitleController.Slot
    public let trackContentID: UInt64

    public init(codec: Codec, header: Data?,
                slot: SubtitleController.Slot = .primary, trackContentID: UInt64 = 0) {
        self.codec = codec
        self.header = header
        self.slot = slot
        self.trackContentID = trackContentID
    }

    static let matroskaASSFields = ["readorder", "layer", "style", "name", "marginl", "marginr", "marginv", "effect", "text"]
    static let defaultEventsFormat = "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text"
    static let synthStart = "0:00:00.00"
    static let synthEnd = "0:00:01.00"

    public func cues(payload: Data, pts: Double, duration: Double, index: Int = 1) -> [CueOutputEvent] {
        guard pts.isFinite, duration.isFinite, duration > 0, (pts + duration).isFinite else { return [] }
        guard !payload.isEmpty, let text = String(data: payload, encoding: .utf8) else { return [] }
        guard let parsed = parse(text) else { return [] }
        return parsed.map { cue in
            let out = SubtitleCue(index: index, startSeconds: pts, endSeconds: pts + duration,
                                  lines: cue.lines, styleName: cue.styleName)
            return .appeared(slot: slot,
                             identity: SubtitleController.CueIdentity(trackContentID: trackContentID, cueIndex: out.index),
                             cue: out)
        }
    }

    /// Identity counter owned by this decoder instance (a new decoder, for a new
    /// track or session, starts at 0). `decode` gives the next packet that yields
    /// a cue the cueIndex `identityCounter + 1`, so two packets of one decoder never
    /// share a CueIdentity. A packet that yields no cue does not use an index.
    /// The counter is NOT reset by a seek unless the caller calls
    /// `resetIdentityCounter()`: continuing keeps a stale event from before the
    /// seek from matching a cue decoded after it.
    public private(set) var identityCounter: Int = 0

    /// Same decoding as `cues(payload:pts:duration:index:)`, with the index taken
    /// from (and advancing) the instance counter. `cues(payload:pts:duration:)`
    /// without `index` keeps its old behaviour (index 1).
    public mutating func decode(payload: Data, pts: Double, duration: Double) -> [CueOutputEvent] {
        let events = cues(payload: payload, pts: pts, duration: duration, index: identityCounter &+ 1)
        if !events.isEmpty { identityCounter &+= 1 }
        return events
    }

    public mutating func resetIdentityCounter() { identityCounter = 0 }

    private func parse(_ text: String) -> [SubtitleCue]? {
        switch codec {
        case .srt:
            guard let body = compactText(text) else { return nil }
            return try? SRTParser.parse("1\n00:00:00,000 --> 00:00:01,000\n" + body)
        case .webvtt:
            guard let body = compactText(text) else { return nil }
            return try? VTTParser.parseThrowing("WEBVTT\n\n00:00:00.000 --> 00:00:01.000\n" + body)
        case .ass:
            return parseASS(text)
        }
    }

    /// Cue text with CR/LF normalised and blank lines dropped (a blank line
    /// would end the synthetic cue block). nil when nothing is left.
    private func compactText(_ s: String) -> String? {
        let lines = s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
            .split(separator: "\n", omittingEmptySubsequences: true)
            .filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
        return lines.isEmpty ? nil : lines.joined(separator: "\n")
    }

    private func parseASS(_ payload: String) -> [SubtitleCue]? {
        var headerText = Self.headerText(header)
        guard let fields = Self.eventsFormatFields(headerText) ?? {
            if Self.hasEventsSection(headerText) {
                headerText = Self.insertAtEndOfEvents(headerText, "\n\(Self.defaultEventsFormat)\n") ?? headerText + "\n\(Self.defaultEventsFormat)\n"
            } else {
                headerText += "\n[Events]\n\(Self.defaultEventsFormat)\n"
            }
            return Self.eventsFormatFields(headerText)
        }() else { return nil }
        // ASSParser splits a Dialogue row with maxSplits = fields - 1, so only a LAST Text field can hold commas, and it reads only the first Text field, so Text must appear exactly once.
        guard fields.last == "text", fields.filter({ $0 == "text" }).count == 1 else { return nil }
        let line = payload.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        guard !line.contains("\n") else { return nil } // one event per packet
        let parts = line.split(separator: ",", maxSplits: Self.matroskaASSFields.count - 1, omittingEmptySubsequences: false).map(String.init)
        guard parts.count == Self.matroskaASSFields.count else { return nil }
        var byName: [String: String] = [:]
        for (k, v) in zip(Self.matroskaASSFields, parts) { byName[k] = v }
        let values = fields.map { f -> String in
            switch f {
            case "start": return Self.synthStart
            case "end": return Self.synthEnd
            default: return byName[f] ?? ""
            }
        }
        let row = "Dialogue: " + values.joined(separator: ",") + "\n"
        // The row goes at the end of the last [Events] section (ASSParser reads a row in whatever section it sits in).
        let doc = Self.insertAtEndOfEvents(headerText, row) ?? headerText + row
        guard let d = try? ASSParser.parse(doc), d.cues.count == 1 else { return nil }
        return d.cues
    }

    private static func headerText(_ data: Data?) -> String {
        guard let data, !data.isEmpty, let s = String(data: data, encoding: .utf8) else { return "[Events]\n\(defaultEventsFormat)\n" }
        var t = s.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\r", with: "\n")
        // Drop any Dialogue rows in the header: only the packet supplies events. Matched as ASSParser does: trim whitespace first, then compare lower-cased.
        t = t.split(separator: "\n", omittingEmptySubsequences: false)
            .filter { !$0.trimmingCharacters(in: .whitespaces).lowercased().hasPrefix("dialogue:") }.joined(separator: "\n")
        if !t.hasSuffix("\n") { t += "\n" }
        return t
    }

    /// Section name by ASSParser's rule: the (already trimmed) line starts with "[" and ends with "]"; the name between is trimmed and lower-cased.
    private static func sectionName(_ trimmedLine: String) -> String? {
        guard trimmedLine.hasPrefix("["), trimmedLine.hasSuffix("]") else { return nil }
        return String(trimmedLine.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces).lowercased()
    }

    /// Inserts `block` at the end of the last [Events] section: before the next section header, or at the end of the
    /// text when Events is the last section (then the result equals text + block). nil when there is no [Events].
    private static func insertAtEndOfEvents(_ t: String, _ block: String) -> String? {
        var inEvents = false
        var insertAt: String.Index? = nil
        var lineStart = t.startIndex
        while lineStart < t.endIndex {
            let nl = t[lineStart...].firstIndex(of: "\n") ?? t.endIndex
            let l = String(t[lineStart..<nl]).trimmingCharacters(in: .whitespaces)
            if let name = Self.sectionName(l) {
                if inEvents { insertAt = lineStart; inEvents = false }
                if name == "events" { inEvents = true; insertAt = nil }
            }
            lineStart = nl < t.endIndex ? t.index(after: nl) : t.endIndex
        }
        if inEvents { insertAt = t.endIndex }
        guard let at = insertAt else { return nil }
        var out = t
        out.insert(contentsOf: block, at: at)
        return out
    }

    private static func hasEventsSection(_ t: String) -> Bool {
        t.split(separator: "\n").contains { sectionName($0.trimmingCharacters(in: .whitespaces)) == "events" }
    }

    /// Lower-cased field names of the Format line inside [Events], if any.
    private static func eventsFormatFields(_ t: String) -> [String]? {
        var inEvents = false
        var found: [String]? = nil
        for raw in t.split(separator: "\n", omittingEmptySubsequences: false) {
            let l = raw.trimmingCharacters(in: .whitespaces)
            if let name = sectionName(l) { inEvents = name == "events"; continue }
            // ASSParser lets every Format line in [Events] replace the previous one, so the LAST one governs the Dialogue rows.
            if inEvents && l.lowercased().hasPrefix("format:") {
                found = ASSParser.splitFields(String(l.dropFirst(7)))
            }
        }
        return found
    }
}
