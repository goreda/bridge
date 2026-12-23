# Clearance audit, 2026-12-23: the eight rows dispatched before rule 29 took effect

One audit, once, as main asked. Each row below was dispatched before the rule existed, so it could not have a
clearance; the question is whether a real peer send happened. The peer receipt that would prove it lives in the
peer record, which this seat cannot read, so no row is given a verdict here that was not measured.

| card | lab | dispatched_at | peer_receipt | where_checked | state |
|---|---|---|---|---|---|
| implement-mail-failure-keeps-its-own-answer | in2 | 2026-12-21T14:13:28+03:00 | not visible from the bridge | docs/DISPATCH.tsv row; goreda/instinct returns/LEDGER.tsv (no row names this card, as expected for a card that has not returned); the peer record itself is the i2i seat's and this seat cannot read it | waiting on the i2i seat to confirm a peer send exists; until then the row is pre-rule and not evidence of a dispatch |
| implement-a-gate-with-no-capture-is-not-clean | 1ns | 2026-12-22T18:30:00+03:00 | not visible from the bridge | docs/DISPATCH.tsv row; goreda/instinct returns/LEDGER.tsv (no row names this card, as expected for a card that has not returned); the peer record itself is the i2i seat's and this seat cannot read it | waiting on the i2i seat to confirm a peer send exists; until then the row is pre-rule and not evidence of a dispatch |
| implement-expire-is-idempotent | 1ns | 2026-12-23T04:29:41+03:00 | not visible from the bridge | docs/DISPATCH.tsv row; goreda/instinct returns/LEDGER.tsv (no row names this card, as expected for a card that has not returned); the peer record itself is the i2i seat's and this seat cannot read it | waiting on the i2i seat to confirm a peer send exists; until then the row is pre-rule and not evidence of a dispatch |
| implement-join-path-carries-its-status | in2 | 2026-12-23T04:32:11+03:00 | not visible from the bridge | docs/DISPATCH.tsv row; goreda/instinct returns/LEDGER.tsv (no row names this card, as expected for a card that has not returned); the peer record itself is the i2i seat's and this seat cannot read it | waiting on the i2i seat to confirm a peer send exists; until then the row is pre-rule and not evidence of a dispatch |
| implement-admin-probe-read-has-its-own-deadline | in2 | 2026-12-23T05:13:23+03:00 | not visible from the bridge | docs/DISPATCH.tsv row; goreda/instinct returns/LEDGER.tsv (no row names this card, as expected for a card that has not returned); the peer record itself is the i2i seat's and this seat cannot read it | waiting on the i2i seat to confirm a peer send exists; until then the row is pre-rule and not evidence of a dispatch |
| implement-a-check-that-cannot-check-does-not-exit-clean | in2 | 2026-12-23T06:07:00+03:00 | not visible from the bridge | docs/DISPATCH.tsv row; goreda/instinct returns/LEDGER.tsv (no row names this card, as expected for a card that has not returned); the peer record itself is the i2i seat's and this seat cannot read it | waiting on the i2i seat to confirm a peer send exists; until then the row is pre-rule and not evidence of a dispatch |
| implement-a-backend-refusal-keeps-its-code | in2 | 2026-12-23T06:03:00+03:00 | not visible from the bridge | docs/DISPATCH.tsv row; goreda/instinct returns/LEDGER.tsv (no row names this card, as expected for a card that has not returned); the peer record itself is the i2i seat's and this seat cannot read it | waiting on the i2i seat to confirm a peer send exists; until then the row is pre-rule and not evidence of a dispatch |
| implement-a-missing-transfer-is-not-an-out-of-route-value | in2 | 2026-12-23T06:03:00+03:00 | not visible from the bridge | docs/DISPATCH.tsv row; goreda/instinct returns/LEDGER.tsv (no row names this card, as expected for a card that has not returned); the peer record itself is the i2i seat's and this seat cannot read it | waiting on the i2i seat to confirm a peer send exists; until then the row is pre-rule and not evidence of a dispatch |

## Result, 2026-12-23 16:07

The i2i seat answered per card: a send happened for `implement-mail-failure-keeps-its-own-answer`, `implement-expire-is-idempotent`, `implement-join-path-carries-its-status` and `implement-admin-probe-read-has-its-own-deadline`. Those four stay historical, and their peer receipt ids are held in the private record, not on this bridge.

No send and no receipt for `implement-a-gate-with-no-capture-is-not-clean`, `implement-a-check-that-cannot-check-does-not-exit-clean`, `implement-a-backend-refusal-keeps-its-code` or `implement-a-missing-transfer-is-not-an-out-of-route-value`. All four are reverted to cut, NOT dispatched, with `dispatched_at` empty, exactly like the 0853 row.

Four of eight rows claimed a dispatch that never happened.

## The mechanism, which is the part worth keeping

The rows that lied were the ones where a **placement** had been made and the assignment had not: the desk had written the packet, placed its files and recorded the card in the queue, and the row then recorded the placement in the dispatch column. A placement and a dispatch look the same from the desk's side - both are work the desk did - and they are not the same event. Rule 28 says a dispatch is a send and its acknowledgement; rule 29 says the clearance precedes it. Neither can hold if the column that says "dispatched" is written by whoever finished the placement.

A ninth row appearing on this list later is a signal, not a precedent. This audit is closed and is not extended to other windows: eight was the pre-rule set, and the point was to prove the exemption list was not a hiding place. It was not a hiding place; it was a leak.
