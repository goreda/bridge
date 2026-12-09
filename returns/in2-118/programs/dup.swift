import GorAVSubtitles
let s = "WEBVTT\n\nREGION\nid:r1\n\nREGION\nid:r1\n\n00:00:01.000 --> 00:00:02.000\nA\n"
do { _ = try VTTParser.parseDocument(s); print("no throw") } catch { print("L6 parser error: \(error)") }
