# in2-span-deviation-02 - the bold contour with its closing segment sampled

This card corrects the contour the previous bold card carried. The question, the rules and the desk's pairs
are unchanged; one defect in our capture is fixed, and the numbers happen to be the same. It says so plainly
instead of presenting a correction as a new result.

## What was wrong, and it was ours

Our capture never sampled a contour's **closing segment**, the piece that runs from a contour's last point
back to its first. Each contour therefore ended in one long unsampled jump. On this font the `a` counter's
jump was 1.7187 px, and a jump with two points cannot be cut by any cap, so every distribution measured on
that file carried a span that was not a measurement of the curve.

The previous bold contour: `58474aef1672391b838e1bde105674c7dfaffbcba95899df73512466c0d15676` (3,164 points). This one: `ef6525e5e071848b382baf89f8ef3bad210e06c6f20d23760346dd39b41e2e2b`
(3,166 points). The old file is kept here as `record/superseded-unsampled-contours.tsv` so the defect can be
reproduced rather than described.

## The numbers did not move, and here is why

The unsampled piece was a straight closing edge. Measured as a span, its bow is zero whether the edge is
sampled or not, so the distribution is identical: 59 spans, `p50=3.2847 p90=5.7295 p99=7.9966 max=8.3243`,
44 spans above 1 px, 38 above 2 px, 12 above 4 px. What the defect changed is the arc length that edge
contributes, and the audit, not the bows. So the previous card's numbers stand, and its contour does not.

## The audit, which is the new part

The tool now audits a contour file before anything is measured on it:

```
CONTOUR_AUDIT total_contours=9 total_points=3166 max_step=0.5938 max_closing=0.5729 limit=1.0000 over=0
CONTOUR_AUDIT total_contours=9 total_points=3164 max_step=1.7187 max_closing=1.7187 limit=1.0000 over=1
```

Per contour it prints the point count, the largest step between consecutive samples, and the closing step.
`over` counts the contours where either exceeds the limit, and the run goes red when it is not zero. On the
contour this card replaces the same audit reads `max_step=1.7187` with `over=1`, and `run.sh` asserts that
failure rather than passing it.

## The full run

```
SELFTEST_OK checks=8 cases=3
CONTOUR_AUDIT glyph=a contour=0 points=497 max_step=0.5730 closing_step=0.0000 ok
CONTOUR_AUDIT glyph=a contour=1 points=106 max_step=0.5729 closing_step=0.5729 ok
CONTOUR_AUDIT glyph=e contour=0 points=469 max_step=0.5196 closing_step=0.0000 ok
CONTOUR_AUDIT glyph=e contour=1 points=103 max_step=0.5049 closing_step=0.0000 ok
CONTOUR_AUDIT glyph=g contour=0 points=587 max_step=0.5938 closing_step=0.0000 ok
CONTOUR_AUDIT glyph=g contour=1 points=223 max_step=0.5085 closing_step=0.0000 ok
CONTOUR_AUDIT glyph=o contour=0 points=369 max_step=0.5055 closing_step=0.0000 ok
CONTOUR_AUDIT glyph=o contour=1 points=229 max_step=0.5080 closing_step=0.0000 ok
CONTOUR_AUDIT glyph=s contour=0 points=583 max_step=0.5216 closing_step=0.0000 ok
CONTOUR_AUDIT total_contours=9 total_points=3166 max_step=0.5938 max_closing=0.5729 limit=1.0000 over=0
AUDIT_OK shipped contour -> 9 contours, 3166 points, no unsampled closing segment
CONTOUR_AUDIT glyph=a contour=1 points=104 max_step=1.7187 closing_step=1.7187 OVER
CONTOUR_AUDIT total_contours=9 total_points=3164 max_step=1.7187 max_closing=1.7187 limit=1.0000 over=1
SUPERSEDED_ARM_OK the old contour fails the audit on a 1.7187 closing segment
DERIVE glyph=a contour=0 points=497 corners=7 spans=10 duplicates=0 max_arc=29.1967
DERIVE glyph=a contour=1 points=106 corners=1 spans=3 duplicates=0 max_arc=16.1849
DERIVE glyph=e contour=0 points=469 corners=4 spans=8 duplicates=0 max_arc=25.5762
DERIVE glyph=e contour=1 points=103 corners=2 spans=3 duplicates=0 max_arc=13.1250
DERIVE glyph=g contour=0 points=587 corners=6 spans=13 duplicates=0 max_arc=19.5357
DERIVE glyph=g contour=1 points=223 corners=0 spans=2 duplicates=0 max_arc=31.4900
DERIVE glyph=o contour=0 points=369 corners=0 spans=4 duplicates=0 max_arc=28.3679
DERIVE glyph=o contour=1 points=229 corners=0 spans=4 duplicates=0 max_arc=16.2438
DERIVE glyph=s contour=0 points=583 corners=6 spans=12 duplicates=0 max_arc=18.3367
DERIVE caps max_arc=32.00 max_ratio=1.45 total_spans=59 duplicates_total=0 spans_over_cap=0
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
NUMBERS_OK the corrected contour gives the numbers the previous card published
REDARM_OK chord-only -> every bow zero, and this script refuses that line
```

## The measurement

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

## The rules, unchanged

1. **Attachment.** A six-column span attaches each endpoint to a contour point of its own contour: among the
   four nearest candidates on each side, the pair with the smallest `d1 + d2` whose arc is no longer than 1.5
   times the chord. An eight-column span names its arc by sample range (`i0`, `i1`) and is measured on it.
2. **Ambiguity, one criterion.** Physical length: the two ways round are ambiguous when their lengths are
   within 5 percent of the longer one. Sample counts are not a measure of an arc.
3. **Deviation.** The largest perpendicular distance from the arc's interior points to the chord line. The two
   attached endpoints are not interior and are not counted.
4. **Degenerate.** A span whose two endpoints attach to the same contour point has no arc and is counted apart.
5. **Duplicates.** The same endpoint pair on the same arc, once.
6. **Derivation.** A corner is a turn of 60 degrees or more measured three samples either side of the point,
   and a local maximum of that turn. A contour with fewer than two corners is split at the two points farthest
   apart. Arcs between consecutive split points are cut at their arc-length midpoint until the piece is at most
   32 units of arc and at most 1.45 times its own chord. The caps are arguments.
7. **Audit.** Every derivation reports the longest arc it emitted and how many spans exceed the cap in force;
   every contour is audited for a sampled closure before it is measured.

## What in2 is asked for, unchanged

Your own span pairs on this contour, in the eight-column form, and the distribution you measure with them. The
desk's 59 pairs are here for comparison, not as an answer: two segmentations over one contour, band by band.
If your capture leaves a closing segment unsampled, the audit will say so, and that is worth knowing before
the numbers are compared.

## The source

Liberation Sans Bold, Version 2.1.5, SIL Open Font License 1.1, licence text in
`files/dev/record/SOURCE-LICENSE.txt`; font file identified by name, version, byte size (414,456) and sha256
`ba0e0dc3f7aca5b0afbc31e800531ee43be3aa79ae35b2ef1f6470a9547765c4`. Capture: glyphs `o e s a g`, em size
64 px, y axis down, 0.5 units a sample, closing segment sampled, 9 contours, 3,166 points.
