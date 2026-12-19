# 1ns-harness-17 r2 - the differential gate, closed where it could stay green while measuring less

Synthetic only: no product source, no fixtures from the product tree, nothing outside this packet.

The first cut compared an engine against an independent reference over a corpus. It agreed, and the
gate was still too weak in four places. This revision closes all four, and each one has a measured red
arm.

## The four

1. **The comparison count is pinned, not merely positive.** The first cut required `rows > 0`, so the
   corpus could shrink silently and the gate would stay green. It now requires exactly **754**
   comparisons. Changing the corpus means changing that number on purpose.
2. **A same-track suppression pair exists.** Every suppression case before this had losers on
   different tracks, so the partition check never exercised two losers on one track. `sametrack.tsv`
   carries two losers on track 0 and a winner on track 1, and the expectation is written down: at 6.0
   the drawn cue is `top1` and the suppressed list is **`base0|second0`**, in track order and, inside a
   track, in **file order**. The reference sorts by `(track, index)`, never by name.
3. **The shared-helper check is transitive.** It compared direct imports in both directions, so a third
   module imported by both would have been shared code the check could not see. It now compares the
   **transitive local import sets** of the two modules and requires them to be disjoint.
4. **Corpus properties are checked per fixture.** The first cut asked whether the corpus as a whole
   carried a crossed arrangement and a zero-length cue, so one fixture could lose its property while
   the rest kept the gate green. Now `crossed` and `crossed3` are each checked for a crossed
   arrangement, and `zero`, `distractor` and `latezero` are each checked for a zero-length cue. A
   fixture named for a property is red when it loses that property.

    sh run.sh    # -> DIFFERENTIAL rows=754 mismatches=0, ALL_CHECKS_PASS n=10

## Red arms, all measured before the cut

- the corpus shrinks by one generated timeline: `FAIL the comparison count is exactly 754 rows=721`;
- the same-track fixture loses its file order: `FAIL ... SAMETRACK_ORDER_DISAGREES`;
- a local module both sides import: `FAIL ... SHARED_DEPENDENCY ['shared.py']`;
- `crossed3` collapses to a single track: `FAIL fixture crossed3 still carries a crossed arrangement
  NO_CROSSED`.

## What the count means, and what it does not

`n=10` is seven checks about the comparison itself (transitive non-sharing, five per-fixture corpus
properties, the hand-checked overlap pair, the same-track pair) plus the exact-count check, the
agreement check, and the count of what was compared.

**Agreement between two implementations proves the two do not diverge, not that the rule is right.** A
rule misread the same way in both passes, which is measured: closing the interval in both leaves the
run green. The rule itself is pinned by the two source citations, the hand-checked overlap pair and the
same-track pair.

**No product behaviour is measured in this packet.**

Limits: a comparison of two synthetic implementations. It does not run the product, does not read
Swift, and says nothing about how the real schedule and overlay behave under a live clock.
