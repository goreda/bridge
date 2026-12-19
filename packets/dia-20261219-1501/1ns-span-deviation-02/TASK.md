# 1ns-span-deviation-02 - how far does each fitted span deviate from a captured contour?

The question, in the architect's words: "this is the defect we measured today - how far may an arc
deviate from the captured contour before it must not count as a straight line". The card asks for a
measurement, not a decision.

This card replaces 1ns-span-deviation-01, which closed because the contour behind its numbers could not
be redistributed. The source here can be redistributed, so the contour travels with the card.

## What is measured, and what is not

Inputs are two coordinate files: captured contour points, and the span endpoint pairs a fitter produced
on those contours. Neither file says which spans were accepted, and this packet carries no threshold, no
acceptance rule and no verdict. The output is the deviation distribution. Which spans count as straight
is the reader's decision, not the lab's and not the desk's. The card does not read our acceptance
decision, our threshold or our verdict as an input, and it does not ask you to say whether a span should
be called straight.

## The source, and why it can travel

- Liberation Sans, Version 2.1.5, under the SIL Open Font License 1.1. The full licence text is
  `files/dev/record/SOURCE-LICENSE.txt`, and the font's own name table states the same licence in name
  IDs 13 and 14. The OFL allows the font to be used, studied, modified and redistributed, so these
  coordinates travel with it.
- The font binary is not in the packet. It is identified by name, version, byte size (410,712) and
  sha256 `8d91388f1d3604b3b8ae0e3ee2d140e50cd6122f9214514f4aca772540a4076d`, so you can obtain the same
  file and repeat the capture.
- Capture, stated so it can be repeated: glyphs `o e s a g`, em size 64 px, y axis pointing down,
  quadratic segments flattened at 0.5 units a sample, 9 contours, 3,237 points. `record/SOURCE.tsv`
  carries the same fields as data.

## The rules, because they decide the number

1. **Attachment.** Each span endpoint is attached to a contour point of its own contour: among the four
   nearest candidates on each side, take the pair with the smallest `d1 + d2` whose arc is no longer than
   1.5 times the chord. Without that bound a thin stroke lets an endpoint attach to the other side of the
   stroke, and the "deviation" becomes the width of the stroke instead of the bow of the arc.
2. **Arc.** The shorter of the two ways round the closed contour.
3. **Ambiguity, one criterion.** An arc is ambiguous when its two ways round have physical lengths within
   5 percent of the longer one. Length is the only test: sample counts are not a measure of an arc, so
   there is no point-count test anywhere in this tool.
4. **Deviation.** The largest perpendicular distance from the arc's interior points to the chord line.
   The two attached endpoints are not interior and are not counted.
5. **Degenerate.** A span whose two endpoints attach to the same contour point has no arc and is counted
   apart rather than given a number.
6. **Derivation.** A contour point is a corner when the direction turns by 60 degrees or more between the
   point three samples before it and the point three samples after it, and it is the local maximum of
   that turn within those six samples. A contour with fewer than two corners is split at the two points
   farthest apart. The split points cut the contour into arcs, and an arc is cut at its arc-length
   midpoint until the piece is at most 32 units of arc and at most 1.45 times its own chord. The second
   bound keeps every span inside the attachment rule, so a span this card measures is never a span this
   card cannot measure. The rule uses corner geometry, arc length and chord length only. It never reads a
   distance to a chord, so a span cannot be shaped by the deviation it is later measured for.

## The desk's span pairs

The 55 pairs in `record/liberation-sans-2.1.5-span-pairs.tsv` are what rule 6 produces on this contour.
They are not a type designer's segmentation and not an accepted fit. They are the desk's, produced by the
tool you have, so you can reproduce them exactly. If your fitter produces different pairs, the same tool
measures those the same way and the two distributions go side by side.

## The desk's measurement, on the contour in this packet

```
SPANS total=55 measurable=55 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=2.9883 p90=5.4006 p99=8.1824 max=8.1824 mean=2.9314
BOW above_1.0px=44
BOW above_2.0px=36
BOW above_4.0px=13
BY_LENGTH chord_0-8 spans=9 p50=0.0000 p90=0.1126 max=0.1204
BY_LENGTH chord_8-16 spans=13 p50=2.6232 p90=3.5718 max=3.5870
BY_LENGTH chord_16-32 spans=33 p50=3.6162 p90=6.9738 max=8.1824
BY_LENGTH chord_32-64 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=12 p50=2.9206 p90=8.1812 max=8.1824
BY_GLYPH glyph=e spans=7 p50=2.6232 p90=4.6701 max=4.6701
BY_GLYPH glyph=g spans=17 p50=1.7848 p90=3.5912 max=4.2224
BY_GLYPH glyph=o spans=8 p50=3.4394 p90=4.9640 max=4.9640
BY_GLYPH glyph=s spans=11 p50=3.0155 p90=5.1013 max=5.6002
```

Derivation summary, from `python3 deviation.py --derive record/liberation-sans-2.1.5-contours.tsv`:

```
DERIVE glyph=a contour=0 points=510 corners=7 spans=10 max_arc=30.3986
DERIVE glyph=a contour=1 points=147 corners=1 spans=2 max_arc=26.5271
DERIVE glyph=e contour=0 points=447 corners=3 spans=5 max_arc=16.7754
DERIVE glyph=e contour=1 points=101 corners=1 spans=2 max_arc=23.0350
DERIVE glyph=g contour=0 points=608 corners=6 spans=13 max_arc=19.3623
DERIVE glyph=g contour=1 points=235 corners=0 spans=4 max_arc=17.3269
DERIVE glyph=o contour=0 points=377 corners=0 spans=4 max_arc=26.9940
DERIVE glyph=o contour=1 points=243 corners=0 spans=4 max_arc=19.1374
DERIVE glyph=s contour=0 points=569 corners=4 spans=11 max_arc=22.5002
DERIVE total_spans=55
```

## What you can do that the desk cannot

- capture the same glyphs from the same font file and check our points against yours;
- substitute your own span pairs, from your own fitter, on the same contour, and compare the two
  distributions;
- capture a contour from a different face and run the same tool on it: the chord bands do not depend on
  whose contour it is, which is what makes a band-by-band comparison meaningful.

## Limits, stated plainly

- The corner test is a threshold: 60 degrees over a window of three samples at 0.5 units a sample. At
  this size a tight curve can read as a corner and a very shallow corner can read as a curve. The corner
  count is printed for every contour so the choice is visible.
- The 32-unit and 1.45 caps decide how long a span may be, and a different cap gives a different
  distribution. They are part of the result, not an implementation detail.
- Numbers are in the contour's units, which are pixels at 64 px em. To express a deviation in font units,
  multiply by 32 for the 2048-unit em.

## The red arm, and how it is judged

`sh run.sh` runs the mutation that replaces each arc with the chord that stands in for it. That mutation
is the defect this card exists to expose: a fitter that measures the contour instead of the span reports
zero everywhere. The script checks the mutation's own printed line rather than merely a non-zero exit,
because a crash and a caught defect both exit non-zero and only one of them is the arm working. The
negative run is judged through `run.sh`, not by running the bare command and reading its exit code.

## How to report back

Two things, and the second matters as much as the first: the numbers you get, and the pairs you used. If
your pairs differ from ours, send yours as coordinates in the same format, so the difference between the
two distributions can be read as a difference in segmentation or as a difference in the contour, and not
as a difference in tooling.
