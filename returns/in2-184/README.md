# in2-184 SIDECAR-PREFERENCE-MATCH return

Card: packets/dia-20261210-1425/in2-184/TASK.md (block dia-20261210-1425).
Base: files/base-SubtitleSidecarPlan.swift, sha256 8f387a6b... (gorav main tip
5cb5d9a), verified against the packet's BASE-SHA256.txt at intake. Byte-identical to
the 1ns-212 base export of the same file.
Bridge: tip c64db101 (round 152), last read 2026-12-10 21:05 UTC.
Host: Linux, Swift 6.0.3.

## The change (whole changed file: SubtitleSidecarPlan.swift)

1. New public enum `SubtitleSidecarMatchRule: String` { exact, regionFallback,
   defaulted } and new public struct `SubtitleSidecarPreferenceMatch` { candidate,
   rule } - the typed value the card asks to be returned beside the candidate.
2. `selectPreferred` now runs two passes: pass 1 exact tag equality over all
   preferences (the old rule, unchanged), pass 2 region fallback where a preference
   matches a tag whose lowercased primary subtag is equal (`en` matches `en-US`;
   `pt-BR` matches `pt`). Preference order, then discovery order, inside each pass.
3. The success payload carries the matched rule; fall-through to the old auto policy
   reports `.defaulted` (the auto refusal cases propagate unchanged).
4. Duplicate-tag refusal still runs before any pass; a matched candidate with an
   unsupported format is still the same `unsupportedASS` refusal. No ranking beyond
   the two passes, no network, no guessed default.

Signature note: `selectPreferred` now returns
`Result<SubtitleSidecarPreferenceMatch, SubtitleSidecarPlanRefusal>`. The card's
done-when sanctions this ("unchanged apart from the added rule value").

## Run (EXECUTED)

Command: `swift run subtitle-sidecar-plan-tests`
- Baseline (base file unchanged, main-tip test file from the 1ns-212 packet):
  11 PASS, 0 FAIL, exit 0. run-baseline.log.
- Card run (changed file + P-series): 17 PASS, 0 FAIL, exit 0 - the 11 baseline rows
  plus 6 P rows. run-card.log.
  P1 exact wins over an earlier preference's region match: PASS
  P2 en finds en-US: PASS (rule regionFallback)
  P3 pt-BR finds pt: PASS (rule regionFallback)
  P4 unrelated preference falls through, result says defaulted: PASS
  P5 duplicate tag still refused before any pass: PASS
  P6 unsupported format of the matched candidate stays unsupportedASS: PASS
  P6 in the card's numbering is the "existing cases unchanged" row: the D1-D11 rows
  are byte-identical except the two selectPreferred rows (D7, D11), whose helper now
  reads `match.candidate.path`; their expected strings are unchanged.

## Tree composition (the run tree is NOT gorav main; evidence = author-run on this tree)

Same composed tree as the in2-183 return: vendored gorav package (bridge snapshot
e789bae7) with GorAVSubtitles files replaced by main-tip bridge bytes (shas verified
against packet BASE-SHA256.txt files): SubtitleSidecarSession.swift (in2-183 base,
UNCHANGED for this card), SubtitleSidecarPlan.swift (in2-184 base + this card's delta),
SubtitleTrack.swift (in2-185 base), ASSParser.swift (in2-186 base), SubtitleSchedule.swift
(in2-187 base), SubtitlePlan.swift (1ns-220 base), SubtitleTypography.swift (1ns-222
base), SubtitleCue.swift (1ns-223 base), SubtitleCueDelivery.swift (in2-170/1ns-208
packet file). SubtitleAutoLoad.swift is the 1ns-218 base = 1ns-203 CHANGED bytes chained
forward, not pristine main - flagged. SubtitleController.swift, SubtitleCueOutput.swift,
SRTParser.swift, VTTParser.swift remain the vendored copies.
Two composition edits, not part of the return: the vendored Package.swift target
GorAVSubtitles gained "SubtitleSidecarPlan.swift" in its explicit sources list, and the
executable target `subtitle-sidecar-plan-tests` was added (the card's run contract names
it; no bridge Package.swift declares it - the main-tip Package.swift is not on the
bridge). Neither edit is a product change.

## Test file provenance (whole test file: SubtitleSidecarPlanTests.swift)

The 1ns-212 packet's copy (packets/dia-20261210-1245/1ns-212/files/.../SubtitleSidecarPlan
Tests.swift, 42 lines, the newest bridge copy of the main-tip test file; the 1ns-212
return's own F-series tests a function present only in 1ns's changed file and is not
carried). Added: the outcome/ruleOf helpers for the new payload and the P-series.

## Call sites outside the changed file (named, not edited; CALL-SITES.md rule)

None in any bridge-readable tree: `grep -rn selectPreferred Sources/` finds only the
definition in SubtitleSidecarPlan.swift and the test target.

## NOT_RUN (prerequisites named)

- macOS run: host is Linux.
- Ops run on gorav main 5cb5d9a: gorav main is private; desk/ops lane.

## Secret scan

`grep -rniE '(api[_-]?key|secret|password|token|private key)' SubtitleSidecarPlan.swift SubtitleSidecarPlanTests.swift` -> no matches, exit 1 (secret-scan.log).
