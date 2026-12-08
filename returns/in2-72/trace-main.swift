import Foundation
import GorAVSubtitles
func trace(_ name: String, _ text: String, _ clocks: [Double]) {
    print("# \(name)")
    guard let cues = try? SRTParser.parse(text) else { print("  refused"); return }
    print("  cue indices: \(cues.map { $0.index })")
    let track = SubtitleTrack.Track(format: "srt", cues: cues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil)
    var ctl = SubtitleController(); ctl.selectPrimary(track)
    var out = SubtitleCueOutput(session: 1)
    for t in clocks {
        let ev = out.sample(session: 1, clock: t, controller: ctl).map { e -> String in
            switch e { case .appeared(_, let id, let cue): return "appeared(cueIndex \(id.cueIndex), \(cue.lines.joined()))"; case .disappeared(_, let id): return "disappeared(cueIndex \(id.cueIndex))" } }
        print("  t=\(t): \(ev.isEmpty ? "no event" : ev.joined(separator: ", "))")
    }
}
trace("1ns-101: two blocks both numbered 7 (A 1-2 s, B 5-6 s)", "7\n00:00:01,000 --> 00:00:02,000\nA\n\n7\n00:00:05,000 --> 00:00:06,000\nB\n", [1.5, 5.5, 7.0])
trace("overlapping repeat: both 7, A 1-4 s, B 3-6 s", "7\n00:00:01,000 --> 00:00:04,000\nA\n\n7\n00:00:03,000 --> 00:00:06,000\nB\n", [1.5, 3.5, 6.5])
trace("file numbered 5, 6, 7", "5\n00:00:01,000 --> 00:00:02,000\nA\n\n6\n00:00:05,000 --> 00:00:06,000\nB\n\n7\n00:00:09,000 --> 00:00:10,000\nC\n", [1.5, 5.5, 9.5])
trace("normal file 1, 2", "1\n00:00:01,000 --> 00:00:02,000\nA\n\n2\n00:00:05,000 --> 00:00:06,000\nB\n", [1.5, 5.5, 7.0])
