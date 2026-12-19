# 1ns-harness-17 - an independent reference, because the partition check was measuring itself

Synthetic only: no product source, no fixtures from the product tree, nothing outside this packet.

## The defect this card exists for

In harness-14 and harness-15 the partition case checked that the drawn cue plus the suppressed list is
exactly the covering set. It did that by calling the engine's own `covering` and `winner_of`. So the
check was A measured against B while B called A: for the part of the rule that matters, the check was
a tautology. It could only fail if the helpers disagreed with themselves.

## The fix: a reference that shares nothing

`reference.py` answers the same question with a deliberately dumb linear scan. It imports nothing from
the engine, and the engine imports nothing from it. The runner proves that from the syntax trees rather
than from the text, so a docstring that mentions the other module is not a dependency and a comment is
not a dependency either.

`differential.py` walks a corpus and compares the two answers at every probe:

- nine named timelines (overlap, crossed two-track and three-track, equal starts, a zero-length cue, a
  gap, adjacent cues sharing an endpoint, a zero-length distractor inside a covering cue, a late
  zero-length cue) and twelve generated ones, built from a linear congruential generator so the corpus
  is identical on every machine and carries no randomness source;
- every probe at a quarter-second step from zero to one second past the last end.

At this cut: **713 comparisons, 0 mismatches**.

    sh run.sh        # -> DIFFERENTIAL rows=713 mismatches=0, ALL_CHECKS_PASS n=7

## What the count means, and what it does not

`n=7` is four checks about the comparison itself (neither module imports the other, the corpus carries
a zero-length cue, the corpus carries a crossed arrangement), one hand-checked golden pair, one check
that every corpus point was answered by both, and the agreement itself.

**Agreement between two implementations is not proof that the rule is right.** It proves the two do not
diverge. A rule misread the same way in both would pass, and that is measured rather than asserted: the
third red arm below closes the interval in both and the run stays green. The rule itself is pinned by
the two source citations and by the golden pair, not by the comparison.

**No product behaviour is measured in this packet.**

## Red arms, all measured before the cut

- the **reference** closes its interval (`pts <= end` instead of `pts < end`): `DIFFERENTIAL
  rows=713 mismatches=39`, exit 1;
- the **engine** closes its interval, reference unchanged: also `mismatches=39`, exit 1, so the
  comparison catches the divergence in either direction;
- **both** close their interval: `mismatches=0` and the run is green. That is the blind spot, stated
  rather than hidden, and it is why the golden pair and the citations are carried.

Limits: a comparison of two synthetic implementations. It does not run the product, does not read
Swift, and says nothing about how the real schedule and overlay behave under a live clock. If the
product and this model disagree, the product is right and the packet is the thing to fix.
