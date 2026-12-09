import Foundation
import GorAVSubtitles
// in2-98: which label inputs can the real parsers produce? Module = stack 2.
func show(_ n: String, _ f: () throws -> [SubtitleCue]) { do { print("\(n): \(try f().map { $0.lines })") } catch { print("\(n): REFUSE \(error)") } }
let ass = { (t: String) in "[Script Info]\nScriptType: v4.00+\n\n[V4+ Styles]\nFormat: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding\nStyle: Default,Arial,20,&H00FFFFFF,&H000000FF,&H00000000,&H00000000,0,0,0,0,100,100,0,0,1,2,0,2,10,10,10,1\n\n[Events]\nFormat: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text\nDialogue: 0,0:00:01.00,0:00:02.00,Default,,0,0,0,,\(t)\n" }
show("R1 ASS text \\N only") { try ASSParser.parse(ass("\\N")).cues }
show("R2 ASS text {\\b1} only") { try ASSParser.parse(ass("{\\b1}")).cues }
show("R3 ASS text {\\b1}a\\N\\Nb") { try ASSParser.parse(ass("{\\b1}a\\N\\Nb")).cues }
show("R4 ASS text spaces only") { try ASSParser.parse(ass("   ")).cues }
show("R5 SRT line of spaces then text") { try SRTParser.parse("1\n00:00:01,000 --> 00:00:02,000\n   \nhello\n") }
show("R6 SRT empty payload") { try SRTParser.parse("1\n00:00:01,000 --> 00:00:02,000\n\n2\n00:00:03,000 --> 00:00:04,000\nx\n") }
show("R7 VTT empty payload") { try VTTParser.parseThrowing("WEBVTT\n\n00:01.000 --> 00:02.000\n\n00:03.000 --> 00:04.000\nx\n") }
show("R8 VTT spaces-only payload line") { try VTTParser.parseThrowing("WEBVTT\n\n00:01.000 --> 00:02.000\n   \n\n00:03.000 --> 00:04.000\nx\n") }
show("R9 VTT tab-only payload line") { try VTTParser.parseThrowing("WEBVTT\n\n00:01.000 --> 00:02.000\n\t\n") }
