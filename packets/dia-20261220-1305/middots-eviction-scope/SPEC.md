# middots-eviction-scope

Project: middots. Kind: defect.

One claim: the recovery store's LRU cap evicts across profiles. The cap exists so a full store sheds something
rather than losing everything - `sync.js:65` sets `REC_MAX = 50` and `REC_BYTES = 2000000` - and it runs inside
`recPut`, after the record is written: `sync.js:104` reads `recAll()`, which at `sync.js:117` is `st.getAll()` with
no filter at all; `sync.js:107` walks that set oldest first; `sync.js:108` stops once the set is under both bounds;
`sync.js:109` skips exactly one record, the one just written, by `pieceId`; and `sync.js:110` deletes `r.pieceId`
with no scope test. The record being written is scoped at `sync.js:100`; nothing the loop touches is.

The consequence: a write under one profile can delete another profile's unconfirmed record - the only copy of text
that was never pushed. That contradicts the file's own statement two functions up, `sync.js:66`-`sync.js:67`, that
legacy records without a scope "stay stored, unseen, untouched". The path is open because `leave()` at
`sync.js:322` clears the base scope at `sync.js:325` and the base ancestor at `sync.js:328` - and the token and
revision with them - but never touches the store, and nothing anywhere wipes it (`indexedDB.deleteDatabase` does not
occur in the file). So the records of the profile that just left stay in the store, and the next profile's `recPut`
is the one that can evict them.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The seam

- `sync.js:65` - the bounds the cap enforces.
- `sync.js:66`, `sync.js:67` - the promise the cap breaks: legacy records stay "stored, unseen, untouched".
- `sync.js:100` - the record being written is stamped with the profile scope, three lines before the loop.
- `sync.js:104` - the cap reads the store through `recAll()`.
- `sync.js:117` - `recAll` is `st.getAll()`: every record, every profile, no filter.
- `sync.js:107` - the loop over the whole set, oldest first.
- `sync.js:108` - the bound test; it is the only condition that ends the loop early.
- `sync.js:109` - the only skip: the record just written, matched by `pieceId`.
- `sync.js:110` - the delete, on `pieceId` alone.
- `sync.js:322`, `sync.js:325`, `sync.js:328` - `leave()` clears the base scope and the base ancestor and leaves
  the store as it is.

## Why it matters, in the product's own terms

A recovery record is text the owner wrote that has not reached the service yet. Losing it is silent: the record is
gone, the push has nothing to drain, and the owner of the other account learns nothing. The failure needs two
profiles on one device and a store at the cap - 50 records or 2 MB - which is exactly the state the cap exists for,
so the card does not depend on an unlikely path: it is the path the cap was written for.

## Scope, stated

The checker reads `sync.js` as text. It does not run the app, does not open indexedDB, and does not establish that a
second profile's records are present at the moment the cap runs: it establishes that the read at `sync.js:104` is
unfiltered, that the loop's only skip is the record just written, and that the delete at `sync.js:110` carries no
scope test. Whether the product wants a device-wide cap - shedding the oldest record whichever profile owns it - is
a decision this card does not make; it records that today the code does it without saying so, and that the file's
comment says the opposite.

## What the run proves

Five cases: the pins sit on the lines they name; the defect holds on the tree as it stands; a copy of the tree is
green; and a red arm that applies the fix the wrong way round - a scope test added to the skip at `sync.js:109` -
turns the check that owns the loop red, because a card that would stay green after the defect was repaired is not
evidence of the defect. The fifth case is a control: a comment-only edit must stay green, so a fixture that never
fires cannot pass.
