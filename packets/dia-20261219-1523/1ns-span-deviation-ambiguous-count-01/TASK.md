# 1ns-span-deviation-ambiguous-count-01 - the ambiguity count is of spans, not of rows

The previous card made the ambiguity criterion run on every span and reported `ambiguous_arc=2` at a 64-unit
cap. The count was taken before duplicate rows were removed, so the number was a count of rows that flagged
ambiguous, not of distinct spans that are. On this corpus the two happen to be equal, and a number that is
right by coincidence is the kind of number that goes wrong later without anyone noticing.

## What changed

The criterion is still evaluated for every span; it is now counted after the duplicate check, so
`ambiguous_arc` is a count of **distinct spans**. The card says it in those words, and the run proves it: the
same 53 spans written twice give 53 repeats and the ambiguity count stays at 2.

```
SPANS total=53 measurable=53 degenerate=0 ambiguous_arc=2 uncertain=0 attachment_moved=0
DUPLICATES pairs=53 unique=53 rule=the_same_two_endpoints_and_the_same_side
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=3.1431 p90=8.1800 p99=11.0184 max=11.1088 mean=3.6712
BOW above_1.0px=41
BOW above_2.0px=37
BOW above_4.0px=20
BY_LENGTH chord_0-8 spans=9 p50=0.0000 p90=0.1126 max=0.1204
BY_LENGTH chord_8-16 spans=11 p50=2.3657 p90=3.4755 max=3.5108
BY_LENGTH chord_16-32 spans=32 p50=4.9017 p90=9.3307 max=11.1088
BY_LENGTH chord_32-64 spans=1 p50=0.2521 p90=0.2521 max=0.2521
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=12 p50=2.9206 p90=8.0610 max=8.1824
BY_GLYPH glyph=e spans=11 p50=3.0266 p90=5.3045 max=6.0043
BY_GLYPH glyph=g spans=13 p50=2.7986 p90=9.2737 max=10.6657
BY_GLYPH glyph=o spans=6 p50=4.6171 p90=11.0218 max=11.1088
BY_GLYPH glyph=s spans=11 p50=3.0155 p90=5.1013 max=5.6002
```

Without the fix that run would read `ambiguous_arc=4`, because four rows carry the flag while two spans do.

## The desk's numbers, unchanged

At a 64-unit cap the corpus has two ambiguous spans, both in the `o` counter: the two ways round between the
same pair of points, 37.8899 px and 37.6729 px of arc, a difference of 0.5728 percent of the longer one. Both
are in the distribution, as they must be: a span is not removed because its two ways round are close, it is
counted so the reader knows the side was a close call.

```
SPANS total=53 measurable=53 degenerate=0 ambiguous_arc=2 uncertain=0 attachment_moved=0
DUPLICATES pairs=0 unique=53 rule=the_same_two_endpoints_and_the_same_side
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=3.1431 p90=8.1800 p99=11.0184 max=11.1088 mean=3.6712
BOW above_1.0px=41
BOW above_2.0px=37
BOW above_4.0px=20
BY_LENGTH chord_0-8 spans=9 p50=0.0000 p90=0.1126 max=0.1204
BY_LENGTH chord_8-16 spans=11 p50=2.3657 p90=3.4755 max=3.5108
BY_LENGTH chord_16-32 spans=32 p50=4.9017 p90=9.3307 max=11.1088
BY_LENGTH chord_32-64 spans=1 p50=0.2521 p90=0.2521 max=0.2521
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=12 p50=2.9206 p90=8.0610 max=8.1824
BY_GLYPH glyph=e spans=11 p50=3.0266 p90=5.3045 max=6.0043
BY_GLYPH glyph=g spans=13 p50=2.7986 p90=9.2737 max=10.6657
BY_GLYPH glyph=o spans=6 p50=4.6171 p90=11.0218 max=11.1088
BY_GLYPH glyph=s spans=11 p50=3.0155 p90=5.1013 max=5.6002
```

At the 32-unit cap the count is zero and the corpus is 59 spans; at 16 it is zero and the corpus is 98.

## The full run

```
SELFTEST_OK checks=8 cases=3
CONTOUR_AUDIT total_contours=9 total_points=3319 max_step=0.7500 max_closing=0.5069 limit=1.0000 over=0
DERIVE caps max_arc=32.00 max_ratio=1.45 total_spans=59 duplicates_total=0 spans_over_cap=0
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
SPANS total=98 measurable=98 degenerate=0 ambiguous_arc=0 uncertain=0 attachment_moved=0
DUPLICATES pairs=0 unique=98 rule=the_same_two_endpoints_and_the_same_side
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=0.9032 p90=2.3036 p99=3.4766 max=3.5108 mean=1.1029
BOW above_1.0px=47
BOW above_2.0px=18
BOW above_4.0px=0
BY_LENGTH chord_0-8 spans=10 p50=0.0001 p90=0.2439 max=1.3547
BY_LENGTH chord_8-16 spans=88 p50=1.1225 p90=2.3279 max=3.5108
BY_LENGTH chord_16-32 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_32-64 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=18 p50=1.7323 p90=2.7686 max=3.4755
BY_GLYPH glyph=e spans=17 p50=1.1675 p90=2.4926 max=3.1431
BY_GLYPH glyph=g spans=29 p50=0.5796 p90=1.4313 max=3.5108
BY_GLYPH glyph=o spans=16 p50=0.8221 p90=1.3710 max=1.6494
BY_GLYPH glyph=s spans=18 p50=1.7330 p90=2.2402 max=2.9687
SPANS total=53 measurable=53 degenerate=0 ambiguous_arc=2 uncertain=0 attachment_moved=0
DUPLICATES pairs=0 unique=53 rule=the_same_two_endpoints_and_the_same_side
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=3.1431 p90=8.1800 p99=11.0184 max=11.1088 mean=3.6712
BOW above_1.0px=41
BOW above_2.0px=37
BOW above_4.0px=20
BY_LENGTH chord_0-8 spans=9 p50=0.0000 p90=0.1126 max=0.1204
BY_LENGTH chord_8-16 spans=11 p50=2.3657 p90=3.4755 max=3.5108
BY_LENGTH chord_16-32 spans=32 p50=4.9017 p90=9.3307 max=11.1088
BY_LENGTH chord_32-64 spans=1 p50=0.2521 p90=0.2521 max=0.2521
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=12 p50=2.9206 p90=8.0610 max=8.1824
BY_GLYPH glyph=e spans=11 p50=3.0266 p90=5.3045 max=6.0043
BY_GLYPH glyph=g spans=13 p50=2.7986 p90=9.2737 max=10.6657
BY_GLYPH glyph=o spans=6 p50=4.6171 p90=11.0218 max=11.1088
BY_GLYPH glyph=s spans=11 p50=3.0155 p90=5.1013 max=5.6002
SPANS total=53 measurable=53 degenerate=0 ambiguous_arc=2 uncertain=0 attachment_moved=0
DUPLICATES pairs=53 unique=53 rule=the_same_two_endpoints_and_the_same_side
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
BOW quantiles p50=3.1431 p90=8.1800 p99=11.0184 max=11.1088 mean=3.6712
BOW above_1.0px=41
BOW above_2.0px=37
BOW above_4.0px=20
BY_LENGTH chord_0-8 spans=9 p50=0.0000 p90=0.1126 max=0.1204
BY_LENGTH chord_8-16 spans=11 p50=2.3657 p90=3.4755 max=3.5108
BY_LENGTH chord_16-32 spans=32 p50=4.9017 p90=9.3307 max=11.1088
BY_LENGTH chord_32-64 spans=1 p50=0.2521 p90=0.2521 max=0.2521
BY_LENGTH chord_64-128 spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_LENGTH chord_128+ spans=0 p50=0.0000 p90=0.0000 max=0.0000
BY_GLYPH glyph=a spans=12 p50=2.9206 p90=8.0610 max=8.1824
BY_GLYPH glyph=e spans=11 p50=3.0266 p90=5.3045 max=6.0043
BY_GLYPH glyph=g spans=13 p50=2.7986 p90=9.2737 max=10.6657
BY_GLYPH glyph=o spans=6 p50=4.6171 p90=11.0218 max=11.1088
BY_GLYPH glyph=s spans=11 p50=3.0155 p90=5.1013 max=5.6002
DISTINCT_OK doubling the rows doubles the repeats and leaves ambiguous_arc at 2
REDARM_OK chord-only -> every bow zero, and this script refuses that line
```

## The rules, unchanged except in wording

1. **Attachment.** A six-column span attaches each endpoint to a contour point of its own contour: among the
   four nearest candidates on each side, the pair with the smallest `d1 + d2` whose arc is no longer than 1.5
   times the chord. An eight-column span names its arc by sample range (`i0`, `i1`) and is measured on it.
2. **Ambiguity, one criterion.** Physical length: the two ways round are ambiguous when their lengths are
   within 5 percent of the longer one. `ambiguous_arc` counts distinct spans, after duplicate rows are removed.
3. **Deviation.** The largest perpendicular distance from the arc's interior points to the chord line.
4. **Degenerate.** A span whose two endpoints attach to the same contour point has no arc and is counted apart.
5. **Duplicates.** The same endpoint pair on the same arc, once; `DUPLICATES pairs=N unique=M` prints both.
6. **Derivation.** A corner is a turn of 60 degrees or more measured three samples either side of the point,
   and a local maximum of that turn. A contour with fewer than two corners is split at the two points farthest
   apart. Arcs between consecutive split points are cut at their arc-length midpoint until the piece is at most
   the cap in arc length and at most 1.45 times its own chord.
7. **Audit.** Every derivation reports the longest arc it emitted and how many spans exceed the cap in force;
   every contour is audited for a sampled closure before it is measured.

## The arms, and how they are judged

`sh run.sh` pins the three ambiguity counts (0 at 16, 0 at 32, 2 at 64), then runs the doubled corpus: 53
repeats, 53 distinct spans, ambiguity still 2. That arm is the card: a counter that reads rows instead of spans
fails it. The chord-only mutation and the contour audit are carried unchanged from the previous card.

## The source

Liberation Sans, Version 2.1.5, SIL Open Font License 1.1, licence text in
`files/dev/record/SOURCE-LICENSE.txt`; font file identified by name, version, byte size (410,712) and sha256
`8d91388f1d3604b3b8ae0e3ee2d140e50cd6122f9214514f4aca772540a4076d`. The contour is the corrected one: 9
contours, 3,319 points, closing segment sampled, em size 64 px, y axis down, 0.5 units a sample.

## How to report back

Your ambiguity count at a 64-unit cap, and whether your counter survives a corpus whose rows are written twice.
The second is the cheap check that tells a count of spans from a count of rows.
