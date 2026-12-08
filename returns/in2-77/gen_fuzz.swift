import Foundation
import GorAVSubtitles

// in2-77: deterministic generated sidecar files (SRT and ASS), parsed by whichever GorAVSubtitles build this is linked with.
// Output: one line per case: "<kind>|<id>|<tags>|<valid 0/1>|<result>". No file is written. Usage: gen_fuzz [nSRT nASS]
nonisolated(unsafe) var dumpKind = ""
nonisolated(unsafe) var dumpId = -1
struct RNG { var s: UInt64
    mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
    mutating func int(_ n: Int) -> Int { Int(next() % UInt64(n)) }
    mutating func pick<T>(_ a: [T]) -> T { a[int(a.count)] }
    mutating func chance(_ p: Int) -> Bool { int(100) < p } }
func fnv(_ s: String) -> String { var h: UInt64 = 0xcbf29ce484222325; for b in s.utf8 { h = (h ^ UInt64(b)) &* 0x100000001b3 }; return String(h, radix: 16) }
func esc(_ s: String) -> String {
    if s.count > 120 { return "<len \(s.count) fnv \(fnv(s))>" }
    return s.unicodeScalars.map { $0.value < 32 || $0.value > 126 ? "\\u{\(String($0.value, radix: 16))}" : String($0) }.joined() }
func fmt(_ c: SubtitleCue) -> String { "[\(c.index)|\(c.startSeconds)-\(c.endSeconds)|\(c.styleName ?? "-")|\(c.lines.map(esc).joined(separator: "¦"))]" }
func sumSRT(_ s: String) -> String { do { let c = try SRTParser.parse(s); return "OK \(c.count) " + c.map(fmt).joined() } catch { return "ERR \(error)" } }
func sumASS(_ s: String) -> String {
    do { let d = try ASSParser.parse(s)
        return "OK \(d.cues.count) " + d.cues.map(fmt).joined() + " styles=" + d.styles.map { "(\($0.name),\($0.fontName),\($0.fontSize),\($0.primaryColourARGB))" }.joined() + " res=\(d.playResX.map(String.init) ?? "nil")x\(d.playResY.map(String.init) ?? "nil") ov=\(d.unsupportedOverrides.map { "\($0.cueIndex):\($0.tags)" }) sk=\(d.skippedStyles.map { "\($0.line):\($0.reason)" })"
    } catch { return "ERR \(error)" } }
func ts(_ t: Double, srt: Bool) -> String { let ms = Int((t * 1000).rounded()); let h = ms / 3600000, m = ms / 60000 % 60, s = ms / 1000 % 60, c = ms % 1000
    return srt ? String(format: "%02d:%02d:%02d,%03d", h, m, s, c) : String(format: "%d:%02d:%02d.%02d", h, m, s, c / 10) }
let words = ["Hello", "world", "I", "said", "no", "the", "quick", "brown", "fox", "Yes.", "Well,", "okay", "Mr.", "Smith", "it's", "42", "1984", "Why?"]
let uni = ["café", "cafe\u{301}", "naïve", "日本語のテキスト", "مرحبا بالعالم", "שלום", "😀🎉", "Ünïcödé", "a\u{00A0}b", "x\u{3000}y", "ß", "İstanbul", "\u{200B}zw", "e\u{0301}\u{0302}"]
func sentence(_ r: inout RNG, _ n: Int) -> String { (0..<n).map { _ in r.pick(words) }.joined(separator: " ") }
func srtBlocks(_ r: inout RNG, count: Int, number: (Int) -> Int, text: (inout RNG) -> [String]) -> [(Int, String, [String])] {
    var t = 0.5; var out: [(Int, String, [String])] = []
    for k in 0..<count { let d = 0.5 + Double(r.int(30)) / 10; let tm = "\(ts(t, srt: true)) --> \(ts(t + d, srt: true))"; out.append((number(k), tm, text(&r))); t += d + Double(r.int(20)) / 10 + 0.1 }
    return out }
func joinSRT(_ b: [(Int, String, [String])], nl: String = "\n", sep: String = "\n") -> String {
    b.map { "\($0.0)" + nl + $0.1 + nl + $0.2.joined(separator: nl) + nl }.joined(separator: nl) }
func asciiText(_ r: inout RNG) -> [String] { (0..<(1 + r.int(3))).map { _ in sentence(&r, 1 + r.int(6)) } }
func runSRT(_ n: Int) {
    var r = RNG(s: 77)
    for i in 0..<n {
        let cat = i % 12; var tags = "c\(cat)"; var valid = 1; var text = ""
        switch cat {
        case 0: text = joinSRT(srtBlocks(&r, count: 1 + r.int(8), number: { $0 + 1 }, text: asciiText)); tags += " ordinary"
        case 1: text = joinSRT(srtBlocks(&r, count: 1 + r.int(6), number: { $0 + 1 }, text: { rr in [rr.pick(uni) + " " + rr.pick(words), rr.pick(uni)] })); tags += " unicode"
        case 2: text = joinSRT(srtBlocks(&r, count: 1 + r.int(6), number: { $0 + 1 }, text: asciiText), nl: "\r\n"); tags += " crlf"
        case 3: let k = r.int(2); text = joinSRT(srtBlocks(&r, count: 1 + r.int(6), number: { $0 + 1 }, text: asciiText), nl: k == 0 ? "\r" : "\n"); if k == 1 { text = "\u{FEFF}" + text; tags += " bom" } else { tags += " cr" }
        case 4: text = "\u{FEFF}" + joinSRT(srtBlocks(&r, count: 1 + r.int(5), number: { $0 + 1 }, text: asciiText), nl: r.chance(50) ? "\r\n" : "\n"); tags += " bom"
        case 5:
            let mode = r.int(4); let c = 2 + r.int(5)
            text = joinSRT(srtBlocks(&r, count: c, number: { k in mode == 0 ? k + 5 : mode == 1 ? 7 : mode == 2 ? [3, 1, 2, 9, 4, 8][k % 6] : (k + 1) * 10 }, text: asciiText)); tags += " renumber\(mode)"
        case 6:
            text = joinSRT(srtBlocks(&r, count: 1 + r.int(5), number: { $0 + 1 }, text: { rr in rr.chance(50) ? [String(1 + rr.int(2000)), sentence(&rr, 3)] : [sentence(&rr, 2), String(1 + rr.int(2000))] })); tags += " digits-text"
        case 7:
            let fp = r.chance(40)
            text = joinSRT(srtBlocks(&r, count: 1 + r.int(4), number: { $0 + 1 }, text: { rr in fp ? [String(1 + rr.int(99)), "A --> B"] : [sentence(&rr, 2) + " --> " + sentence(&rr, 2)] })); tags += fp ? " arrow-text fp-digits-arrow" : " arrow-text"
        case 8:
            text = joinSRT(srtBlocks(&r, count: 1 + r.int(3), number: { $0 + 1 }, text: { rr in [String(repeating: rr.pick(words) + " ", count: 400 + rr.int(4000))] })); tags += " long"
        case 9: // malformed separator
            valid = 0; let b = srtBlocks(&r, count: 3, number: { $0 + 1 }, text: asciiText)
            let kind = r.int(5); var s = ""
            for (k, x) in b.enumerated() { s += "\(x.0)\n\(x.1)\n" + x.2.joined(separator: "\n") + "\n"; if k < 2 { if k == 0 && kind == 4 { s += "\n" } else if !(k == 1 && kind == 3) { if kind == 3 { s += "\n" } else if k == 0 { s += "" } else { s += "\n" } } else { s += "" } } }
            text = s; tags += " nosep\(kind)"
        case 10: // malformed timing
            valid = 0; var b = srtBlocks(&r, count: 3, number: { $0 + 1 }, text: asciiText); let kind = r.int(8); let k = 1 + r.int(2)
            let t = b[k].1
            switch kind { case 0: b[k].1 = t.replacingOccurrences(of: ",", with: "."); case 1: b[k].1 = t.replacingOccurrences(of: ",000", with: ",00"); case 2: b[k].1 = t.replacingOccurrences(of: " --> ", with: " -> "); case 3: b[k].1 = t.replacingOccurrences(of: " --> ", with: "-->"); case 4: b[k].1 = "00:00:09,000 --> 00:00:03,000"; case 5: b[k].1 = t.replacingOccurrences(of: " --> ", with: "\t-->\t"); case 6: b[k].1 = "00:61:00,000 --> 00:62:00,000"; default: b[k].1 = "garbage" }
            let sepMissing = r.chance(50)
            var s = ""; for (j, x) in b.enumerated() { s += "\(x.0)\n\(x.1)\n" + x.2.joined(separator: "\n") + "\n"; if j < 2 && !(sepMissing && j == k - 1) { s += "\n" } }
            text = s; tags += " badtiming\(kind)" + (sepMissing ? " nosep" : " sep")
        default:
            valid = 0; let kind = r.int(8); let b = srtBlocks(&r, count: 2, number: { $0 + 1 }, text: asciiText)
            switch kind { case 0: text = joinSRT(b).replacingOccurrences(of: "\n1\n", with: "\n\n"); case 1: text = "0\n" + b[0].1 + "\nHi\n"; case 2: text = "-1\n" + b[0].1 + "\nHi\n"; case 3: text = "one\n" + b[0].1 + "\nHi\n"; case 4: text = "1\n" + b[0].1 + "\n\n2\n" + b[1].1 + "\nB\n"; case 5: text = ""; case 6: text = "\n\n\n   \n"; default: text = joinSRT(b) + "\n\n\ntrailing   \n  \n" }
            tags += " misc\(kind)"
        }
        if dumpId >= 0 { if dumpKind == "SRT" && i == dumpId { print(text) } } else { print("SRT|\(i)|\(tags)|\(valid)|\(sumSRT(text))") }
    }
}
func assFmt(_ r: inout RNG) -> [String] { ["Layer", "Start", "End", "Style", "Name", "MarginL", "MarginR", "MarginV", "Effect", "Text"] }
let styleFmt = "Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding"
func styleRow(_ name: String, _ size: String) -> String { "Style: \(name),Arial,\(size),&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,2,0,2,10,10,10,1" }
func dialogue(_ r: inout RNG, _ fields: [String], _ t: Double, text: String, style: String = "Default") -> String {
    let d = 0.5 + Double(r.int(30)) / 10
    let vals: [String] = fields.map { f in switch f.lowercased() { case "layer": return "0"; case "start": return ts(t, srt: false); case "end": return ts(t + d, srt: false); case "style": return style; case "name": return ""; case "marginl", "marginr", "marginv": return "0"; case "effect": return ""; case "text": return text; default: return "x" } }
    return "Dialogue: " + vals.joined(separator: ",") }
func assText(_ r: inout RNG) -> String {
    var parts: [String] = []
    for _ in 0..<(1 + r.int(3)) { var s = sentence(&r, 1 + r.int(5)); if r.chance(20) { s = "{\\i1}" + s + "{\\i0}" }; if r.chance(10) { s = "{\\an8}" + s }; parts.append(s) }
    return parts.joined(separator: "\\N") }
func runASS(_ n: Int) {
    var r = RNG(s: 78)
    let std = ["Layer", "Start", "End", "Style", "Name", "MarginL", "MarginR", "MarginV", "Effect", "Text"]
    for i in 0..<n {
        let cat = i % 12; var tags = "c\(cat)"; var valid = 1
        var playX = "1920", playY = "1080", fsize = "48"
        var evFormat = "Format: " + std.joined(separator: ", "); var fields = std
        var nl = "\n"; var bom = false; var dl: [String] = []
        let count = 1 + r.int(6); var t = 1.0
        func addRows(_ mk: (inout RNG, Double) -> String) { for _ in 0..<count { dl.append(mk(&r, t)); t += 3 } }
        switch cat {
        case 0: addRows { rr, tt in dialogue(&rr, fields, tt, text: assText(&rr)) }; tags += " ordinary"
        case 1: // unicode text and edge spaces (R1 territory)
            let edge = r.int(7); let u = r.pick(uni)
            let texts: [(String) -> String] = [{ "\\h" + $0 }, { $0 + "\\h" }, { "\u{00A0}" + $0 }, { "\u{3000}" + $0 }, { "\u{2003}" + $0 }, { $0 + "\u{00A0}" }, { " " + $0 + " " }]
            addRows { rr, tt in dialogue(&rr, fields, tt, text: texts[edge](u + " " + rr.pick(words))) }; tags += " unicode edge\(edge)"
        case 2: nl = "\r\n"; addRows { rr, tt in dialogue(&rr, fields, tt, text: assText(&rr)) }; tags += " crlf"
        case 3: bom = true; nl = r.chance(50) ? "\r\n" : "\n"; addRows { rr, tt in dialogue(&rr, fields, tt, text: assText(&rr)) }; tags += " bom"
        case 4: addRows { rr, tt in rr.chance(30) ? "Comment: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,note" : (rr.chance(20) ? "; comment line" : dialogue(&rr, fields, tt, text: assText(&rr))) }; tags += " comments"
        case 5: fsize = r.pick(["48", "48.5", "20", "100", "12.25"]); addRows { rr, tt in dialogue(&rr, fields, tt, text: assText(&rr), style: rr.pick(["Default", "Alt"])) }; tags += " fontsize-ok"
        case 6: fields = ["Start", "End", "Style", "Text"]; evFormat = "Format: Start, End, Style, Text"; addRows { rr, tt in dialogue(&rr, fields, tt, text: assText(&rr)) }; tags += " short-format"
        case 7:
            playX = r.pick(["1920", "1920.0", "1920.5", "abc", " 1920", "-5", "0", "", "1920.", "00640", "99999999999999999999", "1e3", "640.00"]); playY = r.pick(["1080", "1080.0", "x", "480", "0.0", "-1"]); valid = (playX == "1920" || playX == "00640") && playY == "1080" || playX == "1920" ? 1 : 0
            addRows { rr, tt in dialogue(&rr, fields, tt, text: assText(&rr)) }; tags += " playres"
        case 8:
            fsize = r.pick(["nan", "inf", "-5", "0", "0x10", "48.", ".5", "1e2", "+48", "NaN", "-inf", "48.5.5", "abc", "", "0.0", "00048", "4 8"]); valid = 0
            addRows { rr, tt in dialogue(&rr, fields, tt, text: assText(&rr), style: "Default") }; tags += " fontsize"
        case 9:
            valid = 0; let kind = r.int(10)
            switch kind { case 0: fields = ["Start", "End", "Text", "Style"]; case 1: fields = ["Start", "End", "Style", "Text", "Text"]; case 2: fields = ["Start", "Start", "End", "Style", "Text"]; case 3: fields = ["Start", "End", "Style"]; case 4: fields = ["Text", "Start", "End", "Style"]; case 5: fields = ["Layer", "Start", "End", "Style", "Name", "MarginL", "MarginR", "MarginV", "Effect", "Text"]; case 6: fields = ["Start", "End", "Style", "TEXT"]; case 7: fields = ["Start", "End", "Style", "Text", "Text", "Effect"]; case 8: fields = ["Start", "End", "End", "Style", "Text"]; default: fields = ["Start", "End", "Style", "Name", "Text"] }
            evFormat = "Format: " + fields.joined(separator: kind == 6 ? ",  " : ", ") + (kind == 5 ? "," : "")
            if kind == 5 { fields = Array(fields) }
            addRows { rr, tt in dialogue(&rr, fields, tt, text: assText(&rr)) }; tags += " evfmt\(kind)"
        case 10:
            valid = 0; let kind = r.int(7)
            addRows { rr, tt in
                var d = dialogue(&rr, fields, tt, text: assText(&rr))
                switch kind { case 0: d += ","; case 1: d = d.replacingOccurrences(of: ",,", with: ",,,"); case 2: d = String(d.split(separator: ",").dropLast(3).joined(separator: ",")); case 3: d += ",,,"; case 4: d = d.replacingOccurrences(of: "Dialogue:", with: "Dialogue:  "); case 5: d = d.replacingOccurrences(of: "Dialogue:", with: "dialogue:"); default: d = "Dialogue:" + d.dropFirst(9) }
                return d }; tags += " dlg\(kind)"
        default:
            valid = 1; var rows = 0
            let big = r.chance(50)
            if big { for _ in 0..<(300 + r.int(700)) { dl.append(dialogue(&r, fields, t, text: assText(&r))); t += 1; rows += 1 } }
            else { addRows { rr, tt in dialogue(&rr, fields, tt, text: String(repeating: rr.pick(words) + ", ", count: 300 + rr.int(3000))) } }
            tags += big ? " many" : " long"
        }
        let head = ["[Script Info]", "Title: gen", "ScriptType: v4.00+", "PlayResX: \(playX)", "PlayResY: \(playY)", "", "[V4+ Styles]", styleFmt, styleRow("Default", fsize), styleRow("Alt", "30"), "", "[Events]", evFormat]
        let file = (bom ? "\u{FEFF}" : "") + (head + dl).joined(separator: nl) + nl
        if dumpId >= 0 { if dumpKind == "ASS" && i == dumpId { print(file) } } else { print("ASS|\(i)|\(tags)|\(valid)|\(sumASS(file))") }
    }
}
let args = CommandLine.arguments
if args.count > 2 && args[1] == "dump" { dumpKind = args[2]; dumpId = Int(args[3]) ?? -1 }
let isDump = dumpId >= 0
let nS = (!isDump && args.count > 1) ? Int(args[1]) ?? 2400 : 2400, nA = (!isDump && args.count > 2) ? Int(args[2]) ?? 2400 : 2400
runSRT(nS); runASS(nA)
