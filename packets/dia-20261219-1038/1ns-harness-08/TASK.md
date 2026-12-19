# 1ns-harness-08 - boundary contact

Synthetic only: no product source, nothing outside this packet. One thing tested: what happens exactly
where two cues meet. Your report on `1ns-harness-06` named this gap - its no-overlap fixture had a
one-second gap, so touching endpoints were untested.

Four rules over three timelines: which cue answers at a shared boundary (a start is inclusive, an end
is exclusive, so a shared instant belongs to the later cue and to exactly one cue), zero-length cues
(never active, but counted so they cannot hide), how many adjacent pairs meet exactly, and which cue starts
exactly at the timeline's own end.

    sh run.sh        # -> ALL_CHECKS_PASS n=12

Red arm, measured before the cut: make an end inclusive (`start <= t <= end`) - the run prints
`CHECKS_FAILED n=2`, because two cues then answer at a shared instant and the
boundary count stops agreeing with the reads.

Limits: boundary semantics over synthetic cues, and only the two the packet names - shared endpoints,
zero length, and the timeline's end. It does not parse real subtitle files and says nothing about any
player or product behaviour.
