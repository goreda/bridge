# in2-177 return: sub-blur - the blur radius and the gauss gate
Bridge tip 705a5ad2 (round 125), card read 09:57 UTC from packets/dia-20261210-1245/in2-177/TASK.md. LEDGER row CONF-global-sub-blur (mpv.conf [global] sub-blur=0.2).

TREE: vendored gorav package (bridge snapshot e789bae7 archive/gor/Packages/gorav). The packet's main-tip SubtitleTypography.swift is byte-identical to the vendored file (BASE-SHA256.txt verified OK), so the returned product file is exactly main tip + this card's change. Card base goreda/gorav main is private (auth prompt; cards forbid private trees); the newest bridge-readable trees are used and named.

EXECUTED on Linux Swift 6.0.3:
- Change: Sources/GorAVSubtitles/SubtitleTypography.swift only, all additive:
  - SubtitleBlurGauss: one value type carrying the configured blur and gauss radii; one validation function validated(blur:gauss:) (both non-negative and finite, else the typed refusal BlurGaussRefusal.invalidRadius); one effective-blur rule effectiveBlur = zero unless the gauss radius is positive. The value reports configured and effective side by side, so no renderer re-derives the rule.
  - The card's configuration (blur 0.2, gauss 0) has effective blur zero; pinned by case 177-blur-with-gauss-0-effective-0.
  - One rule, not two: in2-178 reuses this same type and function (its return carries the byte-identical type and says so).
- Tests: 8 new cases (177- prefix) in the main-tip SubtitleTrackTests.swift: configured values reported, blur>0/gauss=0 -> effective 0, blur>0/gauss>0 -> effective = blur, blur 0 -> 0, refusals for negative blur, negative gauss, NaN blur, infinite gauss. Existing cases untouched.
- Run (run.log, main-tip test file): 33 PASS, 4 FAIL, exit 1. The 4 FAILs are main's own 2b .vtt block ("load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars"), needing gorav main's vtt sidecar loading; no bridge-readable tree has it. Base gap, not a regression; all 8 card cases pass.
- Companion run (run-vendored.log), vendored test file: 32 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0.

NOT_RUN: the commands on goreda/gorav main itself (prerequisite: private repo access); the four .vtt rows (prerequisite: gorav main's vtt sidecar loading); gor call-site wiring (gor lane).

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file), run.log, run-vendored.log.
Secret scan: clean; no private tree path.
