import Foundation
import GorAVSubtitles

// in2-74: a digits-only line followed by a timing-shaped line ("-->") with an INVALID timing must be refused, not merged into the previous cue. New file; INVENTED fixtures.
final class C: @unchecked Sendable { var pass = 0; var fail = 0 }
let c = C()
func check(_ n: String, _ ok: Bool) { if ok { c.pass += 1; print("PASS \(n)") } else { c.fail += 1; print("FAIL \(n)") } }
func err(_ s: String) -> SRTParser.ParseError? { do { _ = try SRTParser.parse(s); return nil } catch let e as SRTParser.ParseError { return e } catch { return nil } }
func lines(_ s: String) -> [[String]]? { try? SRTParser.parse(s).map { $0.lines } }
func idx(_ s: String) -> [Int]? { try? SRTParser.parse(s).map { $0.index } }
func sep(_ s: String, _ line: Int) -> Bool { err(s) == .missingBlockSeparator(line: line) }
let T1 = "00:00:01,000 --> 00:00:02,000"
let T2 = "00:00:03,000 --> 00:00:04,000"
let T3 = "00:00:05,000 --> 00:00:06,000"
// (a) reproduction shapes: what the parser does with a number + broken timing and no blank line
check("in2-74 (s1) the S20 shape (valid timing) is still refused at the number line (4)", sep("1\n\(T1)\nA\n2\n\(T2)\nB\n", 4))
check("in2-74 (b1) bad timestamp (two-digit milliseconds) after a number line: refused at the number line (4), B is not absorbed", sep("1\n\(T1)\nA\n2\n00:00:03,00 --> 00:00:04,000\nB\n", 4))
check("in2-74 (b2) dot milliseconds after a number line: refused at (4)", sep("1\n\(T1)\nA\n2\n00:00:03.000 --> 00:00:04.000\nB\n", 4))
check("in2-74 (b3) end before start after a number line: refused at (4)", sep("1\n\(T1)\nA\n2\n00:00:04,000 --> 00:00:03,000\nB\n", 4))
check("in2-74 (b4) no spaces around the arrow after a number line: refused at (4)", sep("1\n\(T1)\nA\n2\n00:00:03,000-->00:00:04,000\nB\n", 4))
check("in2-74 (b5) minutes 60 (bad range) after a number line: refused at (4)", sep("1\n\(T1)\nA\n2\n00:60:03,000 --> 00:60:04,000\nB\n", 4))
check("in2-74 (b6) the number line is the FIRST text line: refused at (3)", sep("1\n\(T1)\n2\n00:00:03.000 --> 00:00:04.000\nB\n", 3))
check("in2-74 (b7) CRLF file: refused at (4)", sep("1\r\n\(T1)\r\nA\r\n2\r\n00:00:03.000 --> 00:00:04.000\r\nB\r\n", 4))
check("in2-74 (b8) CR-only file with BOM: refused at (4)", sep("\u{FEFF}1\r\(T1)\rA\r2\r00:00:03.000 --> 00:00:04.000\rB\r", 4))
check("in2-74 (b9) a later block (third) with the broken header: refused at its number line (8)", sep("1\n\(T1)\nA\n\n2\n\(T2)\nB\n3\n00:00:05.000 --> 00:00:06.000\nC\n", 8))
// unchanged: with the blank separator the broken block is refused by the timing validators, as before
check("in2-74 (u1) blank separator present, dot milliseconds: badTimestamp at the timing line (6), unchanged", err("1\n\(T1)\nA\n\n2\n00:00:03.000 --> 00:00:04.000\nB\n") == .badTimestamp(line: 6))
check("in2-74 (u2) first block with a bad timing line: badTimestamp (2), unchanged", err("1\n00:00:01.000 --> 00:00:02.000\nA\n") == .badTimestamp(line: 2))
// normal files and text
check("in2-74 (n1) normal file parses: three cues, indices [1, 2, 3]", idx("1\n\(T1)\nA\n\n2\n\(T2)\nB\n\n3\n\(T3)\nC\n") == [1, 2, 3])
check("in2-74 (n2) digits-only text followed by ordinary text stays one cue: [42, plain text]", lines("1\n\(T1)\n42\nplain text\n") == [["42", "plain text"]])
check("in2-74 (n3) digits-only last text line, blank, next block: two cues", lines("1\n\(T1)\nA\n42\n\n2\n\(T2)\nB\n") == [["A", "42"], ["B"]])
check("in2-74 (n4) digits-only text followed by a line with a single-dash arrow is text", lines("1\n\(T1)\n7\nA -> B\n") == [["7", "A -> B"]])
check("in2-74 (n5) digits-only text followed by a time-like line without an arrow is text", lines("1\n\(T1)\n7\n00:00:03,000\n") == [["7", "00:00:03,000"]])
check("in2-74 (n6) a text line containing --> that does not follow a digits-only line is text", lines("1\n\(T1)\nA --> B\n") == [["A --> B"]])
check("in2-74 (n7) digits-only text followed by a blank line and then a text-shaped block is unaffected", lines("1\n\(T1)\n42\n\n2\n\(T2)\nA --> B\n") == [["42"], ["A --> B"]])
// (d) behaviour change, the false-positive cost, named as CHANGED
check("in2-74 (f1) CHANGED: digits-only text followed by a text line that contains --> is now refused at the number line (3); before it parsed as one cue", sep("1\n\(T1)\n42\nA --> B\n", 3))
check("in2-74 (f2) CHANGED: digits-only text followed by an arrow-shaped sentence (no spaces) is refused too", sep("1\n\(T1)\n42\nfrom a-->b\n", 3))
// the failure the card describes: the merge
check("in2-74 (m1) the broken block is not absorbed: no parse result may hold two cues' worth of text in one cue", { if let l = lines("1\n\(T1)\nA\n2\n00:00:03.000 --> 00:00:04.000\nB\n") { return !l.contains { $0.count > 1 } } else { return true } }())
check("in2-74 (m2) the refusal is a typed error, no partial result", err("1\n\(T1)\nA\n2\n00:00:03.000 --> 00:00:04.000\nB\n") != nil)
// sidecar load path
func load(_ text: String) -> SubtitleTrack.Track? {
    let p = NSTemporaryDirectory() + "in2-74-\(UUID().uuidString).srt"
    try? text.write(toFile: p, atomically: true, encoding: .utf8)
    defer { try? FileManager.default.removeItem(atPath: p) }
    return try? SubtitleTrack.load(path: p)
}
check("in2-74 (l1) sidecar load of the broken-header file is refused (no track), before: one cue with the broken block as text", load("1\n\(T1)\nA\n2\n00:00:03.000 --> 00:00:04.000\nB\n") == nil)
check("in2-74 (l2) sidecar load of a normal file still gives 3 cues with running indices", load("1\n\(T1)\nA\n\n2\n\(T2)\nB\n\n3\n\(T3)\nC\n")?.cues.map { $0.index } == [1, 2, 3])
print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
print(c.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(c.fail == 0 ? 0 : 1)
