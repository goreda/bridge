# 1ns-harness-17 r4 - a fixture where file order, name order and start order all disagree

Synthetic only: no product source, no fixtures from the product tree, nothing outside this packet.

## Why this revision

r3 made the same-track pair tell **file order** from **name order**. It did not tell file order from
**start time**, because in that fixture the loser that came first in the file also started first. An
implementation that ordered same-track losers by start time would still have answered correctly.

The `sametrack` fixture now carries **three** losers on track 0, chosen so that the three orders are all
different:

| order | result |
|---|---|
| file order | `zulu`, `alpha`, `mike` |
| name order | `alpha`, `mike`, `zulu` |
| start order | `zulu` (1.0), `mike` (2.0), `alpha` (3.0) |

The winner is on track 1 (`top1`, start 5.0), so all three track-0 cues are suppressed at 6.0. The
expected order is written down and is the same rule as before: **track order first, then file order
inside a track, never name order and never start order.**

The runner checks the fixture's discrimination in two separate checks, so a future edit that collapses
either distinction fails with its own code:

- `FIXTURE_NOT_DISCRIMINATING_NAME` when the fixture stops telling file order from name order;
- `FIXTURE_NOT_DISCRIMINATING_START` when it stops telling file order from start order.

The comparison count stays pinned at **754**, and it is unchanged for a stated reason: the timeline
count and every timeline's last end are the same as r3, so the probe grid is identical. A change to
either would be re-pinned deliberately and named here.

## Red arms, measured before the cut

- the reference orders same-track losers **by name**: **24 mismatches**, `CHECKS_FAILED n=2`, exit 1;
- the reference orders them **by start time**: **16 mismatches**, `CHECKS_FAILED n=2`, exit 1.

Both are the mistakes this revision exists to catch. Neither could have been caught by r3.

## Carried unchanged

The scope of the sharing check is unchanged and still written down: it compares transitive local import
sets of **statically named Python files** in this directory. Dynamic imports, package imports and one-way
dependencies resolved outside that walk are out of scope, so the claim is "no shared helper among
statically named local modules", not "no shared helper".

The blind spot is unchanged and still measured: closing the coverage interval in both implementations
leaves the run green, so agreement proves the two do not diverge, not that the rule is right.

    sh run.sh    # -> DIFFERENTIAL rows=754 mismatches=0, ALL_CHECKS_PASS n=12

**No product behaviour is measured in this packet.**
