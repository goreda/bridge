import Foundation
import GorAVSubtitles
let cases: [(String, String)] = [
 ("(a) Format: Start, End, Text, Text; text has a comma", "[Events]\nFormat: Start, End, Text, Text\nDialogue: 0:00:01.00,0:00:02.00,hello, world,x\n"),
 ("Format: Start, Start, End, Text", "[Events]\nFormat: Start, Start, End, Text\nDialogue: 0:00:01.00,0:00:09.00,0:00:02.00,hi\n"),
 ("Format: Start, End, End, Text", "[Events]\nFormat: Start, End, End, Text\nDialogue: 0:00:01.00,0:00:02.00,0:00:09.00,hi\n"),
 ("Format: Start, End, Style, Style, Text", "[Events]\nFormat: Start, End, Style, Style, Text\nDialogue: 0:00:01.00,0:00:02.00,One,Two,hi\n"),
 ("standard Format", "[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\nDialogue: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,,Hello, world\n"),
]
for (n, s) in cases {
    print("# \(n)")
    do { let d = try ASSParser.parse(s); print("  parsed: " + d.cues.map { "#\($0.index) \($0.startSeconds)-\($0.endSeconds) \($0.lines) style=\($0.styleName ?? "nil")" }.joined(separator: " | ")) }
    catch { print("  refused: \(error)") }
}
