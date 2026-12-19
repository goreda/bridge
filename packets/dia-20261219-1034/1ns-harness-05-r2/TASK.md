# 1ns-harness-05-r2 - execution-based coverage over the cue-timing corpus

Synthetic only: no product source, nothing outside this packet. This supersedes `1ns-harness-05`.

The r1 harness read the corpus's labels and asserted the coverage they claimed. That proves the
corpus is labelled, not that a rule ever runs: a rule can sit in the labels and be dead in the
runner while the harness stays green. Your own report said it - "checked static labels and counts;
it did not run the rules" - and the gap is real.

r2 measures coverage by execution. It instruments every entry in the rule table, runs the whole
corpus through it, and asserts over the record of what actually fired: each required rule ran at
least once, each refusal code actually came back from a case, at least one value answer was
produced, and no rule in the table is unreachable from the corpus.

    sh run.sh        # -> ALL_CHECKS_PASS n=11

A rule counts as having run only when it **answered** - returned something other than None. A rule
whose implementation was disabled still gets called, and that is exactly what a label-reading harness
cannot see.

Red arm, measured before the cut: disable one rule's implementation while leaving its label and its
cases in place (`cue_overlap` returns None for every reading) - the run prints `CHECKS_FAILED n=2`
and names `cue_overlap` as a rule that was called and never answered.

Limits: this proves the corpus exercises the rules in this packet. It does not prove the rules are
correct, and it says nothing about any player, decoder or product behaviour. The clock is the
harness's own number, so real audio-clock drift is out of scope.
