# 1ns-span-deviation-side-01 - a span carries its side, so both halves of a contour are addressable

A pair of points on a closed contour has two arcs. Every measurement in this line so far named a span by its
two endpoints alone, which can only mean the shorter arc, so the longer half of a symmetric contour could
not be named at all and was dropped as a repeat. This card puts the side into the span record and into the
identity: the same two endpoints on different sides are two spans, and only the same endpoint pair on the
same side is a repeat.

## What changed

- **The record carries the side.** A span row is `glyph, contour, x1, y1, x2, y2, xm, ym`, where the last
  two are the arc's midpoint. The six-column form still reads, and means the shorter arc, so older records
  are not broken.
- **The identity is endpoints plus side.** A duplicate is the same endpoint pair with the same arc midpoint.
  Two halves of one contour are two spans, not a repeat.
- **The measurement follows the named side.** Attachment picks the arc whose midpoint sits nearer the named
  point, whichever of the two is longer, and the 1.5-times-chord bound still applies to the arc it picks.
- **The derivation emits the side.** Every span it writes carries the midpoint of the arc it actually
  emitted, so the identity and the record agree.

## What it buys, in this corpus

Two contours here, the counters of `a` and `e`, have exactly two split points, so their two arcs share their
endpoints. Under the previous format the long half of each was unaddressable: the derivation emitted it, the
tool counted it as a repeat, and the corpus measured 55 spans. With the side in the record the same
derivation yields 57 spans, and both halves are measured: the `a` counter gives 8.1824 px and 5.8387 px, the
`e` counter gives 8.6373 px and 4.6701 px. The corpus maximum moves from 8.1705 px to 8.6373 px, and it
comes from the long half of the `e` counter.

## The measurement

```
SELFTEST_OK checks=8 cases=3
DERIVE glyph=a contour=0 points=510 corners=7 spans=10 duplicates=0 max_arc=30.3986
DERIVE glyph=a contour=1 points=147 corners=1 spans=2 duplicates=0 max_arc=23.1093
DERIVE glyph=e contour=0 points=447 corners=3 spans=7 duplicates=0 max_arc=30.9817
DERIVE glyph=e contour=1 points=101 corners=1 spans=2 duplicates=0 max_arc=23.0350
DERIVE glyph=g contour=0 points=608 corners=6 spans=13 duplicates=0 max_arc=19.3623
DERIVE glyph=g contour=1 points=235 corners=0 spans=4 duplicates=0 max_arc=19.0858
DERIVE glyph=o contour=0 points=377 corners=0 spans=4 duplicates=0 max_arc=26.9940
DERIVE glyph=o contour=1 points=243 corners=0 spans=4 duplicates=0 max_arc=19.1374
DERIVE glyph=s contour=0 points=569 corners=4 spans=11 duplicates=0 max_arc=22.5002
DERIVE caps max_arc=32.00 max_ratio=1.45 total_spans=57 duplicates_total=0
SPANS total=55 measurable=55 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0
DUPLICATES pairs=2 unique=55 rule=the_same_two_endpoints_and_the_same_side
SIDE_ARM_OK without the side, two spans become repeats
DERIVE glyph=a contour=0 points=510 corners=7 spans=10 duplicates=0 max_arc=30.3986
DERIVE glyph=a contour=1 points=147 corners=1 spans=1 duplicates=1 max_arc=23.1093
DERIVE glyph=e contour=0 points=447 corners=3 spans=5 duplicates=0 max_arc=16.7754
DERIVE glyph=e contour=1 points=101 corners=1 spans=1 duplicates=1 max_arc=23.0350
DERIVE glyph=g contour=0 points=608 corners=6 spans=13 duplicates=0 max_arc=19.3623
DERIVE glyph=g contour=1 points=235 corners=0 spans=2 duplicates=2 max_arc=17.3269
DERIVE glyph=o contour=0 points=377 corners=0 spans=2 duplicates=2 max_arc=26.9940
DERIVE glyph=o contour=1 points=243 corners=0 spans=2 duplicates=2 max_arc=19.1374
DERIVE glyph=s contour=0 points=569 corners=4 spans=11 duplicates=0 max_arc=22.5002
DERIVE caps max_arc=32.00 max_ratio=1.45 total_spans=47 duplicates_total=8
LEGACY_ARM_OK the count-based selector gives 47 spans and 8 repeats
SPANS total=57 measurable=57 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0
DUPLICATES pairs=0 unique=57 rule=the_same_two_endpoints_and_the_same_side
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=3.1048 p90=6.6974 p99=8.3825 max=8.6373 mean=3.2141
BOW above_1.0px=46
BOW above_2.0px=39
BOW above_4.0px=18
BY_LENGTH chord_0-8 spans=9 p50=0.0000 p90=0.1126 max=0.1204
BY_LENGTH chord_8-16 spans=10 p50=2.2891 p90=3.5185 max=3.5870
BY_LENGTH chord_16-32 spans=38 p50=3.8762 p90=6.9726 max=8.6373
BY_LENGTH chord_32-64 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=12 p50=2.9206 p90=8.0610 max=8.1824
BY_GLYPH glyph=e spans=9 p50=4.7638 p90=7.2703 max=8.6373
BY_GLYPH glyph=g spans=17 p50=2.6893 p90=3.7809 max=4.2224
BY_GLYPH glyph=o spans=8 p50=3.7607 p90=4.4783 max=4.9640
BY_GLYPH glyph=s spans=11 p50=3.0155 p90=5.1013 max=5.6002
REDARM_OK chord-only -> every bow zero, and this script refuses that line
```

## The line that invalidates the previous card's numbers

The previous card published `p50=3.0155 p90=5.7752 p99=7.5793 max=8.1705` for 55 spans; that corpus came
from a derivation that could not name the long half of a two-split contour, so it was short by two spans and
its maximum was not the corpus maximum. Corrected, with the side in the record: `SPANS total=57
measurable=57` and `BOW quantiles p50=3.1048 p90=6.6974 p99=8.3825 max=8.6373`, with 46 spans above
1 px, 39 above 2 px and 18 above 4 px.

## The rules

1. **Attachment.** Each endpoint attaches to a contour point of its own contour: among the four nearest
   candidates on each side, the pair with the smallest `d1 + d2` whose arc is no longer than 1.5 times the
   chord. With a side named, the arc on that side is the one measured; without one, the shorter arc.
2. **Ambiguity, one criterion.** Physical length: the two ways round are ambiguous when their lengths are
   within 5 percent of the longer one. Sample counts are not a measure of an arc.
3. **Deviation.** The largest perpendicular distance from the arc's interior points to the chord line. The
   two attached endpoints are not interior and are not counted.
4. **Degenerate.** A span whose two endpoints attach to the same contour point has no arc and is counted
   apart.
5. **Duplicates.** The same endpoint pair on the same side, once. The run prints `DUPLICATES pairs=N
   unique=M`.
6. **Derivation.** A corner is a turn of 60 degrees or more measured three samples either side of the point,
   and a local maximum of that turn. A contour with fewer than two corners is split at the two points
   farthest apart. Arcs between consecutive split points are cut at their arc-length midpoint until the piece
   is at most 32 units of arc and at most 1.45 times its own chord; the caps are arguments. The rule reads
   corner geometry, arc length and chord length only, never a distance to a chord.

## The arms, and how they are judged

`sh run.sh` runs three arms, and each is judged by its own printed line rather than by an exit code. The
side arm strips the two side columns from the shipped record: the same 57 rows then hold only 55 distinct
spans, because the two counter halves fall back onto the short arc, and the run must say `DUPLICATES pairs=2
unique=55`. The legacy arm runs the selector that chose the arc by sample count, which must reproduce 47
spans and 8 repeats. The chord-only arm replaces each arc with the chord that stands in for it and must
report every bow zero, which the script refuses.

## What this card does not settle

The two-split case is now addressable, but the derivation still decides where a contour is cut, and a
different rule gives different spans on the same contour. That comparison is a separate card and is not
claimed here.

## The source

Liberation Sans, Version 2.1.5, SIL Open Font License 1.1, licence text in
`files/dev/record/SOURCE-LICENSE.txt`; font file identified by name, version, byte size (410,712) and sha256
`8d91388f1d3604b3b8ae0e3ee2d140e50cd6122f9214514f4aca772540a4076d`. The contour is unchanged from the earlier
cards, sha256 `d5e86c3e059eabcfac8383c49970ad3bf0da1f85f0027f80334b7356fd89495d`: glyphs `o e s a g`, 9
contours, 3,237 points, em size 64 px, y axis down, 0.5 units a sample.

## How to report back

Your pairs in the eight-column form, and whether your derivation ever emits two spans that share their
endpoints. If it does not, your rule never has to address the long half of a two-split contour, and that is
worth knowing on its own.
