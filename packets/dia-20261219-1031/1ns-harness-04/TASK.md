# 1ns-harness-04 - cue timing against a clock the harness controls

Synthetic only: no product source, no fixtures from the product tree, nothing outside this packet.

It tests one thing: subtitle cue timing against a clock the harness sets, never the wall clock. Four
rules - the cue covering a reading (start inclusive, end exclusive), a reading inside a gap, how many
cues cover a reading at once, and a reading that went backwards - over three synthetic timelines.

Every case carries its expected verdict and, where it refuses, a rule code (`TIMELINE_MISSING`,
`RULE_UNKNOWN`, `CLOCK_NOT_A_TIME`). The runner asserts on the value or the code, never on printed
text.

    sh run.sh        # -> ALL_CHECKS_PASS n=16

Limits: this is a timing model over synthetic cues. It does not parse real subtitle files, does not
test any player or decoder, and says nothing about product behaviour. The clock is the harness's own
number, so a real audio clock's drift and monotonicity are out of scope.
