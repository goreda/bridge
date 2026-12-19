# 1ns-harness-07 - clock monotonicity across jumps

Synthetic only: no product source, nothing outside this packet. One thing tested: what happens to cue
emission when the clock jumps forward and back, instead of advancing.

Four rules over one synthetic timeline of three cues - what a forward jump skipped, what a backward
jump re-enters, how many cues have emitted by a reading, and a reading that is not a time. Eight
cases, each with its expected answer; the runner asserts on the answer string, never on prose.

    sh run.sh        # -> ALL_CHECKS_PASS n=10

Red arm, measured before the cut: drop the name from a re-entry (return the cue without REENTERED)
- the reenter case prints `CHECKS_FAILED n=1` naming that case.

Limits: a timing model over synthetic cues. It does not test a real audio clock, a player, or a
decoder, and a green run says nothing about product behaviour.
