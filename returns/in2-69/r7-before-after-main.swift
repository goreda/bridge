import Foundation
import GorAVSubtitles
let cases: [(String, String)] = [
 ("S20 shape: number + timing right after text, no blank line", "1\n00:00:01,000 --> 00:00:02,000\nhello\n2\n00:00:03,000 --> 00:00:04,000\nworld\n"),
 ("digits-only text line, next line is plain text (real text)", "1\n00:00:01,000 --> 00:00:02,000\nroom\n101\nis open\n\n"),
 ("digits-only last text line, then blank, then a normal cue", "1\n00:00:01,000 --> 00:00:02,000\nthe year\n1999\n\n2\n00:00:03,000 --> 00:00:04,000\nnext\n"),
 ("digits line then a timing-looking line (real text shape)", "1\n00:00:01,000 --> 00:00:02,000\nthe train leaves at\n9\n00:00:30,000 --> 00:00:40,000 is not a time\n\n"),
 ("normal file", "1\n00:00:01,000 --> 00:00:02,000\nhi\n\n2\n00:00:03,000 --> 00:00:04,000\nthere\n"),
]
for (name, text) in cases {
    print("# \(name)")
    do { let c = try SRTParser.parse(text); print("  parsed \(c.count) cue(s): " + c.map { "#\($0.index) \($0.lines.map { "[\($0)]" }.joined())" }.joined(separator: " ")) }
    catch { print("  refused: \(error)") }
}
