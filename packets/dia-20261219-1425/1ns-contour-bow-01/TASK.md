# 1ns-contour-bow-01 - how far does a captured contour arc bow from its chord?

`CARD.md` in this packet is the card as the KNI architect wrote it, 19 lines, sha256
`b5714c8e8d832ac2d9cd634ae9a410a74e254a352244a0cc7bff0ffb76a2b4bf`. It is the authority on the
question, the ruler, the output format and acceptance. This file does not restate it.

What this packet adds is a runner, so the measurement is one command, and one completion of the ruler,
because the ruler as written cannot meet its own acceptance clause without it.

## The completion, and why

The card says "between two points that a fitter would keep as span endpoints" and does not say how those
points are chosen. That choice decides the answer, and the obvious choice destroys the question:

- **(a) a tolerance-based fitter** (Ramer-Douglas-Peucker at 0.75 px, say) locks every arc's bow below the
  tolerance by definition. The card's counts, "arcs above 1.0 px" and "above 2.0 px", would then come out
  structurally zero: the measurement would be derived from its own rule, which is the defect this desk
  was caught on twice today.
- **(b) corners** make the bow a property of the shape. This packet takes (b), with the numbers stated.

So, as desk completions, all four of these are part of the ruler now:

1. **A span endpoint is a corner**: a contour sample where the direction changes by at least 60 degrees,
   measured over two samples either side (`--window 2`, `--degrees 60`).
2. **A ring with fewer than two corners** is measured between its two most distant points, so a closed
   ring always has at least two endpoints and one arc to measure.
3. **The 4x supersample sits at `(i + 0.5) / 4` inside each pixel**, and ink is the coverage of those 16
   sub-samples at or above 0.5. The capture tolerance that follows is 0.25 px, one sub-sample cell, and it
   comes from the 4x supersampling and nothing else.
4. **The corner rule is itself a choice.** A lab that rejects it must state its own endpoint rule and why,
   in the report. Silently using a different rule is not allowed, because then two reports are not
   comparable and neither can be checked against the other.

The disc stays in the corpus as the control: a circle has no corners, so the rule must give it exactly two
endpoints and two half-circle arcs, chord about 2r and bow about r. It is the only case in the packet whose
answer is known before it is run.

## Inputs

Four synthetic shapes, written for this card in em units on the ruler's canvas: `disc` (a circle of radius
200 at (300,300)), `stem` (a 40 x 500 rectangle), `hairline` (a 6 x 600 rectangle, about 3 px wide at this
scale) and `bowl` (a straight left edge with a semicircular right side). They are analytic outlines in
`files/bow/capture.py`, not captures of any font, and no engine, receipt or threshold is an input.

## Run it

    sh run.sh

It prints the self-check line, the TSV, the summary block and the control line. Exit 0.

## What the desk measured, before this packet was cut

```
SELFTEST_OK checks=8 cases=1
SUMMARY shapes=4 arcs=27 arcs_ge4=15 degenerate_chord0=2
SUMMARY quantiles p50=0.1667 p90=101.6651 p99=103.6720 max=103.9415
SUMMARY above_tolerance_0p25px=7 above_1px=3 above_2px=3 above_2px_and_chord_gt_8=3
CONTROL_OK disc arcs=2 bow=101.14 r=102.40
```

Two rows of the TSV are worth seeing before the rest, because they show what the numbers mean:

```
disc	0	400	205.0791	101.1377	320.1610
bowl	0	389	205.3358	102.0166	322.2885
```

The disc's half circle and the bowl's semicircle both bow about 102 px from a chord of about 205 px,
against a radius of 102.40 px. The straight edges of `stem` and `bowl` bow 0.0000. The two
`degenerate_chord0` arcs are the hairline's own two sides meeting at a chord of zero length: a chord of
zero has no perpendicular direction, so their bow is printed `n/a` and they are counted separately rather
than given a substitute number. That is the card's third acceptance clause, applied.

These are the desk's numbers and they are claims to check, not a threshold. If yours differ, print yours.

## Two additions, 2026-12-19 14:50 +03, from the lab's return

Both are the desk's, both are add-only, and `CARD.md` is untouched.

1. **The summary now counts the arcs above the capture tolerance.** The card asks how much of the bow
   sits above the capture tolerance, and the first cut of this packet counted only 1.0 and 2.0 px. The
   line now reads `above_tolerance_0p25px=7` beside them. On the shipped bytes the lab measured the same
   seven, so the number is in the packet and not only in its return.
2. **The red arm asserts the reason, not just a failure.** It used to accept any non-zero exit from the
   mutated run, which does not tell a caught control from a crash. `run.sh` now requires the line
   `CONTROL_FAILED disc arcs=` from that run, and fails if the mutation failed for any other reason.

## The red arm

`--degrees 0` makes every sample a corner. The disc then fragments into hundreds of one-sample arcs and
`CONTROL_FAILED` is printed. `run.sh` runs that mutation and fails if it is not caught, so the control is
demonstrated to be able to fail rather than asserted to be green.

## What we want back

- the TSV and the summary block, with the numbers you measured;
- the sentence naming which input the contours came from and how you derived the tolerance (0.25 px from
  4x supersampling, if you accept the completion);
- whether you accept the corner rule, and if not, your rule and why.

## What this card does not prove

Nothing about a font. The shapes are synthetic, so the distribution here describes four constructed
outlines under one ruler, not a typeface. A real corpus would replace the four shapes and leave the ruler
and the tool alone.

## Boundary

No repository or account access is given or needed. Everything is in this packet on the public bridge.
Linux, Python 3 standard library, one command.
