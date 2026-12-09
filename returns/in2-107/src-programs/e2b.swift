import Foundation
import GorAVSubtitles
let c = [SubtitleCue(index: 1, startSeconds: 1, endSeconds: 2, lines: ["a"])]
var st = VTTParser.CueSettings(); st.align = .end
func id(_ t: [Int: VTTParser.CueSettings]) -> String { String(SubtitlePlanContentID.compute(cues: c, styles: [], playResX: nil, playResY: nil, cueSettings: t, unsupportedOverrides: [], skippedStyles: []), radix: 16) }
print("ID empty table", id([:])); print("ID table align:end", id([1: st]))
var st2 = VTTParser.CueSettings(); st2.align = .start
print("ID table align:start", id([1: st2]))
