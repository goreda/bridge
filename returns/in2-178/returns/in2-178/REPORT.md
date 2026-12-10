# in2-178 return: sub-gauss - a positive gauss radius with no blur radius changes nothing
Bridge tip 705a5ad2 (round 125), card read 09:57 UTC from packets/dia-20261210-1245/in2-178/TASK.md. LEDGER row CONF-global-sub-gauss (mpv.conf [global] sub-gauss=0).

TREE: vendored gorav package (bridge snapshot e789bae7 archive/gor/Packages/gorav). The packet's main-tip SubtitleTypography.swift is byte-identical to the vendored file (BASE-SHA256.txt verified OK), so the returned product file is exactly main tip + this card's change. Card base goreda/gorav main is private (auth prompt; cards forbid private trees); the newest bridge-readable trees are used and named.

EXECUTED on Linux Swift 6.0.3:
- The pair type and validation function: NOT in this tree yet (the in2-177 return is not integrated), so per the card the type is added once here, BYTE-IDENTICAL to the in2-177 return (verified: the block from "/// Refusal of the blur/gauss validation" onward compares equal). No second validation, no second effective-blur rule.
- The rule this card adds is already the one rule of SubtitleBlurGauss.effectiveBlur: zero unless the gauss radius is positive, so a positive gauss with blur 0 reports effective blur 0. Pinned by cases.
- Tests: 5 new cases (178- prefix) in the main-tip SubtitleTrackTests.swift, all through SubtitleBlurGauss.validated (the same function in2-177 names): gauss>0/blur=0 -> effective 0; gauss 0/blur 0 -> 0; refusal negative gauss, NaN gauss, negative blur. Existing cases untouched.
- Run (run.log, main-tip test file): 30 PASS, 4 FAIL, exit 1. The 4 FAILs are main's own 2b .vtt block ("load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars"), needing gorav main's vtt sidecar loading; no bridge-readable tree has it. Base gap, not a regression; all 5 card cases pass.
- Companion run (run-vendored.log), vendored test file: 29 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0.

NOT_RUN: the commands on goreda/gorav main itself (prerequisite: private repo access); the four .vtt rows (prerequisite: gorav main's vtt sidecar loading); gor call-site wiring (gor lane).

INTEGRATION NOTE: both this return and in2-177 carry the same byte-identical SubtitleBlurGauss block; whichever lands second adds nothing. Same dedup rule as the colour-type coupling the queue records.

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file), run.log, run-vendored.log.
Secret scan: clean; no private tree path.
