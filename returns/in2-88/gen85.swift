import Foundation
import GorAVSubtitles
// in2-85: one generated .vtt per construct, three cues each, loaded with VTTParser (the same String(data:utf8) path load() uses).
// Group S = the construct is allowed by the W3C text I could read (section 4.1 and the examples in 1.1 to 1.7).
// Group N = NOT allowed by that text (tolerance probes; a refusal is correct and is not counted).
// Group U = the text I could read is silent or I could not read the rule (cue-text syntax, empty payload); not counted.
let outDir = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "files"
try? FileManager.default.createDirectory(atPath: outDir, withIntermediateDirectories: true)
struct Exp { let s: Double; let e: Double; let lines: [String] }
let e3: [Exp] = [Exp(s: 1, e: 2, lines: ["one"]), Exp(s: 3, e: 4, lines: ["two"]), Exp(s: 5, e: 6, lines: ["three"])]
func cueBlock(_ id: String? = nil, _ t1: String, _ t2: String, _ settings: String = "", _ text: String) -> String { (id.map { $0 + "\n" } ?? "") + "\(t1) --> \(t2)\(settings)\n\(text)\n" }
let T = (["00:01.000", "00:02.000"], ["00:03.000", "00:04.000"], ["00:05.000", "00:06.000"])
func std(_ extra: [String] = [], header: String = "WEBVTT\n\n", between: String = "\n", settings: [String] = ["", "", ""], ids: [String?] = [nil, nil, nil]) -> String {
    header + extra.joined() + [cueBlock(ids[0], T.0[0], T.0[1], settings[0], "one"), cueBlock(ids[1], T.1[0], T.1[1], settings[1], "two"), cueBlock(ids[2], T.2[0], T.2[1], settings[2], "three")].joined(separator: between) }
struct K { let id: String; let group: String; let name: String; let spec: String; let content: String; var exp: [Exp] = e3 }
nonisolated(unsafe) var ks: [K] = []
func add(_ id: String, _ g: String, _ name: String, _ spec: String, _ c: String, exp: [Exp]? = nil) { ks.append(K(id: id, group: g, name: name, spec: spec, content: c, exp: exp ?? e3)) }
func h(_ t: String) -> String { t }
let hrs: [Exp] = [Exp(s: 3601, e: 3602, lines: ["one"]), Exp(s: 3603, e: 3604, lines: ["two"]), Exp(s: 3605, e: 3606, lines: ["three"])]
add("C01", "S", "minimal: mm:ss.ttt timestamps, no hours", "4.1 timestamp (hours optional)", std())
add("C02", "S", "hh:mm:ss.ttt timestamps, 2-digit hours", "4.1 timestamp", "WEBVTT\n\n" + [cueBlock(nil, "01:00:01.000", "01:00:02.000", "", "one"), cueBlock(nil, "01:00:03.000", "01:00:04.000", "", "two"), cueBlock(nil, "01:00:05.000", "01:00:06.000", "", "three")].joined(separator: "\n"), exp: hrs)
add("C03", "S", "3-digit hours (two or more digits)", "4.1 timestamp", "WEBVTT\n\n" + [cueBlock(nil, "100:00:01.000", "100:00:02.000", "", "one"), cueBlock(nil, "100:00:03.000", "100:00:04.000", "", "two"), cueBlock(nil, "100:00:05.000", "100:00:06.000", "", "three")].joined(separator: "\n"), exp: [Exp(s: 360001, e: 360002, lines: ["one"]), Exp(s: 360003, e: 360004, lines: ["two"]), Exp(s: 360005, e: 360006, lines: ["three"])])
add("C04", "S", "UTF-8 BOM before WEBVTT", "4.1 file body item 1", "\u{FEFF}" + std())
add("C05", "S", "CRLF line terminators", "4.1 WebVTT line terminator", std().replacingOccurrences(of: "\n", with: "\r\n"))
add("C06", "S", "CR-only line terminators", "4.1 WebVTT line terminator", std().replacingOccurrences(of: "\n", with: "\r"))
add("C07", "S", "mixed CRLF, CR and LF (blank lines made of each)", "4.1 WebVTT line terminator", "WEBVTT\r\n\r\n" + cueBlock(nil, T.0[0], T.0[1], "", "one").replacingOccurrences(of: "\n", with: "\r") + "\r" + cueBlock(nil, T.1[0], T.1[1], "", "two") + "\n" + cueBlock(nil, T.2[0], T.2[1], "", "three").replacingOccurrences(of: "\n", with: "\r\n"))
add("C08", "S", "text after WEBVTT separated by a space", "4.1 item 3", std(header: "WEBVTT - this file has cues\n\n"))
add("C09", "S", "text after WEBVTT separated by a tab", "4.1 item 3", std(header: "WEBVTT\tKind: captions\n\n"))
add("C10", "S", "three line terminators after WEBVTT (two or more)", "4.1 item 4", std(header: "WEBVTT\n\n\n"))
add("C11", "S", "no line terminator after the last cue text", "4.1 items 7-8 (zero or more)", String(std().dropLast()))
add("C12", "S", "several blank lines between cues", "4.1 item 7 (one or more terminators)", std(between: "\n\n\n"))
add("C13", "S", "cue identifiers (plain words)", "4.1 cue identifier; 1.4 example", std(ids: ["test", "intro", "end"]))
add("C14", "S", "cue identifier with spaces and non-ASCII", "1.4 example 'credit de transcription'", std(ids: ["crédit de transcription", "a b", "c"]))
add("C15", "S", "numeric cue identifiers", "1.4 example '123'", std(ids: ["1", "2", "3"]))
add("C16", "S", "cue identifier containing a colon", "4.1 cue identifier (any chars except -->)", std(ids: ["id:1", "id:2", "id:3"]))
add("C17", "S", "NOTE block between cues (one line)", "4.1 comment block; 1.5 example", std(between: "\nNOTE a comment\n\n"))
add("C18", "S", "NOTE block, multi-line, before the first cue", "1.5 example", std(["NOTE\nThis file was written by Jill.\nSecond line.\n\n"]))
add("C19", "S", "NOTE alone on its line", "4.1 comment block", std(["NOTE\n\n"]))
add("C20", "S", "NOTE at end of file", "1.5 example 'NOTE end of file'", std() + "\nNOTE end of file\n")
add("C21", "S", "NOTE followed by a tab and text", "4.1 comment block", std(["NOTE\ttabbed comment\n\n"]))
add("C22", "S", "STYLE block before the first cue", "4.1 style block; 1.3 example", std(["STYLE\n::cue {\n  color: papayawhip;\n}\n\n"]))
add("C23", "S", "STYLE, NOTE, STYLE in a row before cues", "1.3 example", std(["STYLE\n::cue { color: red; }\n\nNOTE between style blocks\n\nSTYLE\n::cue(b) { color: blue; }\n\n"]))
add("C24", "S", "'STYLE ' (keyword followed by a space)", "4.1 style block item 2 (zero or more spaces/tabs)", std(["STYLE \n::cue { color: red; }\n\n"]))
add("C25", "S", "'STYLE' then a tab", "4.1 style block item 2", std(["STYLE\t\n::cue { color: red; }\n\n"]))
add("C26", "S", "REGION blocks (two, spec example fred and bill)", "4.1 region block; 1.4 example", std(["REGION\nid:fred\nwidth:40%\nlines:3\nregionanchor:0%,100%\nviewportanchor:10%,90%\nscroll:up\n\nREGION\nid:bill\nwidth:40%\nlines:3\nregionanchor:100%,100%\nviewportanchor:90%,90%\nscroll:up\n\n"], settings: [" region:fred align:left", " region:bill align:right", " region:fred align:left"]))
add("C27", "S", "'REGION ' (keyword followed by a space)", "4.1 region block item 2", std(["REGION \nid:fred\nwidth:40%\n\n"], settings: [" region:fred", "", ""]))
add("C28", "S", "REGION with only an id", "4.1 region settings list", std(["REGION\nid:r\n\n"], settings: [" region:r", "", ""]))
add("C29", "S", "cue settings from the spec example (position, line-left, align, size)", "1.4 example", std(settings: [" position:10%,line-left align:left size:35%", " position:90% align:right size:35%", " position:45%,line-right align:center size:35%"]))
add("C30", "S", "vertical:rl and vertical:lr", "4.1 settings; 1.4", std(settings: [" vertical:rl", " vertical:lr", ""]))
add("C31", "S", "line as a number and as a percentage", "4.1 settings", std(settings: [" line:-1", " line:0", " line:50%"]))
add("C32", "S", "line with alignment (line:50%,start)", "4.1 settings", std(settings: [" line:50%,start", " line:2,center", " line:-1,end"]))
add("C33", "S", "align values start, center, end, left, right", "4.1 settings; 1.4", std(settings: [" align:start", " align:end", " align:center"]))
add("C34", "S", "settings in any order, several spaces and tabs between", "4.1 settings list", std(settings: ["  size:50%\talign:left  line:5", "\t\tposition:20%  size:40%", ""]))
add("C35", "S", "several spaces/tabs around -->", "4.1 cue timings items 2 and 4", "WEBVTT\n\n00:01.000  -->\t00:02.000\none\n\n00:03.000\t-->  00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n")
add("C36", "S", "unknown cue setting name (syntax allows any name:value)", "4.1 cue setting name/value", std(settings: [" foo:bar", " baz:1 align:start", ""]))
add("C37", "S", "decimal percentage (size:33.5%)", "4.1 percentage", std(settings: [" size:33.5%", " position:0.5%", ""]))
add("C38", "S", "multi-line cue payload", "1.2 example", "WEBVTT\n\n00:01.000 --> 00:02.000\none\nuno\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n", exp: [Exp(s: 1, e: 2, lines: ["one", "uno"]), e3[1], e3[2]])
add("C39", "S", "voice spans, classes, italic, lang (spec examples)", "1.4 examples", "WEBVTT\n\n00:01.000 --> 00:02.000\n<v.first.loud Esme>It's a blue apple tree!\n\n00:03.000 --> 00:04.000\n<v Esme>Hee!</v> <i>laughter</i>\n\n00:05.000 --> 00:06.000\nSur les <i.foreignphrase><lang en>playground</lang></i>, ici\n", exp: [Exp(s: 1, e: 2, lines: ["<v.first.loud Esme>It's a blue apple tree!"]), Exp(s: 3, e: 4, lines: ["<v Esme>Hee!</v> <i>laughter</i>"]), Exp(s: 5, e: 6, lines: ["Sur les <i.foreignphrase><lang en>playground</lang></i>, ici"])])
add("C40", "S", "bold tag in cue text", "1.3 example '<b>world</b>'", "WEBVTT\n\n00:01.000 --> 00:02.000\nHello <b>world</b>.\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n", exp: [Exp(s: 1, e: 2, lines: ["Hello <b>world</b>."]), e3[1], e3[2]])
add("C41", "S", "overlapping cues", "4.1 'different cues can overlap'", "WEBVTT\n\n00:01.000 --> 00:05.000\none\n\n00:02.000 --> 00:03.000\ntwo\n\n00:02.500 --> 00:06.000\nthree\n", exp: [Exp(s: 1, e: 5, lines: ["one"]), Exp(s: 2, e: 3, lines: ["two"]), Exp(s: 2.5, e: 6, lines: ["three"])])
add("C42", "S", "equal start times (>= previous start)", "4.1 cue timings item 1", "WEBVTT\n\n00:01.000 --> 00:02.000\none\n\n00:01.000 --> 00:03.000\ntwo\n\n00:01.000 --> 00:04.000\nthree\n", exp: [Exp(s: 1, e: 2, lines: ["one"]), Exp(s: 1, e: 3, lines: ["two"]), Exp(s: 1, e: 4, lines: ["three"])])
add("C43", "S", "chapters: identifiers with spaces, plain text payload", "1.6 example", std(ids: ["Slide 1", "Slide 2", "Slide 3"]))
add("C44", "S", "metadata cue with a JSON payload", "1.7 example", "WEBVTT\n\n1\n00:01.000 --> 00:02.000\n{\"a\": 1, \"b\": [1, 2]}\n\n2\n00:03.000 --> 00:04.000\n{\"k\": \"v:w\"}\n\n3\n00:05.000 --> 00:06.000\n{}\n", exp: [Exp(s: 1, e: 2, lines: ["{\"a\": 1, \"b\": [1, 2]}"]), Exp(s: 3, e: 4, lines: ["{\"k\": \"v:w\"}"]), Exp(s: 5, e: 6, lines: ["{}"])])
add("C45", "S", "non-ASCII cue text (Turkish, emoji, em dash)", "4.1 (UTF-8)", "WEBVTT\n\n00:01.000 --> 00:02.000\nİstanbul ışığı — çok güzel\n\n00:03.000 --> 00:04.000\n🎬 two\n\n00:05.000 --> 00:06.000\nthree\n", exp: [Exp(s: 1, e: 2, lines: ["İstanbul ışığı — çok güzel"]), Exp(s: 3, e: 4, lines: ["🎬 two"]), e3[2]])
add("C46", "S", "two NOTE blocks in a row before the first cue", "4.1 items 4-7", std(["NOTE one\n\nNOTE two\n\n"]))
add("C47", "S", "millisecond values 000, 001, 999", "4.1 timestamp", "WEBVTT\n\n00:01.001 --> 00:01.999\none\n\n00:03.000 --> 00:03.001\ntwo\n\n00:59.999 --> 01:00.000\nthree\n", exp: [Exp(s: 1.001, e: 1.999, lines: ["one"]), Exp(s: 3, e: 3.001, lines: ["two"]), Exp(s: 59.999, e: 60, lines: ["three"])])
add("C48", "S", "CRLF with a BOM and a STYLE and a REGION block", "4.1 combined", ("\u{FEFF}" + std(["STYLE\n::cue{color:red}\n\nREGION\nid:r\n\n"], settings: [" region:r", "", ""])).replacingOccurrences(of: "\n", with: "\r\n"))
// not in the grammar I read (tolerance probes)
add("N01", "N", "1-digit hours (1:00:01.000)", "4.1 timestamp requires two or more digits", "WEBVTT\n\n" + cueBlock(nil, "1:00:01.000", "1:00:02.000", "", "one") + "\n" + cueBlock(nil, "1:00:03.000", "1:00:04.000", "", "two") + "\n" + cueBlock(nil, "1:00:05.000", "1:00:06.000", "", "three"), exp: hrs)
add("N02", "N", "cue starts out of order (start earlier than the previous cue)", "4.1 cue timings item 1 (must be >=)", "WEBVTT\n\n00:05.000 --> 00:06.000\none\n\n00:01.000 --> 00:02.000\ntwo\n\n00:03.000 --> 00:04.000\nthree\n", exp: [Exp(s: 5, e: 6, lines: ["one"]), Exp(s: 1, e: 2, lines: ["two"]), Exp(s: 3, e: 4, lines: ["three"])])
add("N03", "N", "header metadata line right after WEBVTT (Kind: captions) with no blank line before it", "4.1 item 4 wants two terminators", std(header: "WEBVTT\nKind: captions\nLanguage: en\n\n"))
add("N04", "N", "trailing spaces after the timing line", "4.1 cue timings (no trailing space in grammar)", std(settings: ["  ", " ", "\t"]))
add("N05", "N", "no blank line between the WEBVTT line and the first cue", "4.1 item 4", "WEBVTT\n" + std(header: ""))
add("N06", "N", "no blank line between two cues", "4.1 cue block / item 7", "WEBVTT\n\n00:01.000 --> 00:02.000\none\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n", exp: [Exp(s: 1, e: 2, lines: ["one"]), Exp(s: 3, e: 4, lines: ["two"]), e3[2]])
add("N07", "N", "end time equal to start time", "4.1 cue timings item 5 (must be >)", "WEBVTT\n\n00:01.000 --> 00:01.000\none\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n")
add("N08", "N", "STYLE block after the first cue", "4.1 file body order", std() + "\nSTYLE\n::cue{color:red}\n")
add("N09", "N", "percentage over 100 (size:150%)", "4.1 percentage range 0..100", std(settings: [" size:150%", "", ""]))
// group U: rule not retrievable
add("U06", "U", "align:middle (a value outside the parser's list)", "settings values not retrievable", std(settings: [" align:middle", "", ""]))
add("U07", "U", "size:100 (no percent sign)", "settings values not retrievable", std(settings: [" size:100", "", ""]))
add("U01", "U", "cue with an empty payload (timing line then blank line)", "silent in the text read", "WEBVTT\n\n00:01.000 --> 00:02.000\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n", exp: [Exp(s: 1, e: 2, lines: []), e3[1] , e3[2]])
add("U02", "U", "entity in cue text (&amp; &lt; &nbsp;)", "cue-text syntax section not retrievable", "WEBVTT\n\n00:01.000 --> 00:02.000\nTom &amp; Jerry &lt;3 a&nbsp;b\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n", exp: [Exp(s: 1, e: 2, lines: ["Tom &amp; Jerry &lt;3 a&nbsp;b"]), e3[1], e3[2]])
add("U03", "U", "timestamp tag inside cue text (<00:01.500>)", "cue-text syntax section not retrievable", "WEBVTT\n\n00:01.000 --> 00:02.000\nkara<00:01.500>oke\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n", exp: [Exp(s: 1, e: 2, lines: ["kara<00:01.500>oke"]), e3[1], e3[2]])
add("U04", "U", "ruby tags in cue text", "cue-text syntax section not retrievable", "WEBVTT\n\n00:01.000 --> 00:02.000\n<ruby>漢<rt>kan</rt></ruby>\n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n", exp: [Exp(s: 1, e: 2, lines: ["<ruby>漢<rt>kan</rt></ruby>"]), e3[1], e3[2]])
add("U05", "U", "cue text with leading and trailing spaces", "silent in the text read", "WEBVTT\n\n00:01.000 --> 00:02.000\n  one  \n\n00:03.000 --> 00:04.000\ntwo\n\n00:05.000 --> 00:06.000\nthree\n", exp: [Exp(s: 1, e: 2, lines: ["  one  "]), e3[1], e3[2]])
var counts: [String: [String: Int]] = [:]
var shown = 0
for k in ks {
    let path = "\(outDir)/\(k.id).vtt"
    try! k.content.write(toFile: path, atomically: true, encoding: .utf8)
    let data = FileManager.default.contents(atPath: path)!
    let text = String(data: data, encoding: .utf8)!
    var res = ""
    switch VTTParser.parse(text) {
    case .failure(let e): res = "REFUSED \(e)"
    case .success(let cues):
        var same = cues.count == k.exp.count
        if same { for (c, x) in zip(cues, k.exp) where c.startSeconds != x.s || c.endSeconds != x.e || c.lines != x.lines { same = false } }
        res = same ? "LOADS" : "LOADS-CHANGED n=\(cues.count) " + cues.map { "[\($0.startSeconds)-\($0.endSeconds) \($0.lines)]" }.joined(separator: " ")
    }
    let kind = res.hasPrefix("REFUSED") ? "REFUSED" : res.hasPrefix("LOADS-CHANGED") ? "CHANGED" : "LOADS"
    counts[k.group, default: [:]][kind, default: 0] += 1
    print("\(k.id) | \(k.group) | \(k.name) | \(res) | spec: \(k.spec)")
    shown += 1
}
print("FILES=\(shown)")
for g in ["S", "N", "U"] { print("group \(g): \(counts[g, default: [:]].sorted { $0.key < $1.key }.map { "\($0.key)=\($0.value)" }.joined(separator: " "))") }
