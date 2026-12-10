# in2-176 return: sub-shadow-offset - the shadow rect is displaced, not grown
Bridge tip 705a5ad2 (round 125), card read 09:57 UTC from packets/dia-20261210-1245/in2-176/TASK.md. LEDGER row CONF-global-sub-shadow-offset (mpv.conf [global] sub-shadow-offset=0.3).

TREE: vendored gorav package (bridge snapshot e789bae7 archive/gor/Packages/gorav). The packet's main-tip SubtitleTypography.swift is byte-identical to the vendored file (BASE-SHA256.txt verified OK), so the returned product file is exactly main tip + this card's change. Card base goreda/gorav main is private (auth prompt; cards forbid private trees); the newest bridge-readable trees are used and named.

EXECUTED on Linux Swift 6.0.3:
- Change: Sources/GorAVSubtitles/SubtitleTypography.swift only, all additive:
  - SubtitleBlockRect.shadowed(by:) displaces the rect by the offset on both axes; width and height unchanged (displaced, never grown). Negative or non-finite offset is the typed refusal ShadowRefusal.invalidShadowOffset; an unrepresentable displaced rect is .unrepresentableShadow. Zero accepted (mpv: 0 disables shadows).
  - SubtitlePositionBounds.proposeWithShadow(safe:block:offset:position:) proposes the UNION of block and shadow inside safe, so both stay inside; wraps propose's refusal as .placement(...). propose itself byte-untouched.
  - UNIT comment cites the mpv manual, Options > Subtitles, --sub-shadow-offset: scaled pixels (see --sub-font-size). Unambiguous, no BLOCKED_INPUT.
  - JUDGMENT CALL (flagged): the manual names no DIRECTION for the displacement. Chosen: +offset on both axes (right and down in the module's upper-left-origin, +Y-down space), the ASS outline-and-shadow convention the manual references (BorderStyle=1 under --sub-border-style). One parameter; if goreda wants a different direction the change is one sign.
- Tests: 11 new cases (176- prefix) in the main-tip SubtitleTrackTests.swift: displacement on x and on y with width/height kept, zero-offset identity, refusals (negative, NaN, inf), placement keeping block+shadow inside safe at the bottom and right edges, placement refusals. Existing cases untouched.
- Run (run.log, main-tip test file): 36 PASS, 4 FAIL, exit 1. The 4 FAILs are main's own 2b .vtt block ("load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars"), needing gorav main's vtt sidecar loading; no bridge-readable tree has it. Base gap, not a regression; all 11 card cases pass.
- Companion run (run-vendored.log), vendored test file: 35 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0.

NOT_RUN: the commands on goreda/gorav main itself (prerequisite: private repo access); the four .vtt rows (prerequisite: gorav main's vtt sidecar loading); gor call-site wiring (gor lane).

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file), run.log, run-vendored.log.
Secret scan: clean; no private tree path.
