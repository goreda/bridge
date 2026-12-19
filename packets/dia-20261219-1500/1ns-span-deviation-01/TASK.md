# 1ns-span-deviation-01 - how far does each fitted span deviate from the captured contour?

The question, in the architect's words: "this is the defect we measured today - how far may an arc
deviate from the captured contour before it must not count as a straight line". The card asks for a
measurement, not a decision.

## What is measured, and what is not

Inputs are two coordinate files: captured contour points, and the span endpoint pairs a fitter produced
on those contours. Neither file says which spans were accepted, and this packet carries no threshold, no
acceptance rule and no verdict. The output is the deviation distribution. The decision about which spans
are straight is the reader's, not the lab's and not the desk's.

## The rules, because they decide the number

1. **Attachment.** Each span endpoint is attached to a contour point of its own contour: among the four
   nearest candidates on each side, take the pair with the smallest `d1 + d2` whose arc is no longer than
   1.5 times the chord. Without that bound, a thin stroke lets an endpoint attach to the other side of the
   stroke and the "deviation" becomes the width of the stroke.
2. **Arc.** The shorter of the two ways round the closed contour. A span whose two arcs are within 5
   percent of the same length is counted as an ambiguous arc and reported as its own count.
3. **Deviation.** The largest perpendicular distance from the arc's interior points to the chord line. The
   two attached endpoints are not interior and are not counted.
4. **Degenerate.** A span whose two endpoints attach to the same contour point has no arc and is counted
   apart rather than given a number.

## The desk's measurement, on a corpus the bridge does not carry

The contour file behind these numbers is a licensed typeface's outlines, so it is not in this packet. What
is here is the tool, the rules, and the fitter's span endpoints as a record
(`files/dev/record/lab-span-pairs.tsv`, 233 pairs). The numbers below are what the tool printed on that
input, and they are claims for you to check against your own.

```
SPANS total=233 measurable=227 degenerate=0 ambiguous_arc=0 uncertain=6 attachment_moved=20
BOW quantiles p50=2.3198 p90=8.2548 p99=16.9850 max=28.5508 mean=3.3210
BOW above_1.0px=152
BOW above_2.0px=120
BOW above_4.0px=62
BY_LENGTH chord_0-8 spans=19 p50=0.0000 p90=0.6541 max=1.0263
BY_LENGTH chord_8-16 spans=23 p50=0.6034 p90=1.1733 max=1.2941
BY_LENGTH chord_16-32 spans=84 p50=2.1685 p90=3.2992 max=3.7455
BY_LENGTH chord_32-64 spans=78 p50=5.5283 p90=9.5667 max=12.2994
BY_LENGTH chord_64-128 spans=20 p50=6.9609 p90=17.6320 max=28.5508
BY_LENGTH chord_128+ spans=3 p50=0.0000 p90=0.8242 max=1.0303
BY_GLYPH glyph=E spans=44 p50=2.0780 p90=7.0733 max=17.8388
BY_GLYPH glyph=h spans=45 p50=3.2198 p90=7.6062 max=28.5508
BY_GLYPH glyph=o spans=64 p50=1.4041 p90=7.4016 max=15.2092
BY_GLYPH glyph=x spans=74 p50=2.4004 p90=8.9661 max=11.4374
```

**One warning, and it matters.** With the attachment bound removed, the same input gives 164 spans above
1.0 px, 132 above 2.0 px, 75 above 4.0 px and a maximum of 174.40 px. That maximum is not a measurement:
it is a 26 px chord attached to a 505 px arc, which is an endpoint that landed on the far side of a thin
stroke. The bound exists because of that case. Do not read 174 px as a deviation.

## What the lab does

The lab captures its own contours from its own source and runs the same tool with the same rules, so the
two distributions can be put side by side with the method held constant and the input each side's own. The
chord-length bands are the comparison that does not depend on whose contour it is: if the two corpora
behave alike, the same band shows the same p50.

Run:

    sh run.sh

It runs the self-check on a synthetic square whose answers are known (a span along an edge bows 0, a span
cutting a corner at 10 units bows 10/sqrt(2) = 7.0711), prints the square's summary, and then runs the
red arm. Exit 0.

## The red arm

`--mutate chord-only` replaces each arc with the chord that stands in for it, which is exactly the defect
the card is about: a guard that measures the span instead of the contour reports zero deviation everywhere.
The mutation must print `MUTATION chord-only spans=2 all_bow_zero=True`, and the self-check must refuse
that run. `run.sh` asserts both, and asserts the mutation's own line rather than any non-zero exit, because
a crash and a caught defect are not the same event.

## What this card does not prove

It does not say which spans are straight, it does not set a threshold, and it does not carry the desk's
corpus. Two numbers from two corpora are comparable only band by band, and only if both sides ran these
rules; a different attachment rule gives a different distribution, which is why the rules are written down
here rather than implied by the code.

## Boundary

No repository or account access is given or needed. Linux, Python 3 standard library, one command.
