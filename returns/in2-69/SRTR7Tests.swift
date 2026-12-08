import Foundation
import GorAVSubtitles

// in2-69 (a): SRT cue text must not swallow the next block when the blank separator is missing. New file; the snapshot's SRTTests.swift runs unchanged next to it.
final class C: @unchecked Sendable { var pass = 0; var fail = 0 }
let c = C()
func check(_ n: String, _ ok: Bool) { if ok { c.pass += 1; print("PASS \(n)") } else { c.fail += 1; print("FAIL \(n)") } }
func d(_ s: String) -> Data { Data(s.utf8) }
// INVENTED fixtures.
let T1 = "00:00:01,000 --> 00:00:02,000"
let T2 = "00:00:03,000 --> 00:00:04,000"
let T3 = "00:00:05,000 --> 00:00:06,000"
func texts(_ s: String) -> [[String]]? { (try? SRTParser.parse(s))?.map { $0.lines } }
func err(_ s: String) -> SRTParser.ParseError? { do { _ = try SRTParser.parse(s); return nil } catch let e as SRTParser.ParseError { return e } catch { return nil } }
func isSep(_ e: SRTParser.ParseError?, _ line: Int) -> Bool { if case .missingBlockSeparator(let l)? = e { return l == line }; return false }

check("in2-69 (a1) the S20 shape (number + timing right after the text) is refused as missingBlockSeparator at the number line (4)", isSep(err("1\n\(T1)\nA\n2\n\(T2)\nB\n"), 4))
check("in2-69 (a1b) CRLF version: same refusal, same line", isSep(err("1\r\n\(T1)\r\nA\r\n2\r\n\(T2)\r\nB\r\n"), 4))
check("in2-69 (a1c) CR-only version: same refusal, same line", isSep(err("1\r\(T1)\rA\r2\r\(T2)\rB\r"), 4))
check("in2-69 (a1d) third block without a separator: line of the third number (8)", isSep(err("1\n\(T1)\nA\n\n2\n\(T2)\nB\n3\n\(T3)\nC\n"), 8))
check("in2-69 (a2) a normal two-cue file parses as before", texts("1\n\(T1)\nA\n\n2\n\(T2)\nB\n") == [["A"], ["B"]])
check("in2-69 (a2b) a whitespace-only line still separates blocks", texts("1\n\(T1)\nA\n   \n2\n\(T2)\nB\n") == [["A"], ["B"]])
check("in2-69 (a2c) multi-line text and a coordinate tail parse as before", texts("1\n00:00:01,000 --> 00:00:02,000 X1:1 X2:2 Y1:3 Y2:4\nA\nB\n\n2\n\(T2)\nC\n") == [["A", "B"], ["C"]])
check("in2-69 (a3) a digits-only text line not followed by a timing stays text", texts("1\n\(T1)\n42\n") == [["42"]])
check("in2-69 (a3b) digits-only text line followed by more text stays text", texts("1\n\(T1)\n42\nhello\n") == [["42", "hello"]])
check("in2-69 (a3c) digits-only text line followed by a blank line and a normal block", texts("1\n\(T1)\n42\n\n2\n\(T2)\nB\n") == [["42"], ["B"]])
check("in2-69 (a4) a timing-looking line inside text with no number line before it stays text", texts("1\n\(T1)\nA\n\(T2)\nB\n") == [["A", T2, "B"]])
check("in2-69 (a4b) a digits line followed by a timing with a dot separator (not a valid timing) stays text", texts("1\n\(T1)\n2\n00:00:03.000 --> 00:00:04.000\nB\n") == [["2", "00:00:03.000 --> 00:00:04.000", "B"]])
check("in2-69 (a4c) a digits line followed by a timing with end not after start stays text", texts("1\n\(T1)\n2\n00:00:04,000 --> 00:00:03,000\nB\n") == [["2", "00:00:04,000 --> 00:00:03,000", "B"]])
check("in2-69 (a4d) the number '0' (not a positive integer) followed by a timing stays text", texts("1\n\(T1)\n0\n\(T2)\nB\n") == [["0", T2, "B"]])
check("in2-69 (a4e) a digits line followed by a timing with trailing junk after the end stamp (coordinate tail) is refused", isSep(err("1\n\(T1)\nA\n2\n00:00:03,000 --> 00:00:04,000 X1:1 X2:2 Y1:3 Y2:4\nB\n"), 4))
check("in2-69 (a5) the first text line is a number followed by a timing (cue 1 has no text, no blank line): refused at that line (3)", isSep(err("1\n\(T1)\n2\n\(T2)\nB\n"), 3))
check("in2-69 (a5b) leading zeros '007' count as a number", isSep(err("1\n\(T1)\nA\n007\n\(T2)\nB\n"), 4))
check("in2-69 (a5c) a number line with a trailing space is not a number line (as the index check): stays text", texts("1\n\(T1)\nA\n2 \n\(T2)\nB\n") == [["A", "2 ", T2, "B"]])
check("in2-69 (a6) the existing refusals are unchanged: badIndex", { if case .badIndex(let l)? = err("x\n\(T1)\ntext\n") { return l == 1 }; return false }())
check("in2-69 (a6b) the existing refusals are unchanged: missingText at EOF", { if case .missingText(let l)? = err("1\n\(T1)\n") { return l == 3 }; return false }())
check("in2-69 (a6c) BOM and trailing blank lines unchanged", texts("\u{FEFF}1\n\(T1)\nA\n\n\n") == [["A"]])
// decoder path: the SRT packet decoder wraps the packet in a one-cue document, so a packet whose text is a number line followed by a timing-looking line is now []
func pk(_ payload: String) -> [CueOutputEvent] { EmbeddedCueDecoder(codec: .srt, header: nil).cues(payload: d(payload), pts: 5, duration: 2) }
check("in2-69 (a7) decoder: packet text 'Hello' unchanged", { if case .appeared(_, _, let q)? = pk("Hello").first { return q.lines == ["Hello"] }; return false }())
check("in2-69 (a7b) decoder: packet text '42' alone unchanged", { if case .appeared(_, _, let q)? = pk("42").first { return q.lines == ["42"] }; return false }())
check("in2-69 (a7c) CHANGED: decoder: packet text '2\\n00:00:03,000 --> 00:00:04,000' (number + valid timing) is now [] (before: a cue with those two lines)", pk("2\n\(T2)").isEmpty)

print("TOTAL PASS \(c.pass) FAIL \(c.fail)")
print(c.fail == 0 ? "ALL PASS" : "FAILURES")
fflush(nil)
exit(c.fail == 0 ? 0 : 1)
