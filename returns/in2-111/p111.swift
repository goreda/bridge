import Foundation
import GorAVSubtitles
func ass(_ events: String) -> String { "[Script Info]\nPlayResX: 640\nPlayResY: 480\n\n[Events]\n" + events }
func runASS(_ id: String, _ src: String) {
    do { let d = try ASSParser.parse(src); print("ROW \(id) | no throw, cues=\(d.cues.count)") }
    catch { print("ROW \(id) | \(error)") }
}
func runSRT(_ id: String, _ src: String) {
    do { let c = try SRTParser.parse(src); print("ROW \(id) | no throw, cues=\(c.count)") }
    catch { print("ROW \(id) | \(error)") }
}
// ASS missingEventsFormat: three throw sites
runASS("ass-a Format lacks Text", ass("Format: Start, End, Style\nDialogue: 0:00:01.00,0:00:02.00,Default\n"))
runASS("ass-b Format lacks Start", ass("Format: End, Style, Text\n"))
runASS("ass-c Text not last", ass("Format: Start, End, Text, Style\nDialogue: 0:00:01.00,0:00:02.00,hi,Default\n"))
runASS("ass-d Text named twice", ass("Format: Start, End, Text, Text\nDialogue: 0:00:01.00,0:00:02.00,hi,there\n"))
runASS("ass-ok control", ass("Format: Start, End, Style, Text\nDialogue: 0:00:01.00,0:00:02.00,Default,hi\n"))
// SRT missingBlockSeparator
runSRT("srt-a number+timing line inside text", "1\n00:00:01,000 --> 00:00:02,000\nhello\n2\n00:00:03,000 --> 00:00:04,000\nworld\n")
runSRT("srt-b same with invalid timing in next header", "1\n00:00:01,000 --> 00:00:02,000\nhello\n2\nnot --> valid\n")
runSRT("srt-c number alone, no timing after", "1\n00:00:01,000 --> 00:00:02,000\nhello\n2\nworld\n")
runSRT("srt-ok control blank line", "1\n00:00:01,000 --> 00:00:02,000\nhello\n\n2\n00:00:03,000 --> 00:00:04,000\nworld\n")
// sidecar
func c(_ p: String, _ t: String?, _ f: String) -> SubtitleSidecarCandidate { SubtitleSidecarCandidate(path: p, tag: t, format: f)! }
func sel(_ id: String, _ r: Result<SubtitleSidecarCandidate, SubtitleSidecarPlanRefusal>) {
    switch r { case .success(let x): print("ROW \(id) | success \(x.path)"); case .failure(let e): print("ROW \(id) | refusal \(e)") }
}
let en = c("m.en.srt", "en", "srt"), tr = c("m.tr.srt", "tr", "srt"), ex = c("m.srt", nil, "srt")
sel("sc-noSidecars select(.auto, [])", SubtitleSidecarPlan.select(.auto, from: []))
sel("sc-noSidecars select(.tag(en), [])", SubtitleSidecarPlan.select(.tag("en"), from: []))
sel("sc-noSidecars selectPreferred([en], [])", SubtitleSidecarPlan.selectPreferred(["en"], from: []))
sel("sc-absent select(.tag(de), [en,tr])", SubtitleSidecarPlan.select(.tag("de"), from: [en, tr]))
sel("sc-absent select(.tag(EN), [en,tr]) control", SubtitleSidecarPlan.select(.tag("EN"), from: [en, tr]))
sel("sc-absent select(.tag(en), [exact only])", SubtitleSidecarPlan.select(.tag("en"), from: [ex]))
sel("sc-absent selectPreferred([de],[en]) control", SubtitleSidecarPlan.selectPreferred(["de"], from: [en]))
sel("sc-dup select(.tag(en), [en.srt, en.ass])", SubtitleSidecarPlan.select(.tag("en"), from: [en, c("m.en.ass", "en", "ass")]))
sel("sc-dup select(.auto, [en, EN])", SubtitleSidecarPlan.select(.auto, from: [en, c("m.EN.srt", "EN", "srt")]))
sel("sc-dup select(.tag(tr), [en.srt, en.ass, tr])", SubtitleSidecarPlan.select(.tag("tr"), from: [en, c("m.en.ass", "en", "ass"), tr]))
sel("sc-dup selectPreferred([tr],[en,en])", SubtitleSidecarPlan.selectPreferred(["tr"], from: [en, en]))
