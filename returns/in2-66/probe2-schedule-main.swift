import Foundation
import GorAVSubtitles
func mk(_ n: Int) -> [SubtitleCue] { (0..<n).map { SubtitleCue(index: $0 + 1, startSeconds: Double($0) * 0.001, endSeconds: Double($0) * 0.001 + 0.001, lines: ["x"]) } }
for n in [2_000, 4_000, 8_000, 16_000] {
    let t = Date()
    let s = SubtitleSchedule(cues: mk(n))
    print(String(format: "SubtitleSchedule(cues: %d, non-overlapping, in order): %.2fs issues=%d", n, Date().timeIntervalSince(t), s.issues.count))
    fflush(nil)
}
// size of a hostile SRT that carries that many cues
let one = "1\n00:00:00,000 --> 00:00:00,001\nx\n\n"
print("bytes per minimal SRT cue: \(one.utf8.count); cues in 1 MB: \(1_000_000 / one.utf8.count)")

let text = try! String(contentsOfFile: "hostile-1MB.srt", encoding: .utf8)
var t0 = Date()
let cues = try! SRTParser.parse(text)
print(String(format: "SRTParser.parse of the 1 MB hostile file (%d bytes): %d cues in %.2fs", text.utf8.count, cues.count, Date().timeIntervalSince(t0)))
t0 = Date()
let sched = SubtitleSchedule(cues: cues)
print(String(format: "SubtitleSchedule on those cues: %.2fs issues=%d", Date().timeIntervalSince(t0), sched.issues.count))
