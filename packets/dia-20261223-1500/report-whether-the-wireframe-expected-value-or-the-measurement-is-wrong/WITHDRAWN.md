# WITHDRAWN 2026-12-23 15:25 - do not work this card

verdict: **expected-value-wrong**. The expected value is the wrong number; the code is right.

basis: the blend share is normalised to the frame interval, not a constant, so an expected value written for a
constant 0.5 share is correct only at the 30 fps reference and wrong for the step this test takes.

fix in tree: `a644a15d34` - the expectation is stated as the rule, and the 0.005 tolerance is replaced by an
analytic one.

No lab report is owed. If a return arrives anyway, it is rejected in one line against this file.

The packet stays on the bridge as the record of what was cut. The coordinates were public in this card's first revision: the first DISPATCH and queue rows and the first packet carried the source path, the digests and the expected and measured values, and 1ns read them at 15:02 and reported it. They were removed in the re-cut 4a5ffeb2b and in this withdrawal, they are not in the current tree, and the Git history was not rewritten.

Standing rule this card produced: a record corrected because something leaked states the earlier state plainly.
Silence about a past revision is not a fix, and 'never public' is a claim about history that no gate can check.
