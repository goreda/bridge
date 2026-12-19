# 1ns-harness-15 - which cue wins: start order decides, track order only breaks ties

Synthetic only: no product source, no fixtures from the product tree, nothing outside this packet.

The rule this packet tests, as written against the product:

- `SubtitleSchedule.activeCue` (`Sources/GorAVCore/SubtitleSchedule.swift:128-133`) and
  `SubtitlePlan.overlay` (`Sources/GorAVCore/SubtitlePlan.swift:426-440`) pick the **latest-starting
  cue covering the read point**, report the rest in `suppressedCueIndices`, never stack or merge, and
  on equal starts the **first in track order** wins.
- Coverage is half-open: `start <= pts < end`. A cue's own start instant is inside its coverage and
  its own end instant is outside it, so two adjacent cues never both cover their shared endpoint.
- Track order is a tie-break only. Where a later track starts later than an earlier track, the later
  start wins and the earlier track is suppressed.

Those two references are citations, not source: no product code is carried here, and the model is
written from the rule.

## What the packet carries

Six synthetic timelines (two-track crossed starts, three-track crossed starts, adjacent cues sharing
an endpoint, equal starts, a zero-length cue, a gap) and twenty-one cases:

- seven start-order cases across crossed tracks, including three covering cues whose start order is
  the reverse of their track order, and the suppressed list named in track order rather than start
  order;
- six boundary cases: a cue's own start instant covers, its own end instant does not, the shared
  endpoint of two adjacent cues belongs to the starting cue only, and a zero-length cue covers
  nothing including its own instant;
- four equal-start cases: the tie-break answers the first in track order, the other is suppressed, and
  the partition holds;
- three gap and past-end cases: nothing covers inside a gap, nothing covers at or past the last end;
- one carried case: a backward seek out of a crossed overlap answers at the new point.

## Names are claims, and the runner checks them

Every case name carries the region its probe is supposed to measure, and the runner verifies the
probe is in it before trusting the case: `covered`, `gap`, `zeropoint`, `pastend`, `boundary`
(the probe is exactly at some cue's start or end), `crossed` (the latest-starting covering cue is not
the lowest track, so a track-order rule would answer differently), `seek`, `same`, `moved`. A mismatch
fails with `NAME_MISMATCH_<region>`, and a name with no region token fails too.

**The seek claim, carried from harness-14 and stated at its boundary:** a case named `seek` is green
when a seek precedes the **last** read, not when a seek precedes every read. Seeks sprinkled between
reads do not satisfy it on their own, and the runner checks the ordering rather than the existence of
a seek.

    sh run.sh        # -> ALL_CHECKS_PASS n=80

## What the count means

`n=80` is 21 answer comparisons, 21 name-region claims, 34 region checks and 4 structural checks over
this packet's own files. It is a count of synthetic comparisons against the model in `rules.py`.

**No product behaviour is measured in this packet**, and the desk's negative cases are not measured
here either. A green run means the model matches these synthetic expectations and every case name
matches its probe. It does not mean the product was exercised.

Three red arms, all measured before the cut:

- a winner chosen by **track order instead of start order** prints `CHECKS_FAILED n=8`: the crossed
  cases and their companions answer with the wrong cue;
- coverage made **inclusive of the end instant** prints `CHECKS_FAILED n=4`: the boundary cases stop
  separating the shared endpoint, the past-end case covers, and the zero-length cue starts covering;
- the tie-break moved to the **last** cue in track order prints `CHECKS_FAILED n=2`, on the equal-start
  pair.

Limits: a model of the selection rule over synthetic cues. It does not run the product, does not read
Swift, and says nothing about how the real schedule and overlay behave under a live clock. If the
product and this model disagree, the product is right and the packet is the thing to fix.
