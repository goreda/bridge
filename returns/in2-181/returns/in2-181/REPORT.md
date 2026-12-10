# in2-181 return: sub-shadow-color - the shadow colour, its source and its default
Bridge tip 705a5ad2 (round 125), card read 09:57 UTC from packets/dia-20261210-1245/in2-181/TASK.md. LEDGER row CONF-global-sub-shadow-color (mpv.conf [global] sub-shadow-color=0.0/0.0/0.0/0.20).

TREE: vendored gorav package (bridge snapshot e789bae7 archive/gor/Packages/gorav). The packet's main-tip SubtitleTypography.swift is byte-identical to the vendored file (BASE-SHA256.txt verified OK), so the returned product file is exactly main tip + this card's change. Card base goreda/gorav main is private (auth prompt; cards forbid private trees); the newest bridge-readable trees are used and named.

EXECUTED on Linux Swift 6.0.3:
- Change: Sources/GorAVSubtitles/SubtitleTypography.swift only, all additive:
  - SubtitleTypography.parseShadowColor(_:): the four-component "r/g/b/a" form into four Doubles (the same four-Double shape as the in2-179 gray map). NO colour type introduced: none exists in this module today (the one colour type belongs to 1ns-214/215 in ASSParser.swift), so the four Doubles stay - stated per the card.
  - SubtitleShadowColor value: four components plus the resolution SOURCE (.styleProvided / .rowDefault). resolveShadowColor(styleProvided:) validates style-provided components (typed refusal outside 0...1 or non-finite); absent falls back to the row's own default 0.0/0.0/0.0/0.20 with source rowDefault.
  - Refusals share the parser's typed route: SubColorRefusal.malformed (wrong count or unparseable) and .componentOutOfRange - the same typed-refusal convention as ASSParser.SkippedStyle "bad colour". Note: Double("nan") parses as NaN, so a "nan" component takes componentOutOfRange (non-finite), pinned by 181-parse-nan-refused.
  - Format comment cites the mpv manual, Options > Subtitles: --sub-shadow-color is an alias for --sub-back-color; see --sub-color (r/g/b/a, each 0..1).
- Tests: 8 new cases (181- prefix) in the main-tip SubtitleTrackTests.swift: parse of the row's default form; refusals for wrong count, unparseable, out-of-range, NaN; style-provided carried with source; absent falls back to the row default with source recorded; style-provided out-of-range refused. Existing cases untouched.
- Run (run.log, main-tip test file): 33 PASS, 4 FAIL, exit 1. The 4 FAILs are main's own 2b .vtt block ("load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars"), needing gorav main's vtt sidecar loading; no bridge-readable tree has it. Base gap, not a regression; all 8 card cases pass.
- Companion run (run-vendored.log), vendored test file: 32 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0.

NOT_RUN: the commands on goreda/gorav main itself (prerequisite: private repo access); the four .vtt rows (prerequisite: gorav main's vtt sidecar loading); gor call-site wiring (gor lane).

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file), run.log, run-vendored.log.
Secret scan: clean; no private tree path.
