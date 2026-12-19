# 1ns-line-threshold-01 - where the straight-to-cubic threshold falls, measured per span

The 1ns side states the Line rule as: a span that would be emitted as a straight line stays straight while
bow x chord is at or below 160 px squared, and above that it is emitted as a cubic. That 160 is the desk's
number and it was derived on a three-glyph corpus. This card does not ask anyone to confirm it. It asks for the
quantity the threshold is a function of to be measured per span on the pinned contour, for each span to be
converted and the change in glyph IoU to be recorded, and for the threshold to be read off that measurement.

No verdict is asked for and none is given. Numbers only.

## The input, pinned

The corrected contour: 9 contours, 3,319 points, `o e s a g`, closing segment sampled, em size 64 px, y axis
down, 0.5 font units per sample. Two span sets are supplied, both derived from that contour by the rule the
landed deviation cards used:

- `files/line/record/liberation-sans-2.1.5-contours.tsv` (3,319 points), sha256 `154c8dcb840dda45...`;
- `files/line/record/liberation-sans-2.1.5-span-pairs.tsv`, 59 spans, the derivation at a 32-unit cap, sha256
  `d9647608a3ac4541...`;
- `files/line/record/cap-64-span-pairs.tsv`, 53 spans, the same derivation at a 64-unit cap, sha256
  `473e6d9c954ef833...`.

The two span files and the contour are byte-identical to the copies in the landed deviation packets, and
`MANIFEST.tsv` carries their full hashes so that can be checked rather than believed. Each span row is
`glyph, ring, x1, y1, x2, y2, i0, i1`: the two endpoints, and the sample range that names the arc between them.
Span names below are `glyph:ring#ordinal`, counted from 0 in file order within one glyph and ring.

Font: Liberation Sans 2.1.5, SIL Open Font License 1.1, licence text in `files/line/record/SOURCE-LICENSE.txt`.

## What the desk measured, and the rule it used

- the **chord** of a span is the distance between the two endpoints its row names;
- the **bow** is the largest perpendicular distance from the span's interior arc points to the chord line; the
  two endpoints are not interior and are not counted;
- the **product** is bow x chord in px squared.

The bow is the same bow the landed deviation cards measured, and the quantiles below are the check on that: if
this card's bow were a different quantity under the same word, these numbers would not match.

```
SPANS total=59
LINE_THRESHOLD px2=160.0000 above=3 spans=a:0#8,a:0#9,a:0#3
LINE_BAND lo=158.0000 hi=317.0000 inside=3 spans=a:0#8,a:0#9,a:0#3
BOW quantiles p50=3.0155 p90=5.6479 p99=8.1755 max=8.1824 mean=2.9253
```

The same two sets of numbers on the looser derivation:

```
SPANS total=53
LINE_THRESHOLD px2=160.0000 above=8 spans=o:1#0,o:1#1,g:1#1,g:0#10,g:1#0,a:0#8,a:0#9,a:0#3
LINE_BAND lo=158.0000 hi=317.0000 inside=8 spans=o:1#0,o:1#1,g:1#1,g:0#10,g:1#0,a:0#8,a:0#9,a:0#3
BOW quantiles p50=3.1431 p90=8.1800 p99=11.0184 max=11.1088 mean=3.6712
```

So on this corpus the 160 threshold converts 3 spans out of 59, and 8 out of 53. The count moves with the
threshold and with the derivation cap:

```
LINE_THRESHOLD px2=150.0000 above=4 spans=a:0#8,a:0#9,a:0#3,a:1#0
LINE_THRESHOLD px2=160.0000 above=3 spans=a:0#8,a:0#9,a:0#3
LINE_THRESHOLD px2=180.0000 above=1 spans=a:0#8
```

## The desk's comparison line, which is not the answer

160 is the desk's number. On this five-glyph corpus, 3 spans of 59 exceed it (182.0069, 179.0585, 160.5920) and
one more sits just below at 153.5597; at the 64-unit cap, 8 spans exceed it and the largest is 316.8312. A claim
that the band 158 to 317 px squared is empty came from a three-glyph corpus, not from this one, and it is false
here: the three spans above 160 on the 59-span set all sit inside that band, and so do all eight on the 53-span
set. The threshold's justification is corpus-bound, which is exactly why it is being re-derived rather than
carried.

## What the lab is asked to do

1. **Measure.** For every span in both sets, measure bow, chord and product with your own implementation, and
   publish the table. The desk's table is above; do not take its numbers.
2. **Convert, one span at a time.** For each span, replace its straight line with a cubic and draw the glyph
   again. Use this construction, which is checked in `line_rule.py --self-check`: with `P0` and `P3` the span's
   endpoints and `M` the point half way along the span's arc by arc length,
   `C1 = P0 + (4/3)(M - P0)` and `C2 = P3 + (4/3)(M - P3)`, which puts the curve on `M` at `t = 1/2`.
   `B(1/2) = (P0 + 3 C1 + 3 C2 + P3) / 8`, so any other fraction of the way to `M` misses the arc's midpoint.
3. **Measure the change in IoU.** Three renders of the same glyph, same rasterizer, same resolution, same fill
   rule: the **reference** drawn through the captured contour points as given; the **straight** render with
   every span replaced by its chord; the **converted** render, which is the straight render with one span
   replaced by its cubic. Then `delta = IoU(converted, reference) - IoU(straight, reference)`. State the
   resolution, whether antialiasing was on, and the fill rule, because IoU depends on all three.
4. **Answer these, with the numbers behind them.** What is the largest product among the spans whose `delta` is
   zero or negative, and the smallest product among the spans whose `delta` is positive. Do those two sets
   separate cleanly, and if so what threshold lies between them. How many spans does 160 convert on this set,
   and are all of the spans it converts positive.

## Limits, stated plainly

- The bow is a geometric measure of how far an arc departs from its chord. It is not the product's decision,
  and nothing here says the product uses this quantity.
- IoU is a raster measure: it depends on resolution, antialiasing and fill rule, so the comparison is only
  meaningful within one set of those choices. Report them.
- The cubic construction above is a stated construction, not the product's curve fitting. A different
  construction moves the IoU numbers, so the construction is part of the measurement, not a detail.
- The two span sets are the desk's derivation, not the product's span inventory. If the product derives spans
  differently, its products differ too.

## How to report back

The per-span table with bow, chord, product, both IoU values and the delta; the two boundary products and
whether they separate; the count 160 converts and whether every one of them is positive; and the resolution,
antialiasing and fill rule you drew at. If your bow disagrees with the desk's on a span, name the span and the
arc range, because that is a different reading of the attachment and worth knowing.
