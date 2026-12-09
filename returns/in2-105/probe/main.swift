import Foundation
func t(_ name: String, _ s: String) {
  do { let d = try VTTParser.parseDocument(s); print(name, "LOAD cues=\(d.cues.count) lines0=\(d.cues.map{$0.lines.count}) skipped=\(d.skipped.map{"\($0.kind)"}) ids=\(d.cueInfo.map{$0.identifier ?? "nil"})") }
  catch { print(name, "REFUSE \(error)") }
}
t("P1 STYLE+space block", "WEBVTT\n\nSTYLE \n::cue { color: red }\n\n00:00:01.000 --> 00:00:02.000\nA\n")
t("P2 STYLE+tab block", "WEBVTT\n\nSTYLE\t\n::cue { color: red }\n\n00:00:01.000 --> 00:00:02.000\nA\n")
t("P3 STYLE foo (id)", "WEBVTT\n\nSTYLE foo\n00:00:01.000 --> 00:00:02.000\nA\n")
t("P4 STYLE alone", "WEBVTT\n\nSTYLE\n::cue { color: red }\n\n00:00:01.000 --> 00:00:02.000\nA\n")
t("P5 REGION+space", "WEBVTT\n\nREGION \nid:r1\nwidth:40%\n\n00:00:01.000 --> 00:00:02.000 region:r1\nA\n")
t("P6 REGION foo (id)", "WEBVTT\n\nREGION foo\n00:00:01.000 --> 00:00:02.000\nA\n")
t("P7 cue no text", "WEBVTT\n\n00:00:01.000 --> 00:00:02.000\n\n00:00:03.000 --> 00:00:04.000\nB\n")
t("P8 cue no text last", "WEBVTT\n\n00:00:01.000 --> 00:00:02.000\n")
