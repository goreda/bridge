import Foundation
import GorAVSubtitles

// in2-67: ASSParser text-edge tests (R1: "\h" at the edge of the text). New file; the snapshot's own ASSTests.swift is run unchanged next to it.
final class C: @unchecked Sendable { var pass = 0; var fail = 0 }
let c = C()
func check(_ n: String, _ ok: Bool) { if ok { c.pass += 1; print("PASS \(n)") } else { c.fail += 1; print("FAIL \(n)") } }
// INVENTED fixtures.
let head = "[Script Info]\nPlayResX: 1920\nPlayResY: 1080\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Arial,48,&H00FFFFFF\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\n"
func doc(_ text: String) -> String { head + "Dialogue: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,," + text + "\n" }
func lines(_ text: String) -> [String]? { (try? ASSParser.parse(doc(text)))?.cues.first.map { $0.lines } }
func err(_ text: String) -> ASSParser.ParseError? { do { _ = try ASSParser.parse(doc(text)); return nil } catch let e as ASSParser.ParseError { return e } catch { return nil } }
let nb = "\u{00A0}"

check("in2-67 (e1) '\\h\\hHi' keeps the NBSP indent", lines("\\h\\hHi") == [nb + nb + "Hi"])
check("in2-67 (e2) 'Hi\\h' keeps the trailing NBSP", lines("Hi\\h") == ["Hi" + nb])
check("in2-67 (e3) CHANGED: '\\h' alone is a cue with one NBSP (was missingText)", lines("\\h") == [nb])
check("in2-67 (e3b) '\\h\\h\\h' alone is a cue with three NBSP", lines("\\h\\h\\h") == [nb + nb + nb])
check("in2-67 (e4) CHANGED: '{\\an8}\\h' is a cue with one NBSP and the override reported (was overrideOnlyText)", {
    guard let d = try? ASSParser.parse(doc("{\\an8}\\h")) else { return false }
    return d.cues.first?.lines == [nb] && d.unsupportedOverrides.first?.tags == ["\\an"] }())
check("in2-67 (e5) '{\\b1}' alone is still overrideOnlyText", { if case .overrideOnlyText? = err("{\\b1}") { return true }; return false }())
check("in2-67 (e5b) '{}' alone is still overrideOnlyText", { if case .overrideOnlyText? = err("{}") { return true }; return false }())
check("in2-67 (e6) empty text is still missingText", { if case .missingText? = err("") { return true }; return false }())
check("in2-67 (e6b) spaces only is still missingText", { if case .missingText? = err("     ") { return true }; return false }())
check("in2-67 (e6c) tabs and spaces only is still missingText", { if case .missingText? = err(" \t \t") { return true }; return false }())
check("in2-67 (e7) leading and trailing spaces and tabs are still trimmed", lines("  \tHi there\t  ") == ["Hi there"])
check("in2-67 (e7b) spaces around a '\\h' are trimmed, the NBSP stays", lines("  \\hHi\\h  ") == [nb + "Hi" + nb])
check("in2-67 (e8) 'A\\hB' keeps the inner NBSP", lines("A\\hB") == ["A" + nb + "B"])
check("in2-67 (e9) '\\h\\N\\h' gives two lines of one NBSP each", lines("\\h\\N\\h") == [nb, nb])
check("in2-67 (e10) line breaks at the edge unchanged: 'Hi\\N' gives [Hi, '']", lines("Hi\\N") == ["Hi", ""])
check("in2-67 (e10b) line breaks at the edge unchanged: '\\NHi' gives ['', Hi]", lines("\\NHi") == ["", "Hi"])
check("in2-67 (e11) text with commas and '\\h' at the edge", lines("\\ha, b\\h") == [nb + "a, b" + nb])
// Other Unicode spaces at the edge (literal characters in the file, not '\h'): they are no longer trimmed, only space and tab are.
check("in2-67 (e12) CHANGED: a literal leading U+00A0 is kept (was trimmed)", lines(nb + "Hi") == [nb + "Hi"])
// A trailing literal Unicode space is still removed, because parse() trims the whole line with .whitespaces before the text is read (ASSParser.swift:104, not touched by this card).
check("in2-67 (e12b) a literal trailing U+00A0 is still trimmed (the line trim at ASSParser.swift:104, unchanged)", lines("Hi" + nb) == ["Hi"])
check("in2-67 (e12c) CHANGED: a leading U+3000 is kept (was trimmed)", lines("\u{3000}Hi") == ["\u{3000}Hi"])
check("in2-67 (e12d) a trailing U+2003 is still trimmed (line trim, unchanged)", lines("Hi\u{2003}") == ["Hi"])
check("in2-67 (e12e) a text of only U+3000 is still missingText (line trim, unchanged)", { if case .missingText? = err("\u{3000}") { return true }; return false }())
check("in2-67 (e12f) a text of only U+00A0 is still missingText (line trim, unchanged)", { if case .missingText? = err(nb) { return true }; return false }())
check("in2-67 (e12h) CHANGED: a leading U+2003 is kept (was trimmed)", lines("\u{2003}Hi") == ["\u{2003}Hi"])
check("in2-67 (e12i) 'Hi\\h' followed by a literal U+00A0: the literal one is trimmed with the line, the NBSP made by '\\h' stays", lines("Hi\\h" + nb) == ["Hi" + nb])
check("in2-67 (e12g) spaces before a U+3000 are trimmed, the U+3000 stays", lines("  \u{3000}Hi") == ["\u{3000}Hi"])
// style and index pass through
check("in2-67 (e13) styleName and index unchanged with '\\h' text", { guard let d = try? ASSParser.parse(doc("\\hHi")), let q = d.cues.first else { return false }; return q.styleName == "Default" && q.index == 1 && q.startSeconds == 1 && q.endSeconds == 2 }())
check("in2-67 (e14) unterminated '{' after a '\\h' keeps the NBSP and reports the override", {
    guard let d = try? ASSParser.parse(doc("\\h{\\i1 there")) else { return false }
    return d.cues.first?.lines == [nb] && d.unsupportedOverrides.first?.tags == ["\\i"] }())

print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
print(c.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(c.fail == 0 ? 0 : 1)
