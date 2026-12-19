# 1ns-harness-13 - cue selection: which cue is on screen, and which are suppressed

Synthetic only: no product source, no fixtures from the product tree, nothing outside this packet.

The rule this packet tests, as written against the product:

- `SubtitleSchedule.activeCue` (`Sources/GorAVCore/SubtitleSchedule.swift:128-133`) and
  `SubtitlePlan.overlay` (`Sources/GorAVCore/SubtitlePlan.swift:426-440`) pick the **latest-starting
  cue covering the read point**,
- report the rest in `suppressedCueIndices`,
- never stack or merge,
- and on equal starts the **first in track order** wins.

Those two references are citations, not source: no product code is carried here and the model is
written from the rule.

Four synthetic timelines (overlap, equal starts, a three-way overlap, a zero-length cue) and twelve
cases: the later start wins, the earlier cue is named in the suppressed list, equal starts resolve by
track order, a three-way overlap suppresses exactly the two losers in track order, a point past every
cue answers nothing, a zero-length cue covers nothing and suppresses nothing, and the answer is
always one cue rather than a merge.

    sh run.sh        # -> ALL_CHECKS_PASS n=14

Red arm, measured before the cut: resolve equal starts to the **last** in track order - the run prints
`CHECKS_FAILED n=2`, because the equal-start pair stops resolving the way the rule says.

Limits: a model of the selection rule over synthetic cues. It does not run the product, does not read
Swift, and says nothing about how the real schedule and overlay behave under a live clock. If the
product and this model disagree, the product is right and the packet is the thing to fix.
