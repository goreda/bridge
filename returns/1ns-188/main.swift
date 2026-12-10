import Foundation
import GorAVSubtitles

// 1ns-188 standalone harness for SubtitleSidecarPlan (card 1ns-188, lab 1ns).
// Written from snapshots/gorav-d323efd57a8056eadac9c5e96ed59cda2453168a
// Sources/GorAVSubtitles/SubtitleSidecarPlan.swift. NOT_RUN: no toolchain on this machine.
// Caller in the public tree: Sources/GorAVSubtitles/SubtitleSidecarSession.swift
// (SubtitleLoadLedger at its :27). Grep of the d323efd5 tree: no test target references
// SubtitleSidecarPlan / SubtitleSidecarSelector / SubtitleLoadLedger; the card's statement holds.

var passed = 0, failed = 0
func check(_ label: String, _ ok: Bool) { if ok { passed += 1 } else { failed += 1; print("FAIL \(label)") } }
func cand(_ path: String, _ tag: String?, _ format: String) -> SubtitleSidecarCandidate {
    SubtitleSidecarCandidate(path: path, tag: tag, format: format)!
}
let exactSrt = cand("/v/film.srt", nil, "srt")
let exactAss = cand("/v/film.ass", nil, "ass")
let enSrt = cand("/v/film.en.srt", "en", "srt")
let trSrt = cand("/v/film.tr.srt", "tr", "srt")
let enAss = cand("/v/film.en.ass", "en", "ass")

// Candidate init (:34-37)
check("C1-init-refuses-empty", SubtitleSidecarCandidate(path: "", tag: nil, format: "srt") == nil
      && SubtitleSidecarCandidate(path: "/v/x.srt", tag: nil, format: "") == nil)

// select .auto (:86-93)
check("P1-auto-exact-srt", SubtitleSidecarPlan.select(.auto, from: [enSrt, exactSrt]) == .success(exactSrt))
check("P2-auto-tagged-never-picked", SubtitleSidecarPlan.select(.auto, from: [enSrt]) == .failure(.noExactSidecar))
check("P3-auto-exact-ass-refusal", SubtitleSidecarPlan.select(.auto, from: [exactAss]) == .failure(.unsupportedASS))
check("P4-auto-srt-beats-ass", SubtitleSidecarPlan.select(.auto, from: [exactAss, exactSrt]) == .success(exactSrt))
check("P5-empty-set", SubtitleSidecarPlan.select(.auto, from: []) == .failure(.noSidecars))
// duplicate tag refused before any selector (:83-84, :136-143)
check("P6-duplicate-tag", SubtitleSidecarPlan.select(.auto, from: [enSrt, enAss]) == .failure(.duplicateTag("en")))
check("P7-duplicate-tag-path-selector", SubtitleSidecarPlan.select(.path("/v/film.en.srt"), from: [enSrt, enAss])
      == .failure(.duplicateTag("en")))
// select .path (:94-99)
check("P8-path-hit", SubtitleSidecarPlan.select(.path("/v/film.en.srt"), from: [exactSrt, enSrt]) == .success(enSrt))
check("P9-path-not-discovered", SubtitleSidecarPlan.select(.path("/v/other.srt"), from: [exactSrt])
      == .failure(.notDiscovered("/v/other.srt")))
check("P10-path-ass-refusal", SubtitleSidecarPlan.select(.path("/v/film.ass"), from: [exactAss])
      == .failure(.unsupportedASS))
// select .tag (:100-106)
check("P11-tag-case-insensitive", SubtitleSidecarPlan.select(.tag("EN"), from: [enSrt]) == .success(enSrt))
check("P12-tag-absent", SubtitleSidecarPlan.select(.tag("de"), from: [enSrt]) == .failure(.requestedTagAbsent("de")))
check("P13-tag-ass-refusal", SubtitleSidecarPlan.select(.tag("en"), from: [enAss]) == .failure(.unsupportedASS))

// selectPreferred (:119-132)
check("Q1-preference-order", SubtitleSidecarPlan.selectPreferred(["tr", "en"], from: [enSrt, trSrt]) == .success(trSrt))
check("Q2-first-in-discovery-order", SubtitleSidecarPlan.selectPreferred(["en"], from: [enSrt, exactSrt]) == .success(enSrt))
check("Q3-miss-falls-through", SubtitleSidecarPlan.selectPreferred(["de", "en"], from: [enSrt]) == .success(enSrt))
check("Q4-exhausted-is-auto", SubtitleSidecarPlan.selectPreferred(["de"], from: [exactSrt]) == .success(exactSrt))
check("Q5-empty-preferences-is-auto", SubtitleSidecarPlan.selectPreferred([], from: [exactSrt]) == .success(exactSrt))
check("Q6-matched-ass-refused-not-skipped", SubtitleSidecarPlan.selectPreferred(["en", "tr"], from: [enAss, trSrt])
      == .failure(.unsupportedASS))
check("Q7-preferred-duplicate-tag", SubtitleSidecarPlan.selectPreferred(["en"], from: [enSrt, enAss])
      == .failure(.duplicateTag("en")))

// SubtitleLoadLedger (:162-206)
var ledger = SubtitleLoadLedger()
let p1 = ledger.issue(.primary)!
check("G1-issue-honored", ledger.honors(p1) && p1.revision == 0 && p1.ticket == 1)
let p2 = ledger.issue(.primary)!
check("G2-slot-issue-supersedes", !ledger.honors(p1) && ledger.honors(p2) && p2.ticket == 2)
let s1 = ledger.issue(.secondary)!
check("G3-other-slot-untouched", ledger.honors(p2) && ledger.honors(s1) && s1.ticket == 1)
ledger.invalidateAll()
check("G4-invalidate-all", !ledger.honors(p2) && !ledger.honors(s1))
let p3 = ledger.issue(.primary)!
check("G5-reissue-after-invalidate", ledger.honors(p3) && p3.revision == 1)
ledger.close()
check("G6-close-terminal", !ledger.honors(p3) && ledger.issue(.primary) == nil && ledger.issue(.secondary) == nil)
ledger.invalidateAll()
check("G7-closed-never-revives", !ledger.honors(p3))
var ledger2 = SubtitleLoadLedger()
ledger2.close(); ledger2.close()
check("G8-close-idempotent", ledger2.closed && ledger2.issue(.primary) == nil)

print("TOTAL PASS \(passed) FAIL \(failed)")
exit(failed == 0 ? 0 : 1)
