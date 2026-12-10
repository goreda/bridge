# 1ns-B03 CONF-global-sub-line-spacing (BACKLOG-1NS rank 3, pulled 2026-12-10 21:10 UTC)

waiting on: typography test target file (gorav main tip; not bridge-readable), since 2026-12-10 21:09 UTC

Files:
- SubtitleTypography.swift (whole changed file; CHAINED on 1ns-B02's changed
  file: apply B01 then B02 first, or take this whole file)
- base-SubtitleTypography.swift (B02's changed file, for the diff)
- B03-tests.swift (test block for the typography target's main-tip test file,
  not bridge-readable; same REQUEST file prerequisite as B01)

Change (pure): LineSpacingRefusal (.nonFinite / .nonPositiveLineHeight /
.overlap) and lineSpacing(configured:lineHeight:) -> Result<Double,...>.
The sign is preserved (-15 stays -15); the value is refused when
lineHeight + spacing would not be positive (lines would overlap), never
clamped. UNIT, stated and cited: pixels, not scaled with frame size (libass
ass.h, ass_set_line_spacing doc comment); mpv's manual names no unit and
declares the option a float in [-1000, 1000] (mpv options.c). Both sources
observed this run via the public web (mpv master, libass master).

UNIT GAP (flagged, reviewer note): the configured spacing is in libass
pixels (not scaled with frame size) while B01's scaled style size is a
POINT size; whether a point size equals the rendered line height in those
pixels is the caller's conversion, and this module does not define it. The
lineHeight parameter is therefore contracted as "the rendered line advance
in the SAME unit as the spacing" and the combination of the row's own
values (font 30 with spacing -15) is NOT asserted here: whether it overlaps
depends on the caller's point-to-pixel mapping, which is not on any
bridge-readable tree. Test L3 pins the overlap RULE abstractly
(lineHeight 12, spacing -15) without claiming the row's real-world
combination.

LEDGER evidence line: CONF-global-sub-line-spacing | M1 | mpv.conf [global]
sub-line-spacing=-15 | gor@56181f7699d792a3a3e095caf2e807a551be46f9
archive/gor/Resources/vendor/mpv/mpv.conf:67 | R7/B1/B2/B3 | none
(snapshots/LATEST/gorav/docs/LEDGER.tsv, CONF-global-sub-line-spacing row).

gor call-site diff: none named by the row; stated, not invented.

EXECUTED here: construction; unit and range grounded in the two cited public
sources. NOT_RUN: typography target run; prerequisite: Linux Swift 6.0.3 plus
the main-tip typography test file; goreda or in2 runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleTypography.swift B03-tests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.
