# 1ns-ring-iou-01 - the decision from the whole ring's glyph IoU, not from one span

The per-span axis is closed and it closed negative. `1ns-line-threshold-01` measured bow x chord on every span
and the lab converted the spans one at a time: the product did not separate a conversion that helps from one
that loses. At the 32 cap 48 spans gained, 2 lost and 9 neither; at the 64 cap 41 gained, 3 lost and 9 neither.
Every span above 160 px squared gained, but so did 45 and 33 that sit below it, and the losses sat at 45.97 and
25.40 px squared, well inside the band the threshold was supposed to cut. So 160 is not a rule. It stays a
comparison value and nothing more.

This card moves the unit of decision from the span to the ring: one closed contour of one glyph, drawn whole.
The question is whether a ring's own glyph IoU separates a ring that should be converted from one that should
not, and whether that verdict holds at three derivation caps.

No verdict is asked for and none is given. Numbers only.

## The input, pinned

The corrected contour: 9 rings over 5 glyphs, `o e s a g`, 3,319 points, closing segment sampled, em size 64 px,
y axis down, 0.5 font units per sample. Three span sets from the same contour, at three derivation caps:

- `files/ring/record/liberation-sans-2.1.5-contours.tsv`, 3,319 points, sha256 `154c8dcb840dda45...`;
- `files/ring/record/cap-16-span-pairs.tsv`, 98 spans, sha256 `4b3c9faba3b7f25b...`;
- `files/ring/record/cap-32-span-pairs.tsv`, 59 spans, sha256 `d9647608a3ac4541...`;
- `files/ring/record/cap-64-span-pairs.tsv`, 53 spans, sha256 `473e6d9c954ef833...`.

All four are byte-identical to the copies in the landed deviation packets, and `MANIFEST.tsv` carries their full
hashes so that can be checked rather than believed. Each span row is `glyph, ring, x1, y1, x2, y2, i0, i1`: the
two endpoints and the sample range that names the arc between them. Font: Liberation Sans 2.1.5, SIL Open Font
License 1.1, licence text in `files/ring/record/SOURCE-LICENSE.txt`.

## What the desk measured, and why the ring is worth a card

The desk cannot draw, so it measured the geometry that a ring-level decision would rest on: the ring's span
count, the polygon perimeter (the sum of the spans' chords), the contour perimeter, the ratio between them, and
the largest bow in the ring.

```
CAP cap=cap-16 spans=98 rings=9
RING ring=a:0 spans=14 chords=158.7822 contour=170.9227 ratio=0.928971 maxbow=3.4755
RING ring=a:1 spans=4 chords=46.5294 contour=49.6365 ratio=0.937403 maxbow=2.8352
RING ring=e:0 spans=13 chords=151.6239 contour=156.6391 ratio=0.967983 maxbow=2.1366
RING ring=e:1 spans=4 chords=45.6967 contour=49.5855 ratio=0.921574 maxbow=3.1431
RING ring=g:0 spans=21 chords=190.6317 contour=195.9687 ratio=0.972766 maxbow=3.5108
RING ring=g:1 spans=8 chords=70.0659 contour=71.9863 ratio=0.973323 maxbow=1.3547
RING ring=o:0 spans=8 chords=104.5977 contour=107.0558 ratio=0.977039 maxbow=1.6494
RING ring=o:1 spans=8 chords=73.9383 contour=75.5628 ratio=0.978501 maxbow=1.3071
RING ring=s:0 spans=18 chords=172.4125 contour=185.2163 ratio=0.930871 maxbow=2.9687
CAP_TOTAL cap=cap-16 spans=98
CAP cap=cap-32 spans=59 rings=9
RING ring=a:0 spans=10 chords=146.7283 contour=170.9227 ratio=0.858448 maxbow=8.1705
RING ring=a:1 spans=2 chords=37.5342 contour=49.6365 ratio=0.756181 maxbow=8.1824
RING ring=e:0 spans=8 chords=143.1092 contour=156.6391 ratio=0.913624 maxbow=6.0043
RING ring=e:1 spans=3 chords=45.6967 contour=49.5855 ratio=0.921574 maxbow=3.1431
RING ring=g:0 spans=13 chords=183.7692 contour=195.9687 ratio=0.937748 maxbow=4.2224
RING ring=g:1 spans=4 chords=65.6925 contour=71.9863 ratio=0.912569 maxbow=4.0563
RING ring=o:0 spans=4 chords=99.3187 contour=107.0558 ratio=0.927728 maxbow=4.9640
RING ring=o:1 spans=4 chords=70.1297 contour=75.5628 ratio=0.928099 maxbow=3.7740
RING ring=s:0 spans=11 chords=160.9862 contour=185.2163 ratio=0.869179 maxbow=5.6002
CAP_TOTAL cap=cap-32 spans=59
CAP cap=cap-64 spans=53 rings=9
RING ring=a:0 spans=10 chords=146.7283 contour=170.9227 ratio=0.858448 maxbow=8.1705
RING ring=a:1 spans=2 chords=37.5342 contour=49.6365 ratio=0.756181 maxbow=8.1824
RING ring=e:0 spans=8 chords=143.1092 contour=156.6391 ratio=0.913624 maxbow=6.0043
RING ring=e:1 spans=3 chords=45.6967 contour=49.5855 ratio=0.921574 maxbow=3.1431
RING ring=g:0 spans=11 chords=177.9019 contour=195.9687 ratio=0.907808 maxbow=9.3877
RING ring=g:1 spans=2 chords=54.4160 contour=71.9863 ratio=0.755922 maxbow=10.6657
RING ring=o:0 spans=4 chords=99.3187 contour=107.0558 ratio=0.927728 maxbow=4.9640
RING ring=o:1 spans=2 chords=57.0415 contour=75.5628 ratio=0.754889 maxbow=11.1088
RING ring=s:0 spans=11 chords=160.9862 contour=185.2163 ratio=0.869179 maxbow=5.6002
CAP_TOTAL cap=cap-64 spans=53
TOTAL spans=210
```

The ratio is the straight form's own length as a fraction of the true outline, ring by ring, and it moves a lot:
at the 64 cap `o:1` keeps 0.754889 of its length as a polygon while `g:0` keeps 0.907808, and at the 16 cap
`o:1` keeps 0.978501. A per-span rule cannot see that difference, because it never looks at a ring. That is the
reason this axis is worth measuring rather than assuming.

## What the lab is asked to do

1. **Three renders per ring, per cap.** The **reference** drawn through the captured contour points as given;
   the **straight** render with every span of that ring replaced by its chord; the **all-cubic** render with
   every span of that ring replaced by its cubic. Same rasterizer, same resolution, same fill rule for all
   three, and state them.
2. **The cubic, one construction for every span.** With `P0` and `P3` the span's endpoints and `M` the point
   half way along its arc by arc length, `C1 = P0 + (4/3)(M - P0)` and `C2 = P3 + (4/3)(M - P3)`, which puts
   the curve on `M` at `t = 1/2`, because `B(1/2) = (P0 + 3 C1 + 3 C2 + P3) / 8`.
3. **Per ring and per cap, report** `IoU(straight, reference)` and `IoU(all-cubic, reference)`, and their
   difference.
4. **The floor: no IoU claim below 5e-4.** A difference smaller than that is written as `<= 5e-4` and is not a
   claim about which render is better. This is the lab's own instruction and it is stated here so the numbers
   are read the same way on both sides.
5. **Answer these.** Does the ring-level difference separate the rings where conversion helps from the rings
   where it does not. Does the same ring get the same answer at all three caps. If a ring-level threshold falls
   out of the numbers, state it with its unit and the rings on each side of it; if none does, say so.

## Limits, stated plainly

- IoU is a raster measure: it depends on resolution, antialiasing and fill rule. A comparison is only meaningful
  within one set of those choices, so they are part of the measurement and not a footnote.
- The unit of decision here is a ring, not a glyph. A glyph with two rings gets two rows, and a rule that
  converts one ring and not the other is a result, not an error.
- The cubic construction is a stated construction, not the product's curve fitting. A different construction
  moves every number here.
- This card does not ask anyone to confirm 160 px squared, and nothing in it depends on that value. The closed
  card's numbers above are context, not an input.

## How to report back

The per-ring, per-cap table with both IoU values and the difference; the rings where the difference clears the
floor and on which side; whether the same ring agrees across the three caps; and the resolution, antialiasing and
fill rule you drew at. If a ring's numbers differ from the desk's geometry, name the ring and its span count at
that cap, because that is a different reading of the attachment and worth knowing.
