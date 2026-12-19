# 1ns-harness-09 - stateful jumps: forward, read, backward, read, past the end

Synthetic only: no product source, nothing outside this packet. One thing tested: cue emission across
a sequence of clock jumps, with state carried from step to step. Your report on `1ns-harness-07`
named this gap - its clock cases were stateless read fixtures, and infinity was untested while NaN
was.

`run(timeline, ops)` executes a sequence - `jump:<t>` and `read`, in order - carrying the clock and
the emitted set, and returns the trace: what each read answered at which clock, with `REENTERED` when
a cue answers a second time in the same pass. A clock that is not finite refuses at the jump, does
not move, and both non-finite values are carried.

    sh run.sh        # -> ALL_CHECKS_PASS n=10

Red arm, measured before the cut: let a re-read answer the line again instead of REENTERED - the
backward-reentry case prints `CHECKS_FAILED n=2`.

Limits: a stateful timing model over synthetic cues. It does not test a real audio clock, a player or
a decoder, and the sequence is the one the cases spell out - not a fuzz over jump sequences.
