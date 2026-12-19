# 1ns-harness-17 r3 - a fixture that can tell file order from name order, and the scope of the sharing check

Synthetic only: no product source, no fixtures from the product tree, nothing outside this packet.

## Why this revision

The r2 same-track fixture had two losers on one track called `base0` and `second0`. Their file order
and their name order were the same, so the pair could not distinguish the rule from the mistake: an
implementation that sorted losers **by name** would have answered correctly and passed.

The fixture now carries the two losers as **`zulu`** (first in the file, start 1.0) and **`alpha`**
(second in the file, start 3.0), with the winner on track 1. The expected order is written down:

- at 6.0 the drawn cue is `top1`;
- the suppressed list is **`zulu|alpha`**: track order first, and inside a track **file order**;
- **never name order**. Name order would give `alpha|zulu`, and the run says so.

The runner also checks that the fixture is still discriminating, in its own check: `sorted(["zulu",
"alpha"]) != ["zulu", "alpha"]` and the engine's answer is not `alpha|zulu`. A future edit that makes
the names alphabetical again fails with `FIXTURE_NOT_DISCRIMINATING` instead of quietly weakening the
pair.

The comparison count stays pinned at **754**. It is unchanged because only the cue names changed, not
the number of timelines or the probe grid; if the corpus changes, the number is re-pinned deliberately
and the packet says so.

## The scope of the sharing check, narrowed to what it measures

The closure check compares the **transitive local import sets of statically named Python files** in this
directory, and requires them to be disjoint. That is the whole of what it proves:

- dynamic imports (`importlib`, `__import__`, `exec`) are **not** seen;
- package imports and anything resolved through `sys.path` are **not** seen;
- a one-way dependency, where the reference imports a module the engine also imports indirectly through
  a name the walker cannot resolve, is **not** seen.

So the claim this packet makes is "no shared helper among statically named local modules", not "no
shared helper". The green light is about that narrower claim, and the limit is written here rather than
left for a reader to assume.

    sh run.sh    # -> DIFFERENTIAL rows=754 mismatches=0, ALL_CHECKS_PASS n=11

## Red arms, measured before the cut

- the reference sorts losers **by name** (`(track, text)` instead of `(track, index)`):
  **16 mismatches** at the same-track probes, `CHECKS_FAILED n=2`, exit 1. The fixture now catches the
  mistake it exists to catch;
- the corpus shrinks by one generated timeline: `FAIL the comparison count is exactly 754 rows=721`,
  exit 1.

## What the count means, and what it does not

`n=11` is the checks about the comparison itself (transitive non-sharing among static local modules,
five per-fixture corpus properties, the hand-checked overlap pair, the same-track pair, the
discrimination check) plus the exact-count check, the agreement check, and the count of what was
compared.

**Agreement between two implementations proves the two do not diverge, not that the rule is right.** A
rule misread the same way in both passes; that is measured, not asserted. The rule itself is pinned by
the two source citations and the two hand-checked pairs.

**No product behaviour is measured in this packet.**
