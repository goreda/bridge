# implement-library-load-failure-is-not-readiness

Project: middots. Kind: change.
Base: middots 92beefc85b

**Which landed card this completes.** None. The 1048 card `implement-logo-cache-read-reports-which-state-it-is-in` changed the
*cache read* at `:78-92` of this file; this card changes the *load path* at `:97-108`, and the two do not overlap: the cache read
decides what the home logo is before any fetch, the load path decides what a failed fetch does to the library and to its readers.

**Scope: this patch touches `logo-library.js` only.**

**The ask, from the desk's read of middots main `92beefc85b` (11:33 +0300).**

| what | where |
| --- | --- |
| the fetch and its own failure | `:99-100`, `if (!r.ok) throw new Error('phrase library did not load')` |
| the success path | `:102` `setLibrary({ ...value, homeLogo: live ?? value.homeLogo })` |
| the catch | `:103-107` |
| readiness declared in the catch | `:104` `ready = true;` |
| subscribers told | `:105` `for (const cb of listeners) cb(library);` |
| the same object returned | `:106` `return library;` |
| the memo that forbids a retry | `:98` `if (!loading) loading = Promise.all([...])` |
| any symbol naming a failed load | `loadFailure` appears zero times |

A failed load is announced as readiness: `:104` sets `ready = true`, `:105` hands subscribers the untouched (empty) library, and
`:106` returns it. To a caller, "the phrase library could not be fetched" and "the phrase library is empty" are one answer, and
`libraryReady()` says yes to both. Because `:98` keeps the promise, a second `loadLibrary()` returns the same failed attempt, so
nothing in the module can recover without a reload.

The scan scope, named: `logo-library.js` whole, 909 lines at `92beefc85b` (its digest in the payload), searched for the load path (1), the catch's
three statements (3), the memo (1) and any symbol naming a failure (0). Nothing else was searched.

## What the change must do

Six required behaviours, measured by an eight-case witness:
1. a failed load is reported as a failure, not as readiness;
2. a failed load does not replace the in-memory library with an empty one;
3. subscribers are told about the failure, distinguishably from a load;
4. a successful load of an empty library still reads ready (today's behaviour);
5. a successful load still applies the home logo the cache or the live read supplies (`live ?? value.homeLogo`);
6. after a failure a second `loadLibrary()` can try again, and after a success it still answers from the memo.

The eight cases: the fetch rejects; it returns a non-ok response; it returns a body that is not JSON; `readHomeLogo` rejects; a
success with phrases; a success that is empty; a success that carries a live logo; a second call after a failure.

The report states, per behaviour, the case count that measured it.

The memo is cleared in the catch and only there: a failed attempt must not pin the promise, and a successful load must still answer
from it. A `finally` that clears it on both paths breaks behaviour 6, which is why the fixture shipped with the first cut of this card was
wrong and is now the red arm.

## How the three layers are separated

A source fact is the table above. The lab's own run is the eight-case witness in its own box with node, a stubbed `fetch` and a
stubbed `readHomeLogo`, no network. No module graph is involved; the desk's acceptance is `bash run.sh` on the pinned bytes.

## What it must not break

`libraryReady`, `getLibrary`, `setLibrary`, `subscribeLibrary`, `forLogo`, `logoPool`, `drawLogo`, `BETA_PHRASES`; the `live ??
value.homeLogo` precedence at `:102`; and the cache write inside `setLibrary`.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate. A bundle named only by
a sha is not a candidate: bytes the desk cannot open are a declaration, and the desk records it as one.

**Deliverable.** One patch, `implement-library-load-failure-is-not-readiness.patch`, applicable to middots `92beefc85b`, carrying the
acceptance tests named above and one LEDGER row; its name, byte count and sha256 travel with it in the return.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `92beefc85b`, the acceptance tests named above, and one LEDGER row.
