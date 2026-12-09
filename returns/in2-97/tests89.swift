import Foundation
import GorAVSubtitles
// in2-89 tests. Groups: H1 (STYLE/REGION then whitespace), H2 (unknown setting name), H3 (empty payload), K (must stay as before, in every variant).
// A variant that lacks a hunk is expected to FAIL that hunk's group; K must PASS in every variant.
final class Tally: @unchecked Sendable { var pass: [String: Int] = [:]; var fail: [String: Int] = [:] }
let tally = Tally()
func check(_ g: String, _ n: String, _ ok: Bool) { if ok { tally.pass[g, default: 0] += 1 } else { tally.fail[g, default: 0] += 1 }; print("\(ok ? "PASS" : "FAIL") \(g) \(n)") }
let cuesTail = "00:01.000 --> 00:02.000\none\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n"
func doc(_ s: String) -> VTTParser.Document? { try? VTTParser.parseDocument(s) }
func refused(_ s: String) -> Bool { if case .failure = VTTParser.parse(s) { return true }; return false }
func three(_ d: VTTParser.Document?) -> Bool { guard let d, d.cues.count == 3 else { return false }
    return d.cues[0].startSeconds == 1 && d.cues[0].endSeconds == 2 && d.cues[0].lines == ["one"] && d.cues[2].lines == ["three"] && d.cues.map { $0.index } == [1, 2, 3] }
// ---- H1
let css = "::cue { color: red }\n"
for (n, kw) in [("STYLE then space", "STYLE "), ("STYLE then tab", "STYLE\t"), ("STYLE then mixed", "STYLE \t  ")] {
    let d = doc("WEBVTT\n\n\(kw)\n\(css)\n" + cuesTail)
    check("H1", "\(n): file loads, 3 cues", three(d))
    check("H1", "\(n): style block kept as skipped .style", d?.skipped.contains { $0.kind == .style } == true)
}
for (n, kw) in [("REGION then space", "REGION "), ("REGION then tab", "REGION\t")] {
    let d = doc("WEBVTT\n\n\(kw)\nid:fred\nwidth:40%\n\n00:01.000 --> 00:02.000 region:fred\none\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n")
    check("H1", "\(n): file loads, 3 cues", three(d))
    check("H1", "\(n): region fred defined and referenced", d?.regions.map { $0.id } == ["fred"] && d?.cueInfo[0].settings.region == "fred")
}
check("H1", "STYLE then space after a cue is a misplaced block (refused)", refused("WEBVTT\n\n" + cuesTail + "\nSTYLE \n::cue{}\n"))
check("H1", "REGION then space after a cue is a misplaced block (refused)", refused("WEBVTT\n\n" + cuesTail + "\nREGION \nid:x\n"))
// ---- H2
func settingsDoc(_ s: String) -> VTTParser.Document? { doc("WEBVTT\n\n00:01.000 --> 00:02.000\(s)\none\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n") }
check("H2", "foo:bar loads, 3 cues", three(settingsDoc(" foo:bar")))
check("H2", "foo:bar leaves settings empty", settingsDoc(" foo:bar")?.cueInfo[0].settings == VTTParser.CueSettings())
var withKnown = settingsDoc(" foo:bar align:end line:2")
check("H2", "unknown name next to known: known ones applied", three(withKnown) && withKnown?.cueInfo[0].settings.align == .end && withKnown?.cueInfo[0].settings.line == .number(2))
check("H2", "two unknown settings with the same name load", three(settingsDoc(" foo:1 foo:2")))
check("H2", "Align:start (wrong case = unknown name) loads and is not applied", three(settingsDoc(" Align:start")) && settingsDoc(" Align:start")?.cueInfo[0].settings.align == nil)
check("H2", ":bar (colon first) loads, ignored", three(settingsDoc(" :bar")))
withKnown = nil
// ---- H3
func payloadDoc(_ s: String) -> VTTParser.Document? { doc(s) }
let e1 = payloadDoc("WEBVTT\n\n00:01.000 --> 00:02.000\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n")
check("H3", "empty first payload: 3 cues, indexes 1,2,3", e1?.cues.count == 3 && e1?.cues.map { $0.index } == [1, 2, 3])
check("H3", "empty first payload: cue 1 has no lines, times 1..2", e1?.cues[0].lines == [] && e1?.cues[0].startSeconds == 1 && e1?.cues[0].endSeconds == 2)
check("H3", "empty first payload: other cues keep their text", e1?.cues[1].lines == ["two"] && e1?.cues[2].lines == ["three"])
let e2 = payloadDoc("WEBVTT\n\n00:01.000 --> 00:02.000\none\n\n00:03.000 --> 00:04.000\n")
check("H3", "empty payload at end of file (single newline): 2 cues, last empty", e2?.cues.count == 2 && e2?.cues[1].lines == [])
let e3 = payloadDoc("WEBVTT\n\n00:01.000 --> 00:02.000\r\n\r\n00:03.000 --> 00:04.000\r\ntwo\r\n")
check("H3", "empty payload with CRLF", e3?.cues.count == 2 && e3?.cues[0].lines == [] && e3?.cues[1].lines == ["two"])
let e4 = payloadDoc("WEBVTT\n\nid1\n00:01.000 --> 00:02.000 align:end\n\n00:03.000 --> 00:04.000\ntwo\n")
check("H3", "identifier and settings kept on an empty cue", e4?.cueInfo[0].identifier == "id1" && e4?.cueInfo[0].settings.align == .end && e4?.cues[0].lines == [])
// ---- K (unchanged behaviour in every variant)
check("K", "plain 3-cue file loads", three(doc("WEBVTT\n\n" + cuesTail)))
check("K", "STYLE exact still loads", three(doc("WEBVTT\n\nSTYLE\n\(css)\n" + cuesTail)))
check("K", "STYLEX is not a style block (refused)", refused("WEBVTT\n\nSTYLEX\n\(css)\n" + cuesTail))
check("K", "REGIONX is not a region block (refused)", refused("WEBVTT\n\nREGIONX\nid:a\n\n" + cuesTail))
for (n, s) in [("align:middle", " align:middle"), ("size:100", " size:100"), ("size:101%", " size:101%"), ("line:150%", " line:150%"), ("position:50", " position:50"), ("vertical:foo", " vertical:foo"), ("align: (empty value)", " align:"), ("foo (no colon)", " foo"), ("duplicate align", " align:start align:end")] {
    check("K", "\(n) stays refused", refused("WEBVTT\n\n00:01.000 --> 00:02.000\(s)\none\n\n" + cuesTail.replacingOccurrences(of: "00:01.000 --> 00:02.000\none\n\n", with: "")))
}
check("K", "region:nosuch stays refused (M43, undecided)", refused("WEBVTT\n\n00:01.000 --> 00:02.000 region:nosuch\none\n"))
check("K", "text-only block (no timing) stays refused", refused("WEBVTT\n\nhello\nworld\n\n" + cuesTail))
check("K", "end equal to start stays refused", refused("WEBVTT\n\n00:01.000 --> 00:01.000\none\n"))
check("K", "arrow inside payload stays refused", refused("WEBVTT\n\n00:01.000 --> 00:02.000\na --> b\n"))
check("K", "NOTE block still skipped", doc("WEBVTT\n\nNOTE x\n\n" + cuesTail)?.skipped.contains { $0.kind == .note } == true)
print("SUMMARY " + ["H1", "H2", "H3", "K"].map { "\($0) pass=\(tally.pass[$0, default: 0]) fail=\(tally.fail[$0, default: 0])" }.joined(separator: " | "))
