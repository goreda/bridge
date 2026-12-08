import Foundation
import GorAVSubtitles
func load(_ name: String, _ text: String) {
    let p = NSTemporaryDirectory() + "sidecar-example.ass"
    try? text.write(toFile: p, atomically: true, encoding: .utf8)
    defer { try? FileManager.default.removeItem(atPath: p) }
    do { let t = try SubtitleTrack.load(path: p); print("\(name): loaded, \(t.cues.count) cue(s) \(t.cues.map { "\($0.lines) style=\($0.styleName ?? "nil")" }), styles=\(t.styles.map { "\($0.name):\($0.fontSize)" }), playRes=\(String(describing: t.playResX))x\(String(describing: t.playResY)), skipped=\(t.skippedStyles.map { "line \($0.line) \($0.reason)" })") }
    catch { print("\(name): refused, \(error)") }
}
let hdr = "[Script Info]\nPlayResX: 1920.0\nPlayResY: 1080\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour\nStyle: Default,Arial,48,&H00FFFFFF\n\n"
load("A Text last (usual file)", hdr + "[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\nDialogue: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,,Hello, world\n")
load("B Text not last, no comma in the text", hdr + "[Events]\nFormat: Layer, Start, End, Text, Style\nDialogue: 0,0:00:01.00,0:00:02.00,Hello,Default\n")
load("C Text not last, comma in the text", hdr + "[Events]\nFormat: Layer, Start, End, Text, Style\nDialogue: 0,0:00:01.00,0:00:02.00,Hello, world,Default\n")
load("D Text not last, no Dialogue rows", hdr + "[Events]\nFormat: Layer, Start, End, Text, Style\n")
load("E Fontsize nan", hdr.replacingOccurrences(of: ",48,", with: ",nan,") + "[Events]\nFormat: Start, End, Text\nDialogue: 0:00:01.00,0:00:02.00,Hello\n")
load("F PlayResX 1920.5", hdr.replacingOccurrences(of: "1920.0", with: "1920.5") + "[Events]\nFormat: Start, End, Text\nDialogue: 0:00:01.00,0:00:02.00,Hello\n")
