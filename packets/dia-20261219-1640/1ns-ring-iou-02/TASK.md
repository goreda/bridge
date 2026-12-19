# 1ns-ring-iou-02 - per ring, the glyph IoU of the chord form against the cubic form

This revision supersedes `1ns-ring-iou-01` at `packets/dia-20261219-1636/`, and it exists because the first cut
asked for a number it did not measure: its own run printed each ring's chord-to-contour ratio and its largest
bow, and never an IoU, so a lab would have spent a round measuring something the desk had not. The renderer is in
this packet now. Every IoU below is the desk's own, on the pinned bytes, and the lab's job is to compare against
its own, not to supply the desk's.

The unit of decision is a ring, not a span, and the number is an IoU, not a product. `1ns-line-threshold-01`
closed the per-span axis negative: bow x chord did not separate a conversion that helps from one that loses (at
the 32 cap 48 spans gained, 2 lost, 9 neither; at the 64 cap 41/3/9; every span above 160 px squared gained, but
so did 45 and 33 below it, and the losses sat at 45.97 and 25.40 px squared). So 160 is not a rule. It appears
here only as the closed card's context.

## The input, pinned

The corrected contour: 9 rings over 5 glyphs, `o e s a g`, 3,319 points, closing segment sampled, em size 64 px,
y axis down, 0.5 font units per sample. Three span sets from the same contour:

- `files/ring/record/liberation-sans-2.1.5-contours.tsv`, 3,319 points, sha256 `154c8dcb840dda45...`;
- `files/ring/record/cap-16-span-pairs.tsv`, 98 spans, sha256 `4b3c9faba3b7f25b...`;
- `files/ring/record/cap-32-span-pairs.tsv`, 59 spans, sha256 `d9647608a3ac4541...`;
- `files/ring/record/cap-64-span-pairs.tsv`, 53 spans, sha256 `473e6d9c954ef833...`.

All four are byte-identical to the copies in the landed deviation packets. A span row is
`glyph, ring, x1, y1, x2, y2, i0, i1`: the two endpoints and the sample range that names the arc between them.
Font: Liberation Sans 2.1.5, SIL Open Font License 1.1, licence in `files/ring/record/SOURCE-LICENSE.txt`.

## The renders, and the one construction

Every render is on the same sample grid: 8 samples per px, filled by the even-odd rule, no antialiasing. Three
renders per ring, and only one ring's own form changes between them:

- **reference**: every ring drawn through its captured contour points, in order;
- **chord(r)**: the reference with ring r alone drawn as the polygon through its spans' endpoints;
- **cubic(r)**: the reference with ring r alone drawn as its cubic spans.

`iou_chord = IoU(chord(r), reference)`, `iou_cubic = IoU(cubic(r), reference)`, `delta = iou_cubic - iou_chord`.
A delta at or under 5e-4 is printed `below_floor` and is not a claim about which form is closer.

The cubic, one construction for every span: with `P0` and `P3` the span's endpoints and `M` the point half way
along its arc by arc length, `C1 = P0 + (4/3)(M - P0)` and `C2 = P3 + (4/3)(M - P3)`, which puts the curve on
`M` at `t = 1/2` because `B(1/2) = (P0 + 3 C1 + 3 C2 + P3) / 8`. Each span is sampled at 16 points.

## The desk's geometry, which says why a ring is worth a card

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

The ratio is the chord polygon's own length as a fraction of the true outline, ring by ring: at the 64 cap `o:1`
keeps 0.754889 of its length as a polygon while `g:0` keeps 0.907808, and at the 16 cap `o:1` keeps 0.978501. A
per-span rule cannot see that, because it never looks at a ring.

## The desk's IoU, per ring, at the three caps

```
== cap-16
GLYPH glyph=a rings=2 samples=280x298
RING ring=a:0 spans=14 iou_chord=0.664865 iou_cubic=0.912251 delta=+0.247386 claim
RING ring=a:1 spans=4 iou_chord=0.919419 iou_cubic=0.981828 delta=+0.062409 claim
GLYPH glyph=e rings=2 samples=258x298
RING ring=e:0 spans=13 iou_chord=0.805286 iou_cubic=0.948041 delta=+0.142755 claim
RING ring=e:1 spans=4 iou_chord=0.896839 iou_cubic=0.971327 delta=+0.074488 claim
GLYPH glyph=g rings=2 samples=248x398
RING ring=g:0 spans=21 iou_chord=0.864670 iou_cubic=0.971208 delta=+0.106538 claim
RING ring=g:1 spans=8 iou_chord=0.950800 iou_cubic=0.992223 delta=+0.041423 claim
GLYPH glyph=o rings=2 samples=259x298
RING ring=o:0 spans=8 iou_chord=0.851350 iou_cubic=0.961158 delta=+0.109808 claim
RING ring=o:1 spans=8 iou_chord=0.935380 iou_cubic=0.982596 delta=+0.047216 claim
GLYPH glyph=s rings=1 samples=241x297
RING ring=s:0 spans=18 iou_chord=0.678938 iou_cubic=0.925413 delta=+0.246475 claim
== cap-32
GLYPH glyph=a rings=2 samples=280x298
RING ring=a:0 spans=10 iou_chord=0.300757 iou_cubic=0.764648 delta=+0.463891 claim
RING ring=a:1 spans=2 iou_chord=0.750709 iou_cubic=0.930937 delta=+0.180228 claim
GLYPH glyph=e rings=2 samples=258x298
RING ring=e:0 spans=8 iou_chord=0.408890 iou_cubic=0.873874 delta=+0.464984 claim
RING ring=e:1 spans=3 iou_chord=0.896839 iou_cubic=0.971327 delta=+0.074488 claim
GLYPH glyph=g rings=2 samples=248x398
RING ring=g:0 spans=13 iou_chord=0.638326 iou_cubic=0.923249 delta=+0.284923 claim
RING ring=g:1 spans=4 iou_chord=0.838527 iou_cubic=0.958871 delta=+0.120343 claim
GLYPH glyph=o rings=2 samples=259x298
RING ring=o:0 spans=4 iou_chord=0.436777 iou_cubic=0.880064 delta=+0.443287 claim
RING ring=o:1 spans=4 iou_chord=0.788623 iou_cubic=0.947248 delta=+0.158625 claim
GLYPH glyph=s rings=1 samples=241x297
RING ring=s:0 spans=11 iou_chord=0.334282 iou_cubic=0.738136 delta=+0.403854 claim
== cap-64
GLYPH glyph=a rings=2 samples=280x298
RING ring=a:0 spans=10 iou_chord=0.300757 iou_cubic=0.764648 delta=+0.463891 claim
RING ring=a:1 spans=2 iou_chord=0.750709 iou_cubic=0.930937 delta=+0.180228 claim
GLYPH glyph=e rings=2 samples=258x298
RING ring=e:0 spans=8 iou_chord=0.408890 iou_cubic=0.873874 delta=+0.464984 claim
RING ring=e:1 spans=3 iou_chord=0.896839 iou_cubic=0.971327 delta=+0.074488 claim
GLYPH glyph=g rings=2 samples=248x398
RING ring=g:0 spans=11 iou_chord=0.550727 iou_cubic=0.851543 delta=+0.300816 claim
RING ring=g:1 spans=2 iou_chord=0.637516 iou_cubic=0.857648 delta=+0.220132 claim
GLYPH glyph=o rings=2 samples=259x298
RING ring=o:0 spans=4 iou_chord=0.436777 iou_cubic=0.880064 delta=+0.443287 claim
RING ring=o:1 spans=2 iou_chord=0.528990 iou_cubic=0.816246 delta=+0.287256 claim
GLYPH glyph=s rings=1 samples=241x297
RING ring=s:0 spans=11 iou_chord=0.334282 iou_cubic=0.738136 delta=+0.403854 claim
```

Every one of the 27 ring rows clears the floor. The chord form's IoU falls as the cap loosens (a:0 reads 0.664865
at the 16 cap and 0.300757 at the 32 and 64 caps), so the ring that loses most is the same ring at every cap
while the size of the gain changes with the cap. The desk's reading is that on this corpus no ring is better off
straight, which makes the interesting question the lab's: at what cap, and on what corpus, a ring's chord form is
good enough that converting it is waste.

## The full run

```
SELFTEST_OK checks=8 cases=4
SELFTEST_OK checks=7 cases=4
--- the geometry, ring by ring, at the three caps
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
COUNTS_OK the three caps carry 98, 59 and 53 spans over nine rings each, and sum to 210
--- the IoU, per ring, at the three caps
== cap-16
GLYPH glyph=a rings=2 samples=280x298
RING ring=a:0 spans=14 iou_chord=0.664865 iou_cubic=0.912251 delta=+0.247386 claim
RING ring=a:1 spans=4 iou_chord=0.919419 iou_cubic=0.981828 delta=+0.062409 claim
GLYPH glyph=e rings=2 samples=258x298
RING ring=e:0 spans=13 iou_chord=0.805286 iou_cubic=0.948041 delta=+0.142755 claim
RING ring=e:1 spans=4 iou_chord=0.896839 iou_cubic=0.971327 delta=+0.074488 claim
GLYPH glyph=g rings=2 samples=248x398
RING ring=g:0 spans=21 iou_chord=0.864670 iou_cubic=0.971208 delta=+0.106538 claim
RING ring=g:1 spans=8 iou_chord=0.950800 iou_cubic=0.992223 delta=+0.041423 claim
GLYPH glyph=o rings=2 samples=259x298
RING ring=o:0 spans=8 iou_chord=0.851350 iou_cubic=0.961158 delta=+0.109808 claim
RING ring=o:1 spans=8 iou_chord=0.935380 iou_cubic=0.982596 delta=+0.047216 claim
GLYPH glyph=s rings=1 samples=241x297
RING ring=s:0 spans=18 iou_chord=0.678938 iou_cubic=0.925413 delta=+0.246475 claim
== cap-32
GLYPH glyph=a rings=2 samples=280x298
RING ring=a:0 spans=10 iou_chord=0.300757 iou_cubic=0.764648 delta=+0.463891 claim
RING ring=a:1 spans=2 iou_chord=0.750709 iou_cubic=0.930937 delta=+0.180228 claim
GLYPH glyph=e rings=2 samples=258x298
RING ring=e:0 spans=8 iou_chord=0.408890 iou_cubic=0.873874 delta=+0.464984 claim
RING ring=e:1 spans=3 iou_chord=0.896839 iou_cubic=0.971327 delta=+0.074488 claim
GLYPH glyph=g rings=2 samples=248x398
RING ring=g:0 spans=13 iou_chord=0.638326 iou_cubic=0.923249 delta=+0.284923 claim
RING ring=g:1 spans=4 iou_chord=0.838527 iou_cubic=0.958871 delta=+0.120343 claim
GLYPH glyph=o rings=2 samples=259x298
RING ring=o:0 spans=4 iou_chord=0.436777 iou_cubic=0.880064 delta=+0.443287 claim
RING ring=o:1 spans=4 iou_chord=0.788623 iou_cubic=0.947248 delta=+0.158625 claim
GLYPH glyph=s rings=1 samples=241x297
RING ring=s:0 spans=11 iou_chord=0.334282 iou_cubic=0.738136 delta=+0.403854 claim
== cap-64
GLYPH glyph=a rings=2 samples=280x298
RING ring=a:0 spans=10 iou_chord=0.300757 iou_cubic=0.764648 delta=+0.463891 claim
RING ring=a:1 spans=2 iou_chord=0.750709 iou_cubic=0.930937 delta=+0.180228 claim
GLYPH glyph=e rings=2 samples=258x298
RING ring=e:0 spans=8 iou_chord=0.408890 iou_cubic=0.873874 delta=+0.464984 claim
RING ring=e:1 spans=3 iou_chord=0.896839 iou_cubic=0.971327 delta=+0.074488 claim
GLYPH glyph=g rings=2 samples=248x398
RING ring=g:0 spans=11 iou_chord=0.550727 iou_cubic=0.851543 delta=+0.300816 claim
RING ring=g:1 spans=2 iou_chord=0.637516 iou_cubic=0.857648 delta=+0.220132 claim
GLYPH glyph=o rings=2 samples=259x298
RING ring=o:0 spans=4 iou_chord=0.436777 iou_cubic=0.880064 delta=+0.443287 claim
RING ring=o:1 spans=2 iou_chord=0.528990 iou_cubic=0.816246 delta=+0.287256 claim
GLYPH glyph=s rings=1 samples=241x297
RING ring=s:0 spans=11 iou_chord=0.334282 iou_cubic=0.738136 delta=+0.403854 claim
IOU_OK every one of the 27 ring rows clears the 5e-4 floor, and three of them are pinned above
--- arm: the cubic replaced by the chord, which must collapse every delta to zero
GLYPH glyph=a rings=2 samples=280x298
RING ring=a:0 spans=10 iou_chord=0.300757 iou_cubic=0.300757 delta=+0.000000 below_floor
RING ring=a:1 spans=2 iou_chord=0.750709 iou_cubic=0.750709 delta=+0.000000 below_floor
REDARM_OK with the cubic replaced by its chord every delta is zero, so a reported delta is the form's
```

## What the lab is asked for

1. **Reproduce the table with your own renderer**, at your own resolution, and state the resolution, whether
   antialiasing was on, and the fill rule. The desk's grid is 8 samples per px, even-odd, no antialiasing; a
   different grid moves the last digits, so report yours with the numbers.
2. **Say whether any ring's delta falls at or under 5e-4** on this corpus. The desk found none; a disagreement
   here is a different reading of a ring's form, and naming the ring is enough.
3. **Say whether the ordering by delta is the same at all three caps.** A rule that survives a cap change is a
   rule; one that does not is a property of the cap.
4. **Name any ring whose chord form is already good enough** that converting it would be waste, with the number
   that makes it so. That is the decision this card exists to inform.

## Limits, stated plainly

- IoU is a raster measure. At 8 samples per px a one-pixel feature is eight samples wide, and a delta under the
  floor is not distinguishable from the grid's own quantisation. The floor is stated for that reason.
- The unit of decision is a ring, not a glyph: a glyph with two rings gets two rows, and a rule that converts one
  ring and not the other is a result, not an error.
- The cubic construction is a stated construction, not the product's curve fitting. A different construction
  moves every number here.
- Nothing here is compiled or run against a product. No card, code or acceptance is claimed.

## How to report back

Your per-ring, per-cap table with both IoU values and the delta, your grid's resolution, antialiasing and fill
rule; the rings where the delta is at or under the floor; whether the ordering by delta survives the cap change;
and the ring, if any, whose chord form is good enough. If a number differs from the desk's, name the ring and its
span count at that cap.
