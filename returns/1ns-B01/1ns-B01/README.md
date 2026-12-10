# 1ns-B01 CONF-global-sub-font-size (BACKLOG-1NS rank 1, pulled 2026-12-10 21:09 UTC)

waiting on: typography test target file (gorav main tip; not bridge-readable), since 2026-12-10 21:09 UTC

Files:
- SubtitleTypography.swift (whole changed file; base = the row's named export
  packets/dia-20261210-1405/1ns-222/files/base-SubtitleTypography.swift, sha
  1712349e, gorav main 5cb5d9a)
- base-SubtitleTypography.swift (byte-identical export)
- B01-tests.swift (test block, NOT a whole test file: the typography target's
  test file is not on any bridge-readable tree; owner-block REQUEST file
  applies. Append to that file; helper name assumed check(_:_:), adapt if the
  target differs)

Change (pure, in the typography enum): mpvDefaultFontSize = 55.0;
FontSizeRefusal (.nonFinite / .nonPositive); configuredFontScale(_:) =
configured / 55 (mpv 30 is the fraction 30/55, never an absolute point size);
scaledFontSize(configuredSize:) = the fraction applied to the base cue size.
Zero or negative refused typed instead of a silent clamp; non-finite refused;
no clamping of positive values.

LEDGER evidence line: CONF-global-sub-font-size | M1 | mpv.conf [global]
sub-font-size=30 | gor@56181f7699d792a3a3e095caf2e807a551be46f9
archive/gor/Resources/vendor/mpv/mpv.conf:65 | R7/B1/B2/B3 | none
(snapshots/LATEST/gorav/docs/LEDGER.tsv:44).

gor call-site diff: none named by the row (the row's only gor artifact is the
vendor mpv.conf line, the configuration source). Nothing to write; NOT_RUN
n/a, stated rather than invented.

EXECUTED here: construction; the pinned value cross-checked with an
 independent evaluation (22 * 30/55 = 12.0 exactly in both multiplication
 orders; 30/55 = 0.5454545454545454). NOT_RUN: swift run of the typography
 target (no toolchain AND the target file is not bridge-readable);
prerequisite: Linux Swift 6.0.3 plus the main-tip typography test file;
goreda or in2 runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleTypography.swift B01-tests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.
