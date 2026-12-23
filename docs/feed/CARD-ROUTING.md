# A card carries its routing: integrator, target tree, landing control

Written 2026-12-24 on main's order, after three failures in one night that came from the same gap: a card went out with an
empty envelope, a card was cut against a base that already satisfied it, and a row said "dispatched" for a card that never
went out. In each case the card itself did not say where it goes, who takes it, and how the landing is checked, so the reader
supplied the answer.

## The three fields

| field | what it promises |
| --- | --- |
| `integrator` | who takes the change into a tree |
| `target_tree` | the tree it lands in |
| landing control | either `landing_commit` (it landed), or a landing target named on the row: the private declaration `desk:card/<card>`, or a `Landing target:` line |

A terminal row - withdrawn, superseded, dropped, retired, not-a-card, invalid-packet, closed - keeps whatever it has. The
schema governs what may still reach a lab.

## How it is enforced

`tools/check-card-routing.py` reads `docs/DISPATCH.tsv`. It is red when a live row misses one of the three and is not in
`tools/no-routing-baseline.txt`, and red when a baselined card was dispatched on or after 2026-12-24 with a gap still on it.
A card with a gap may wait; it may not go out.

## The measured gap, 2026-12-24 01:44

- 1030 rows, 213 terminal, 817 live;
- 788 live rows carry a gap, and 774 of them miss all three fields: their packets were cut before the `Integrator:` and
  `Target tree:` lines existed, so the fields cannot be measured from the card itself. They are named one by one in the
  baseline rather than counted as debt;
- 5 rows were filled from their own packet's `Integrator:` / `Target tree:` lines in this pass:
  `implement-a-backend-refusal-keeps-its-code`, `implement-a-missing-transfer-is-not-an-out-of-route-value`,
  `implement-a-gate-with-no-capture-is-not-clean`, `implement-join-path-carries-its-status`,
  `implement-admin-probe-read-has-its-own-deadline`;
- what could not be measured: the historical rows above, and the landing control of cards whose landing target lives only in
  the desk's private record - those need the private reference written onto the row by whoever holds it.

## What a cut owes from now on

A new card's row carries all three before it leaves the desk: the integrator, the target tree, and the landing control, written
at the cut rather than after the lab asks.
