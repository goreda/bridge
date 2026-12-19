# 1ns-harness-05 - a coverage harness over the same cue-timing corpus

Synthetic only: no product source, nothing outside this packet.

The corpus in `1ns-harness-04` can stay green while a rule quietly stops being exercised - the run
would then say nothing about that rule. This packet carries the same cases and asserts the coverage
itself: every rule fires at least once, every refusal code fires at least once, both verdict kinds
are present, and no rule rests on a single case.

    sh run.sh        # -> ALL_CHECKS_PASS n=10

Red arm, measured before the cut: delete both cases for one rule and the run prints
`CHECKS_FAILED n=2`, naming that rule and the count that fell to zero.

Limits: coverage is not correctness. This harness proves the corpus still asks every question; it
does not prove the answers are right - that is what the corpus's own run is for.
