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
 ("R0 no region, no settings", file("", cue1)),
 ("R1 region r1 (width:40%), no settings", file("REGION\nid:r1\nwidth:40%\n\n", cue1)),
 ("R1b region r1 (width:80% lines:3), no settings", file("REGION\nid:r1\nwidth:80%\nlines:3\n\n", cue1)),
 ("R1c region r2 (width:40%), no settings", file("REGION\nid:r2\nwidth:40%\n\n", cue1)),
 ("R2 regions r1 and r2", file("REGION\nid:r1\n\nREGION\nid:r2\n\n", cue1)),
 ("R3 region r1 used by cue 1 (region:r1)", file("REGION\nid:r1\n\n", cue1r)),
 ("R6 regions r1 (used by cue 1) and r2 (unused)", file("REGION\nid:r1\n\nREGION\nid:r2\n\n", cue1r)),
 ("R7 regions r1 (cue 1) and r2 (cue 2) both used", "WEBVTT\n\nREGION\nid:r1\n\nREGION\nid:r2\n\n" + cue1r + "\nA\n\n" + cue2 + " region:r2\nB\n"),
 ("R4 no region, cue 1 align:start", file("", cue1a)),
 ("R5 region r1 unused, cue 1 align:start", file("REGION\nid:r1\n\n", cue1a)),
]
for (n, s) in rows {
    let d = parse(s); let p = plan(d)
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
