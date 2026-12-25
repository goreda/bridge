# implement-entropy-provenance-names-why-a-source-fell-back

Project: middots. Kind: change.
Base: middots 92beefc85b

**Which landed card this completes.** None of the landed read/safety cards: 0334, 0402, 0417, 0445, 0520, 0531, 0616, 0701, 0746.
This card changes `random.js` and nothing else.

**Scope: this patch touches `random.js` only.**

**The ask, from the desk's read of middots main `92beefc85b` (10:48 +0300).** Four distinct failure reasons are thrown, and two
catches answer all of them with one string:

| what | where |
| --- | --- |
| the source is down | `:36` `throw new Error('entropy source unavailable')` |
| the source timed out | `:37` `reject(new Error('entropy source timeout'))` |
| the payload was malformed | `:43` `throw new Error('invalid ANU bytes')` |
| the pulse was stale or invalid | `:50` `throw new Error('invalid or stale NIST pulse')` |
| both answers | `:102` `sources.anu = 'local fallback'`, `:104` `sources.nist = 'local fallback'` |
| the answer is public | `:26-27` `export function provenance()` returns `sources` |

So the provenance a caller can read says the same thing whether the source was unreachable, slow, or lying. The file's own header
already treats provenance as the thing that matters; the four reasons are thrown and then dropped.

The scan scope, named: `random.js` whole, 183 lines at `92beefc85b` (its digest in the payload), searched for throw sites feeding these two catches (4),
catch bodies writing the source label (2), and any field carrying a reason (0). Nothing else was searched.

## What the change must do

Three required behaviours, measured by a four-case witness:
1. a fallback records which reason fired, in the same object `provenance()` publishes;
2. both sources do it, not one;
3. a successful fetch still reads `remote` / `public pulse`, unchanged.

The four cases: the request throws; the timeout fires; `parseAnu` rejects the payload; `parseNist` rejects the pulse. A green run
of the source is the unchanged-behaviour case and is measured in the same witness.

The report states, per behaviour, the case count that measured it.

**The two existing labels do not change.** `sources.anu` and `sources.nist` keep writing `'local fallback'` exactly as they do
today; the reason rides in a separate field that `provenance()` publishes, so nothing already reading the labels sees a new string.

## How the three layers are separated

A source fact is the table above. The lab's own run is the witness in its own box with node, no network needed: each case is a
throwing stub. No module graph is involved; the desk's acceptance is `bash run.sh` on the pinned bytes.

## What it must not break

The `sources` keys and their current values for a good fetch (`remote`, `public pulse`, `pending`, `unavailable`,
`crypto.getRandomValues`); `provenance()`'s shape; `drawLog()`; and the reseed path that treats `undefined` bytes as absent.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate. A bundle named only by
a sha is not a candidate: bytes the desk cannot open are a declaration, and the desk records it as one.

**Deliverable.** One patch, `implement-entropy-provenance-names-why-a-source-fell-back.patch`, applicable to middots `92beefc85b`,
carrying the acceptance tests named above and one LEDGER row; its name, byte count and sha256 travel with it in the return.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `92beefc85b`, the acceptance tests named above, and one LEDGER row.
