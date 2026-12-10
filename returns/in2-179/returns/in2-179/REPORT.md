# in2-179 return: sub-gray - the grayscale flag maps the style colour to luma and keeps alpha
Bridge tip 705a5ad2 (round 125), card read 09:57 UTC from packets/dia-20261210-1245/in2-179/TASK.md. LEDGER row CONF-global-sub-gray (mpv.conf [global] sub-gray=yes).

TREE: vendored gorav package (bridge snapshot e789bae7 archive/gor/Packages/gorav). The packet's main-tip SubtitleTypography.swift is byte-identical to the vendored file (BASE-SHA256.txt verified OK), so the returned product file is exactly main tip + this card's change. Card base goreda/gorav main is private (auth prompt; cards forbid private trees); the newest bridge-readable trees are used and named.

EXECUTED on Linux Swift 6.0.3:
- Change: Sources/GorAVSubtitles/SubtitleTypography.swift only, all additive:
  - SubtitleTypography.grayMap(red:green:blue:alpha:enabled:): pure transform on four Doubles (NO second colour type; the one-colour-type rule belongs to 1ns-214/215 in ASSParser.swift). Flag set: Rec.709 luma (0.2126/0.7152/0.0722, named in the card) on the three colour channels, alpha unchanged, applied == true. Flag off: colour untouched, applied == false.
  - Idempotent: an already-gray input (r == g == b) is returned exactly, so applying twice equals applying once, bit for bit (the weights sum to 1.0 in decimal, but per-product rounding is not a proof, hence the short-circuit). Pinned by case 179-idempotent.
  - Typed refusal SubGrayRefusal.componentOutOfRange for a component outside 0...1 or non-finite, validated in every mode.
- Tests: 9 new cases (179- prefix) in the main-tip SubtitleTrackTests.swift: known triple within 1e-9, alpha unchanged, applied reported, idempotent, pure-red luma, flag off untouched, refusals above 1, below 0, NaN. Existing cases untouched.
- Run (run.log, main-tip test file): 34 PASS, 4 FAIL, exit 1. The 4 FAILs are main's own 2b .vtt block ("load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars"), needing gorav main's vtt sidecar loading; no bridge-readable tree has it. Base gap, not a regression; all 9 card cases pass.
- Companion run (run-vendored.log), vendored test file: 33 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0.

NOT_RUN: the commands on goreda/gorav main itself (prerequisite: private repo access); the four .vtt rows (prerequisite: gorav main's vtt sidecar loading); gor call-site wiring (gor lane).

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file), run.log, run-vendored.log.
Secret scan: clean; no private tree path.
