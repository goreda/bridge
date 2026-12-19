# 1ns-ring-iou-bold-01 - the same ring-level IoU on the bold weight

`1ns-ring-iou-02` measured, ring by ring, the glyph IoU of the chord form against the cubic form on the regular
weight, and every one of its 27 rows came back positive: on that corpus no ring is better off straight. This card
asks the obvious next question on a different corpus, the bold weight, with its own bytes: is that a property of
the weight, or of the protocol.

No verdict is asked for and none is given. Numbers only, and the numbers below are the desk's own.

## The input, pinned

Liberation Sans Bold 2.1.5, the same five glyphs and the same nine rings, 3,166 points, closing segment sampled,
em 64 px, 0.5 font units per sample, one span set of 59 spans:

- `files/ring/record/liberation-sans-bold-2.1.5-contours.tsv`, 3,166 points, sha256 `ef6525e5e071848b...`;
- `files/ring/record/liberation-sans-bold-2.1.5-span-pairs.tsv`, 59 spans, sha256 `78e41f65ba890ef0...`.

Both are byte-identical to the copies in the landed bold deviation packet, and `MANIFEST.tsv` carries their full
hashes so that can be checked rather than believed. Licence text in `files/ring/record/SOURCE-LICENSE.txt`.

## The renders, and the one construction

The same protocol as `1ns-ring-iou-02`, unchanged: 8 samples per px, even-odd fill, no antialiasing, and for each
ring three renders in which only that ring's own form changes.

- **reference**: every ring drawn through its captured contour points, in order;
- **chord(r)**: the reference with ring r alone drawn as the polygon through its spans' endpoints;
- **cubic(r)**: the reference with ring r alone drawn as its cubic spans.

`iou_chord = IoU(chord(r), reference)`, `iou_cubic = IoU(cubic(r), reference)`, `delta = iou_cubic - iou_chord`,
and a delta at or under 5e-4 is printed `below_floor` and is not a claim.

The cubic: with `P0` and `P3` the span's endpoints and `M` the point half way along its arc by arc length,
`C1 = P0 + (4/3)(M - P0)` and `C2 = P3 + (4/3)(M - P3)`, which puts the curve on `M` at `t = 1/2` because
`B(1/2) = (P0 + 3 C1 + 3 C2 + P3) / 8`. Sixteen samples per span.

## The desk's geometry on the bold corpus

```
CAP cap=liberation-sans-bold-2.1.5 spans=59 rings=9
RING ring=a:0 spans=10 chords=145.5562 contour=168.7188 ratio=0.862715 maxbow=7.7593
RING ring=a:1 spans=3 chords=32.8610 contour=36.3414 ratio=0.904229 maxbow=3.8912
RING ring=e:0 spans=8 chords=139.8875 contour=153.1089 ratio=0.913647 maxbow=6.1350
RING ring=e:1 spans=3 chords=34.1108 contour=37.0540 ratio=0.920569 maxbow=2.3452
RING ring=g:0 spans=13 chords=188.6570 contour=201.5174 ratio=0.936182 maxbow=4.0673
RING ring=g:1 spans=2 chords=45.3943 contour=60.0457 ratio=0.755996 maxbow=8.3243
RING ring=o:0 spans=4 chords=107.6776 contour=112.8789 ratio=0.953921 maxbow=3.9162
RING ring=o:1 spans=4 chords=59.0364 contour=64.1041 ratio=0.920946 maxbow=3.6338
RING ring=s:0 spans=12 chords=169.6865 contour=189.8056 ratio=0.894002 maxbow=4.2817
CAP_TOTAL cap=liberation-sans-bold-2.1.5 spans=59
TOTAL spans=59
```

## The desk's IoU on the bold corpus

```
GLYPH glyph=a rings=2 samples=290x298
RING ring=a:0 spans=10 iou_chord=0.404606 iou_cubic=0.838031 delta=+0.433425 claim
RING ring=a:1 spans=3 iou_chord=0.935023 iou_cubic=0.986831 delta=+0.051808 claim
GLYPH glyph=e rings=2 samples=265x298
RING ring=e:0 spans=8 iou_chord=0.524297 iou_cubic=0.913065 delta=+0.388769 claim
RING ring=e:1 spans=3 iou_chord=0.951347 iou_cubic=0.986905 delta=+0.035558 claim
GLYPH glyph=g rings=2 samples=275x402
RING ring=g:0 spans=13 iou_chord=0.740106 iou_cubic=0.943937 delta=+0.203831 claim
RING ring=g:1 spans=2 iou_chord=0.783574 iou_cubic=0.920015 delta=+0.136441 claim
GLYPH glyph=o rings=2 samples=290x298
RING ring=o:0 spans=4 iou_chord=0.624557 iou_cubic=0.940770 delta=+0.316213 claim
RING ring=o:1 spans=4 iou_chord=0.874547 iou_cubic=0.974897 delta=+0.100350 claim
GLYPH glyph=s rings=1 samples=263x298
RING ring=s:0 spans=12 iou_chord=0.550170 iou_cubic=0.876674 delta=+0.326504 claim
```

Nine rings, every delta positive and every one of them far above the floor, from `+0.035558` on `e:1` to
`+0.433425` on `a:0`. The bold corpus reproduces the regular corpus's result in direction and does not reproduce
it in size: on the regular weight the smallest gain was `+0.041423` and the largest `+0.464984`; here the range is
narrower at the small end and wider in the middle. Whether that is the weight or the span derivation is the
question this card hands to the lab.

## The full run

```
SELFTEST_OK checks=8 cases=4
SELFTEST_OK checks=7 cases=4
--- the bold corpus, ring by ring
CAP cap=liberation-sans-bold-2.1.5 spans=59 rings=9
RING ring=a:0 spans=10 chords=145.5562 contour=168.7188 ratio=0.862715 maxbow=7.7593
RING ring=a:1 spans=3 chords=32.8610 contour=36.3414 ratio=0.904229 maxbow=3.8912
RING ring=e:0 spans=8 chords=139.8875 contour=153.1089 ratio=0.913647 maxbow=6.1350
RING ring=e:1 spans=3 chords=34.1108 contour=37.0540 ratio=0.920569 maxbow=2.3452
RING ring=g:0 spans=13 chords=188.6570 contour=201.5174 ratio=0.936182 maxbow=4.0673
RING ring=g:1 spans=2 chords=45.3943 contour=60.0457 ratio=0.755996 maxbow=8.3243
RING ring=o:0 spans=4 chords=107.6776 contour=112.8789 ratio=0.953921 maxbow=3.9162
RING ring=o:1 spans=4 chords=59.0364 contour=64.1041 ratio=0.920946 maxbow=3.6338
RING ring=s:0 spans=12 chords=169.6865 contour=189.8056 ratio=0.894002 maxbow=4.2817
CAP_TOTAL cap=liberation-sans-bold-2.1.5 spans=59
TOTAL spans=59
--- the IoU, per ring, on the bold corpus
GLYPH glyph=a rings=2 samples=290x298
RING ring=a:0 spans=10 iou_chord=0.404606 iou_cubic=0.838031 delta=+0.433425 claim
RING ring=a:1 spans=3 iou_chord=0.935023 iou_cubic=0.986831 delta=+0.051808 claim
GLYPH glyph=e rings=2 samples=265x298
RING ring=e:0 spans=8 iou_chord=0.524297 iou_cubic=0.913065 delta=+0.388769 claim
RING ring=e:1 spans=3 iou_chord=0.951347 iou_cubic=0.986905 delta=+0.035558 claim
GLYPH glyph=g rings=2 samples=275x402
RING ring=g:0 spans=13 iou_chord=0.740106 iou_cubic=0.943937 delta=+0.203831 claim
RING ring=g:1 spans=2 iou_chord=0.783574 iou_cubic=0.920015 delta=+0.136441 claim
GLYPH glyph=o rings=2 samples=290x298
RING ring=o:0 spans=4 iou_chord=0.624557 iou_cubic=0.940770 delta=+0.316213 claim
RING ring=o:1 spans=4 iou_chord=0.874547 iou_cubic=0.974897 delta=+0.100350 claim
GLYPH glyph=s rings=1 samples=263x298
RING ring=s:0 spans=12 iou_chord=0.550170 iou_cubic=0.876674 delta=+0.326504 claim
IOU_OK all nine bold rings clear the 5e-4 floor, and three rows are pinned above
--- arm: the cubic replaced by the chord, which must collapse every delta to zero
GLYPH glyph=a rings=2 samples=290x298
RING ring=a:0 spans=10 iou_chord=0.404606 iou_cubic=0.404606 delta=+0.000000 below_floor
RING ring=a:1 spans=3 iou_chord=0.935023 iou_cubic=0.935023 delta=+0.000000 below_floor
REDARM_OK with the cubic replaced by its chord every delta is zero, so a reported delta is the form's
```

## What the lab is asked for

1. **Reproduce the bold table with your own renderer**, at your own resolution, and state the resolution, whether
   antialiasing was on, and the fill rule.
2. **Say whether any bold ring's delta falls at or under 5e-4.** The desk found none.
3. **Compare the two corpora ring by ring**: does the bold corpus order its rings by delta the same way the
   regular corpus does, and does any ring change side. A protocol that holds its ordering across two weights is
   measuring the form; one that does not is measuring the capture.
4. **Name any bold ring whose chord form is already good enough** that converting it would be waste, with the
   number that makes it so. `e:1` at `iou_chord=0.951347` is the closest the desk's numbers come to that.

## Limits, stated plainly

- IoU is a raster measure: at 8 samples per px a one-pixel feature is eight samples wide, and the floor exists
  because of that quantisation, not because the shapes are that close.
- The unit of decision is a ring, not a glyph: a glyph with two rings gets two rows.
- The cubic construction is a stated construction, not the product's curve fitting.
- The bold contour is a different capture from the regular one: same font version, same glyphs, different weight.
  A difference between the two tables can come from the weight, the capture, or the span derivation, and this card
  does not separate them.

## How to report back

Your bold per-ring table with both IoU values and the delta, your grid's resolution, antialiasing and fill rule;
the rings at or under the floor; the ring-by-ring comparison with the regular corpus; and the ring, if any, whose
chord form is good enough.
