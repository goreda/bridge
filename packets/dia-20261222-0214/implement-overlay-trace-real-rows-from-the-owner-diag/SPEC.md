# implement-overlay-trace-real-rows-from-the-owner-diag

Project: gor. Kind: change (a rig fixture check).

Base: gor 1fc31c611e

The ask, from the owner's overlay traces: the rig has no check that reads an overlay rect against the window it is drawn in
and says whether the overlay left it. This card adds the real-row half of that check and nothing else. Input is a trace TSV
with an overlay rect and a window rect per row; output is `INSIDE <row>` or `OUTSIDE <row> <edge>=<amount> ...`, one line per
row, every edge the overlay leaves named.

**The seven rows in this packet are real.** Each is one `[MOVE]` line of the owner's diag log, from the package
`file-294fe124.bin` (sha256 `3dfa3066f7f36002e2d5713ee961877b03b62c97d8e9a532b6d6ac29e9c24cb3`), member `gor_diag.log`, and
each row names its source line in the trace's own `what` column. The rects, the mode, the fullscreen flag and the zoom are
copied as the log prints them. This package carries no left and no right overflow row: across the log's 352 `[MOVE]` lines
the overlay is never wider than the window, so the left and the right cases here are inside cases and the check measures
them as it measures any other.

Pre-check, as each cut carries one: the rig's scenarios at release point `393251f23` carry no rect check and no edge report.

## What the check must do

1. Name the edge and the amount for an overlay that leaves the window - `bottom=0.7` on the row that leaves the bottom by
   that much, `bottom=1` on the row that leaves it by one.
2. Name every edge an overlay leaves, not only the first: the zoomed row leaves the top and the bottom, and both are
   reported on its one line.
3. Say `INSIDE` for an overlay that covers the window exactly, and for one that fits inside it.

## What it must not break

The check reads the rects in the trace; it has no per-row and no per-mode special case, so a new row is a new row and not a
new branch. The overlay rect is measured from the window's own origin, as the log prints it; the window's on-screen origin
is carried in the row for provenance and is not part of the comparison.

## The package

`files/checker/overlay-trace.py` is the desk's reference check, run by `run.sh` over `files/trace/gor-diag-rects.tsv` (seven
real rows, overlay and window). `files/arm1` drops the edge name, `arm2` counts a boundary the overlay only touches as
outside, `arm3` checks the top edge only. `files/check.py` reads the checker for the two text properties.

## What the lab owes

A patch that adds the check to the rig at release point `393251f23` - applicable to `1fc31c611e` for the product side,
rebasing and saying so if these lines have moved - a candidate of its own, the three negative arms in the shape this package
uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the zoomed row names the top and the bottom, the two bottom rows name the bottom with the amount the rects give, the row whose overlay is the window exactly is `INSIDE`, the inset, half-width and letterboxed rows are `INSIDE`, and each of the three arms shows its own diagnosis and nothing else; the lab's patch lands on the rig's release point with its LEDGER row.
