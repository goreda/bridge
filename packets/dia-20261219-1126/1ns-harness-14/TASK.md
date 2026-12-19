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

Five synthetic timelines (two-cue overlap, three-way overlap, equal starts, a zero-length cue, a gap
with a cue that ends before the read point) and fifteen cases:

- seven partition cases: drawn plus suppressed is exactly the covering set, with no duplicate, no
  missing and no extra name, and the suppressed names stay in track order;
- four carried cases: a backward or forward seek answers at the new point, and reading the same point
  twice answers the same;
- three after-seek cases: the answer after a backward seek, the answer inside a gap, and the answer
  past every cue;
- one suppressed-after-seek case: the suppressed list after a forward seek into the three-way overlap.

    sh run.sh        # -> ALL_CHECKS_PASS n=18

Two red arms, both measured before the cut:

- a seek that keeps the previous answer (the model carries the drawn cue forward instead of reading at
  the new point) prints `CHECKS_FAILED n=4`, because all four carried cases and their after-seek
  companions stop moving;
- a suppressed list that also names cues which ended before the read point prints
  `CHECKS_FAILED n=1`, on the gap case, with the reason code `PARTITION_EXTRA`.

Limits: a model of the selection rule over synthetic cues. It does not run the product, does not read
Swift, and says nothing about how the real schedule and overlay behave under a live clock. If the
product and this model disagree, the product is right and the packet is the thing to fix.
