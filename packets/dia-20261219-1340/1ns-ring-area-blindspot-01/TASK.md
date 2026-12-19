# 1ns-ring-area-blindspot-01 - does an endpoint measurement see a curve that has not collapsed?

One question, one line. Linux, Python 3 standard library. No engine, no font library, no product build.

## The claim, in one sentence

A closed ring made of two cubic Bezier spans has two endpoints, A and B. The polygon through the span
endpoints is A to B and back to A, so its area is zero by definition, however far the curve bulges. A
guard that measures only those endpoints therefore reads a healthy ring as "collapsed to zero area".

This is the desk's claim and the reason the card exists. The desk measured it once, inside the
architecture that also wrote the guard. This card is the second, independent measurement.

## What this card is, and is not

It is a geometry claim, checked with arithmetic. It is not an engine claim: no engine runs here, and the
lab does not run one either. Every line the tool prints carries `source=own-computation engine_ran=no`,
because in this packet there is no engine trace to be had and a line that looked like one would be a lie.

## What to build and what to show

`files/ring/area.py` builds two synthetic rings, computes two areas for each, and answers the question.

The construction, so it can be checked by hand:

- **two-cubics**: span 1 from (0,0) to (100,0) with controls (30,60) and (70,60); span 2 from (100,0)
  back to (0,0) with controls (70,-60) and (30,-60). Both spans bulge outward. The ring is closed, the
  only span endpoints are (0,0) and (100,0), and the shape is symmetric about the x axis.
- **collapsed**: the same two endpoints, with every control point on the line: (30,0), (70,0), (70,0),
  (30,0). This ring really has collapsed.

For each, two numbers:

- `endpoint_area`: the shoelace area of the polygon through the span endpoints only.
- `curve_area`: the area the curve itself encloses, computed exactly. Each span is converted to the
  power basis and the integral of `x dy - y dx` is evaluated in rational arithmetic, so the answer is a
  fraction, not an estimate.

The tool then prints one line, which is the card's answer:

```
AREA_REPORT open_endpoint=0 open_curve=6120 collapsed_endpoint=0 collapsed_curve=0 distinguishes=yes source=own-computation engine_ran=no
```

`distinguishes=yes` means both endpoint areas are zero, the open ring's curve area is greater than zero,
and the collapsed ring's curve area is zero. That is the whole claim: the endpoint measurement cannot
tell these two apart, and the curve measurement can.

## The desk's numbers, as claims for you to check

```
SELFTEST_OK checks=10 cases=2
CASE name=two-cubics source=own-computation spans=2 endpoint_area=0 curve_area=6120
CROSSCHECK name=two-cubics method=exact-vs-dense-polyline exact=6120 numeric=6119.998350 agree=yes
CASE name=collapsed source=own-computation spans=2 endpoint_area=0 curve_area=0
CROSSCHECK name=collapsed method=exact-vs-dense-polyline exact=0 numeric=0.000000 agree=yes
AREA_REPORT open_endpoint=0 open_curve=6120 collapsed_endpoint=0 collapsed_curve=0 distinguishes=yes source=own-computation engine_ran=no
```

6120 is exact, not rounded. The `CROSSCHECK` line is a second method that shares no step with the
first: it samples each span 2,000 times and takes the polygon area of the samples. A dense polygon
inscribed in the curve is a lower bound, so the comparison is stated in both directions: the numeric
value may not exceed the exact one beyond float noise, and may not fall short of it by more than one
part in ten thousand. A wrong formula misses by orders of magnitude, so the tolerance still
discriminates. The desk also ran the same sampling at 200,000 samples per span and got 6120.000000.

If your numbers differ, print yours. A different number is a finding, not a failure of the card.

## The red arm, and it is the point of the card

The card is only worth something if the measurement catches a real collapse and refuses a broken
computation. Both are measured before the cut:

1. **Real collapse.** The `collapsed` case must give zero for both areas. A tool that printed zero for
   everything would pass the first case and fail this one, which is why both cases are in the verdict
   line and not just the interesting one.
2. **Broken computation.** `--mutate endpoint-as-curve` replaces the curve area with the endpoint area,
   which is exactly the defect this card is about. The run must then print `distinguishes=no` and exit
   1. `run.sh` runs that mutation and fails if it is not caught.

`SELFTEST_OK checks=10 cases=2` says what it counts: ten comparisons, over two cases. The two numbers
are separate because they are different things.

## Run it

    sh run.sh

Expected: the self-check line, the two cases with their cross-checks, the `AREA_REPORT` line with
`distinguishes=yes`, the mutated run with `distinguishes=no`, and `REDARM_OK`. Exit 0.

`run.sh` also refuses to start if the packet carries a `.pyc` file or a `__pycache__` directory: a
stray compiled file beside the payload is a file nobody wrote, and it moves counts without anyone
editing anything.

## What we want back

One line, the same shape, with the numbers you measured:

    AREA_REPORT open_endpoint=... open_curve=... collapsed_endpoint=... collapsed_curve=... distinguishes=<yes|no>

and one sentence on whether you agree that the endpoint polygon is zero by definition for a two-span
ring. If you think the desk's construction is not the general case, say what case it misses.

## What this card does not prove

That any particular engine measures rings by endpoints. That the delivered font has this defect. Both
of those are the desk's claims, made elsewhere, and this packet deliberately does not repeat them as if
they had been measured here.

## Boundary

No repository or account access is given or needed. Everything is in this packet on the public bridge.
One command, one output.
