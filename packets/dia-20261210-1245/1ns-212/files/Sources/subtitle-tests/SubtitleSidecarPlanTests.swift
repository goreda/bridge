import Foundation
#if canImport(Glibc)
import Glibc
#elseif canImport(Darwin)
import Darwin
#endif
import GorAVSubtitles

// Sidecar plan refusal tests (in2-117, rows of in2-111 / D1 to D11 of in2-114):
// noSidecars, requestedTagAbsent, duplicateTag, plus two controls.
// Model tests, no FFmpeg, no files. Prints PASS/FAIL per row, exit 0/1.

func sc(_ p: String, _ t: String?, _ f: String) -> SubtitleSidecarCandidate { SubtitleSidecarCandidate(path: p, tag: t, format: f)! }
func outcome(_ r: Result<SubtitleSidecarCandidate, SubtitleSidecarPlanRefusal>) -> String {
    switch r { case .success(let c): return "success \(c.path)"; case .failure(let e): return "refusal \(e)" }
}
let scEn = sc("m.en.srt", "en", "srt"), scTr = sc("m.tr.srt", "tr", "srt"), scEx = sc("m.srt", nil, "srt")
let scEnAss = sc("m.en.ass", "en", "ass"), scEN = sc("m.EN.srt", "EN", "srt")

func runAll() -> Int {
    var failures = 0
    func check(_ name: String, _ ok: Bool) {
        print((ok ? "PASS " : "FAIL ") + name)
        if !ok { failures += 1 }
    }
    check("D1 noSidecars select(.auto, [])", outcome(SubtitleSidecarPlan.select(.auto, from: [])) == "refusal noSidecars")
    check("D2 noSidecars select(.tag en, [])", outcome(SubtitleSidecarPlan.select(.tag("en"), from: [])) == "refusal noSidecars")
    check("D3 noSidecars selectPreferred([en], [])", outcome(SubtitleSidecarPlan.selectPreferred(["en"], from: [])) == "refusal noSidecars")
    check("D4 requestedTagAbsent select(.tag de, [en, tr])", outcome(SubtitleSidecarPlan.select(.tag("de"), from: [scEn, scTr])) == "refusal requestedTagAbsent(de)")
    check("D5 tag match is case-insensitive (control)", outcome(SubtitleSidecarPlan.select(.tag("EN"), from: [scEn, scTr])) == "success m.en.srt")
    check("D6 requestedTagAbsent select(.tag en, [exact only])", outcome(SubtitleSidecarPlan.select(.tag("en"), from: [scEx])) == "refusal requestedTagAbsent(en)")
    check("D7 selectPreferred with no matching tag falls back to auto (control)", outcome(SubtitleSidecarPlan.selectPreferred(["de"], from: [scEn])) == "refusal noExactSidecar")
    check("D8 duplicateTag select(.tag en, [en.srt, en.ass])", outcome(SubtitleSidecarPlan.select(.tag("en"), from: [scEn, scEnAss])) == "refusal duplicateTag(en)")
    check("D9 duplicateTag before any selector, select(.auto, [en, EN])", outcome(SubtitleSidecarPlan.select(.auto, from: [scEn, scEN])) == "refusal duplicateTag(EN)")
    check("D10 duplicateTag even when asked tag is not the duplicate", outcome(SubtitleSidecarPlan.select(.tag("tr"), from: [scEn, scEnAss, scTr])) == "refusal duplicateTag(en)")
    check("D11 duplicateTag selectPreferred([tr], [en, en])", outcome(SubtitleSidecarPlan.selectPreferred(["tr"], from: [scEn, scEn])) == "refusal duplicateTag(en)")
    return failures
}

let failures = runAll()
print(failures == 0 ? "subtitle-sidecar-plan-tests: all pass" : "subtitle-sidecar-plan-tests: \(failures) FAIL")
exit(failures == 0 ? 0 : 1)
