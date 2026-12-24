# DISPATCH.tsv - the columns and what each one promises

`docs/DISPATCH.tsv` is the dispatch ledger: one row per card the desk cut and pointed at a lab. It is read by
`tools/verify-croupier.py`, `tools/check-placed.py`, `tools/check-receipt-manifests.py` and `tools/flow-ledger.py`,
and by anyone asking what a lab was given and what came back.

| # | column | promise |
| --- | --- | --- |
| 1 | `card` | the card name; the join key to `docs/CROUPIER.tsv`, the queue files and the RETURNS files |
| 2 | `lab` | the lab the card was pointed at (`1ns`, `in2`, or a named team) |
| 3 | `dispatched_at` | when the desk pointed it there |
| 4 | `packet_commit` | the commit that carried the packet the lab was pointed at |
| 5 | `superseded_packet_commit` | the earlier commit this one replaced, when it did |
| 6 | `status` | the row's own record: what happened, when, and the manifest digest it happened to |
| 7 | `verdict_source` | where the verdict came from, and the deltas later events added. The earlier measurement is never overwritten; a later one is appended |

## The five columns added on the owner's order of 2026-12-22 (a return is not done until it is in a tree)

| # | column | promise |
| --- | --- | --- |
| 8 | `return_kind` | `implement` or `report`, on every return row. The value comes from the card's own demand line: a card that asks for a patch is `implement`; a card that says read-only, no patch, or no LEDGER row is `report` |
| 9 | `integrator` | who took the change into a tree. Filled only on `implement` rows |
| 10 | `target_tree` | the tree the change lands in. Filled only on `implement` rows |
| | **interim, 2026-12-24** | A public row carries the attributed status, the routing, the card name and the tree. It does not carry a product landing revision, in prose or in `landing_commit`, while the bridge's public/private question is open with the owner: we do not publish an identifier whose public approval we cannot show, and the exact revision belongs in the desk's own record. A packet path or manifest digest stays only when that packet's presence in the public bridge is itself sanctioned - resolving in the public tree is not the criterion, because a successful lookup proves visibility, not approval. A line reference into an already-public ledger stays. The distinction that decides it is where the identifier reaches: a product landing revision points into a tree nobody outside can read, so it is a locator; a `packet_commit` names the row's own object, and that object is in the public bridge - it is what the bridge is for - so it stays, and the clearance join, the pin gate and the receipt gate go on binding to it. An identifier that reaches a public object is not a pointer into private material. If the owner moves the packets off the public bridge, `packet_commit` comes off with them. This is interim: it ends when the owner answers the public/private question. |
| 11 | `landing_commit` | the commit the change landed as. Filled only on `implement` rows |
| 12 | `verified_at` | when the landing was verified. Filled only on `implement` rows |

Rules that go with them:

- On a `report` row the four implement columns stay empty and are never filled later: a report has nothing to land.
- `landing_commit` and `verified_at` are two different moments. One is never written when the other happens.
- A `report` return does not enter the integration queue. It closes at "read" and its finding lives in its own record.
- The number to count and report is implement returns with an empty `integrator`.

## What this file does not do

A row whose `return_kind` is empty says so rather than guessing: the older cards carry no standard demand line, so their
kind is not derivable from the card itself. An empty cell here is a measured gap, not a `report`.

## The two columns added after the five (2026-12-22, later the same evening)

| # | column | promise |
| --- | --- | --- |
| 13 | `arms_present` | joined by card from `docs/feed/ARMS-PRESENT.tsv`: does the packet carry `files/arms.tsv`. Empty means the card is absent from that table, which is a packet with no card text, not a failed packet |
| 14 | `pin_update` | `PIN-UPDATE` on a row whose manifest digest moved without the card being re-sent. A pin update is not a release: it does not lift a hold, and it is not a new dispatch to the lab. Empty on a row that is a dispatch |

A list of new manifest shas reads like a fresh dispatch to anyone who did not write it. That is why the column exists: the row has to say whether it is a release or a pin move.
