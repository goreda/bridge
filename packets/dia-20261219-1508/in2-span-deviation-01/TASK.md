# in2-span-deviation-01 - how far does each fitted span deviate from a captured contour (bold weight)

The question, in the architect's words: "this is the defect we measured today - how far may an arc deviate
from the captured contour before it must not count as a straight line". This card puts the same question to
in2 on a contour set in2 has not seen: the bold weight of the same family. It asks for a measurement, not a
decision.

## What is measured, and what is not

Inputs are two coordinate files: captured contour points, and span endpoint pairs a fitter produced on those
contours. Nothing in this packet reads a threshold, an acceptance rule or a verdict, and the card does not ask
whether a span should be called straight. The output is the deviation distribution. Which spans are straight
is the reader's decision.

## The source, and why it can travel

- Liberation Sans Bold, Version 2.1.5, under the SIL Open Font License 1.1. The full licence text is
  `files/dev/record/SOURCE-LICENSE.txt`, and the font's name table states the same licence in name IDs 13 and
  14. The OFL allows the font to be used, studied, modified and redistributed.
- The font binary is not in the packet. It is identified by name, version, byte size (414,456) and sha256
  `ba0e0dc3f7aca5b0afbc31e800531ee43be3aa79ae35b2ef1f6470a9547765c4`, so the same file can be obtained and
  the capture repeated.
- Capture, stated so it can be repeated: glyphs `o e s a g`, em size 64 px, y axis down, quadratic segments
  flattened at 0.5 units a sample, 9 contours, 3,164 points. `record/SOURCE.tsv` carries the same fields as
  data.

## The span record, and why it carries a side

A span row is `glyph, contour, x1, y1, x2, y2, xm, ym`, where the last two are the arc's midpoint. A pair of
points on a closed contour has two arcs, and without the side a span can only mean the shorter one, so the
long half of a symmetric contour cannot be named at all. With the side in the record both halves are spans of
their own, and a duplicate is the same endpoint pair on the same side.

## The rules

1. **Attachment.** Each endpoint attaches to a contour point of its own contour: among the four nearest
   candidates on each side, the pair with the smallest `d1 + d2` whose arc is no longer than 1.5 times the
   chord, and the arc on the named side is the one measured.
2. **Ambiguity, one criterion.** Physical length: the two ways round are ambiguous when their lengths are
   within 5 percent of the longer one. Sample counts are not a measure of an arc.
3. **Deviation.** The largest perpendicular distance from the arc's interior points to the chord line. The two
   attached endpoints are not interior and are not counted.
4. **Degenerate.** A span whose two endpoints attach to the same contour point has no arc and is counted
   apart.
5. **Duplicates.** The same endpoint pair on the same side, once; the run prints `DUPLICATES pairs=N unique=M`.
6. **Derivation.** A corner is a turn of 60 degrees or more measured three samples either side of the point,
   and a local maximum of that turn. A contour with fewer than two corners is split at the two points farthest
   apart. Arcs between consecutive split points are cut at their arc-length midpoint until the piece is at
   most 32 units of arc and at most 1.45 times its own chord. The rule reads corner geometry, arc length and
   chord length only, never a distance to a chord.

## The desk's measurement on this contour

```
SPANS total=59 measurable=59 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0
DUPLICATES pairs=0 unique=59 rule=the_same_two_endpoints_and_the_same_side
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=3.2847 p90=5.7295 p99=7.9966 max=8.3243 mean=2.8819
BOW above_1.0px=44
BOW above_2.0px=38
BOW above_4.0px=12
BY_LENGTH chord_0-8 spans=5 p50=0.0001 p90=0.1037 max=0.1081
BY_LENGTH chord_8-16 spans=29 p50=2.2683 p90=3.7358 max=4.2817
BY_LENGTH chord_16-32 spans=25 p50=3.7550 p90=7.3193 max=8.3243
BY_LENGTH chord_32-64 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=13 p50=2.0394 p90=7.1737 max=7.7593
BY_GLYPH glyph=e spans=11 p50=2.2683 p90=5.6282 max=6.1350
BY_GLYPH glyph=g spans=15 p50=2.9816 p90=6.0512 max=8.3243
BY_GLYPH glyph=o spans=8 p50=3.6117 p90=3.8941 max=3.9162
BY_GLYPH glyph=s spans=12 p50=3.3300 p90=4.1357 max=4.2817
```

The derivation behind the shipped pairs:

```
DERIVE glyph=a contour=0 points=497 corners=7 spans=10 duplicates=0 max_arc=29.1967
DERIVE glyph=a contour=1 points=104 corners=1 spans=3 duplicates=0 max_arc=16.1849
DERIVE glyph=e contour=0 points=469 corners=4 spans=8 duplicates=0 max_arc=25.5762
DERIVE glyph=e contour=1 points=103 corners=2 spans=3 duplicates=0 max_arc=13.1250
DERIVE glyph=g contour=0 points=587 corners=6 spans=13 duplicates=0 max_arc=19.5357
DERIVE glyph=g contour=1 points=223 corners=0 spans=2 duplicates=0 max_arc=28.5557
DERIVE glyph=o contour=0 points=369 corners=0 spans=4 duplicates=0 max_arc=28.3679
DERIVE glyph=o contour=1 points=229 corners=0 spans=4 duplicates=0 max_arc=16.2438
DERIVE glyph=s contour=0 points=583 corners=6 spans=12 duplicates=0 max_arc=18.3367
DERIVE caps max_arc=32.00 max_ratio=1.45 total_spans=59 duplicates_total=0
```

## The arm that reproduces an earlier defect

An earlier version of this tool chose which way round to measure by sample count, and on unevenly sampled
contours it measured the longer way while reporting a rule about the shorter one. The selector is kept as
`--legacy-select` so the cost can be seen on this contour rather than taken on trust:

```
DERIVE glyph=a contour=0 points=497 corners=7 spans=10 duplicates=0 max_arc=29.1967
DERIVE glyph=a contour=1 points=104 corners=1 spans=1 duplicates=1 max_arc=16.1849
DERIVE glyph=e contour=0 points=469 corners=4 spans=6 duplicates=0 max_arc=26.2124
DERIVE glyph=e contour=1 points=103 corners=2 spans=1 duplicates=1 max_arc=13.1250
DERIVE glyph=g contour=0 points=587 corners=6 spans=13 duplicates=0 max_arc=19.5357
DERIVE glyph=g contour=1 points=223 corners=0 spans=1 duplicates=1 max_arc=28.5557
DERIVE glyph=o contour=0 points=369 corners=0 spans=2 duplicates=2 max_arc=28.1995
DERIVE glyph=o contour=1 points=229 corners=0 spans=2 duplicates=2 max_arc=16.1355
DERIVE glyph=s contour=0 points=583 corners=6 spans=12 duplicates=0 max_arc=18.3367
DERIVE caps max_arc=32.00 max_ratio=1.45 total_spans=48 duplicates_total=7
```

## What in2 can do that the desk cannot

- capture the same glyphs from the same font file and check our points against yours;
- derive your own span pairs with rule 6, or with your own fitter, and measure them with this tool. Your pairs
  are the part of this card we cannot produce for you: the desk's 59 pairs are the desk's segmentation, not a
  designer's, and the comparison that matters is two distributions over one contour, band by band;
- run any cap you choose (`--caps <max_arc> <max_ratio>`) and see how much of the number is the split rather
  than the contour.

## Limits, stated plainly

- The corner test is a threshold: 60 degrees over a window of three samples at 0.5 units a sample. The corner
  count is printed for every contour so the choice is visible.
- Numbers are in the contour's units, pixels at 64 px em. Multiply by 32 for the 2048-unit em.
- The three chord bands above 32 units are empty on this contour, because the derivation caps a span at 32
  units of arc. An empty band is not a measurement of that band.

## How to report back

The distribution you get and the pairs you used, in the eight-column form. If your numbers differ from ours,
the pairs are what makes the difference readable as segmentation or as contour, rather than as tooling.
