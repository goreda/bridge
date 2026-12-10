# 1ns-224 CONF-global-sub-font-size (cut 2026-12-11 00:16, packet dia-20261211-0015)

waiting on: nothing new; this card ships the snapshot copy of the test file with the provenance flag below.

Files:
- SubtitleTypography.swift (whole changed file, built on the packet base
  export, BASE-SHA256 verified: 1712349e805c0c78ec0a95ba855e7e2a3785345f36f48b6d03ee182e74c117b7)
- SubtitleControllerTests.swift (whole test file: the snapshot copy of
  Sources/subtitle-tests/SubtitleControllerTests.swift with F224-1..8
  appended. PROVENANCE FLAG: the packet ships only the product base; this
  test file is the LATEST-snapshot copy and the main tip may have drifted.
  The package declares no typography test target at the snapshot; the desk
  ran the typography-adjacent cards under subtitle-controller-tests, so the
  F224 block lands there. If the desk names a different existing target,
  the block moves verbatim.)
- base-SubtitleTypography.swift (the packet base export)
- BASE-SHA256.txt (from the packet)
- gor-callsite-224.diff.txt (one-line additive diff, NOT_RUN on macOS)

Change (pure module): the configured font size enters as its own value,
separate from scale. FontSizeRefusal with three distinguishable cases
(.zero, .negative, .nonFinite; a silent clamp would invent a size the user
did not configure), mpvDefaultFontSize = 55.0 (mpv manual default), and
renderedFontSize(configured:scale:) -> Result<Double, FontSizeRefusal>.
The existing renderedFontSize(scale:) is untouched and its scale-only
result is unchanged (F224-1, F224-2).

MAPPING (written down, not guessed at the call site): mpv treats
sub-font-size as a scaled size against its own default of 55, so the
configured value is the fraction configured/55 of that default, applied to
this module's documented 22.0-point base, then scaled. The row's 30 maps
to 22.0 * 30 / 55 = 12.0 points at scale 1.0 and 24.0 at scale 2.0,
exact in binary floating point computed as (base * configured / 55) * scale
(660 / 55 == 12.0; re-derived in Python this run).

LEDGER evidence line: CONF-global-sub-font-size | mpv.conf [global]
sub-font-size=30 | gor@56181f76 archive/gor/Resources/vendor/mpv/mpv.conf:65
(snapshots/LATEST/gorav/docs/LEDGER.tsv:44).

gor call site: NO sub-font-size launch argument exists in gor today
(verified by grep over the LATEST snapshot); the diff in
gor-callsite-224.diff.txt is therefore additive, one line next to the
existing --sub-scale line at snapshot Sources/gor/App/AppDelegate.swift:1486,
NOT_RUN on macOS (AppKit file).

Run: `swift run subtitle-controller-tests` (the package declares no
typography test target at the snapshot; stated, not invented). NOT_RUN on
this seat: no Swift toolchain here; prerequisite: Linux Swift 6.0.3, ops
runs it per the round-155 batch route. PASS/FAIL counts and exit code are
the runner's to paste.

EXECUTED here: construction, plus an independent Python re-derivation of
the mapping numbers.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleTypography.swift SubtitleControllerTests.swift` -> exit 1 (no
matches; clean). No credentials, no user data, no licensed fonts, no
private source, no private tree paths. Not pushed.

Relation to earlier desk work: this is the official cut of BACKLOG-1NS
rank 1 (that row now reads "CUT as 1ns-224"); it supersedes my B01 return
from earlier tonight. B02 and B03 are HELD by the desk (no border-size or
spacing seam in this export; they need the ASS style/renderer export), so
my B02/B03 returns are likely moot on the desk's reading; B04 and B05 were
chained on my B01's changed file and would need a rebase onto this file if
the desk still wants them.

REVISION 2 (desk round 2026-12-11 01:05, two defects, one the desk's own):

1. PRODUCT (mine): FontSizeRefusal now conforms to Error (kept String,
   Sendable, Equatable), so Result<Double, FontSizeRefusal> compiles. Same
   class of miss as B05's, caught here by the desk's run.
2. RUNNER (the desk's, per its own note): the base run had compiled this
   test file with -parse-as-library; it is a TOP-LEVEL-CODE file, so the
   right shape is RUN-COMMAND.md shape B, WITHOUT -parse-as-library.

Rebase and count: the test file is now the MIRRORED MAIN-TIP
SubtitleControllerTests.swift (sha256 4d43f22844b9ed71..., desk-verified;
adds nonisolated(unsafe)) plus the F224-1..8 block, and the helper now
counts checks so the summary prints ALL_CHECKS_PASS n=<count> (FAILURES=n
otherwise), per the rewritten RUN-COMMAND.md. The snapshot-copy provenance
flag is retired.

Run lines for ops (both runs, per the rewritten RUN-COMMAND.md):
- module, card run: swiftc -emit-module -emit-library -module-name
  GorAVSubtitles -o .build/libGorAVSubtitles.so <this return's
  SubtitleTypography.swift, sha256 in SHA256SUMS> plus the rest of
  Sources/GorAVSubtitles/*.swift
- module, base run: same glob but base-SubtitleTypography.swift
  (sha256 1712349e805c0c78ec0a95ba855e7e2a3785345f36f48b6d03ee182e74c117b7)
- runner, both runs (shape B, top-level code, NO -parse-as-library):
  swiftc -I .build -L .build -lGorAVSubtitles SubtitleControllerTests.swift
  -o .build/c224-tests && LD_LIBRARY_PATH=.build ./.build/c224-tests
- base-run red, stated per rule 3: the CARD's test file against the BASE
  product does not compile: renderedFontSize(configured:scale:) and
  FontSizeRefusal absent from base-SubtitleTypography.swift sha256
  1712349e805c0c78ec0a95ba855e7e2a3785345f36f48b6d03ee182e74c117b7. That
  compile failure IS the red; F224-1/F224-2's old-API checks cannot run
  there because the file dies as a whole.

NOT_RUN on this seat (no toolchain); ops runs both lines and pastes counts.
