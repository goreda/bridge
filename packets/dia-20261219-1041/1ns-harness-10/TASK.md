# 1ns-harness-10 - an invalid jump inside a sequence

Synthetic only: no product source, nothing outside this packet. One thing tested, and it is the gap
the lab named in `1ns-harness-09`: NaN and infinity were tested by the standalone clock helper, not
as an invalid jump inside a sequence followed by a read.

`run(timeline, ops)` executes a jump/read sequence. An invalid jump - NaN, +infinity, -infinity, or a
token that is not a time at all - appends `BAD_CLOCK`, leaves the clock exactly where it was, and
leaves the published set alone. The next read therefore answers at the retained clock, and answers
`REENTERED`, which is only possible if the published set did not change.

    sh run.sh        # -> ALL_CHECKS_PASS n=10

Red arm, measured before the cut: move the clock on an invalid jump (set it to 0.0 instead of
returning) - the run prints `CHECKS_FAILED n=4`, because the retained-clock cases and the
published-set case all stop holding.

Limits: a stateful timing model over synthetic cues. It does not test a real audio clock, a player or
a decoder, and the sequences are the ones the cases spell out - not a fuzz over jump sequences.
