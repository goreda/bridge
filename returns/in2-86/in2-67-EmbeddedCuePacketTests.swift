import Foundation
import GorAVSubtitles

final class C: @unchecked Sendable { var pass = 0; var fail = 0 }
let c = C()
func check(_ n: String, _ ok: Bool) { if ok { c.pass += 1; print("PASS \(n)") } else { c.fail += 1; print("FAIL \(n)") } }
func d(_ s: String) -> Data { Data(s.utf8) }
func one(_ e: [CueOutputEvent]) -> SubtitleCue? {
    guard e.count == 1, case .appeared(_, _, let cue) = e[0] else { return nil }
    return cue
}
// INVENTED fixtures (not taken from a real file): shapes follow Matroska subtitle packets.
let assHeader = """
[Script Info]
ScriptType: v4.00+
PlayResX: 1920
PlayResY: 1080

[V4+ Styles]
Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding
Style: Default,Arial,48,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,2,0,2,10,10,10,1

[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text

"""
let assPacket = "0,0,Default,,0,0,0,,Hello, world\\Nsecond line"
let ass = EmbeddedCueDecoder(codec: .ass, header: d(assHeader))
let srt = EmbeddedCueDecoder(codec: .srt, header: nil)
let vtt = EmbeddedCueDecoder(codec: .webvtt, header: d("WEBVTT\n"))

// ASS
if let cue = one(ass.cues(payload: d(assPacket), pts: 12.345, duration: 2.5)) {
    check("ass lines", cue.lines == ["Hello, world", "second line"])
    check("ass style", cue.styleName == "Default")
    check("ass pts passthrough", cue.startSeconds == 12.345)
    check("ass end = pts+duration", cue.endSeconds == 14.845)
} else { check("ass one cue", false) }
check("ass nil header uses standard format", one(ass.cues(payload: d(assPacket), pts: 1, duration: 1)) != nil && one(EmbeddedCueDecoder(codec: .ass, header: nil).cues(payload: d(assPacket), pts: 1, duration: 1))?.lines == ["Hello, world", "second line"])
check("ass header with reordered Format (Text last)", one(EmbeddedCueDecoder(codec: .ass, header: d("[Events]\nFormat: Start, End, Style, Name, Text\n")).cues(payload: d(assPacket), pts: 3, duration: 1))?.lines == ["Hello, world", "second line"])
check("ass override tags stripped", one(ass.cues(payload: d("1,0,Default,,0,0,0,,{\\an8}Top"), pts: 0, duration: 1))?.lines == ["Top"])
check("ass override-only text -> []", ass.cues(payload: d("1,0,Default,,0,0,0,,{\\an8}"), pts: 0, duration: 1).isEmpty)
check("ass truncated line -> []", ass.cues(payload: d("0,0,Default"), pts: 0, duration: 1).isEmpty)
check("ass empty text -> []", ass.cues(payload: d("0,0,Default,,0,0,0,,"), pts: 0, duration: 1).isEmpty)
check("ass dialogue rows in header ignored", one(EmbeddedCueDecoder(codec: .ass, header: d(assHeader + "Dialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,old\n")).cues(payload: d(assPacket), pts: 0, duration: 1)) != nil)
check("ass multi-line payload -> []", ass.cues(payload: d(assPacket + "\n" + assPacket), pts: 0, duration: 1).isEmpty)

// SRT
if let cue = one(srt.cues(payload: d("Merhaba\nd\u{00FC}nya"), pts: 61.001, duration: 3)) {
    check("srt lines", cue.lines == ["Merhaba", "d\u{00FC}nya"])
    check("srt pts passthrough", cue.startSeconds == 61.001)
    check("srt end", cue.endSeconds == 64.001)
    check("srt styleName nil", cue.styleName == nil)
} else { check("srt one cue", false) }
check("srt CRLF payload", one(srt.cues(payload: d("a\r\nb"), pts: 0, duration: 1))?.lines == ["a", "b"])
check("srt inline tag kept verbatim", one(srt.cues(payload: d("<i>x</i>"), pts: 0, duration: 1))?.lines == ["<i>x</i>"])
check("srt blank-line payload compacted", one(srt.cues(payload: d("a\n\nb"), pts: 0, duration: 1))?.lines == ["a", "b"])
check("srt whitespace-only -> []", srt.cues(payload: d("  \n \n"), pts: 0, duration: 1).isEmpty)

// WebVTT
if let cue = one(vtt.cues(payload: d("<b>Hi</b>\nthere"), pts: 5.5, duration: 1.25)) {
    check("vtt lines", cue.lines == ["<b>Hi</b>", "there"])
    check("vtt pts passthrough", cue.startSeconds == 5.5)
    check("vtt end", cue.endSeconds == 6.75)
} else { check("vtt one cue", false) }
check("vtt payload with arrow -> []", vtt.cues(payload: d("a --> b"), pts: 0, duration: 1).isEmpty)
check("vtt header nil ok", one(EmbeddedCueDecoder(codec: .webvtt, header: nil).cues(payload: d("x"), pts: 0, duration: 1)) != nil)

// Malformed, all codecs
let bad: [(String, Data)] = [("empty", Data()), ("invalid utf8", Data([0xFF, 0xFE, 0x41, 0xC3, 0x28])), ("lone continuation", Data([0x80]))]
for (n, p) in bad {
    for (cn, dec) in [("ass", ass), ("srt", srt), ("vtt", vtt)] {
        check("\(cn) \(n) -> []", dec.cues(payload: p, pts: 0, duration: 1).isEmpty)
    }
}
// pts / duration guards
for (cn, dec, p) in [("ass", ass, assPacket), ("srt", srt, "x"), ("vtt", vtt, "x")] {
    check("\(cn) zero duration -> []", dec.cues(payload: d(p), pts: 0, duration: 0).isEmpty)
    check("\(cn) negative duration -> []", dec.cues(payload: d(p), pts: 0, duration: -1).isEmpty)
    check("\(cn) NaN pts -> []", dec.cues(payload: d(p), pts: .nan, duration: 1).isEmpty)
    check("\(cn) infinite duration -> []", dec.cues(payload: d(p), pts: 0, duration: .infinity).isEmpty)
    check("\(cn) sub-centisecond duration kept exact", one(dec.cues(payload: d(p), pts: 1, duration: 0.001))?.endSeconds == 1.001)
    check("\(cn) negative pts passes through", one(dec.cues(payload: d(p), pts: -0.5, duration: 1))?.startSeconds == -0.5)
}
// identity/slot
if case .appeared(let s, let id, _) = srt.cues(payload: d("x"), pts: 0, duration: 1)[0] {
    check("default slot primary, content id 0, cueIndex 1", s == .primary && id == SubtitleController.CueIdentity(trackContentID: 0, cueIndex: 1))
}
if case .appeared(let s, let id, _) = EmbeddedCueDecoder(codec: .srt, header: nil, slot: .secondary, trackContentID: 7).cues(payload: d("x"), pts: 0, duration: 1)[0] {
    check("custom slot/content id carried", s == .secondary && id.trackContentID == 7)
}
// determinism
check("pure: same input same output", ass.cues(payload: d(assPacket), pts: 2, duration: 1) == ass.cues(payload: d(assPacket), pts: 2, duration: 1))
// ---- in2-60: ASS Format line shapes (follow-up to in2-57 judgment call 5). All fixtures INVENTED. ----
func assDec(_ format: String?) -> EmbeddedCueDecoder {
    EmbeddedCueDecoder(codec: .ass, header: format.map { d("[Script Info]\nScriptType: v4.00+\n\n[Events]\n" + $0 + "\n") })
}
let commaText = "0,0,Default,,0,0,0,,Hello, world\\Nsecond line"   // text with a comma and a \N
let plainText = "0,0,Default,,0,0,0,,Hello"                           // text without a comma
// (b) Text last
do {
    let dec = assDec("Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text")
    let cue = one(dec.cues(payload: d(commaText), pts: 4, duration: 2))
    check("in2-60 (b) Text last: cue returned with commas and \\N intact", cue?.lines == ["Hello, world", "second line"])
    check("in2-60 (b) Text last: style, pts and end", cue?.styleName == "Default" && cue?.startSeconds == 4 && cue?.endSeconds == 6)
    let short = assDec("Format: Start, End, Style, Text").cues(payload: d(commaText), pts: 1, duration: 1)
    check("in2-60 (b) Text last, short Format (4 fields): cue returned", one(short)?.lines == ["Hello, world", "second line"])
    check("in2-60 (b) Text last, Text is the only extra field after Start and End", one(assDec("Format: Start, End, Text").cues(payload: d(commaText), pts: 1, duration: 1))?.lines == ["Hello, world", "second line"])
}
// (a) Text not last: refused since in2-61 (was pinned in in2-60 as F1)
do {
    let mid = assDec("Format: Start, End, Text, Style")
    // CHANGED in in2-61: expected values were: a cue with lines ["Hello"] and a garbage styleName (a1), the same cue with style "Default" (a2), a cue with no style (a3).
    check("in2-61 (a1) CHANGED: Text in middle + comma in text returns []", mid.cues(payload: d(commaText), pts: 3, duration: 1).isEmpty)
    check("in2-61 (a1b) CHANGED: Text in middle, comma-free text also returns [] (the rule looks at the Format line, not the text)", mid.cues(payload: d(plainText), pts: 3, duration: 1).isEmpty)
    check("in2-61 (a3) CHANGED: Text first, comma-free text returns []", assDec("Format: Text, Start, End").cues(payload: d(plainText), pts: 3, duration: 1).isEmpty)
    check("in2-60 (a4) Text first + comma in text returns [] (unchanged result, now by the Format rule)", assDec("Format: Text, Start, End").cues(payload: d(commaText), pts: 3, duration: 1).isEmpty)
    check("in2-61 (a5) Text second of three returns []", assDec("Format: Start, End, Text, Style, Name").cues(payload: d(plainText), pts: 3, duration: 1).isEmpty)
    check("in2-61 (a6) Format without a Text field returns []", assDec("Format: Start, End, Style").cues(payload: d(plainText), pts: 3, duration: 1).isEmpty)
    check("in2-61 (a7) Text-last Format with the same other fields still returns the cue", one(assDec("Format: Start, End, Style, Name, Text").cues(payload: d(commaText), pts: 3, duration: 1))?.lines == ["Hello, world", "second line"])
    check("in2-61 (a8) Format keyword case does not matter: \"text\" last returns the cue", one(assDec("Format: START, END, STYLE, TEXT").cues(payload: d(commaText), pts: 3, duration: 1))?.lines == ["Hello, world", "second line"])
    check("in2-61 (a9) refusal gives no partial events", { if case .some = one(mid.cues(payload: d(plainText), pts: 3, duration: 1)) { return false }; return true }())
}
// (c) header without a Format line
do {
    let std = ["Hello, world", "second line"]
    check("in2-60 (c) [Events] section without a Format line: standard Format used", one(EmbeddedCueDecoder(codec: .ass, header: d("[Script Info]\nPlayResX: 640\n\n[Events]\n")).cues(payload: d(commaText), pts: 2, duration: 1))?.lines == std)
    check("in2-60 (c) header with no [Events] section: standard Format used", one(EmbeddedCueDecoder(codec: .ass, header: d("[Script Info]\nPlayResX: 640\n")).cues(payload: d(commaText), pts: 2, duration: 1))?.lines == std)
    check("in2-60 (c) header Format line outside [Events] is not used", one(EmbeddedCueDecoder(codec: .ass, header: d("[V4+ Styles]\nFormat: Start, End, Text, Style\n[Events]\n")).cues(payload: d(commaText), pts: 2, duration: 1))?.lines == std)
    check("in2-60 (c) empty header data: standard Format used", one(EmbeddedCueDecoder(codec: .ass, header: Data()).cues(payload: d(commaText), pts: 2, duration: 1))?.lines == std)
    check("in2-60 (c) header with invalid UTF-8: standard Format used", one(EmbeddedCueDecoder(codec: .ass, header: Data([0xFF, 0xFE, 0x41])).cues(payload: d(commaText), pts: 2, duration: 1))?.lines == std)
}
// (d) duplicate Text fields: refused since in2-62 (were pinned in in2-60 as returning a cut cue, F2)
do {
    let dup = assDec("Format: Start, End, Style, Text, Text")
    // CHANGED in in2-62: d1 expected a cue with lines ["Hello"] and style "Default"; d2 expected a cue with lines ["Hello"].
    check("in2-62 (d1) CHANGED: Text twice, Text last, comma in text returns []", dup.cues(payload: d(commaText), pts: 3, duration: 1).isEmpty)
    check("in2-62 (d2) CHANGED: Text twice, Text last, comma-free text returns []", dup.cues(payload: d(plainText), pts: 3, duration: 1).isEmpty)
    check("in2-62 (d4) Text twice, Text not last returns []", assDec("Format: Start, End, Text, Style, Text, Name").cues(payload: d(commaText), pts: 3, duration: 1).isEmpty)
    check("in2-62 (d4b) Text twice, Text not last, comma-free text returns []", assDec("Format: Text, Start, End, Text, Style").cues(payload: d(plainText), pts: 3, duration: 1).isEmpty)
    check("in2-62 (d5) Text once and last still decodes with commas", one(assDec("Format: Start, End, Style, Text").cues(payload: d(commaText), pts: 3, duration: 1))?.lines == ["Hello, world", "second line"])
    check("in2-62 (d6) TEXT twice (upper case) returns []", assDec("Format: START, END, STYLE, TEXT, TEXT").cues(payload: d(commaText), pts: 3, duration: 1).isEmpty)
    check("in2-62 (d6b) Text and text (mixed case) returns []", assDec("Format: Start, End, Style, Text, text").cues(payload: d(plainText), pts: 3, duration: 1).isEmpty)
    check("in2-62 (d7) Text twice in a Format of only Start, End, Text, Text returns []", assDec("Format: Start, End, Text, Text").cues(payload: d(plainText), pts: 3, duration: 1).isEmpty)
    let d3 = one(assDec("Format: Start, Start, End, Style, Text").cues(payload: d(plainText), pts: 3, duration: 1))
    check("in2-60 (d3) duplicate Start field: cue returned, pts/duration pass-through (unchanged)", d3?.lines == ["Hello"] && d3?.startSeconds == 3 && d3?.endSeconds == 4)
    check("in2-62 (d8) a Text twice header does not affect the fallback: nil header still decodes", one(EmbeddedCueDecoder(codec: .ass, header: nil).cues(payload: d(commaText), pts: 3, duration: 1))?.lines == ["Hello, world", "second line"])
}

// ---- in2-63: more than one Format line in [Events] (F3 of 1ns-87). INVENTED fixtures. ----
// ASSParser (lines 126-127): every Format line in [Events] replaces eventFields, so the LAST Format line governs.
func hdr(_ events: String) -> EmbeddedCueDecoder { EmbeddedCueDecoder(codec: .ass, header: d("[Script Info]\nScriptType: v4.00+\n\n" + events)) }
do {
    let std = "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
    let both = ["Hello, world", "second line"]
    // (e1) two Format lines, both ending in Text once; the last has a different field list
    let e1 = one(hdr("[Events]\nFormat: Start, End, Style, Text\n" + std).cues(payload: d(commaText), pts: 5, duration: 2))
    check("in2-63 (e1) two Format lines, both end in Text once: the last one governs, cue correct", e1?.lines == both && e1?.styleName == "Default" && e1?.startSeconds == 5 && e1?.endSeconds == 7)
    let e1b = one(hdr("[Events]\n" + std + "Format: Start, End, Style, Text\n").cues(payload: d(commaText), pts: 5, duration: 2))
    check("in2-63 (e1b) same two lines in the other order: the last one governs, cue correct", e1b?.lines == both && e1b?.styleName == "Default")
    // (e2) second Format line moves Text off the end: F3, the case that cut the text before the fix
    check("in2-63 (e2) first Format ends in Text, second moves Text off the end: returns [] (was a cut cue)", hdr("[Events]\n" + std + "Format: Start, End, Text, Style\n").cues(payload: d(commaText), pts: 5, duration: 2).isEmpty)
    check("in2-63 (e2b) same with a comma-free text: returns []", hdr("[Events]\n" + std + "Format: Start, End, Text, Style\n").cues(payload: d(plainText), pts: 5, duration: 2).isEmpty)
    // (e2c) the F3 case as the finding describes it: the first Format row shape parses under the second Format line and the text is replaced.
    check("in2-63 (e2c) first Format ends in Text, second swaps Text and Style: returns [] (before the fix: a cue whose lines were [\"Default\"], the style name as text)", hdr("[Events]\nFormat: Start, End, Style, Text\nFormat: Start, End, Text, Style\n").cues(payload: d(commaText), pts: 5, duration: 2).isEmpty)
    check("in2-63 (e2d) same, comma-free payload: returns []", hdr("[Events]\nFormat: Start, End, Style, Text\nFormat: Start, End, Text, Style\n").cues(payload: d(plainText), pts: 5, duration: 2).isEmpty)
    // (e3) the first Format line is odd (no Start/End/Text): ASSParser refuses it before reading the second
    check("in2-63 (e3) first Format odd, second standard: returns [] (ASSParser refuses the odd line)", hdr("[Events]\nFormat: Foo, Bar\n" + std).cues(payload: d(commaText), pts: 5, duration: 2).isEmpty)
    // (e4) first moves Text off the end, last is standard: the last governs
    let e4 = one(hdr("[Events]\nFormat: Start, End, Text, Style\n" + std).cues(payload: d(commaText), pts: 5, duration: 2))
    check("in2-63 (e4) first Format has Text off the end, last is standard: cue correct (was [])", e4?.lines == both)
    // (e5) Format lines outside [Events] do not count
    check("in2-63 (e5) a Format line in [V4+ Styles] before [Events] does not count", one(hdr("[V4+ Styles]\nFormat: Start, End, Text, Style\n[Events]\n" + std).cues(payload: d(commaText), pts: 5, duration: 2))?.lines == both)
    // CHANGED in in2-64: e5b and e5c pinned [] (FINDING F4, the Dialogue row landed after the last section). Now the row goes into [Events].
    check("in2-64 (e5b) CHANGED: [Events] followed by another section returns the cue (was [] = F4)", one(hdr("[Events]\n" + std + "[Fonts]\nfontname: x.ttf\n").cues(payload: d(commaText), pts: 5, duration: 2))?.lines == both)
    check("in2-64 (e5c) CHANGED: a Format line in the later section does not count, cue correct (was [] = F4)", one(hdr("[Events]\n" + std + "[Fonts]\nFormat: Start, End, Text, Style\n").cues(payload: d(commaText), pts: 5, duration: 2))?.lines == both)
    check("in2-63 (e5d) [Events] as the last section with other sections before it works", one(hdr("[V4+ Styles]\nFormat: Name, Fontname\nStyle: Default,Arial\n\n[Fonts]\nfontname: x.ttf\n\n[Events]\n" + std).cues(payload: d(commaText), pts: 5, duration: 2))?.lines == both)
    // (e6) three Format lines, the last decides
    check("in2-63 (e6) three Format lines, last ends in Text once: cue", one(hdr("[Events]\nFormat: Text, Start, End\nFormat: Start, End, Text, Style\nFormat: Start, End, Style, Text\n").cues(payload: d(commaText), pts: 5, duration: 2))?.lines == both)
    check("in2-63 (e6b) three Format lines, last has Text off the end: []", hdr("[Events]\nFormat: Start, End, Style, Text\nFormat: Start, End, Style, Text\nFormat: Text, Start, End\n").cues(payload: d(commaText), pts: 5, duration: 2).isEmpty)
    // (e7) the last Format line names Text twice: the in2-62 rule applies to the last line
    check("in2-63 (e7) last Format line names Text twice: []", hdr("[Events]\n" + std + "Format: Start, End, Text, Text\n").cues(payload: d(plainText), pts: 5, duration: 2).isEmpty)
    check("in2-63 (e7b) first names Text twice, last once and last: cue (the last governs)", one(hdr("[Events]\nFormat: Start, End, Text, Text\n" + std).cues(payload: d(commaText), pts: 5, duration: 2))?.lines == both)
    // (e8) one Format line: unchanged
    check("in2-63 (e8) one Format line behaves as before", one(hdr("[Events]\n" + std).cues(payload: d(commaText), pts: 5, duration: 2))?.lines == both)
    // (e9) a Dialogue row in the header between two Format lines does not matter (rows are dropped)
    check("in2-63 (e9) header Dialogue row between two Format lines is dropped, last Format governs", one(hdr("[Events]\nFormat: Start, End, Style, Text\nDialogue: 0:00:00.00,0:00:01.00,Default,old\n" + std).cues(payload: d(commaText), pts: 5, duration: 2))?.lines == both)
}

// ---- in2-64: the Dialogue row goes to the end of [Events] (F4 of in2-63). INVENTED fixtures. ----
do {
    let std = "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
    let styles = "[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Arial,48,&H00FFFFFF\n\n"
    let both = ["Hello, world", "second line"]
    func cue(_ h: String, _ payload: String = commaText) -> SubtitleCue? { one(hdr(h).cues(payload: d(payload), pts: 5, duration: 2)) }
    // (f1) Events in the middle
    let f1 = cue(styles + "[Events]\n" + std + "\n[Fonts]\nfontname: x.ttf\n\n[Graphics]\nfilename: y.png\n")
    check("in2-64 (f1) Events in the middle (Styles before, Fonts and Graphics after): cue, style kept", f1?.lines == both && f1?.styleName == "Default" && f1?.startSeconds == 5 && f1?.endSeconds == 7)
    // (f2) Events first, Styles after
    check("in2-64 (f2) Events first, Styles after: cue", cue("[Events]\n" + std + "\n" + styles)?.lines == both)
    // (f3) Events last: unchanged
    check("in2-64 (f3) Events last: cue (unchanged)", cue(styles + "[Events]\n" + std)?.lines == both)
    check("in2-64 (f3b) Events last, header without final newline: cue (unchanged)", cue(styles + "[Events]\n" + String(std.dropLast()))?.lines == both)
    // (f4) empty line and comment line at the end of Events
    check("in2-64 (f4) blank line and ';' comment line at the end of Events, then another section: cue", cue("[Events]\n" + std + "\n; trailing comment\n\n[Fonts]\nfontname: x.ttf\n")?.lines == both)
    check("in2-64 (f4b) blank and comment lines at the end of Events, Events last: cue", cue("[Events]\n" + std + "\n; trailing comment\n\n")?.lines == both)
    // (f5) next section header with trailing/leading spaces and inner spaces (ASSParser trims the line and the name)
    check("in2-64 (f5) next section header with trailing spaces \"[Fonts]   \": cue", cue("[Events]\n" + std + "[Fonts]   \nfontname: x.ttf\n")?.lines == both)
    check("in2-64 (f5b) next section header with leading spaces and tab: cue", cue("[Events]\n" + std + "  \t[Fonts]\t\nfontname: x.ttf\n")?.lines == both)
    check("in2-64 (f5c) next section header \"[ Fonts ]\": cue", cue("[Events]\n" + std + "[ Fonts ]\nfontname: x.ttf\n")?.lines == both)
    check("in2-64 (f5d) Events header with trailing spaces \"[Events]   \" is read as Events by the insertion", cue("[Events]   \n" + std + "[Fonts]\nfontname: x.ttf\n")?.lines == both)
    // (f6) second [Events] section: CHOSEN, the row goes to the end of the LAST [Events] section; the last Format line anywhere in an Events section governs
    check("in2-64 (f6) two [Events] sections, Format in the first only: cue (the first Format still governs)", cue("[Events]\n" + std + "[Fonts]\nfontname: x.ttf\n[Events]\n; second events section, no Format\n")?.lines == both)
    check("in2-64 (f6b) two [Events] sections, Format in both, the second is last and good: cue", cue("[Events]\nFormat: Start, End, Style, Text\n[Fonts]\nfontname: x.ttf\n[Events]\n" + std)?.lines == both)
    check("in2-64 (f6c) two [Events] sections, the LAST Format moves Text off the end: []", cue("[Events]\n" + std + "[Fonts]\nfontname: x.ttf\n[Events]\nFormat: Start, End, Text, Style\n") == nil)
    check("in2-64 (f6d) two [Events] sections followed by another section: cue", cue("[Events]\n" + std + "[Events]\n; second\n[Fonts]\nfontname: x.ttf\n")?.lines == both)
    // (f7) no [Events] section: existing behaviour (standard Format, new section appended)
    check("in2-64 (f7) no [Events] section: cue (unchanged)", cue(styles + "[Fonts]\nfontname: x.ttf\n")?.lines == both)
    // (f8) Events present with no Format line, Events in the middle: the standard Format goes into the Events section
    check("in2-64 (f8) [Events] without a Format line, followed by [Fonts]: cue (was [])", cue("[Events]\n[Fonts]\nfontname: x.ttf\n")?.lines == both)
    check("in2-64 (f8b) [Events] without a Format line, last section: cue (unchanged)", cue("[Script Info]\nPlayResX: 640\n\n[Events]\n")?.lines == both)
    check("in2-64 (f8c) [Events] without a Format line, Events in the middle, Styles before: cue", cue(styles + "[Events]\n\n[Fonts]\nfontname: x.ttf\n")?.lines == both)
    // (f9) rules from in2-61/62/63 still apply when Events is in the middle
    check("in2-64 (f9) Text off the end with Events in the middle: []", cue("[Events]\nFormat: Start, End, Text, Style\n[Fonts]\nfontname: x.ttf\n") == nil)
    check("in2-64 (f9b) Text twice with Events in the middle: []", cue("[Events]\nFormat: Start, End, Text, Text\n[Fonts]\nfontname: x.ttf\n") == nil)
    check("in2-64 (f9c) two Format lines, last governs, Events in the middle: cue", cue("[Events]\nFormat: Start, End, Style, Text\n" + std + "[Fonts]\nfontname: x.ttf\n")?.lines == both)
    // (f10) header Dialogue rows are still dropped wherever they sit
    check("in2-64 (f10) a Dialogue row in the header (in Events and in Fonts) is dropped, the packet's row is the only cue", {
        let e = hdr("[Events]\n" + std + "Dialogue: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,old\n[Fonts]\nDialogue: x\n").cues(payload: d(commaText), pts: 5, duration: 2)
        return e.count == 1 && one(e)?.lines == both }())
    // (f11) "[ Events ]" (inner spaces): ASSParser reads it as Events, and since in2-64 so does every scan in the decoder (before: the decoder's Format scan skipped it)
    check("in2-64 (f11) CHANGED: section \"[ Events ]\" is Events everywhere: its Format (Text off the end) is read and refused", cue("[ Events ]\nFormat: Start, End, Text, Style\n") == nil)
    check("in2-64 (f11b) section \"[ Events ]\" with a good Format: cue", cue("[ Events ]\n" + std + "[Fonts]\nfontname: x.ttf\n")?.lines == both)
    // (f13) crash cases found on the in2-63 product (force unwrap after the Format fallback): now [] or a cue, never a trap
    check("in2-64 (f13) [Events] then [ Events ] with no Format anywhere: cue (in2-63 product: process trap)", cue("[Events]\n[ Events ]\n")?.lines == both)
    check("in2-64 (f13b) [Events] without a Format line, [Fonts] after: cue (in2-63 product: process trap)", cue("[Events]\n[Fonts]\nfontname: x.ttf\n")?.lines == both)
    // (f12) packet-side behaviour is untouched
    check("in2-64 (f12) pts and duration pass-through with Events in the middle", { let c = cue("[Events]\n" + std + "[Fonts]\nx: y\n"); return c?.startSeconds == 5 && c?.endSeconds == 7 }())
    check("in2-64 (f12b) a malformed packet still returns [] with Events in the middle", hdr("[Events]\n" + std + "[Fonts]\nx: y\n").cues(payload: d("0,0,Default"), pts: 5, duration: 2).isEmpty)
}


// in2-65: a header Dialogue row with leading whitespace (F6 of 1ns-90) must be dropped like a plain one. ASSParser trims CharacterSet.whitespaces (space, tab, other Zs incl. U+00A0, not newline) and compares lower-cased.
do {
    let std = "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
    let both = ["Hello, world", "second line"]
    let row = "0:00:00.00,0:00:01.00,Default,,0,0,0,,old"
    func ev(_ h: String) -> [CueOutputEvent] { hdr(h).cues(payload: d(commaText), pts: 5, duration: 2) }
    func only(_ h: String) -> Bool { let e = ev(h); return e.count == 1 && one(e)?.lines == both }
    check("in2-65 (g1) leading space before Dialogue in the header: only the packet's cue", only("[Events]\n" + std + " Dialogue: 0," + row + "\n"))
    check("in2-65 (g2) leading tab before Dialogue in the header: only the packet's cue", only("[Events]\n" + std + "\tDialogue: 0," + row + "\n"))
    check("in2-65 (g3) upper-case DIALOGUE with leading spaces: only the packet's cue", only("[Events]\n" + std + "   DIALOGUE: 0," + row + "\n"))
    check("in2-65 (g3b) mixed case dIaLoGuE without spaces: only the packet's cue", only("[Events]\n" + std + "dIaLoGuE: 0," + row + "\n"))
    check("in2-65 (g3c) leading U+00A0 before Dialogue (ASSParser trims it): only the packet's cue", only("[Events]\n" + std + "\u{00A0}Dialogue: 0," + row + "\n"))
    check("in2-65 (g4) Dialogue row (plain) before the Format line in Events: only the packet's cue", only("[Events]\nDialogue: 0," + row + "\n" + std))
    check("in2-65 (g4b) Dialogue row with leading spaces before the Format line in Events: only the packet's cue", only("[Events]\n  Dialogue: 0," + row + "\n" + std))
    check("in2-65 (g5) indented Dialogue in Events in the middle, then [Fonts]: only the packet's cue", only("[Events]\n" + std + "  Dialogue: 0," + row + "\n[Fonts]\nfontname: x.ttf\n"))
    check("in2-65 (g5b) indented Dialogue in a Fonts section: only the packet's cue", only("[Events]\n" + std + "[Fonts]\n\tDialogue: x\n"))
    check("in2-65 (g6) CRLF header with an indented Dialogue row: only the packet's cue", only("[Events]\r\n" + std.replacingOccurrences(of: "\n", with: "\r\n") + " Dialogue: 0," + row + "\r\n"))
    check("in2-65 (g6b) no trailing newline after the indented Dialogue row: only the packet's cue", only("[Events]\n" + std + " Dialogue: 0," + row))
    // Comment rows are skipped by ASSParser and must stay untouched (the filter must not drop or change them)
    check("in2-65 (g7) indented Comment row stays and does not break the packet", only("[Events]\n" + std + "   Comment: 0," + row + "\n"))
    check("in2-65 (g7b) indented Comment row with a malformed body stays and does not break the packet", only("[Events]\n" + std + "\tComment: junk\n"))
    check("in2-65 (g8) a line that only starts like Dialogue (Dialogues:) is not a Dialogue row and is not dropped (header refused as before)", ev("[Events]\n" + std + " Dialogues: x\n").count == 1)
    check("in2-65 (g9) pts and duration pass-through with an indented header row", { let c = one(ev("[Events]\n" + std + " Dialogue: 0," + row + "\n")); return c?.startSeconds == 5 && c?.endSeconds == 7 }())
}


// in2-67: R4 (pts + duration must stay finite) and R1 seen through the packet decoder.
do {
    let std = "Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
    let h = "[Events]\n" + std
    let pk = "0,0,Default,,0,0,0,,Hello"
    func ev(_ dec: EmbeddedCueDecoder, _ payload: String, _ pts: Double, _ dur: Double) -> [CueOutputEvent] { dec.cues(payload: d(payload), pts: pts, duration: dur) }
    let a = EmbeddedCueDecoder(codec: .ass, header: d(h))
    check("in2-67 (h1) ass: pts 1e308 + duration 1e308 (sum overflows) gives []", ev(a, pk, 1e308, 1e308).isEmpty)
    check("in2-67 (h1b) ass: pts 1.7e308 + duration 1e308 gives []", ev(a, pk, 1.7e308, 1e308).isEmpty)
    check("in2-67 (h1c) ass: pts -1.7e308 + duration -1 is still [] (duration not positive)", ev(a, pk, -1.7e308, -1).isEmpty)
    check("in2-67 (h2) ass: pts 1e308 + duration 1 (finite sum) is a cue", one(ev(a, pk, 1e308, 1))?.startSeconds == 1e308)
    check("in2-67 (h2b) ass: pts 1e308 + duration 7e307 (sum 1.7e308, finite) is a cue", one(ev(a, pk, 1e308, 7e307)) != nil)
    check("in2-67 (h2c) ass: pts -1e308 + duration 1e308 (sum 0) is a cue", { let c = one(ev(a, pk, -1e308, 1e308)); return c?.endSeconds == 0 }())
    check("in2-67 (h3) ass: normal pts 5, duration 2 unchanged", { let c = one(ev(a, pk, 5, 2)); return c?.startSeconds == 5 && c?.endSeconds == 7 }())
    check("in2-67 (h4) srt: pts 1e308 + duration 1e308 gives []", ev(EmbeddedCueDecoder(codec: .srt, header: nil), "Hello", 1e308, 1e308).isEmpty)
    check("in2-67 (h4b) webvtt: pts 1e308 + duration 1e308 gives []", ev(EmbeddedCueDecoder(codec: .webvtt, header: d("WEBVTT\n")), "Hello", 1e308, 1e308).isEmpty)
    check("in2-67 (h4c) srt: normal pts and duration unchanged", { let c = one(ev(EmbeddedCueDecoder(codec: .srt, header: nil), "Hello", 5, 2)); return c?.startSeconds == 5 && c?.endSeconds == 7 }())
    // R1 through the decoder
    check("in2-67 (h5) ass packet text '\\h\\hHi' keeps the NBSP indent", one(ev(a, "0,0,Default,,0,0,0,,\\h\\hHi", 5, 2))?.lines == ["\u{00A0}\u{00A0}Hi"])
    check("in2-67 (h5b) ass packet text 'Hi\\h' keeps the trailing NBSP", one(ev(a, "0,0,Default,,0,0,0,,Hi\\h", 5, 2))?.lines == ["Hi\u{00A0}"])
    check("in2-67 (h5c) CHANGED: ass packet text '\\h' alone is a cue (was [])", one(ev(a, "0,0,Default,,0,0,0,,\\h", 5, 2))?.lines == ["\u{00A0}"])
    check("in2-67 (h5d) ass packet text '{\\b1}' alone is still []", ev(a, "0,0,Default,,0,0,0,,{\\b1}", 5, 2).isEmpty)
}

print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
print(c.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(c.fail == 0 ? 0 : 1)
