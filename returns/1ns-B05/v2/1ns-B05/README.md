# 1ns-B05 CONF-global-sub-margin-x / CONF-global-sub-margin-y (BACKLOG-1NS rank 5, pulled 2026-12-10 21:13 UTC)

waiting on: typography test target file (gorav main tip; not bridge-readable), since 2026-12-10 21:09 UTC

Files:
- SubtitleTypography.swift (whole changed file; CHAINED on 1ns-B04's changed
  file: apply B01, B02, B03 v2, B04 first, or take this whole file)
- base-SubtitleTypography.swift (B04's changed file, for the diff)
- BASE-SHA256.txt
- B05-tests.swift (test block for the typography target's main-tip test file,
  not bridge-readable; same REQUEST file prerequisite as B01)

Change (pure): one function for the margin pair, per the C merge rule (two
rows landing in the same margin function are one card). MarginRefusal
(.nonFinite, .nonPositiveExtent, .noUsableAreaX, .noUsableAreaY),
SubtitleMargins (x, y), and margins(configuredX:configuredY:screenWidth:
screenHeight:) -> Result<SubtitleMargins, MarginRefusal>.

UNIT (verified against the live mpv manual, DOCS/man/options.rst master,
fetched this run): both margins are SCALED PIXELS, each applying to BOTH
sides of its axis (left and right for x, top and bottom for y); upstream
defaults are 19 and 34. NOT percent: an earlier desk guess said percent and
was corrected before return. Never combined with any point or unscaled
pixel value here.

BOUNDARY (reported, never clamped): a margin consumes the usable extent of
an axis when twice its value reaches the screen extent on that axis, so the
boundary is screen-relative and needs caller-supplied extents in the same
scaled-pixel unit (CALLER CONTRACT, same discipline as B03 v2's lineHeight).
The row's own x=100 is NOT a boundary by itself: against a 1280x720 extent
it leaves usable area and carries (test M1). The boundary case is M2:
2x >= width refuses as .noUsableAreaX, reported, not clamped.

LEDGER evidence lines: CONF-global-sub-margin-x | mpv.conf [global]
sub-margin-x=100 | gor vendor mpv.conf:71 (snapshots/LATEST/gorav/docs/
LEDGER.tsv:49); CONF-global-sub-margin-y | mpv.conf [global] sub-margin-y=5
| gor vendor mpv.conf:72 (LEDGER.tsv:50).

gor call-site diff: none named by the row; stated, not invented.

EXECUTED here: construction. NOT_RUN: typography target run; prerequisite:
Linux Swift 6.0.3 plus the main-tip typography test file; goreda or in2
runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleTypography.swift B05-tests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.

REVISION 2 (desk run 2026-12-11 00:45: product defect, "MarginRefusal does
not conform to protocol Error" at :335:120; instruction: do not touch the
tests). PRODUCT ONLY; B05-tests.swift is byte-unchanged.

Two product fixes, both mine: (1) MarginRefusal now conforms to Error, like
every other refusal enum in this chain (Result requires it). (2) PLACEMENT:
the v1 append landed inside the SubtitlePositionBounds type instead of the
SubtitleTypography enum (my assembly error, same root cause as B04's
wrong-type note). The margins block now sits inside SubtitleTypography,
which is also what the untouched tests reference, so tests and product now
agree. Base for this revision is B04's mirrored output (7b727015...,
desk byte-checked); the B04-to-B05 chain is preserved.

Run route (G1200 answer): no typography test target exists at main tip;
verification is an ephemeral @main runner per card against the module, as
ops ran B01-B03. Run command convention: Linux Swift 6.0.3, module
GorAVSubtitles built alone, swiftc -parse-as-library -I <module dir> -L
<module dir> -lGorAVSubtitles <runner.swift> -o run && ./run. NOT_RUN here;
ops batch route.
