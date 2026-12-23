# WITHDRAWN 2026-12-23 15:25 - do not work this card

verdict: **expected-value-wrong**. The expected value is the wrong number; the code is right.

basis: the blend share is normalised to the frame interval, not a constant, so an expected value written for a
constant 0.5 share is correct only at the 30 fps reference and wrong for the step this test takes.

fix in tree: `a644a15d34` - the expectation is stated as the rule, and the 0.005 tolerance is replaced by an
analytic one.

No lab report is owed. If a return arrives anyway, it is rejected in one line against this file. The packet stays on
the bridge as the record of what was cut; nothing in it was ever public beyond the format.
