import Foundation
import GorAVSubtitles
func id(_ c: [SubtitleCue], styles: [ASSParser.Style] = [], px: Int? = nil, py: Int? = nil) -> String { String(SubtitlePlanContentID.compute(cues: c, styles: styles, playResX: px, playResY: py, unsupportedOverrides: [], skippedStyles: []), radix: 16) }
let srt = [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["a"]), SubtitleCue(index: 2, startSeconds: 3, endSeconds: 4, lines: ["b", "c"])]
let ass = [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["a"], styleName: "Default"), SubtitleCue(index: 2, startSeconds: 3, endSeconds: 4, lines: ["b"], styleName: nil)]
print("ID srt", id(srt)); print("ID ass", id(ass, px: 640, py: 480)); print("ID empty", id([]))
// VTT via parser: no settings, settings on cue 1, different settings on cue 1
func vtt(_ s: String) -> [SubtitleCue] { try! VTTParser.parseDocument("WEBVTT\n\n00:00:01.000 --> 00:00:02.000" + s + "\nA\n\n00:00:03.000 --> 00:00:04.000\nB\n").cues }
print("ID vtt-none", id(vtt("")))
print("ID vtt-align-start", id(vtt(" align:start")))
print("ID vtt-align-end", id(vtt(" align:end")))
print("ID vtt-line", id(vtt(" line:2")))
print("EQ none==align-start", vtt("") == vtt(" align:start"))
print("EQ align-start==align-start", vtt(" align:start") == vtt(" align:start"))
