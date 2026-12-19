# 1ns-harness-06 - cue ordering and de-duplication

Synthetic only: no product source, nothing outside this packet. One thing tested: the order cues come
back in, and what happens to a cue that appears twice.

Four rules over four synthetic timelines - start order (and whether an out-of-order timeline is
sorted and says so), identical-cue de-duplication with the dropped count, the tie-break for cues that
start together, and whether any two cues overlap. Eight cases, each with its expected answer; the
runner asserts on the answer string, never on printed prose.

    sh run.sh        # -> ALL_CHECKS_PASS n=10

Red arm, measured before the cut: change the tie-break to order by end descending - the tie case
prints `CHECKS_FAILED n=1` naming that case.

Limits: ordering and de-duplication over synthetic cues. It does not parse real subtitle files, does
not test any player, and says nothing about product behaviour.
