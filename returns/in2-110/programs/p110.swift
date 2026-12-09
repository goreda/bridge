import Foundation
import GorAVSubtitles
func vtt(_ s1: String, _ s2: String = "") -> VTTParser.Document { try! VTTParser.parseDocument("WEBVTT\n\n00:00:01.000 --> 00:00:02.000" + s1 + "\nA\n\n00:00:03.000 --> 00:00:04.000" + s2 + "\nB\n") }
func plan(_ d: VTTParser.Document) -> SubtitlePlan {
    let t = SubtitleTrack.Track(format: "vtt", cues: d.cues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil, droppedSettings: d.droppedSettings)
    return try! SubtitlePlanProducer(track: t).makePlan()
}
func show(_ n: String, _ d: VTTParser.Document) {
    let p = plan(d)
    print("\(n) | cid=\(String(p.planRevision.contentID, radix: 16)) | dropped=\(d.droppedSettings.map { "#\($0.cueIndex):\($0.names.joined(separator: "+"))" }) | findings=\(p.findings)")
}
show("V0 no settings", vtt(""))
show("V1 cue1 align:start", vtt(" align:start"))
show("V2 cue1 align:end", vtt(" align:end"))
show("V3 cue1 align:start line:2 size:50% region-none", vtt(" align:start line:2 size:50%"))
show("V4 both cues align:start", vtt(" align:start", " align:start"))
show("V5 cue2 only vertical:rl", vtt("", " vertical:rl"))
// SRT and ASS tracks through the same plan path
let srtCues = [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["a"]), SubtitleCue(index: 2, startSeconds: 3, endSeconds: 4, lines: ["b", "c"])]
let srtT = SubtitleTrack.Track(format: "srt", cues: srtCues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil)
let srtP = try! SubtitlePlanProducer(track: srtT).makePlan()
print("SRT plan cid=\(String(srtP.planRevision.contentID, radix: 16)) findings=\(srtP.findings)")
let assCues = [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["a"], styleName: "Default"), SubtitleCue(index: 2, startSeconds: 3, endSeconds: 4, lines: ["b"], styleName: nil)]
let assT = SubtitleTrack.Track(format: "ass", cues: assCues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: 640, playResY: 480)
let assP = try! SubtitlePlanProducer(track: assT).makePlan()
print("ASS plan cid=\(String(assP.planRevision.contentID, radix: 16)) findings=\(assP.findings)")
