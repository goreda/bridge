import Foundation
import GorAVSubtitles
// in2-77 item (d): real-looking sidecars. Prints cue summary or error for the parser under test.
let head = "[Script Info]\nScriptType: v4.00+\nPlayResX: 1920\nPlayResY: 1080\n\n"
let sFmt = "Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding"
let sRow = "Default,Arial,48,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,2,0,2,10,10,10,1"
func styles(_ fmt: String, _ row: String) -> String { "[V4+ Styles]\nFormat: \(fmt)\nStyle: \(row)\n\n" }
let evFull = "Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text"
let dFull = "Dialogue: 0,0:00:01.00,0:00:02.50,Default,Actor,0,0,0,,Hello, world\\Nsecond {\\i1}line{\\i0}\n"
let cases: [(String, String)] = [
 ("D1 full 10-field Format, ordinary rows", head + styles(sFmt, sRow) + "[Events]\nFormat: \(evFull)\n" + dFull + "Dialogue: 0,0:00:03.00,0:00:04.00,Default,,0,0,0,,Two\n"),
 ("D2 Event Format trailing comma, Dialogue 10 fields", head + styles(sFmt, sRow) + "[Events]\nFormat: \(evFull),\n" + dFull),
 ("D3 Event Format trailing comma, Dialogue 11 fields (trailing comma)", head + styles(sFmt, sRow) + "[Events]\nFormat: \(evFull),\nDialogue: 0,0:00:01.00,0:00:02.50,Default,Actor,0,0,0,,Hello,\n"),
 ("D4 Event Format normal, Dialogue ends with comma", head + styles(sFmt, sRow) + "[Events]\nFormat: \(evFull)\nDialogue: 0,0:00:01.00,0:00:02.50,Default,Actor,0,0,0,,Hello,\n"),
 ("D5 Style Format trailing comma, Style row trailing comma", head + styles(sFmt + ",", sRow + ",") + "[Events]\nFormat: \(evFull)\n" + dFull),
 ("D6 Style Format trailing comma only", head + styles(sFmt + ",", sRow) + "[Events]\nFormat: \(evFull)\n" + dFull),
 ("D7 aegisub-style Fontsize 48.5", head + styles(sFmt, sRow.replacingOccurrences(of: ",48,", with: ",48.5,")) + "[Events]\nFormat: \(evFull)\n" + dFull),
 ("D8 CRLF + BOM file", "\u{FEFF}" + (head + styles(sFmt, sRow) + "[Events]\nFormat: \(evFull)\n" + dFull).replacingOccurrences(of: "\n", with: "\r\n")),
 ("D9 Comment + blank Text dialogue", head + styles(sFmt, sRow) + "[Events]\nFormat: \(evFull)\nComment: 0,0:00:00.00,0:00:01.00,Default,,0,0,0,,note\n" + dFull + "Dialogue: 0,0:00:05.00,0:00:06.00,Default,,0,0,0,,\n"),
]
func esc(_ s: String) -> String { s.unicodeScalars.map { $0.value < 0x20 || $0.value > 0x7e ? "\\u{\(String($0.value, radix: 16))}" : String($0) }.joined() }
for (n, t) in cases {
  do { let d = try ASSParser.parse(t)
    print(n, "=> OK", d.cues.count, "cues", d.cues.map { "[\($0.startSeconds)-\($0.endSeconds)|\($0.styleName ?? "-")|" + $0.lines.map(esc).joined(separator: "¦") + "]" }.joined(), "styles", d.styles.map { "\($0.name):\($0.fontSize)" })
  } catch { print(n, "=> ERR", error) }
}
