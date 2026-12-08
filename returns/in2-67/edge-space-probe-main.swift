import Foundation
import GorAVSubtitles
let head = "[Events]\nFormat: Start, End, Text\n"
func show(_ s: String) -> String { "\"" + s.unicodeScalars.map { $0.value == 0x5C ? "\\\\" : ($0.value < 33 || $0.value > 126 ? "U+" + String($0.value, radix: 16, uppercase: true) : String($0)) }.joined(separator: "") + "\"" }
func run(_ text: String) -> String {
    do { let d = try ASSParser.parse(head + "Dialogue: 0:00:01.00,0:00:02.00," + text + "\n"); return d.cues[0].lines.map(show).joined(separator: " / ") }
    catch { return "refused: \(error)".replacingOccurrences(of: "(line: 3)", with: "") }
}
let chars: [(String, String)] = [("space", " "), ("tab", "\t"), ("NBSP U+00A0", "\u{00A0}"), ("U+3000", "\u{3000}"), ("U+2003", "\u{2003}"), ("backslash-h", "\\h")]
for (name, ch) in chars {
    print("| \(name) | leading | \(run(ch + "Hi")) |")
    print("| \(name) | trailing | \(run("Hi" + ch)) |")
    print("| \(name) | only | \(run(ch)) |")
}
