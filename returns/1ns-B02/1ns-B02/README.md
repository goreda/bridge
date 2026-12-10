# 1ns-B02 CONF-global-sub-border-size (BACKLOG-1NS rank 2, pulled 2026-12-10 21:10 UTC)

waiting on: typography test target file (gorav main tip; not bridge-readable), since 2026-12-10 21:09 UTC

Files:
- SubtitleTypography.swift (whole changed file; CHAINED on 1ns-B01's changed
  file: apply B01 first, or take this whole file)
- base-SubtitleTypography.swift (B01's changed file, for the diff)
- B02-tests.swift (test block for the typography target's main-tip test file,
  which is not bridge-readable; same REQUEST file prerequisite as B01)

Change (pure): BorderSize (.none / .width(Double)) and BorderSizeRefusal
(.nonFinite / .negative); borderSize(configured:) maps 0 to the named
none case (never a zero width), positive to .width unclamped, negative and
non-finite to typed refusals.

LEDGER evidence line: CONF-global-sub-border-size | M1 | mpv.conf [global]
sub-border-size=0.5 | gor@56181f7699d792a3a3e095caf2e807a551be46f9
archive/gor/Resources/vendor/mpv/mpv.conf:70 | R7/B1/B2/B3 | none
(snapshots/LATEST/gorav/docs/LEDGER.tsv:39).

gor call-site diff: none named by the row; stated, not invented.

EXECUTED here: construction (no arithmetic to re-derive; the mapping is
direct). NOT_RUN: typography target run; prerequisite: Linux Swift 6.0.3 plus
the main-tip typography test file; goreda or in2 runs it.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)'
SubtitleTypography.swift B02-tests.swift` -> exit 1 (no matches; clean).
No private tree paths. Not pushed.
