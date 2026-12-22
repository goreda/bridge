# implement-overlay-trace-names-fractional-and-two-edge-overflow

Project: gor. Kind: change (one rig scenario).

Base: gor 1fc31c611e

The ask, from the owner's overlay traces: the rig has no scenario that reads a transition's box rect and the screen's rect
and says which edge the overlay left, by how much. This card adds one. The scenario reads a trace TSV - one row per
transition, the box's rect and the screen's rect, fractional values allowed - and answers one line per row: `INSIDE <id>`
when the box fits, `OUTSIDE <id> <edge>=<amount> ...` with every edge it leaves named and the amount it leaves it by.

This packet carries no diff and no product source. No file here is a patch: the desk's reference scenario and the three
negative arms travel in one separate bundle on the private channel. What is here is the ask, the rects the rules are stated
over, the seven lines a correct scenario prints, the arms in words, and the checker that recomputes them.

Pre-check, as each cut carries one: the rig's scenarios at release point `393251f23` carry no rect trace and no edge report;
the desk measured the first row by hand for card 0039 and nothing in the rig does it.

## What the scenario must do

1. Name the edge and the amount for a box that leaves the screen - `top=270` for the 0039 row.
2. Name every edge a box leaves, not only the first: `two-edge-top-right` leaves the top and the right and both are named,
   and `two-edge-left-bottom` leaves the left and the bottom and both are named.
3. Treat a box that touches a boundary exactly as inside: `touch-right-exactly` is `INSIDE`.
4. Keep a fractional amount fractional: `right=220.5`, `bottom=270.25` and `left=12.5` are not rounded to whole numbers.

## What it must not break

The scenario reads the rects in the trace; it has no per-transition special case, so a new transition is a new row and not a
new branch.

## The fixture the acceptance measures

`files/fixture/rects.tsv` holds seven synthetic rows - id, the box rect, the screen rect - with fractional values in
three of them and two rows that leave two edges at once. The rows carry no provenance label and no path: every row is
constructed from rect arithmetic, and the card makes no claim about any owner trace or diag bundle. `files/fixture/expected.txt` is the seven
lines a correct scenario prints over those rows, and `expected-arm1.txt`, `expected-arm2.txt` and `expected-arm3.txt` are the
three negative arms as line sets: arm1 names the wrong edge, arm2 counts a touching boundary as outside, arm3 names only the
first edge. `files/check.py` recomputes the overflow from the rects and reads a line set against it; `files/arms.tsv` says
which check each arm line set must break and no other.

## What the lab owes

A patch that adds the scenario to the rig at release point `393251f23` - reading the same trace shape and answering the
same seven lines, rebasing and naming the new sha256 if these lines have moved - plus its own witness, the three negative
arms in the shape this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh`, which recomputes the seven lines from the rects, finds the correct line set green on every check and each arm line set red on its own check alone, and prints a receipt with zero failures; the lab's patch adds the scenario to the rig, prints the same seven lines on the same rects, and lands with its own witness green and one LEDGER row.
