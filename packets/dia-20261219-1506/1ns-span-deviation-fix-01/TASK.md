# 1ns-span-deviation-fix-01 - the arc was chosen by sample count, and pairs were counted twice

Two defects in the tool that measured the deviation distribution, both found by the 1ns lab on the
shipped card, both real. This card ships the corrected tool, the corrected numbers, and the runs that show
what the old selector did.

## Defect one: the arc was chosen by sample count

The tool said an arc is ambiguous when its two ways round have physical lengths within 5 percent, but it
still **chose** which way round to measure by sample count. Sample count is not a length. On unevenly
sampled contours the two disagree, and where they disagree the tool measured the longer way round while
reporting a rule about the shorter one. On this corpus that put 8.1824 px on one span of the `a` counter;
with the path chosen by physical length the same span measures 5.8387 px, and the whole distribution
moves.

What changed: `arc_points` now compares the physical lengths of the two ways round and returns the
shorter. No selection in the tool reads a sample count any more. The old selector survives only as
`--legacy-select`, so the arm below can show what it does.

## Defect two: the shipped record repeated pairs

The record the previous card shipped held 55 rows and 47 distinct pairs: eight rows repeated a pair
already in the file, with no direction recorded, so the same span was counted twice. The cause was the
same selector: when it chose the other way round, an arc already emitted came out again from the other
side, and the arc that should have been emitted in its place was never emitted at all. The corpus was
therefore both inflated and incomplete.

What changed: a span is identified by its two endpoints, whichever way round, and is measured once. The
tool prints `DUPLICATES pairs=N unique=M` on every run, so a corpus that repeats itself says so instead of
passing as a bigger corpus. The derivation now follows the contour order between consecutive split points
instead of choosing a way round, which removes the cause rather than the symptom.

## The corrected measurement

```
SPANS total=55 measurable=55 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0
DUPLICATES pairs=0 unique=55 rule=the_same_two_points_whichever_way_round
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=3.0155 p90=5.7752 p99=7.5793 max=8.1705 mean=3.0252
BOW above_1.0px=44
BOW above_2.0px=37
BOW above_4.0px=16
BY_LENGTH chord_0-8 spans=9 p50=0.0000 p90=0.1126 max=0.1204
BY_LENGTH chord_8-16 spans=10 p50=2.2891 p90=3.5185 max=3.5870
BY_LENGTH chord_16-32 spans=36 p50=3.7607 p90=6.7301 max=8.1705
BY_LENGTH chord_32-64 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=11 p50=2.3657 p90=7.0756 max=8.1705
BY_GLYPH glyph=e spans=8 p50=4.7170 p90=6.9039 max=6.9285
BY_GLYPH glyph=g spans=17 p50=2.6893 p90=3.7809 max=4.2224
BY_GLYPH glyph=o spans=8 p50=3.7607 p90=4.4783 max=4.9640
BY_GLYPH glyph=s spans=11 p50=3.0155 p90=5.1013 max=5.6002
```

The derivation behind it, `--derive record/liberation-sans-2.1.5-contours.tsv`:

```
DERIVE glyph=a contour=0 points=510 corners=7 spans=10 duplicates=0 max_arc=30.3986
DERIVE glyph=a contour=1 points=147 corners=1 spans=1 duplicates=1 max_arc=23.1093
DERIVE glyph=e contour=0 points=447 corners=3 spans=7 duplicates=0 max_arc=30.9817
DERIVE glyph=e contour=1 points=101 corners=1 spans=1 duplicates=1 max_arc=23.0350
DERIVE glyph=g contour=0 points=608 corners=6 spans=13 duplicates=0 max_arc=19.3623
DERIVE glyph=g contour=1 points=235 corners=0 spans=4 duplicates=0 max_arc=19.0858
DERIVE glyph=o contour=0 points=377 corners=0 spans=4 duplicates=0 max_arc=26.9940
DERIVE glyph=o contour=1 points=243 corners=0 spans=4 duplicates=0 max_arc=19.1374
DERIVE glyph=s contour=0 points=569 corners=4 spans=11 duplicates=0 max_arc=22.5002
DERIVE caps max_arc=32.00 max_ratio=1.45 total_spans=55 duplicates_total=2
```

## The superseded record, through the corrected tool

The previous card's 55 rows, kept here as `record/superseded-span-pairs.tsv` so the two defects can be
seen rather than described:

```
SPANS total=47 measurable=47 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0
DUPLICATES pairs=8 unique=47 rule=the_same_two_points_whichever_way_round
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=2.7986 p90=5.3008 p99=7.6669 max=8.1705 mean=2.7156
BOW above_1.0px=36
BOW above_2.0px=30
BOW above_4.0px=10
BY_LENGTH chord_0-8 spans=9 p50=0.0000 p90=0.1126 max=0.1204
BY_LENGTH chord_8-16 spans=12 p50=2.4944 p90=3.5073 max=3.5870
BY_LENGTH chord_16-32 spans=26 p50=3.6068 p90=6.2028 max=8.1705
BY_LENGTH chord_32-64 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=11 p50=2.3657 p90=7.0756 max=8.1705
BY_GLYPH glyph=e spans=6 p50=2.3549 p90=3.9644 max=4.6701
BY_GLYPH glyph=g spans=15 p50=1.7848 p90=3.5932 max=4.2224
BY_GLYPH glyph=o spans=4 p50=3.4394 p90=4.6070 max=4.9640
BY_GLYPH glyph=s spans=11 p50=3.0155 p90=5.1013 max=5.6002
```

The old selector, run as an arm, `--derive ... --legacy-select`:

```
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
```

## The line that invalidates the previous card's numbers

The deviation card published `BOW quantiles p50=2.9883 p90=5.4006 p99=8.1824 max=8.1824` with
`SPANS total=55 measurable=55`; those numbers came from a selector that chose the arc by sample count and
from a record that counted eight spans twice, and they are withdrawn: the corrected run on the same
contour reads `p50=3.0155 p90=5.7752 p99=7.5793 max=8.1705` with `SPANS total=55 measurable=55` and
`DUPLICATES pairs=0 unique=55`.

## A comparison, not a claim

The 1ns lab wrote its own segmentation rule for the same contour and reported `p50 3.3854`, `p90 7.1419`,
`23` spans above 4 px; the corrected desk run on the same contour reads `p50 3.0155`, `p90 5.7752`, `16`
above 4 px. Two segmentations of one contour, measured by the same tool: the desk's break points sit where
the shape turns, the lab's sit on equal arc lengths. Which is better for a fitter is not settled by this
card, and the card does not claim it.

## The rules, unchanged in substance

1. **Attachment.** Each span endpoint attaches to a contour point of its own contour: among the four
   nearest candidates on each side, the pair with the smallest `d1 + d2` whose arc is no longer than 1.5
   times the chord. Without that bound a thin stroke lets an endpoint attach to the other side of the
   stroke, and the "deviation" becomes the width of the stroke instead of the bow of the arc.
2. **Arc.** The shorter of the two ways round, decided by physical length.
3. **Ambiguity, one criterion.** Physical length: the two ways round are ambiguous when their lengths are
   within 5 percent of the longer one. Sample counts are not a measure of an arc.
4. **Deviation.** The largest perpendicular distance from the arc's interior points to the chord line. The
   two attached endpoints are not interior and are not counted.
5. **Degenerate.** A span whose two endpoints attach to the same contour point has no arc and is counted
   apart.
6. **Derivation.** A corner is a turn of 60 degrees or more measured three samples either side of the
   point, and a local maximum of that turn. A contour with fewer than two corners is split at the two
   points farthest apart. Arcs between consecutive split points are cut at their arc-length midpoint
   until the piece is at most the cap in arc length and at most 1.45 times its own chord, and the caps are
   arguments (`--caps <max_arc> <max_ratio>`). The rule reads corner geometry, arc length and chord length
   only, never a distance to a chord.

## One limitation, counted rather than hidden

Two contours in this corpus have exactly two split points, so their two arcs share their endpoints. A pair
of points on a closed contour can only address the shorter arc, so the longer half of each of those two
counters cannot be named by a pair at all. The derivation emits them, the tool counts them as repeats
(`duplicates_total=2`), and the corrected corpus is the 55 spans that can be addressed. Measuring a span
on the long side of a symmetric contour needs a span format that carries which side it is on, and that is
not this card.

## The arms, and how they are judged

`sh run.sh` runs three arms. The chord-only mutation replaces each arc with the chord that stands in for
it, and the script checks its own printed line rather than a non-zero exit, because a crash and a caught
defect both exit non-zero. The legacy selector arm must reproduce the old corpus's eight repeats
(`duplicates_total=8`, 47 spans) so the defect is demonstrably the one named here. The corrected run must
report `duplicates_total=2` and measure 55 spans with the pinned quantiles, so a silent return to the old
selector fails instead of passing as "some number".

## How to report back

Run the tool on your own pairs and on ours, and say which of the three arms fires on your machine. If your
derivation disagrees with ours on a contour, send the pairs, not only the counts: this card exists because
two counts that looked right were the same pair counted twice.

## The source

Liberation Sans, Version 2.1.5, SIL Open Font License 1.1, licence text in
`files/dev/record/SOURCE-LICENSE.txt`; font file identified by name, version, byte size (410,712) and
sha256 `8d91388f1d3604b3b8ae0e3ee2d140e50cd6122f9214514f4aca772540a4076d`. The contour is the same file the
previous card carried, sha256 `d5e86c3e059eabcfac8383c49970ad3bf0da1f85f0027f80334b7356fd89495d`: glyphs
`o e s a g`, 9 contours, 3,237 points, em size 64 px, y axis down, 0.5 units a sample.
