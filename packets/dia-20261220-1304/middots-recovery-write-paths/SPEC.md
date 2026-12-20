# middots-recovery-write-paths

Project: middots. Kind: guard.

One claim: the recovery store has exactly one gateway and exactly four writes through it, and each write is reached
only past a profile-scope check. The gateway is `sync.js:91`, opening the transaction at `sync.js:92`; the four
writes are the record put at `sync.js:103`, the eviction delete at `sync.js:110`, the conditional confirm delete at
`sync.js:131` and the acknowledgement put at `sync.js:165`. The scope is derived once, by the only SHA-256 call in
the file, at `sync.js:74`. The guards: `sync.js:98` derives it and `sync.js:99` refuses when there is none, which
covers both writes inside `recPut` (`sync.js:103`, `sync.js:110`); `sync.js:126` skips a foreign record before the
confirm delete at `sync.js:131`; `sync.js:160` derives it, `sync.js:161` refuses and `sync.js:163` skips a foreign
record before the acknowledgement at `sync.js:165`. The confirm delete re-checks the scope inside its own transaction
at `sync.js:131` (`cur.scope === scope`), so a record replaced mid-confirm is not deleted under it.

The second thing this file calls `scope` is not the first: `sync.js:181` reads `BASE_SCOPE_KEY`, which is written
only with `crypto.randomUUID()` at `sync.js:201` and `sync.js:429` and cleared at `sync.js:325` - a per-login UUID,
never the token and never its digest - and the base ancestor record's `scope` field at `sync.js:333` carries that
UUID. The two fields share a name and nothing else.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The seam

- `sync.js:91` - `const recTx = (mode, fn)` - the one gateway every write goes through.
- `sync.js:92` - the transaction it opens on `REC_STORE`.
- `sync.js:98`, `sync.js:99` - the scope derivation and the refusal that stands in front of both `recPut` writes.
- `sync.js:103` - the record put.
- `sync.js:110` - the eviction delete, inside `recPut`, after the same refusal.
- `sync.js:126`, `sync.js:131` - the confirm loop's skip and its in-transaction re-check.
- `sync.js:160`, `sync.js:161`, `sync.js:163`, `sync.js:165` - the acknowledgement's derivation, refusal, skip and put.
- `sync.js:74` - the single digest, over `'middots-recovery-scope:' + t`.
- `sync.js:181`, `sync.js:201`, `sync.js:325`, `sync.js:333`, `sync.js:429` - the base ancestor's UUID scope.

## Why it can be wrong today

A write that could land with no scope would store a recovery record carrying no profile binding, and the read paths
that filter by scope would then never show it: the text would sit in the store, unseen, until the eviction cap or a
logout removed it. A write that landed without the confirm or acknowledgement skip could drain another profile's
record. None of that changes an exit code anyone watches.

## What this card does not claim

The card counts the four literal `recTx('readwrite'` call sites in this file. A write that reached the store through
a different mode expression, or from another file, would not be counted. The checker reads text and does not run the
app or indexedDB. Whether the store is shared by more than one profile at runtime is UNPROVEN here - and the eviction
loop at `sync.js:110` deletes records it did not write, which is the subject of the separate card
`middots-eviction-scope`, not of this one.

## What the run proves

Six cases: the pins sit on the lines they name; the claim holds on the tree as it stands; a copy of the tree is green;
two red arms that start from that green copy and each move exactly one thing - the refusal at `sync.js:99`, and the
skip at `sync.js:163` - each turning exactly the check that owns it red; and a control edit that touches a comment
line only, which must stay green. A red arm that cannot go red is not a fixture, and a control that cannot stay green
cannot tell a firing fixture from a broken one.
