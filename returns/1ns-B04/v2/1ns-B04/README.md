# 1ns-B04 CONF-global-sub-spacing (BACKLOG-1NS rank 4, pulled 2026-12-10 21:11 UTC)

waiting on: typography test target file (gorav main tip; not bridge-readable), since 2026-12-10 21:09 UTC

Files:
- SubtitleTypography.swift (whole changed file; CHAINED on 1ns-B03's changed
  file: apply B01, B02, B03 first, or take this whole file)
- base-SubtitleTypography.swift (B03 v2's changed file, for the diff)
- B04-tests.swift (test block for the typography target's main-tip test file,
  not bridge-readable; same REQUEST file prerequisite as B01)

Change (pure): LetterSpacingRefusal (.nonFinite) and
letterSpacing(configured:) -> Result<Double,...>, a seam separate from
lineSpacing (own entry point, no lineHeight input, no overlap rule: negative
letter spacing is a real setting). Sign preserved: -0.25 stays -0.25.
Unit: mpv names none (options.c declares a float); carried uninterpreted,
stated rather than invented.

LEDGER evidence line: CONF-global-sub-spacing | M1 | mpv.conf [global]
sub-spacing=-0.25 | gor@56181f7699d792a3a3e095caf2e807a551be46f9
archive/gor/Resources/vendor/mpv/mpv.conf:66 | R7/B1/B2/B3 | none
(snapshots/LATEST/gorav/docs/LEDGER.tsv:53).

gor call-site diff: none named by the row; stated, not invented.

EXECUTED here: construction. NOT_RUN: typography target run; prerequisite:
Linux Swift 6.0.3 plus the main-tip typography test file; goreda or in2
runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleTypography.swift B04-tests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.

REVISION 2 (desk run 2026-12-11 00:45, test-side revise: "B04 letterSpacing
is SubtitlePositionBounds.letterSpacing(configured:) at
SubtitleTypography.swift:292, inside the type that starts at :213, not a
member of SubtitleTypography"). TEST FRAGMENT ONLY, scoped per the
coordinator: the product file is byte-identical to the mirrored return the
desk ran (7b727015...), and the K block now calls the actual API,
SubtitlePositionBounds.letterSpacing. No product change is folded into
this card.

PLACEMENT FLAG (separate, for the desk, not folded in): with B05 v2 moving
margins into SubtitleTypography, letterSpacing now sits in
SubtitlePositionBounds while its sibling spacing APIs sit in
SubtitleTypography. If the desk wants the typography API surface
consistent, moving letterSpacing is a one-block product move plus this
fragment's qualifier; say the word and it ships as its own revise.

Run route (G1200 answer): no typography test target exists at main tip;
verification is an ephemeral @main runner per card against the module.
Run command convention: Linux Swift 6.0.3, module GorAVSubtitles built
alone, swiftc -parse-as-library -I <module dir> -L <module dir>
-lGorAVSubtitles <runner.swift> -o run && ./run. NOT_RUN here; ops batch
route.
