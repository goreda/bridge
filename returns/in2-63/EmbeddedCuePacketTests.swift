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
    // FINDING F4 (not fixed): the decoder appends the Dialogue row at the END of the header text. If [Events] is not the last section
    // of the header, the row lands in the later section, ASSParser ignores it, and the decode returns [] even though Text is last and once.
    check("in2-63 (e5b) PINS FINDING F4: [Events] followed by another section returns [] (Dialogue row lands in the later section)", hdr("[Events]\n" + std + "[Fonts]\nfontname: x.ttf\n").cues(payload: d(commaText), pts: 5, duration: 2).isEmpty)
    check("in2-63 (e5c) PINS FINDING F4: same with a Format line in the later section", hdr("[Events]\n" + std + "[Fonts]\nFormat: Start, End, Text, Style\n").cues(payload: d(commaText), pts: 5, duration: 2).isEmpty)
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

print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
print(c.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(c.fail == 0 ? 0 : 1)
