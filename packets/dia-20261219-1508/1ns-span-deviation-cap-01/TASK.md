# 1ns-span-deviation-cap-01 - how much of the deviation number is our own segmentation?

The deviation line asked how far an arc may sit from the captured contour before it must not count as a
straight line. That question has no answer without a span length: the same contour measured in 16-unit spans
and in 64-unit spans gives two different distributions, and both are correct measurements of their own
segmentation. This card measures the same contour at three caps, with the same tool and the same rules, so
the part of the number that belongs to the contour can be told apart from the part that belongs to the split.

## What is measured, and what is not

Inputs are the captured contour and the span endpoint pairs derived from it at three caps, each pair carrying
its side. Nothing here reads a threshold, an acceptance rule or a verdict, and the card does not ask whether a
span should be called straight. Which cap a fitter should work at is a decision for whoever sets the fitter.

## The source, and why it can travel

Liberation Sans, Version 2.1.5, SIL Open Font License 1.1, licence text in
`files/dev/record/SOURCE-LICENSE.txt`; font file identified by name, version, byte size (410,712) and sha256
`8d91388f1d3604b3b8ae0e3ee2d140e50cd6122f9214514f4aca772540a4076d`. The contour is the same file the earlier
cards carried, sha256 `d5e86c3e059eabcfac8383c49970ad3bf0da1f85f0027f80334b7356fd89495d`: glyphs `o e s a g`,
9 contours, 3,237 points, em size 64 px, y axis down, 0.5 units a sample.

## The three measurements, one contour

Cap 16, 97 spans:

```
SPANS total=97 measurable=97 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0
DUPLICATES pairs=0 unique=97 rule=the_same_two_endpoints_and_the_same_side
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=0.9607 p90=2.3048 p99=3.4769 max=3.5108 mean=1.1115
BOW above_1.0px=48
BOW above_2.0px=19
BOW above_4.0px=0
BY_LENGTH chord_0-8 spans=13 p50=0.0001 p90=0.1194 max=1.3547
BY_LENGTH chord_8-16 spans=82 p50=1.2814 p90=2.3603 max=3.5108
BY_LENGTH chord_16-32 spans=2 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_32-64 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=18 p50=1.7323 p90=2.7686 max=3.4755
BY_GLYPH glyph=e spans=16 p50=1.4343 p90=2.2306 max=2.3798
BY_GLYPH glyph=g spans=29 p50=0.5796 p90=1.4313 max=3.5108
BY_GLYPH glyph=o spans=16 p50=0.8221 p90=1.3710 max=1.6494
BY_GLYPH glyph=s spans=18 p50=1.7330 p90=2.2402 max=2.9687
```

Cap 32, 57 spans:

```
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
```

Cap 64, 51 spans:

```
SPANS total=51 measurable=51 degenerate=0 ambiguous_arc=2 uncertain=0 attachment_moved=0
DUPLICATES pairs=0 unique=51 rule=the_same_two_endpoints_and_the_same_side
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=3.5974 p90=8.6373 p99=11.0218 max=11.1088 mean=4.0233
BOW above_1.0px=41
BOW above_2.0px=37
BOW above_4.0px=22
BY_LENGTH chord_0-8 spans=9 p50=0.0000 p90=0.1126 max=0.1204
BY_LENGTH chord_8-16 spans=9 p50=2.2125 p90=3.4826 max=3.5108
BY_LENGTH chord_16-32 spans=32 p50=5.1001 p90=9.3307 max=11.1088
BY_LENGTH chord_32-64 spans=1 p50=0.2521 p90=0.2521 max=0.2521
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=12 p50=2.9206 p90=8.0610 max=8.1824
BY_GLYPH glyph=e spans=9 p50=4.7638 p90=7.2703 max=8.6373
BY_GLYPH glyph=g spans=13 p50=2.7986 p90=9.2737 max=10.6657
BY_GLYPH glyph=o spans=6 p50=4.6171 p90=11.0218 max=11.1088
BY_GLYPH glyph=s spans=11 p50=3.0155 p90=5.1013 max=5.6002
```

The three derivation runs, `--derive ... --caps <cap> 1.45`:

```
DERIVE glyph=a contour=0 points=510 corners=7 spans=14 duplicates=0 max_arc=15.4066
DERIVE glyph=a contour=1 points=147 corners=1 spans=4 duplicates=0 max_arc=13.4975
DERIVE glyph=e contour=0 points=447 corners=3 spans=12 duplicates=0 max_arc=24.1250
DERIVE glyph=e contour=1 points=101 corners=1 spans=4 duplicates=0 max_arc=18.2500
DERIVE glyph=g contour=0 points=608 corners=6 spans=21 duplicates=0 max_arc=15.1775
DERIVE glyph=g contour=1 points=235 corners=0 spans=8 duplicates=0 max_arc=9.8558
DERIVE glyph=o contour=0 points=377 corners=0 spans=8 duplicates=0 max_arc=13.5769
DERIVE glyph=o contour=1 points=243 corners=0 spans=8 duplicates=0 max_arc=9.7458
DERIVE glyph=s contour=0 points=569 corners=4 spans=18 duplicates=0 max_arc=11.5884
DERIVE caps max_arc=16.00 max_ratio=1.45 total_spans=97 duplicates_total=0
```

```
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
```

```
DERIVE glyph=a contour=0 points=510 corners=7 spans=10 duplicates=0 max_arc=30.3986
DERIVE glyph=a contour=1 points=147 corners=1 spans=2 duplicates=0 max_arc=23.1093
DERIVE glyph=e contour=0 points=447 corners=3 spans=7 duplicates=0 max_arc=30.9817
DERIVE glyph=e contour=1 points=101 corners=1 spans=2 duplicates=0 max_arc=23.0350
DERIVE glyph=g contour=0 points=608 corners=6 spans=11 duplicates=0 max_arc=36.7180
DERIVE glyph=g contour=1 points=235 corners=0 spans=2 duplicates=0 max_arc=34.0771
DERIVE glyph=o contour=0 points=377 corners=0 spans=4 duplicates=0 max_arc=26.9940
DERIVE glyph=o contour=1 points=243 corners=0 spans=2 duplicates=0 max_arc=37.6729
DERIVE glyph=s contour=0 points=569 corners=4 spans=11 duplicates=0 max_arc=22.5002
DERIVE caps max_arc=64.00 max_ratio=1.45 total_spans=51 duplicates_total=0
```

## What the three blocks say, and what they do not

- The median moves with the cap: 0.9607 px at 16, 3.1048 px at 32, 3.5974 px at 64. The
  maximum moves further: 3.5108, 8.6373, 11.1088.
- At cap 16 nothing in this contour exceeds 4 px. At cap 32, 18 spans do. At cap 64, 22 do.
- The spans do not nest. A cap of 16 cuts an arc that a cap of 32 would leave whole, and the cut is made at
  the arc-length midpoint, so a long span's bow is not the sum of the short spans' bows. The three columns are
  three segmentations, not three views of one.
- What this does not say: which cap is right. That depends on how long a straight segment a fitter is allowed
  to draw, which is a design decision.

## The rules

1. **Attachment.** Each endpoint attaches to a contour point of its own contour: among the four nearest
   candidates on each side, the pair with the smallest `d1 + d2` whose arc is no longer than 1.5 times the
   chord, and the arc on the named side is the one measured.
2. **Ambiguity, one criterion.** Physical length: the two ways round are ambiguous when their lengths are
   within 5 percent of the longer one. Sample counts are not a measure of an arc.
3. **Deviation.** The largest perpendicular distance from the arc's interior points to the chord line.
4. **Degenerate.** A span whose two endpoints attach to the same contour point has no arc and is counted
   apart.
5. **Duplicates.** The same endpoint pair on the same side, once.
6. **Derivation.** A corner is a turn of 60 degrees or more measured three samples either side of the point,
   and a local maximum of that turn. A contour with fewer than two corners is split at the two points farthest
   apart. Arcs between consecutive split points are cut at their arc-length midpoint until the piece is at
   most the cap in arc length and at most 1.45 times its own chord. The rule reads corner geometry, arc length
   and chord length only, never a distance to a chord.

## The arms, and how they are judged

`sh run.sh` derives at each cap and refuses to run if the shipped pairs are not what the rule produces at that
cap, then pins each run to its own span count and median, so a run that quietly used the default cap fails
rather than passing as some number. The chord-only arm replaces each arc with the chord that stands in for it
and must report every bow zero, which the script refuses.

## Limits, stated plainly

- The corner test is a threshold: 60 degrees over a window of three samples at 0.5 units a sample. The corner
  count is printed for every contour so the choice is visible.
- Numbers are in the contour's units, pixels at 64 px em. Multiply by 32 for the 2048-unit em.
- Three caps are three points on a curve, not the curve. A finer sweep is a legitimate next card and this one
  does not claim to have found where the curve turns.

## How to report back

The numbers you get at these three caps, and the pairs you used, in the eight-column form.
