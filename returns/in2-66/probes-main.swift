import Foundation
import GorAVSubtitles

func fmt(_ c: SubtitleCue) -> String { "[\(c.startSeconds)-\(c.endSeconds) \(c.lines.map { $0.unicodeScalars.map { $0.value < 32 || $0.value > 126 ? "\\u{\(String($0.value, radix: 16))}" : String($0) }.joined() }) style=\(c.styleName ?? "nil")]" }
func srt(_ s: String) -> String {
    do { let c = try SRTParser.parse(s); return "\(c.count) cue(s) " + c.prefix(4).map(fmt).joined(separator: " ") }
    catch { return "ERR \(error)" }
}
func ass(_ s: String) -> String {
    do { let d = try ASSParser.parse(s); return "\(d.cues.count) cue(s) " + d.cues.prefix(4).map(fmt).joined(separator: " ") + (d.unsupportedOverrides.isEmpty ? "" : " overrides=\(d.unsupportedOverrides.map { $0.tags })") + (d.skippedStyles.isEmpty ? "" : " skipped=\(d.skippedStyles.map { $0.reason })") + " styles=\(d.styles.map { "\($0.name):\($0.fontSize)" }) playRes=\(String(describing: d.playResX))x\(String(describing: d.playResY))" }
    catch { return "ERR \(error)" }
}
func row(_ id: String, _ what: String, _ out: String) { print("\(id) | \(what) | \(out)") }
func timed(_ f: () -> String) -> String { let t = Date(); let r = f(); return r + String(format: " (%.2fs)", Date().timeIntervalSince(t)) }

let T1 = "00:00:01,000 --> 00:00:02,000"
// ---------- SRT ----------
row("S01", "BOM at start", srt("\u{FEFF}1\n\(T1)\nHi\n"))
row("S02", "BOM only", srt("\u{FEFF}"))
row("S03", "CRLF mixed with CR and LF between blocks", srt("1\r\n\(T1)\r\nA\r\n\r\n2\r\(T1)\rB\r\r3\n\(T1)\nC\n"))
row("S04", "index line ' 1' (leading space)", srt(" 1\n\(T1)\nHi\n"))
row("S05", "index line '1 ' (trailing space)", srt("1 \n\(T1)\nHi\n"))
row("S06", "index '001'", srt("001\n\(T1)\nHi\n"))
row("S07", "index '+1'", srt("+1\n\(T1)\nHi\n"))
row("S08", "index 20 digits", srt("99999999999999999999\n\(T1)\nHi\n"))
row("S09", "zero-length cue", srt("1\n00:00:01,000 --> 00:00:01,000\nHi\n"))
row("S10", "overlapping cues", srt("1\n00:00:01,000 --> 00:00:05,000\nA\n\n2\n00:00:02,000 --> 00:00:03,000\nB\n"))
row("S11", "dot instead of comma", srt("1\n00:00:01.000 --> 00:00:02.000\nHi\n"))
row("S12", "hours 100", srt("1\n100:00:01,000 --> 100:00:02,000\nHi\n"))
row("S13", "hours 20 digits", srt("1\n99999999999999999999:00:01,000 --> 99999999999999999999:00:02,000\nHi\n"))
row("S14", "hours 9223372036854775807", srt("1\n9223372036854775807:00:01,000 --> 9223372036854775807:00:02,000\nHi\n"))
row("S15", "milliseconds 2 digits", srt("1\n00:00:01,50 --> 00:00:02,00\nHi\n"))
row("S16", "milliseconds 4 digits", srt("1\n00:00:01,5000 --> 00:00:02,0000\nHi\n"))
row("S17", "negative start", srt("1\n-00:00:01,000 --> 00:00:02,000\nHi\n"))
row("S18", "empty text cue then next cue", srt("1\n\(T1)\n\n2\n00:00:03,000 --> 00:00:04,000\nB\n"))
row("S19", "empty text cue at EOF", srt("1\n\(T1)\n"))
row("S20", "missing blank line between blocks (merge)", srt("1\n\(T1)\nA\n2\n00:00:03,000 --> 00:00:04,000\nB\n"))
row("S21", "U+2028 inside text line", srt("1\n\(T1)\nA\u{2028}B\n"))
row("S22", "line holding only U+2028 inside text", srt("1\n\(T1)\nA\n\u{2028}\nB\n"))
row("S23", "line holding only U+00A0 inside text", srt("1\n\(T1)\nA\n\u{00A0}\nB\n"))
row("S24", "line holding only ideographic space U+3000 inside text", srt("1\n\(T1)\nA\n\u{3000}\nB\n"))
row("S25", "text line that contains ' --> '", srt("1\n\(T1)\nA --> B\n"))
row("S26", "text line that is only digits", srt("1\n\(T1)\n42\n"))
row("S27", "timing line with trailing space", srt("1\n\(T1) \nHi\n"))
row("S28", "timing line with trailing tab", srt("1\n\(T1)\t\nHi\n"))
row("S29", "timing with coordinate tail", srt("1\n00:00:01,000 --> 00:00:02,000 X1:1 X2:2 Y1:3 Y2:4\nHi\n"))
row("S30", "non-monotonic indexes", srt("5\n\(T1)\nA\n\n2\n00:00:03,000 --> 00:00:04,000\nB\n"))
row("S31", "U+FEFF in the middle of text", srt("1\n\(T1)\nA\u{FEFF}B\n"))
row("S32", "cue text with trailing spaces", srt("1\n\(T1)\nHi   \n"))
row("S33", "start later than previous end, reversed order of cues", srt("1\n00:00:09,000 --> 00:00:10,000\nA\n\n2\n00:00:01,000 --> 00:00:02,000\nB\n"))
row("S34", "digit + combining mark in index '1\u{301}'", srt("1\u{301}\n\(T1)\nHi\n"))
row("S35", "minutes 60", srt("1\n00:60:01,000 --> 00:61:02,000\nHi\n"))
row("S36", "double space around -->", srt("1\n00:00:01,000  -->  00:00:02,000\nHi\n"))
row("S37", "1 MB single text line", timed { srt("1\n\(T1)\n" + String(repeating: "x", count: 1_000_000) + "\n") .prefix(40) + "" })
row("S38", "1 MB of blank lines then a cue", timed { String(srt(String(repeating: "\n", count: 1_000_000) + "1\n\(T1)\nHi\n").prefix(60)) })
row("S39", "100000 cues", timed { var s = ""; for i in 1...100_000 { s += "\(i)\n00:00:01,000 --> 00:00:02,000\nline\n\n" }; return String(srt(s).prefix(30)) })
row("S40", "1 MB of whitespace-only line inside a cue", timed { String(srt("1\n\(T1)\nA\n" + String(repeating: " ", count: 1_000_000) + "\nB\n").prefix(80)) })
// ---------- ASS ----------
let ST = "[Script Info]\nPlayResX: 1920\nPlayResY: 1080\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Arial,48,&H00FFFFFF\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
func dl(_ text: String, start: String = "0:00:01.00", end: String = "0:00:02.00") -> String { "Dialogue: 0,\(start),\(end),Default,,0,0,0,,\(text)\n" }
row("A01", "BOM at start", ass("\u{FEFF}" + ST + dl("Hi")))
row("A02", "CR, CRLF and LF mixed", ass(ST.replacingOccurrences(of: "\n", with: "\r\n") + dl("A").replacingOccurrences(of: "\n", with: "\r") + dl("B", start: "0:00:03.00", end: "0:00:04.00")))
row("A03", "Style row with fewer fields than Format", ass(ST.replacingOccurrences(of: "Style: Default,Arial,48,&H00FFFFFF", with: "Style: Default,Arial") + dl("Hi")))
row("A04", "Style fontsize 'nan'", ass(ST.replacingOccurrences(of: "48", with: "nan") + dl("Hi")))
row("A05", "Style fontsize 'inf'", ass(ST.replacingOccurrences(of: "48", with: "inf") + dl("Hi")))
row("A06", "Style fontsize '-5'", ass(ST.replacingOccurrences(of: "48", with: "-5") + dl("Hi")))
row("A07", "Style fontsize '0x10'", ass(ST.replacingOccurrences(of: "48", with: "0x10") + dl("Hi")))
row("A08", "Dialogue with fewer commas than Format", ass(ST + "Dialogue: 0,0:00:01.00,0:00:02.00,Default,Hi\n"))
row("A09", "Dialogue with Text containing commas", ass(ST + dl("a,b,c")))
row("A10", "Format with Text not last (Text before Style)", ass(ST.replacingOccurrences(of: "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text", with: "Format: Layer, Start, End, Text, Style") + "Dialogue: 0,0:00:01.00,0:00:02.00,Hello, world,Default\n"))
row("A11", "Text '\\N' only", ass(ST + dl("\\N")))
row("A12", "Text leading and trailing '\\N'", ass(ST + dl("\\NHi\\N")))
row("A13", "Text '\\h' only", ass(ST + dl("\\h")))
row("A14", "Text '\\h\\hHi' (indent)", ass(ST + dl("\\h\\hHi")))
row("A15", "Text 'Hi\\h' (trailing NBSP)", ass(ST + dl("Hi\\h")))
row("A16", "Text '{\\an8}\\h' (override then NBSP)", ass(ST + dl("{\\an8}\\h")))
row("A17", "Text 'A\\hB' (inner NBSP)", ass(ST + dl("A\\hB")))
row("A18", "unterminated '{'", ass(ST + dl("Hi {\\i1 there")))
row("A19", "stray '}'", ass(ST + dl("Hi } there")))
row("A20", "nested '{a{\\b1}c}d'", ass(ST + dl("{a{\\b1}c}d")))
row("A21", "empty braces '{}Hi'", ass(ST + dl("{}Hi")))
row("A22", "text only in braces '{\\b1}'", ass(ST + dl("{\\b1}")))
row("A23", "U+2028 inside text", ass(ST + dl("A\u{2028}B")))
row("A24", "U+2029 inside text", ass(ST + dl("A\u{2029}B")))
row("A25", "hours 100", ass(ST + dl("Hi", start: "100:00:01.00", end: "100:00:02.00")))
row("A26", "hours 20 digits", ass(ST + dl("Hi", start: "99999999999999999999:00:01.00", end: "99999999999999999999:00:02.00")))
row("A27", "hours Int.max", ass(ST + dl("Hi", start: "9223372036854775807:00:01.00", end: "9223372036854775807:00:02.00")))
row("A28", "3-digit fraction '0:00:01.500'", ass(ST + dl("Hi", start: "0:00:01.500", end: "0:00:02.500")))
row("A29", "zero-length cue", ass(ST + dl("Hi", start: "0:00:01.00", end: "0:00:01.00")))
row("A30", "Dialogue before Format", ass("[Events]\nDialogue: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,,Hi\n"))
row("A31", "no [Events]", ass("[Script Info]\nPlayResX: 1\n"))
row("A32", "Format without Text", ass("[Events]\nFormat: Start, End, Style\n"))
row("A33", "PlayResX '1920.0'", ass("[Script Info]\nPlayResX: 1920.0\nPlayResY: 1080\n\n[Events]\nFormat: Start, End, Text\nDialogue: 0:00:01.00,0:00:02.00,Hi\n"))
row("A34", "Style colour 6 digits / odd length", ass(ST.replacingOccurrences(of: "&H00FFFFFF", with: "&HFFFFF") + dl("Hi")))
row("A35", "'FORMAT:' and 'DIALOGUE:' upper case", ass(ST.replacingOccurrences(of: "Format: Layer", with: "FORMAT: Layer") + "DIALOGUE: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,,Hi\n"))
row("A36", "'Dialogue:' with no space after colon", ass(ST + "Dialogue:0,0:00:01.00,0:00:02.00,Default,,0,0,0,,Hi\n"))
row("A37", "Comment row skipped", ass(ST + "Comment: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,,note\n" + dl("Hi")))
row("A38", "Dialogue row in [Fonts] section is ignored", ass(ST + "[Fonts]\n" + dl("Hi")))
row("A39", "Text with literal backslash-n lower case '\\n'", ass(ST + dl("A\\nB")))
row("A40", "Text with '\\\\N' (escaped backslash then N)", ass(ST + dl("A\\\\NB")))
row("A41", "Text ends with a lone backslash", ass(ST + dl("Hi\\")))
row("A42", "Style name and cue style with spaces", ass(ST + "Dialogue: 0,0:00:01.00,0:00:02.00, Default ,,0,0,0,,Hi\n"))
row("A43", "overlapping and out-of-order cues", ass(ST + dl("B", start: "0:00:05.00", end: "0:00:06.00") + dl("A", start: "0:00:01.00", end: "0:00:02.00")))
row("A44", "1 MB text line", timed { String(ass(ST + dl(String(repeating: "x", count: 1_000_000))).prefix(40)) })
row("A45", "1 MB of '{' (unterminated, deep)", timed { String(ass(ST + dl(String(repeating: "{", count: 1_000_000))).prefix(60)) })
row("A46", "500000 '{\\b1}' blocks", timed { String(ass(ST + dl(String(repeating: "{\\b1}", count: 500_000) + "Hi")).prefix(60)) })
row("A47", "1 MB of '\\N'", timed { String(ass(ST + dl(String(repeating: "\\N", count: 500_000) + "x")).prefix(60)) })
row("A48", "100000 Dialogue rows", timed { var s = ST; for _ in 0..<100_000 { s += dl("x") }; return String(ass(s).prefix(30)) })
row("A49", "section header '[Events]' repeated, Format in the first only", ass(ST + dl("A") + "[Events]\n" + dl("B", start: "0:00:03.00", end: "0:00:04.00")))
row("A50", "Format line with trailing comma", ass(ST.replacingOccurrences(of: "Effect, Text", with: "Effect, Text,") + dl("Hi")))
// ---------- Packet decoder (in2-65) ----------
func ev(_ e: [CueOutputEvent]) -> String {
    if e.isEmpty { return "[] (no event)" }
    return e.map { if case .appeared(_, let id, let c) = $0 { return "appeared id=(\(id.trackContentID),\(id.cueIndex)) \(fmt(c))" } else { return "disappeared" } }.joined(separator: " ; ")
}
let hdrStd = "[Script Info]\nScriptType: v4.00+\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Arial,48,&H00FFFFFF\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
func dec(_ codec: EmbeddedCueDecoder.Codec, _ header: String?, _ payload: String, pts: Double = 5, dur: Double = 2) -> String {
    ev(EmbeddedCueDecoder(codec: codec, header: header.map { Data($0.utf8) }, trackContentID: 7).cues(payload: Data(payload.utf8), pts: pts, duration: dur))
}
let P = "0,0,Default,,0,0,0,,"
row("D01", "ass: pts 1e308 + duration 1e308 (sum overflows)", dec(.ass, hdrStd, P + "Hi", pts: 1e308, dur: 1e308))
row("D02", "ass: negative pts", dec(.ass, hdrStd, P + "Hi", pts: -3, dur: 2))
row("D03", "ass: pts NaN / duration inf / duration 0 / duration negative", [dec(.ass, hdrStd, P + "Hi", pts: .nan), dec(.ass, hdrStd, P + "Hi", dur: .infinity), dec(.ass, hdrStd, P + "Hi", dur: 0), dec(.ass, hdrStd, P + "Hi", dur: -1)].joined(separator: " || "))
row("D04", "ass: two packets, identities", dec(.ass, hdrStd, P + "First", pts: 1, dur: 5) + " || " + dec(.ass, hdrStd, P + "Second", pts: 2, dur: 5))
row("D05", "srt: two packets, identities", dec(.srt, nil, "First", pts: 1, dur: 5) + " || " + dec(.srt, nil, "Second", pts: 2, dur: 5))
row("D06", "webvtt: two packets, identities", dec(.webvtt, "WEBVTT\n", "First", pts: 1, dur: 5) + " || " + dec(.webvtt, "WEBVTT\n", "Second", pts: 2, dur: 5))
row("D07", "ass: header with BOM then [Events] and custom Format", dec(.ass, "\u{FEFF}[Events]\nFormat: Start, End, Style, Text\n", "0,0,Default,,0,0,0,,Hi"))
row("D08", "ass: header BOM, Format with Actor instead of Name", dec(.ass, "[Events]\nFormat: Layer, Start, End, Style, Actor, MarginL, MarginR, MarginV, Effect, Text\n", "0,0,Default,Bob,0,0,0,,Hi"))
row("D09", "ass: packet text '\\h' only", dec(.ass, hdrStd, P + "\\h"))
row("D10", "ass: packet text with U+2028", dec(.ass, hdrStd, P + "A\u{2028}B"))
row("D11", "ass: packet text with U+0085 (NEL)", dec(.ass, hdrStd, P + "A\u{0085}B"))
row("D12", "ass: payload with CR only between two rows (one event per packet)", dec(.ass, hdrStd, P + "A\r" + P + "B"))
row("D13", "ass: empty text field", dec(.ass, hdrStd, P))
row("D14", "ass: Style field has spaces", dec(.ass, hdrStd, "0,0, Default ,,0,0,0,,Hi"))
row("D15", "srt: packet with blank line inside ('A\\n\\nB')", dec(.srt, nil, "A\n\nB"))
row("D16", "srt: packet with a NBSP-only line inside", dec(.srt, nil, "A\n\u{00A0}\nB"))
row("D17", "srt: packet text contains ' --> '", dec(.srt, nil, "A --> B"))
row("D18", "srt: packet is only a digit string '42'", dec(.srt, nil, "42"))
row("D19", "srt: packet starts with U+FEFF", dec(.srt, nil, "\u{FEFF}Hi"))
row("D20", "webvtt: packet text contains ' --> '", dec(.webvtt, "WEBVTT\n", "A --> B"))
row("D21", "webvtt: packet text starts with 'NOTE'", dec(.webvtt, "WEBVTT\n", "NOTE this is the text"))
row("D22", "webvtt: packet text 'STYLE'/'REGION' lines", dec(.webvtt, "WEBVTT\n", "STYLE\nREGION"))
row("D23", "webvtt: packet with a tag and timestamp '<00:00:01.000>word'", dec(.webvtt, "WEBVTT\n", "a <00:00:01.000>word"))
row("D24", "srt: 1 MB packet", timed { String(dec(.srt, nil, String(repeating: "x", count: 1_000_000)).prefix(40)) })
row("D25", "ass: 1 MB packet text", timed { String(dec(.ass, hdrStd, P + String(repeating: "x", count: 1_000_000)).prefix(40)) })
row("D26", "ass: 1 MB header (many Style rows), packet ok", timed { var h = hdrStd; for _ in 0..<20000 { h += "Comment: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,note\n" }; return String(dec(.ass, h, P + "Hi").prefix(60)) })
row("D27", "ass: header nil", dec(.ass, nil, P + "Hi"))
row("D28", "ass: payload invalid UTF-8", ev(EmbeddedCueDecoder(codec: .ass, header: Data(hdrStd.utf8)).cues(payload: Data([0xff, 0xfe, 0x41]), pts: 1, duration: 1)))
row("D29", "ass: header invalid UTF-8", ev(EmbeddedCueDecoder(codec: .ass, header: Data([0xff, 0xfe, 0x41])).cues(payload: Data((P + "Hi").utf8), pts: 1, duration: 1)))
row("D30", "ass: packet text '{\\an8}Hi' (override, tags reported?)", dec(.ass, hdrStd, P + "{\\an8}Hi"))
// ---------- consumer: same identity for different packets ----------
var cons = SubtitleCueConsumer(session: 1)
func evs(_ e: [CueOutputEvent]) -> [CueOutputEvent] { e }
let a = EmbeddedCueDecoder(codec: .ass, header: Data(hdrStd.utf8), trackContentID: 7).cues(payload: Data((P + "First").utf8), pts: 1, duration: 10)
let b = EmbeddedCueDecoder(codec: .ass, header: Data(hdrStd.utf8), trackContentID: 7).cues(payload: Data((P + "Second").utf8), pts: 3, duration: 10)
func idOf(_ e: [CueOutputEvent]) -> SubtitleController.CueIdentity? { if case .appeared(_, let id, _) = e[0] { return id }; return nil }
let ida = idOf(a)!, idb = idOf(b)!
_ = cons.consume(SubtitleCueBatch(session: 1, generation: 0, sequence: 1, reset: false, events: a))
_ = cons.consume(SubtitleCueBatch(session: 1, generation: 0, sequence: 2, reset: false, events: b))
row("C01", "identities of packets A and B are equal", "\(ida == idb) a=\(ida) b=\(idb)")
row("C02", "after appear A, appear B: consumer shows", cons.primary?.cue.lines.joined(separator: "|") ?? "nil")
_ = cons.consume(SubtitleCueBatch(session: 1, generation: 0, sequence: 3, reset: false, events: [.disappeared(slot: .primary, identity: ida)]))
row("C03", "then disappear(A) (A ends first or arrives late): consumer shows", cons.primary?.cue.lines.joined(separator: "|") ?? "nil (B was cleared)")
