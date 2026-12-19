# 1ns-harness-16 - the latest start counts only among cues that cover

Synthetic only: no product source, no fixtures from the product tree, nothing outside this packet.

The rule this packet tests, as written against the product:

- `SubtitleSchedule.activeCue` (`Sources/GorAVCore/SubtitleSchedule.swift:128-133`) and
  `SubtitlePlan.overlay` (`Sources/GorAVCore/SubtitlePlan.swift:426-440`) pick the latest-starting cue
  **covering the read point**, report the rest in `suppressedCueIndices`, never stack or merge, and on
  equal starts the **first in track order** wins.
- Coverage is half-open: `start <= pts < end`.
- A zero-length cue covers nothing, including its own instant. So a zero-length cue that starts later
  than a covering cue is not a candidate: it is neither drawn nor suppressed, and the covering cue is
  the answer even though its start is earlier.

That last line is the proposition this packet pins. A rule that takes the maximum start without
filtering by coverage answers with the zero-length cue, and the red arm measures exactly that.

Those two references are citations, not source: no product code is carried here.

## What the packet carries

Four synthetic timelines (a zero-length cue inside a covering cue, a zero-length cue after the last
real cue, equal starts, a gap) and sixteen cases:

- eleven zero-length cases: the covering cue answers at the zero-length cue's instant, the zero-length
  cue appears in neither list, coverage answers the covering cue, nothing answers at or past the late
  zero-length cue, and a seek into either arrangement answers at the new point;
- two equal-start cases: the tie-break and the suppressed name;
- three gap and past-end cases.

## Names are claims, and the vocabulary is one list

Every case name carries the region its probe is supposed to measure and the runner verifies the probe
is in it: `covered`, `gap`, `zeropoint`, `pastend`, `boundary`, `crossed`, `zerostart`, `seek`,
`same`, `moved`.

**The vocabulary is a single list, and an unrecognised token is refused rather than ignored.** Every
token in a case name must be a known region, a word from `NAME_WORDS`, or a number. Anything else
fails with `NAME_MISMATCH_unknown` and names the token.

This closes the hole 1ns found in harness-15: a case named `active-covered-crossed3-5.0` had its
`crossed3` token silently ignored, so only the `covered` claim was ever checked. A name that says
something the runner cannot check is now a red case, not a partial check. The runner also asserts, as
its own check, that the two lists do not overlap and that a synthetic unknown token is refused
(`UNKNOWN_TOKEN_NOT_REFUSED`), so the vocabulary cannot rot silently in the next revision.

**The seek claim, carried and stated at its boundary:** a case named `seek` is green when a seek
precedes the **last** read, not when a seek precedes every read.

    sh run.sh        # -> ALL_CHECKS_PASS n=77

## What the count means

`n=77` is 16 answer comparisons, 16 unknown-token checks, 16 name-region claims, 24 region checks and
5 structural checks over this packet's own files. It is a count of synthetic comparisons against the
model in `rules.py`.

**No product behaviour is measured in this packet**, and the desk's negative cases are not measured
here either.

Two red arms, both measured before the cut:

- the candidate set built from "the cue has started" instead of "the cue covers" prints
  `CHECKS_FAILED n=15`: the zero-length cue wins where it should not, and several region claims stop
  holding because coverage itself changed;
- a case whose name carries an unrecognised token prints `CHECKS_FAILED n=1` with
  `NAME_MISMATCH_unknown ['crossed3']`, which is the harness-15 hole now closed.

Limits: a model of the selection rule over synthetic cues. It does not run the product, does not read
Swift, and says nothing about how the real schedule and overlay behave under a live clock. If the
product and this model disagree, the product is right and the packet is the thing to fix.
