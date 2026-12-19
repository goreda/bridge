# 1ns-span-deviation-audit-01 - the cap that was not the cap in force, the side that was a guess, and the defect the audit found in our own contour

Three things, and the third was found by the fix for the first. All of them are in the tool and in the corpus
this line has been shipping.

## Defect one: the reported span length was the short way round

The derivation reported `max_arc` as the length of the **shorter** way between a span's endpoints, even when
the span addressed the longer one. On this corpus that made the cap look enforced when it was not: at a
16-unit cap two spans were reported as 24.1250 px and 18.2500 px, so a reader could see a cap of 16 sitting
beside a span of 24 and not know which was wrong. The reported length is now the length of the arc the span
actually names, and every derivation prints an audit:

```
DERIVE caps max_arc=16.00 max_ratio=1.45 total_spans=98 duplicates_total=0 spans_over_cap=0
```

`spans_over_cap` is the number of spans whose own arc is longer than the cap in force. On a correct corpus it
is zero, and when it is not, the corpus says so instead of the number being quietly wrong.

## Defect two: the side was a middle sample, not a range

The side of a span was carried as the coordinate of the arc's midpoint, and the measurement took the arc
whose midpoint sat nearer that point. Two arcs of equal length put their midpoints in different places, so the
rule worked, but it worked by a proximity test where an exact answer exists, and a tie in that test is a
guess. The side is now the arc's **sample range**: `i0` and `i1`, the indices the arc starts and ends at, in
the order the contour is walked. An index range names one arc exactly, so two arcs of equal length are two
spans with no tie to break, and a span row is `glyph, contour, x1, y1, x2, y2, i0, i1`. Six-column rows still
read and mean the shorter arc.

## The defect the audit then found, in our own contour

With `spans_over_cap` in place, the 16-unit run reported two spans over the cap on this corpus. They were not
a rule failure: our own capture never sampled a contour's **closing segment**, so each contour ended with one
long unsampled jump from its last point back to its first. On the two `e` contours those jumps were 24.125 px
and 18.25 px, and a jump with two points cannot be cut by any cap.

The capture now samples the closing segment like any other line. The contour in this packet is therefore not
the one the earlier cards carried: 3,319 points instead of 3,237, and its sha256 is
`154c8dcb840dda4542f7c30aa654fe7096a12e27931325df5afa61eb64902928`. The superseded contour is kept here as
`record/superseded-unsampled-contours.tsv`, so the defect can be reproduced rather than described, and the run
asserts that it shows exactly two spans over a 16-unit cap.

## The line that invalidates the earlier numbers

The side card published 57 spans with `p50=3.1048 p90=6.6974 p99=8.3825 max=8.6373`, and the cap card
published 97/57/51 spans at caps 16/32/64. Both were measured on the contour with the unsampled closing
segments, and the cap card's derivation line carried the short-way-round length, so both are withdrawn. On the
corrected contour, at the default 32-unit cap: `SPANS total=59 measurable=59`, `DUPLICATES pairs=0 unique=59`,
`BOW quantiles p50=3.0155 p90=5.6479 p99=8.1755 max=8.1824`, with 46 spans above 1 px, 39 above
2 px and 16 above 4 px. At caps 16 and 64 the corrected corpus gives 98 and 53 spans, with medians
0.9032 and 3.1431 px, and `spans_over_cap=0` at every cap.

## The full run

```
SELFTEST_OK checks=8 cases=3
DERIVE glyph=a contour=0 points=510 corners=7 spans=10 duplicates=0 max_arc=30.3986
DERIVE glyph=a contour=1 points=147 corners=1 spans=2 duplicates=0 max_arc=26.5271
DERIVE glyph=e contour=0 points=494 corners=4 spans=8 duplicates=0 max_arc=24.7809
DERIVE glyph=e contour=1 points=136 corners=2 spans=3 duplicates=0 max_arc=18.2500
DERIVE glyph=g contour=0 points=608 corners=6 spans=13 duplicates=0 max_arc=19.3623
DERIVE glyph=g contour=1 points=235 corners=0 spans=4 duplicates=0 max_arc=19.0858
DERIVE glyph=o contour=0 points=377 corners=0 spans=4 duplicates=0 max_arc=26.9940
DERIVE glyph=o contour=1 points=243 corners=0 spans=4 duplicates=0 max_arc=19.1374
DERIVE glyph=s contour=0 points=569 corners=4 spans=11 duplicates=0 max_arc=22.5002
DERIVE caps max_arc=32.00 max_ratio=1.45 total_spans=59 duplicates_total=0 spans_over_cap=0
AUDIT_OK shipped contour -> 59 spans, no repeats, no span over its own cap
DERIVE caps max_arc=16.00 max_ratio=1.45 total_spans=98 duplicates_total=0 spans_over_cap=0
DERIVE caps max_arc=32.00 max_ratio=1.45 total_spans=59 duplicates_total=0 spans_over_cap=0
DERIVE caps max_arc=64.00 max_ratio=1.45 total_spans=53 duplicates_total=0 spans_over_cap=0
CAPS_AUDIT_OK 16/32/64 -> 98/59/53 spans, none over its cap
DERIVE caps max_arc=16.00 max_ratio=1.45 total_spans=97 duplicates_total=0 spans_over_cap=2
SUPERSEDED_ARM_OK the old contour shows 2 spans over a 16-unit cap
SPANS total=59 measurable=59 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0
DUPLICATES pairs=0 unique=59 rule=the_same_two_endpoints_and_the_same_side
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=3.0155 p90=5.6479 p99=8.1755 max=8.1824 mean=2.9253
BOW above_1.0px=46
BOW above_2.0px=39
BOW above_4.0px=16
BY_LENGTH chord_0-8 spans=9 p50=0.0000 p90=0.1126 max=0.1204
BY_LENGTH chord_8-16 spans=12 p50=2.6672 p90=3.5073 max=3.5870
BY_LENGTH chord_16-32 spans=38 p50=3.7297 p90=6.1731 max=8.1824
BY_LENGTH chord_32-64 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=12 p50=2.9206 p90=8.0610 max=8.1824
BY_GLYPH glyph=e spans=11 p50=3.0266 p90=5.3045 max=6.0043
BY_GLYPH glyph=g spans=17 p50=2.6893 p90=3.7809 max=4.2224
BY_GLYPH glyph=o spans=8 p50=3.7607 p90=4.4783 max=4.9640
BY_GLYPH glyph=s spans=11 p50=3.0155 p90=5.1013 max=5.6002
REDARM_OK chord-only -> every bow zero, and this script refuses that line
```

## The rules, as they now stand

1. **Attachment.** A six-column span attaches each endpoint to a contour point of its own contour: among the
   four nearest candidates on each side, the pair with the smallest `d1 + d2` whose arc is no longer than 1.5
   times the chord. An eight-column span names its arc by sample range and is measured on that arc.
2. **Ambiguity, one criterion.** Physical length: the two ways round are ambiguous when their lengths are
   within 5 percent of the longer one. Sample counts are not a measure of an arc.
3. **Deviation.** The largest perpendicular distance from the arc's interior points to the chord line. The two
   attached endpoints are not interior and are not counted.
4. **Degenerate.** A span whose two endpoints attach to the same contour point has no arc and is counted apart.
5. **Duplicates.** The same endpoint pair on the same arc, once. The run prints `DUPLICATES pairs=N unique=M`.
6. **Derivation.** A corner is a turn of 60 degrees or more measured three samples either side of the point,
   and a local maximum of that turn. A contour with fewer than two corners is split at the two points farthest
   apart. Arcs between consecutive split points are cut at their arc-length midpoint until the piece is at most
   the cap in arc length and at most 1.45 times its own chord. The caps are arguments. The rule reads corner
   geometry, arc length and chord length only, never a distance to a chord.
7. **Audit.** Every derivation reports the longest arc it emitted and how many spans exceed the cap in force.

## The arms, and how they are judged

`sh run.sh` runs four arms, each judged by its own printed line. The shipped contour must audit clean at all
three caps. The superseded contour must show exactly two spans over a 16-unit cap, which is the defect named
above. The chord-only mutation replaces each arc with the chord that stands in for it and must report every
bow zero, which the script refuses. And the shipped pairs must be byte-identical to a fresh derivation, so a
record that drifts from the rule fails.

## Limits, stated plainly

- The corner test is a threshold: 60 degrees over a window of three samples at 0.5 units a sample.
- Numbers are in the contour's units, pixels at 64 px em. Multiply by 32 for the 2048-unit em.
- Three caps are three points on a curve, not the curve.

## The source

Liberation Sans, Version 2.1.5, SIL Open Font License 1.1, licence text in
`files/dev/record/SOURCE-LICENSE.txt`; font file identified by name, version, byte size (410,712) and sha256
`8d91388f1d3604b3b8ae0e3ee2d140e50cd6122f9214514f4aca772540a4076d`. Capture: glyphs `o e s a g`, em size 64 px,
y axis down, 0.5 units a sample, closing segment sampled, 9 contours, 3,319 points.

## How to report back

Whether your own capture samples a contour's closing segment, and what your audit line says at a 16-unit cap.
That one number would have caught our defect before we shipped it, and it is the cheapest thing in this card.
