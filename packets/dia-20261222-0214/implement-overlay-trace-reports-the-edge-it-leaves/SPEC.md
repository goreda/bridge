# implement-overlay-trace-reports-the-edge-it-leaves

Project: gor. Kind: change (a rig scenario).

Base: gor 1fc31c611e

The ask, from the owner's overlay traces: the rig has no scenario that reads a transition's before/after rects and says
whether the overlay box left the screen. This card adds one. Input is a trace TSV - one row per transition with the box's
rect and the screen's rect; output is `INSIDE <transition>` or `OUTSIDE <transition> <edge>=<amount> ...`, one line per row,
every edge the box leaves named. The trace slice in the packet is the desk's fixture slice: the 3D zoom rail at fov 6 that keeps its midY and leaves the top
by 270 (the isolated synthetic measurement of card 0039), the same rail centred (inside), a PiP exit frame past the
right edge by 180, a windowed restore past the bottom by 120, and a frame that touches the right edge exactly (inside).

Pre-check, as each cut carries one: the rig's scenarios at release point `393251f23` carry no rect trace and no edge
report; the desk measured the first row by hand for card 0039 and nothing in the rig does it.

## What the scenario must do

1. Name the edge and the amount for a box that leaves the screen - `top=270` for the 0039 row.
2. Name every edge a box leaves, not only the first: the right and the bottom cases are separate rows and both are reported.
3. Treat a box that touches a boundary exactly as inside, and say `INSIDE` for a box that fits.

## What it must not break

The scenario reads the rects in the trace; it has no per-transition special case, so a new transition is a new row and not a
new branch.

## The package

`files/checker/overlay-trace.py` is the desk's reference scenario, run by `run.sh` over `files/fixture/traces.tsv` (five rows,
the real cases above). `files/arm1` drops the edge name, `arm2` counts a touching boundary as outside, `arm3` checks the top
edge only. `files/check.py` reads the checker for the two text properties. The trace slice carries rects only - no diag bundle,
no owner text, no path. Fixture rows: the sources are named per row in `files/fixture/traces.tsv`; the synthetic ones are
marked, and no verified owner trace exists for any of the five - the first row derives from the desk's own isolated 0039
measurement and the other four are constructed from rect arithmetic.

## What the lab owes

A patch that adds the scenario to the rig at release point `393251f23` - applicable to `1fc31c611e` for the product side,
rebasing and saying so if these lines have moved - a candidate of its own, the three negative arms in the shape this package
uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the 0039 row is `OUTSIDE ... top=270`, the right and bottom rows name their edges, the touching row is `INSIDE`, and each of the three arms shows its own diagnosis and nothing else; the lab's patch lands on the rig's release point with its LEDGER row.
