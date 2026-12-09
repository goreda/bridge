import Foundation
import GorAVSubtitles
// in2-100: outcomes of PROPOSED row shapes, printed in the exact format of vtt-parser-tests (outcome(): ok:N or err:<tag>@<line>).
// Shapes are INVENTED inputs, inline strings; no pack file is produced.
func tag(_ e: VTTParser.VTTError) -> String {
    switch e {
    case .emptyDocument: return "emptyDocument"
    case .inputTooLarge: return "inputTooLarge"
    case .tooManyLines: return "tooManyLines"
    case .lineTooLong(let l, _): return "lineTooLong@\(l)"
    case .tooManyCues: return "tooManyCues"
    case .missingSignature(let l): return "missingSignature@\(l)"
    case .badHeader(let l): return "badHeader@\(l)"
    case .badTimingLine(let l): return "badTimingLine@\(l)"
    case .badTimestamp(let l): return "badTimestamp@\(l)"
    case .endNotAfterStart(let l): return "endNotAfterStart@\(l)"
    case .missingText(let l): return "missingText@\(l)"
    case .textContainsArrow(let l): return "textContainsArrow@\(l)"
    case .badSetting(let l): return "badSetting@\(l)"
    case .duplicateSetting(let l): return "duplicateSetting@\(l)"
    case .unknownRegion(let l): return "unknownRegion@\(l)"
    case .badRegion(let l): return "badRegion@\(l)"
    case .misplacedBlock(let l): return "misplacedBlock@\(l)"
    case .noteContainsArrow(let l): return "noteContainsArrow@\(l)"
    @unknown default: return "other"
    }
}
func outcome(_ s: String) -> String { switch VTTParser.parse(s) { case .success(let c): return "ok:\(c.count)"; case .failure(let e): return "err:" + tag(e) } }
let c1 = "00:01.000 --> 00:02.000\none\n\n", c2 = "00:03.000 --> 00:04.000\ntwo\n\n", c3 = "00:05.000 --> 00:06.000\nthree\n"
let rows: [(String, String, String)] = [
 ("p-h1-style-space", "in2-89 H1", "WEBVTT\n\nSTYLE \n::cue { color: red }\n\n" + c1 + c2 + c3),
 ("p-h1-style-tab", "in2-89 H1", "WEBVTT\n\nSTYLE\t\n::cue { color: red }\n\n" + c1 + c2 + c3),
 ("p-h1-region-space", "in2-89 H1", "WEBVTT\n\nREGION \nid:r1\n\n" + c1 + c2 + c3),
 ("p-h1-stylex-still-not-a-block", "in2-89 H1 (K)", "WEBVTT\n\nSTYLEX\n::cue { color: red }\n\n" + c1 + c2 + c3),
 ("p-h1-region-space-after-cue", "in2-89 H1 (K)", "WEBVTT\n\n" + c1 + "REGION \nid:r1\n\n" + c2 + c3),
 ("p-h2-unknown-cue-setting", "in2-89 H2", "WEBVTT\n\n00:01.000 --> 00:02.000 foo:bar align:end\none\n\n" + c2 + c3),
 ("p-h2-empty-name", "in2-89 H2", "WEBVTT\n\n00:01.000 --> 00:02.000 :bar\none\n\n" + c2 + c3),
 ("p-h2-known-bad-value-still-refused", "in2-89 H2 (K)", "WEBVTT\n\n00:01.000 --> 00:02.000 align:middle\none\n\n" + c2 + c3),
 ("p-h3-empty-payload-first", "in2-89 H3", "WEBVTT\n\n00:01.000 --> 00:02.000\n\n" + c2 + c3),
 ("p-h3-empty-payload-last-with-lf", "in2-89 H3", "WEBVTT\n\n" + c1 + c2 + "00:05.000 --> 00:06.000\n"),
 ("p-h3-empty-payload-last-no-newline", "in2-89 H3", "WEBVTT\n\n" + c1 + c2 + "00:05.000 --> 00:06.000"),
 ("p-h3-empty-payload-crlf", "in2-89 H3", "WEBVTT\r\n\r\n00:01.000 --> 00:02.000\r\n\r\n" + c2.replacingOccurrences(of: "\n", with: "\r\n")),
 ("p-92-region-lines-zero", "in2-92", "WEBVTT\n\nREGION\nid:r1 lines:0\n\n" + c1),
 ("p-92-region-lines-3", "in2-92 (K)", "WEBVTT\n\nREGION\nid:r1 lines:3\n\n" + c1),
 ("p-92-region-lines-negative", "in2-92 (K)", "WEBVTT\n\nREGION\nid:r1 lines:-1\n\n" + c1),
 ("p-92-region-lines-overflow", "in2-92 / in2-97 (open)", "WEBVTT\n\nREGION\nid:r1 lines:99999999999999999999\n\n" + c1),
 ("p-97-region-unknown-name", "in2-92 / in2-97 (open)", "WEBVTT\n\nREGION\nid:r1 colour:red\n\n" + c1),
 ("k-basic-two-cues", "control", "WEBVTT\n\n" + c1 + c2),
 ("k-missing-signature", "control", c1),
]
for (n, g, s) in rows { print("\(n)\t\(g)\t\(outcome(s))") }
