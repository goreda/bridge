# implement-share-revocation-time-is-not-silently-null

Project: middots. Kind: change.
Base: middots 92beefc85b

**Which landed card this completes.** None of the landed read/safety cards: 0334 `share-ops.js`, 0402 `release-watch.js`, 0417
`admin-mailing.js`, 0445 `ui-presets.js`, 0520 `pieces.js`, 0531 `sync-recovery.js`, 0616 `admin-shared.js`, 0701 `bridge.js`,
0746 `admin-code.js`, and the 1048 pair (`logo-library.js`, `random.js`). This card changes `share.js` and nothing else.

**Scope: this patch touches `share.js` only.**

**The ask, from the desk's read of middots main `92beefc85b` (11:21 +0300).**

| what | where |
| --- | --- |
| the 410 branch | `:208` |
| the body read, swallowed | `:209` `const b = await r.json().catch(() => null);` |
| the answer | `:210` `revokedAt: typeof b?.revokedAt === 'string' ? b.revokedAt : null` |

Two different states leave the same value: a 410 whose body carries no `revokedAt`, and a 410 whose body could not be read at all
(non-JSON, empty, or a parse failure). A caller that wants to tell the owner *when* the link was revoked cannot distinguish "the
server did not say" from "we could not hear it". The error object carries `code: 'revoked'` and `status: 410` for both, and nothing
else.

The scan scope, named: `share.js` whole, 218 lines at `92beefc85b` (its digest in the payload), searched for reads of a 410 body (1), answers that carry the revocation time (1), and any field naming an
unreadable body (0). Nothing else was searched.

## What the change must do

Three required behaviours, measured by a five-case witness:
1. a 410 whose body parses and carries a string `revokedAt` still carries it;
2. a 410 whose body parses without a usable `revokedAt` still answers null, as today;
3. a 410 whose body cannot be read answers that it could not be read, distinctly from both.

The five cases: valid body with a time; valid body without the field; valid body with a non-string field; a body that is not JSON;
an empty body.

The report states, per behaviour, the case count that measured it.

## How the three layers are separated

A source fact is the table above. The lab's own run is the five-case witness in its own box with node, a stubbed `fetch`, no network.
No module graph is involved; the desk's acceptance is `bash run.sh` on the pinned bytes.

## What it must not break

The other status branches (`401`, `404`, `413`, `!r.ok`) and their `code` values; `shareCreate`, `shareGet`, `shareDelete`; the
`revokedAt` field name on the thrown error; and `isShareEntry`/`activeShares`, which read `revokedAt` from stored entries.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate. A bundle named only by
a sha is not a candidate: bytes the desk cannot open are a declaration, and the desk records it as one.

**Deliverable.** One patch, `implement-share-revocation-time-is-not-silently-null.patch`, applicable to middots `92beefc85b`,
carrying the acceptance tests named above and one LEDGER row; its name, byte count and sha256 travel with it in the return.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `92beefc85b`, the acceptance tests named above, and one LEDGER row.
