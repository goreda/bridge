import Foundation
import GorAVSubtitles

// in2-70: a [Events] Format that names Start, End or Text more than once. New file; INVENTED fixtures.
final class C: @unchecked Sendable { var pass = 0; var fail = 0 }
let c = C()
func check(_ n: String, _ ok: Bool) { if ok { c.pass += 1; print("PASS \(n)") } else { c.fail += 1; print("FAIL \(n)") } }
func parse(_ s: String) -> ASSParser.Document? { try? ASSParser.parse(s) }
func error(_ s: String) -> ASSParser.ParseError? { do { _ = try ASSParser.parse(s); return nil } catch let e as ASSParser.ParseError { return e } catch { return nil } }
func isMissingFormat(_ e: ASSParser.ParseError?, line: Int) -> Bool { if case .missingEventsFormat(let l)? = e { return l == line }; return false }
func ev(_ format: String, _ row: String) -> String { "[Events]\nFormat: \(format)\nDialogue: \(row)\n" }

// (a) the reproduction, then the fix
let t = ev("Start, End, Text, Text", "0:00:01.00,0:00:02.00,hello, world,x")
check("in2-70 (d1) 'Start, End, Text, Text' with a comma in the text: refused as missingEventsFormat at the row's line (3)", isMissingFormat(error(t), line: 3))
check("in2-70 (d1b) the same without a comma in the text: refused too", isMissingFormat(error(ev("Start, End, Text, Text", "0:00:01.00,0:00:02.00,hello,world")), line: 3))
check("in2-70 (d1c) Text first and last: 'Text, Start, End, Text' refused", isMissingFormat(error(ev("Text, Start, End, Text", "a,0:00:01.00,0:00:02.00,b")), line: 3))
check("in2-70 (d1d) 'TEXT' and 'text' count as the same name (case-insensitive, as splitFields lowers)", isMissingFormat(error(ev("Start, End, TEXT,  text ", "0:00:01.00,0:00:02.00,a,b")), line: 3))
check("in2-70 (d2) duplicate Start left as is: 'Start, Start, End, Text' parses, the FIRST Start column wins (1.00-2.00)", { let c = parse(ev("Start, Start, End, Text", "0:00:01.00,0:00:09.00,0:00:02.00,hi"))?.cues.first; return c?.startSeconds == 1 && c?.endSeconds == 2 && c?.lines == ["hi"] }())
check("in2-70 (d2b) duplicate End left as is: 'Start, End, End, Text' parses, the FIRST End column wins (1.00-2.00)", { let c = parse(ev("Start, End, End, Text", "0:00:01.00,0:00:02.00,0:00:09.00,hi"))?.cues.first; return c?.startSeconds == 1 && c?.endSeconds == 2 && c?.lines == ["hi"] }())
check("in2-70 (d2c) duplicate Start, End AND Text together: refused because of the Text", isMissingFormat(error(ev("Start, End, Start, End, Text, Text", "0:00:01.00,0:00:02.00,0:00:03.00,0:00:04.00,a,b")), line: 3))
// unchanged behaviour
let std = ev("Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text", "0,0:00:01.00,0:00:02.00,Default,,0,0,0,,Hello, world")
check("in2-70 (u1) standard Format: cue as before, comma kept in the text", parse(std)?.cues.first?.lines == ["Hello, world"])
check("in2-70 (u2) Format Start, End, Text: cue as before", parse(ev("Start, End, Text", "0:00:01.00,0:00:02.00,a, b"))?.cues.first?.lines == ["a, b"])
check("in2-70 (u3) duplicate Format and NO Dialogue row: parses, no cues (the check runs at the row, like R2)", parse("[Events]\nFormat: Start, End, Text, Text\n")?.cues.isEmpty == true)
check("in2-70 (u4) Comment row under a duplicate Format is ignored, no refusal", parse("[Events]\nFormat: Start, End, Text, Text\nComment: 0:00:01.00,0:00:02.00,a,b\n")?.cues.isEmpty == true)
check("in2-70 (u5) duplicate Style column is NOT refused (left as is, reported): first Style column wins", parse(ev("Start, End, Style, Style, Text", "0:00:01.00,0:00:02.00,One,Two,hi"))?.cues.first?.styleName == "One")
check("in2-70 (u6) duplicate Name column is not refused (the parser never reads Name)", parse(ev("Start, End, Name, Name, Text", "0:00:01.00,0:00:02.00,a,b,hi"))?.cues.first?.lines == ["hi"])
check("in2-70 (u7) the later good Format fixes the refusal: bad Format, good Format, row: cue", parse("[Events]\nFormat: Start, End, Text, Text\nFormat: Start, End, Text\nDialogue: 0:00:01.00,0:00:02.00,ok\n")?.cues.first?.lines == ["ok"])
check("in2-70 (u8) good Format, then a bad duplicate Format, then a row: refused at the row (line 4)", isMissingFormat(error("[Events]\nFormat: Start, End, Text\nFormat: Start, End, Text, Text\nDialogue: 0:00:01.00,0:00:02.00,a,b\n"), line: 4))
check("in2-70 (u9) a missing field is still reported at the Format line (unchanged): 'Start, Text'", isMissingFormat(error("[Events]\nFormat: Start, Text\nDialogue: 0:00:01.00,a\n"), line: 2))
check("in2-70 (u10) Text not last is still refused by R2 (in2-68): 'Start, End, Text, Style'", isMissingFormat(error(ev("Start, End, Text, Style", "0:00:01.00,0:00:02.00,a,Default")), line: 3))
// sidecar path
func loadSidecar(_ text: String) -> (ok: Bool, err: String) {
    let p = NSTemporaryDirectory() + "in2-70-sidecar-\(UUID().uuidString).ass"
    try? text.write(toFile: p, atomically: true, encoding: .utf8)
    defer { try? FileManager.default.removeItem(atPath: p) }
    do { _ = try SubtitleTrack.load(path: p); return (true, "") } catch { return (false, "\(error)") }
}
check("in2-70 (s1) CHANGED: sidecar .ass with 'Start, End, Text, Text' and a Dialogue row no longer loads (before: loaded, first Text slice, tail dropped)", { let r = loadSidecar(t); return !r.ok && r.err.contains("missingEventsFormat") }())
check("in2-70 (s2) sidecar .ass with a standard Format still loads", loadSidecar(std).ok)
print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
print(c.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(c.fail == 0 ? 0 : 1)
