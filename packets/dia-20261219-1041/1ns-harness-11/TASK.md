# 1ns-harness-11 - cue identity when the text cannot tell two cues apart

Synthetic only: no product source, nothing outside this packet. One thing tested, and it is the gap
the lab named after `1ns-harness-09`: same-text cue identity was not tested - two cues with identical
text at different times, and two that are byte-identical.

Four rules over two timelines: which cue a read answers (identified by its start time, not by its
text), what de-duplication keys on, how many cues are byte-identical to an earlier one, and whether
de-duplication keeps file order. Eight cases.

The point the corpus makes explicit: a de-duplication that keyed on text alone would report
`dropped=1` on the same-text timeline, and this packet would be red. It reports `CUE_KEY dropped=0`
there and `dropped=1` only for the byte-identical pair.

    sh run.sh        # -> ALL_CHECKS_PASS n=10

Red arm, measured before the cut: key de-duplication on the text alone - the same-text case prints
`CHECKS_FAILED n=1`, because two distinct cues collapse into one.

Limits: identity over synthetic cues. It does not parse real subtitle files, does not test a player
or product behaviour, and it says nothing about how a real parser assigns cue identity.
