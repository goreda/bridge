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
print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
print(c.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(c.fail == 0 ? 0 : 1)
