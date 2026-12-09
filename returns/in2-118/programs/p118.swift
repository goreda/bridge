import Foundation
import GorAVSubtitles
func parse(_ s: String) -> VTTParser.Document { try! VTTParser.parseDocument(s) }
func plan(_ d: VTTParser.Document) -> SubtitlePlan {
    let t = SubtitleTrack.Track(format: "vtt", cues: d.cues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil, droppedSettings: d.droppedSettings, droppedRegions: d.droppedRegions)
    return try! SubtitlePlanProducer(track: t).makePlan()
}
let cue1 = "00:00:01.000 --> 00:00:02.000", cue1r = "00:00:01.000 --> 00:00:02.000 region:r1", cue1a = "00:00:01.000 --> 00:00:02.000 align:start"
let cue2 = "00:00:03.000 --> 00:00:04.000"
func file(_ regions: String, _ c1: String) -> String { "WEBVTT\n\n" + regions + c1 + "\nA\n\n" + cue2 + "\nB\n" }
let rows: [(String, String)] = [
 ("O1 regions r1 then r2 (lines 3, 6)", file("REGION\nid:r1\n\nREGION\nid:r2\n\n", cue1)),
 ("O2 regions r2 then r1 (lines 3, 6)", file("REGION\nid:r2\n\nREGION\nid:r1\n\n", cue1)),
 ("O3 r1 (width:40%) then r2 (width:80%)", file("REGION\nid:r1\nwidth:40%\n\nREGION\nid:r2\nwidth:80%\n\n", cue1)),
 ("O4 r2 (width:80%) then r1 (width:40%)", file("REGION\nid:r2\nwidth:80%\n\nREGION\nid:r1\nwidth:40%\n\n", cue1)),
 ("L1 region r1 at line 3", file("REGION\nid:r1\n\n", cue1)),
 ("L2 region r1 at line 5 (NOTE block before)", file("NOTE x\n\nREGION\nid:r1\n\n", cue1)),
 ("L3 region r1 at line 7 (two NOTE blocks before)", file("NOTE x\n\nNOTE y\n\nREGION\nid:r1\n\n", cue1)),
 ("L4 r1 at line 3, r2 at line 6", file("REGION\nid:r1\n\nREGION\nid:r2\n\n", cue1)),
 ("L5 r1 at line 3, r2 at line 8 (NOTE between)", file("REGION\nid:r1\n\nNOTE z\n\nREGION\nid:r2\n\n", cue1)),
 ("L6 r1 twice in one file (lines 3, 6)", file("REGION\nid:r1\n\nREGION\nid:r1\n\n", cue1)),
]
for (n, s) in rows {
    guard let d = try? VTTParser.parseDocument(s) else { print("\(n) | REFUSED by parser"); continue }; let p = plan(d)
    let fk = p.findings.map { f -> String in
        switch f {
        case .droppedCueSettings(let r): return "settings\(r.map { "#\($0.cueIndex):" + $0.names.joined(separator: "+") })"
        case .droppedRegions(let r): return "regions\(r.map { "\($0.id)@\($0.line)" })"
        default: return "other" } }
    print("\(n) | cid=\(String(p.planRevision.contentID, radix: 16)) | findings=\(fk)")
}
let srtCues = [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["a"]), SubtitleCue(index: 2, startSeconds: 3, endSeconds: 4, lines: ["b", "c"])]
let srtP = try! SubtitlePlanProducer(track: SubtitleTrack.Track(format: "srt", cues: srtCues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: nil, playResY: nil)).makePlan()
print("SRT cid=\(String(srtP.planRevision.contentID, radix: 16)) findings=\(srtP.findings.count)")
let assCues = [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["a"], styleName: "Default"), SubtitleCue(index: 2, startSeconds: 3, endSeconds: 4, lines: ["b"], styleName: nil)]
let assP = try! SubtitlePlanProducer(track: SubtitleTrack.Track(format: "ass", cues: assCues, styles: [], unsupportedOverrides: [], skippedStyles: [], playResX: 640, playResY: 480)).makePlan()
print("ASS cid=\(String(assP.planRevision.contentID, radix: 16)) findings=\(assP.findings.count)")
