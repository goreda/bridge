# in2-175 return: sub-border-size - the outline grows the block rect on every side
Bridge tip 705a5ad2 (round 125), card read 09:57 UTC from packets/dia-20261210-1245/in2-175/TASK.md. LEDGER row CONF-global-sub-border-size (mpv.conf [global] sub-border-size=0.5).

TREE: vendored gorav package (bridge snapshot e789bae7 archive/gor/Packages/gorav). The packet's main-tip SubtitleTypography.swift is byte-identical to the vendored file (BASE-SHA256.txt verified OK against the packet copies), so the returned product file is exactly main tip + this card's change. Card base goreda/gorav main is private (auth prompt; cards forbid private trees); the newest bridge-readable trees are used and named.

EXECUTED on Linux Swift 6.0.3:
- Change: Sources/GorAVSubtitles/SubtitleTypography.swift only, all additive:
  - SubtitleBlockRect.outlined(by:) grows the rect by the border on all four sides (origin -border, dimensions +2*border). Negative or non-finite border is the typed refusal OutlineRefusal.invalidBorderSize; a grown rect that cannot be represented is .unrepresentableOutline. Zero is accepted (mpv: 0 disables outlines).
  - SubtitlePositionBounds.proposeOutlined(safe:block:border:position:) proposes the OUTLINED rect inside safe, so the outline never leaves the safe rectangle; it wraps propose's refusal as .placement(...). propose(safe:block:position:) itself is byte-untouched (measured-block semantics pinned by the in2-169 return stay intact).
  - UNIT comment in the source cites the mpv manual, Options > Subtitles, --sub-outline-size (--sub-border-size is an alias): scaled pixels - the size at a window height of 720, scaled with the window height (see --sub-font-size). The helper takes the border already in the caller's common space; the x windowHeight/720 conversion is the adapter's job (same split as sub-margin-x/y). No BLOCKED_INPUT: the manual's unit is unambiguous.
- Tests: 9 new cases (175- prefix) in the main-tip SubtitleTrackTests.swift: growth by 0.5 on each side, zero-border identity, refusals (negative, NaN, inf), placement with the outlined rect inside safe at the bottom edge (outline bottom exactly at the safe edge), placement refusals for negative and NaN. Existing cases untouched.
- Run (run.log, main-tip test file): 34 PASS, 4 FAIL, exit 1. The 4 FAILs are main's own 2b .vtt block, named by the desk for the 1150 round and re-confirmed here: "load .vtt -> 2 cues", "vtt cue times", "vtt load carries no ASS data", "autoload discovers .vtt sidecars". They need .vtt sidecar loading, which exists only on gorav main; no bridge-readable tree has it. Base gap, not a regression; all 9 card cases pass.
- Companion run (run-vendored.log): same product change with the VENDORED test file (no .vtt block): 33 PASS, 0 FAIL, ALL_CHECKS_PASS, exit 0.

NOT_RUN: the commands on goreda/gorav main itself (prerequisite: private repo access); the four .vtt rows (prerequisite: gorav main's vtt sidecar loading); gor call-site wiring (gor lane, outside the card's two files).

Files: SubtitleTypography.swift (whole changed file), SubtitleTrackTests.swift (whole changed test file, main-tip + this card's cases), run.log, run-vendored.log.
Secret scan: clean; no private tree path.
