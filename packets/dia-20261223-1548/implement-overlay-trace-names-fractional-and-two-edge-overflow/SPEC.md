# implement-overlay-trace-names-fractional-and-two-edge-overflow

Project: gor. Kind: change (one rig scenario).

Base: goreda/instinct 745a5905c5

The gor tree is vendored in that repo at `archive/gor`; every rig path in this packet is relative to that subtree, so
the base line needs no inference about which repo a bare tree name means.

The ask: the rig has no scenario that reads a box rect and the screen's rect and says which edge the box left, by how
much. This card adds one. The scenario reads a trace TSV - one row per transition, the box's rect and the screen's rect,
fractional values allowed - and answers one line per row: `INSIDE <id>` when the box fits, `OUTSIDE <id> <edge>=<amount> ...`
with every edge it leaves named and the amount it leaves it by.

Every row in this packet is a synthetic fixture constructed from rect arithmetic: the rows carry an id and two rects, and
the card states nothing about where a row came from.

This packet carries no diff and no product source. No file here is a patch: the desk's reference scenario and the nine
negative arms travel in one separate bundle on the private channel. What is here is the ask, the rects the rules are stated
over, the seven lines a correct scenario prints, the arms in words, and the checker that recomputes them.

Pre-check, as each cut carries one: at base `745a5905c5` (archive/gor subtree) the rig has no scenario that reads a
rect trace and no report of an overlay's edge - measured 2026-12-23 by the desk: no scenario file at that base names
a rect trace or an edge report, and the only `OUTSIDE` matches in the tree are unrelated Swift sources.

## What the scenario must do

1. Name the edge and the amount for a box that leaves the screen - `top=270` for the zoom-rail-fov6 row - and carry the
   exact amount the rects give it.
2. Name every edge a box leaves, not only the first: `two-edge-top-right` leaves the top and the right and both are named,
   and `two-edge-left-bottom` leaves the left and the bottom and both are named.
3. Name no edge the box does not leave: a row that answers `top=220.5` where only the right is overflowed is wrong even
   though the number is a real overflow of something.
4. Say `OUTSIDE` exactly when the box leaves an edge and `INSIDE` exactly when it does not, so a row that touches a
   boundary exactly is `INSIDE` and an overflowing row whose edge tokens are right but whose status says `INSIDE` is wrong.
5. Keep a fractional amount at its exact value: `right=220.5`, `bottom=270.25` and `left=12.5` are neither rounded to whole
   numbers nor rounded to a nearby fraction.
6. Answer each fixture row once: the ids are the fixture's ids, each one line, and a repeated or extra id is wrong.
7. Give no answer on no evidence: a transcript that drops a row is red on every rule here, not green on the rules it did
   not have to check.

Seven rules and nine negative arms: every mutation a rule allows has an arm - the whole-number amount and the fractional amount are measured per edge, so a mixed row is covered on both - and `files/arms.tsv` names the check each one must break.

## What it must not break

The scenario reads the rects in the trace; it has no per-transition special case, so a new transition is a new row and not a
new branch.

## The fixture the acceptance measures

`files/fixture/rects.tsv` holds seven synthetic rows - id, the box rect, the screen rect - with fractional values in several
rows and two rows that leave two edges at once. The rows carry no provenance label and no path: every row is
constructed from rect arithmetic, and no row carries a provenance label. `files/fixture/expected.txt` is the seven
lines a correct scenario prints over those rows, and `expected-arm1.txt` .. `expected-arm9.txt` are the nine negative arms as
line sets: arm1 puts a whole-number amount off by one, arm2 calls a touching boundary outside, arm3 names only the first
edge, arm4 rounds a fractional amount to a whole number, arm5 names an edge the box does not leave, arm6 leaves the edge
tokens right and changes the status, arm7 repeats a row's id, arm8 changes only the whole part on a mixed row, and arm9 adds
an edge token to a row that leaves nothing. `expected-empty.txt` is a header-only transcript: it is red on every rule. `files/check.py` recomputes the overflow from the rects and reads a line set against it; `files/arms.tsv` says
which check each arm line set must break and no other.

The wrapper's own receipt sits in the packet and records the run: the command, the sha256 of every input the
checker read, the environment, the full output and the rc. It writes nothing about this packet's own bytes - a
packet that hashed itself would change the digest it wrote - and the authoritative rig evidence is a separate
artifact, produced after the rig's push, which the receipt names instead of standing in for.

## What the lab owes

A patch that adds the scenario to the rig at release point `393251f23` - reading the same trace shape and answering the
same seven lines, rebasing and naming the new sha256 if these lines have moved - plus its own witness, the nine negative
arms in the shape this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh`, which recomputes the seven lines from the rects, finds the correct line set green on every check and each arm line set red on its own check alone, and prints a receipt with zero failures; the lab's patch adds the scenario to the rig, prints the same seven lines on the same rects, and lands with its own witness green and one LEDGER row.
