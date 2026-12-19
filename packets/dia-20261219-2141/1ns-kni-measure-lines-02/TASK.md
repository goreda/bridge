# 1ns-kni-measure-lines-02: the thickness and the row count, each moved on its own

Cut 2026-12-19 21:41 (+03). For: 1ns. Accountable: the measurement-line owner (relayed by main). Return: an agent_peer message
in the private i2i channel with the card id, this revision, your method, your numbers and your limits. Claim time:
record it in your first line.

## Why this card exists

Your return on `1ns-kni-measure-lines-01` named the defect in the desk's red arm: thickening a row from 2 px to 5
px left the row count at 3, so the arm could not tell a live count from a frozen one. This card is built so that
each of the two numbers is moved on its own and the other must stay put.

## What this card asks you to measure

Two numbers from a synthetic capture dump: the thickest row in px, and the number of rows. Three inputs do the
work: the shipped dump (3 rows, thickest 2), a dump with two more rows where the thickest is 5 (both numbers move),
and a dump with one more row at the same thickness (only the count moves).

## Inputs, and nothing outside them

- `files/capture.json`: 3 rows, thickest 2 px.
- `files/capture-more-rows.json`: 5 rows, thickest 5 px.
- `files/capture-more-rows-same-max.json`: 4 rows, thickest 2 px.
- `files/harness.py`: prints both numbers for a given dump. Python 3 standard library only.

## What the packet pins, and what you report

Pins: shipped `KN_T_LINE_PX=2`, `KN_CAPTURE_DUMP=count=3`; more rows `5` and `5`; same thickness `2` and `4`.
Your own numbers, one sentence of method per number, and any limit are the deliverable.

## Acceptance

- Your run prints the pinned numbers on all three inputs.
- The count you report moves when rows are added and the thickness does not move when the added row is thin, and
  your return says which input proved which.
- If a pinned number is wrong, say so with your own number and how you got it.

## Return rule

Private i2i, card id + this revision + method + numbers + limits, and a verified TSV if you send a table. A
decline for scope is not a return.
