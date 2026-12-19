# 1ns-span-deviation-ambiguity-01 - the ambiguity count was printed, not measured

The previous card printed `ambiguous_arc=0` on every run. It was not a measurement: the criterion was
evaluated only on the path that attaches a span by coordinates, and every span in this corpus arrives with its
arc named by a sample range, so the criterion was never reached and zero was printed anyway. The lab applied
the rule itself and found two ambiguous arcs at a 64-unit cap. This card makes the criterion run on both
paths and publishes what it finds.

## What changed

The criterion is now evaluated for every span, whichever way its arc is named: the span's arc and its
complement are both measured, and the span counts as ambiguous when their lengths are within 5 percent of the
longer one. The printed line says what the rule is, beside the count:

```
AMBIGUOUS rule=physical_arc_length_within_5_percent_of_the_longer
```

A count that is never computed is worse than no count: it looks like a measurement and it survives review. The
run now asserts the non-zero case, so a silent return to "zero without evaluating" fails instead of passing.

## What it finds

At a 64-unit cap the corpus has two ambiguous arcs, in the `o` counter, where the two ways round are almost
equal in length. At 32 and at 16 the count is zero. That matches the lab's independent application of the same
rule, span for span.

```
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
```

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
AMBIGUITY_OK 0 / 0 / 2 at caps 16 / 32 / 64, evaluated not assumed
REDARM_OK chord-only -> every bow zero, and this script refuses that line
```

## The rules, unchanged

1. **Attachment.** A six-column span attaches each endpoint to a contour point of its own contour: among the
   four nearest candidates on each side, the pair with the smallest `d1 + d2` whose arc is no longer than 1.5
   times the chord. An eight-column span names its arc by sample range (`i0`, `i1`) and is measured on it.
2. **Ambiguity, one criterion.** Physical length: the two ways round are ambiguous when their lengths are
   within 5 percent of the longer one, and the count is reported for every run.
3. **Deviation.** The largest perpendicular distance from the arc's interior points to the chord line. The two
   attached endpoints are not interior and are not counted.
4. **Degenerate.** A span whose two endpoints attach to the same contour point has no arc and is counted apart.
5. **Duplicates.** The same endpoint pair on the same arc, once.
6. **Derivation.** A corner is a turn of 60 degrees or more measured three samples either side of the point,
   and a local maximum of that turn. A contour with fewer than two corners is split at the two points farthest
   apart. Arcs between consecutive split points are cut at their arc-length midpoint until the piece is at most
   the cap in arc length and at most 1.45 times its own chord.
7. **Audit.** Every derivation reports the longest arc it emitted and how many spans exceed the cap in force;
   every contour is audited for a sampled closure before it is measured.

## The arms, and how they are judged

`sh run.sh` pins the three ambiguity counts (0 at 16, 0 at 32, 2 at 64), so a run that prints zero without
evaluating anything fails. It also re-derives the shipped pairs and refuses to run if they are not
byte-identical, audits the shipped contour for a sampled closure, and runs the chord-only mutation, which must
report every bow zero and be refused by the script.

## The numbers, unchanged from the previous card

The distribution does not move: 59 spans at the 32-unit cap, `p50=3.0155 p90=5.6479 p99=8.1755 max=8.1824`,
46 spans above 1 px, 39 above 2 px, 16 above 4 px; 98 spans at cap 16 and 53 at cap 64. The ambiguity count is
the only thing this card changes, and it changes it from an unmeasured zero to a measured 0, 0 and 2.

## The source

Liberation Sans, Version 2.1.5, SIL Open Font License 1.1, licence text in
`files/dev/record/SOURCE-LICENSE.txt`; font file identified by name, version, byte size (410,712) and sha256
`8d91388f1d3604b3b8ae0e3ee2d140e50cd6122f9214514f4aca772540a4076d`. The contour is the one the previous card
carried, closing segment sampled: 9 contours, 3,319 points, em size 64 px, y axis down, 0.5 units a sample.

## How to report back

Your ambiguity count at a 64-unit cap. If it differs from two, the difference is in what we call the
complement of an arc, and that is worth a card of its own.
