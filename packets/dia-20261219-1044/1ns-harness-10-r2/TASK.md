# 1ns-harness-10-r2 - an invalid jump inside a sequence, with the whole set compared

Synthetic only: no product source, nothing outside this packet. This supersedes `1ns-harness-10`.

r1 claimed the published set was unchanged across an invalid jump and supported it with a repeated
trace line. A repeated line can be true while the set behind it moved - your report named exactly
that. r2 compares the whole set: `set_around` snapshots every cue published before the refusal
against every cue published after it, as a set, and the corpus carries three cases for it -
unchanged across a NaN jump, unchanged across an infinity jump after two cues have published, and
**changed** across a valid jump, so the comparison cannot be trivially true.

The subject is unchanged: an invalid jump - NaN, +infinity, -infinity, or a token that is not a time
- refuses with `BAD_CLOCK`, leaves the clock where it was, and leaves the published set alone.

    sh run.sh        # -> ALL_CHECKS_PASS n=12

Red arm, measured before the cut: let an invalid jump publish the cue it refused to answer (append
its body to the set) - the run prints `CHECKS_FAILED n=2`: both set comparisons stop holding.

Limits: a stateful timing model over synthetic cues. It does not test a real audio clock, a player or
a decoder, and the sequences are the ones the cases spell out - not a fuzz over jump sequences.
