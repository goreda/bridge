# 1ns-harness-14 - selection across a seek: the covering set is exactly drawn plus suppressed

Synthetic only: no product source, no fixtures from the product tree, nothing outside this packet.

The rule this packet tests, as written against the product:

- `SubtitleSchedule.activeCue` (`Sources/GorAVCore/SubtitleSchedule.swift:128-133`) and
  `SubtitlePlan.overlay` (`Sources/GorAVCore/SubtitlePlan.swift:426-440`) pick the **latest-starting
  cue covering the read point**, report the rest in `suppressedCueIndices`, never stack or merge, and
  on equal starts the **first in track order** wins.
- A seek moves the read point. It does not change which cue that point selects, and it does not carry
  the previous answer forward.
- A cue that does not cover the read point is named in neither list: not drawn, not suppressed.

Those two references are citations, not source: no product code is carried here, and the model is
written from the rule.

## Names are claims, and the runner checks them

Every case name carries the region its probe is supposed to measure, and the runner verifies the probe
is actually in that region before it trusts the case. The vocabulary:

- `covered` - at least one cue covers the probe;
- `gap` - no cue covers the probe, and there is a cue before it and a cue after it;
- `zeropoint` - a zero-length cue sits exactly at the probe;
- `pastend` - the probe is at or beyond the last cue's end;
- `seek` - the case's ops seek **before** the read. This is an ordering claim, not an existence claim: a
  case that reads first and seeks afterwards fails, because a read before the seek measures no seek;
- `same` - the last two read points are the same point;
- `moved` - the last two read points differ.

A case named for a region its probe does not sit in fails with `NAME_MISMATCH_<region>`, and a case
name with no region token at all also fails, so no case escapes the check. This is here because the
first cut shipped a case called `partition-gap-5.5` whose probe sat at 5.5, inside the second cue: the
name said gap, the probe measured a covered point. That case is now
`partition-covered-after-earlier-5.5`, which is what it measures.

## What the packet carries

Five synthetic timelines (two-cue overlap, three-way overlap, equal starts, a zero-length cue, a gap
with a cue that ends before the read point) and sixteen cases:

- eight selection cases: seven partition cases where drawn plus suppressed is exactly the covering set
  with no duplicate, no missing and no extra name, and one tie-break case at equal starts;
- four carried cases: a backward or forward seek answers at the new point, and reading the same point
  twice answers the same;
- three after-seek cases: the answer after a backward seek, the answer inside a cue, and the answer
  past every cue;
- one suppressed-after-seek case: the suppressed list after a forward seek into the three-way overlap.

Two expectations written down rather than left to the name:

- **equal starts** are measured twice and both are named for what they measure. `active-covered-equal-3.0`
  measures the tie-break: the first cue in track order (`track0`) is the one drawn, not `track1`.
  `partition-covered-equal-3.0` measures the partition at the same point. The first cut had only the
  partition case, so the equal-start line measured the partition and said nothing about which track
  wins.
- **suppressed order** in the three-way overlap at 6.0 is `base|mid`: `top` is drawn (track 2, latest
  start at 5.0), and the two losers are named in track order, `base` on track 0 before `mid` on
  track 1. The case asserts that exact string.

    sh run.sh        # -> ALL_CHECKS_PASS n=57

## What the count means

`n=57` is 16 answer comparisons, 16 name-region claims, 21 region checks and 4 structural checks over
this packet's own files. It is a count of synthetic comparisons against the model in `rules.py`.

**No product behaviour is measured in this packet**, and the desk's negative cases are not measured
here either. A green run means the model matches these synthetic expectations and every case name
matches its probe. It does not mean the product was exercised, and it should not be read as one.

Three red arms, all measured before the cut:

- a case named `gap` whose probe sits inside a cue prints `CHECKS_FAILED n=1` with `NAME_MISMATCH_gap`,
  which is exactly the defect this revision fixes;
- a case named `seek` whose ops read first and seek afterwards prints `CHECKS_FAILED n=1` with
  `NAME_MISMATCH_seek`, which is the ordering hole this revision closes;
- a seek that keeps the previous answer (the model carries the drawn cue forward instead of reading at
  the new point) prints `CHECKS_FAILED n=4`, because all four moved cases stop moving.

Limits: a model of the selection rule over synthetic cues. It does not run the product, does not read
Swift, and says nothing about how the real schedule and overlay behave under a live clock. If the
product and this model disagree, the product is right and the packet is the thing to fix.
