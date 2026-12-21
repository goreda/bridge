# implement-write-failure-reaches-its-reader

Project: middots. Kind: change.
Base: middots 6db9794

The base is middots main `39e0dd75` **with the lane commit `6db9794` on top**: the card is cut against the lane snapshot on the
bridge at `snapshots/middots-lane1-6db9794`, and the file the card reads is `sync.js`, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, and the patch must apply to
exactly those bytes.

**This card replaces the desk's own 1349 in2 cut, which was not sent.** That cut put the reason in a private `writeState()` getter
that nothing exported and `recoveryStatus()` never published, so the reader the product has still said `quota` for a disabled store;
it also cleared the reason after the event and fired no event for unavailable -> success.

**Who calls this today (rule 172).** `write` is called from the sync flow in this file at `:200-202` and `:325-328`; the reader this
card serves is `recoveryStatus()` at `:148-155`, exported at `:638` and consumed by the page's recovery rail. The page's call site
is not on the bridge; the export is the reachability the desk can see, and the card says so rather than claiming a call site it has
not read.

**Which landed card this completes.** None. The 1157 card changes `profileScope()`/`recPut` at `:69-135`; this one changes `write`
(`:48-57`), the module's failure state (`:62`) and `recoveryStatus` (`:148-155`). The ranges are disjoint, and the desk replayed both
reference changes on one copy of the slice (`node --check` clean) so the two cards do not stack on the same lines.

**Scope: this patch touches `sync.js` only.**

**The ask, from the desk's read of the lane snapshot `sync.js` (2026-12-21 13:52 +0300).**

| what | where |
| --- | --- |
| the write | `:48-57` |
| the catch that answers everything | `:53-56` `quotaWriteFailed = true; recoveryChanged();` |
| the success path | `:49-52` `if (quotaWriteFailed) { quotaWriteFailed = false; recoveryChanged(); }` |
| the reader | `:148-155` `return { quota: quotaWriteFailed, broken: recBroken, ... }` |
| the contract it serves | `:54` "Contract C(a): a full localStorage is no longer silent" |

Every exception is a full store, the reader publishes only that flag, the success path clears the flag after the event that wakes
the reader, and a success after an unavailable failure fires no event at all - so a rail woken by the event can still read the old
reason, and a store that came back from unavailable is never re-read.

The scan scope, named: `sync.js` whole, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, searched for the write body (1), the catch (1), the success
path (1), the flag (1), the reader (1) and the contract comment (1). Nothing else was searched.

## What the change must do

One behaviour: the reason a write failed reaches the reader the product has - `recoveryStatus()` publishes it as its own field
alongside `quota` - with the reason cleared **before** the event fires, and a success after any failure (quota or unavailable) fires
the event so the rail re-reads. Seven checks measure the patched bytes (two read the source, five run the extracted `write` and
`recoveryStatus` against a stubbed `localStorage`) and four measure the pinned baseline.

**Rule 173.** The checks read `recoveryStatus()`'s published object - `quota` and the new reason field - not a private getter: the
fixture reads the surface the claim names.

**The four quota answers (recut 2, 2026-12-21 13:57 +0300).** The desk's first recut left this to the fixture alone: the fixture
classified a full store by name OR numeric code, while the lab's patch carried the two names only, so an older Safari or Firefox -
which answers with `code` 22 or 1014 and no name - would have been published as a disabled store, the diagnosis moving the wrong way.
The desk chose main's option (a): the numeric fallback stays, and it is now measured. `files/check.mjs` throws a code-only error
twice (22 and 1014) and requires the reader to publish `quota` with reason `quota`; the `numeric-codes-are-unavailable` arm is the
two-name classifier and must fail exactly that check. A patch that drops the numeric codes no longer passes this card.

**The red arms, and what each is evidence of.** `run.sh` enforces that a red arm fails exactly one check - its own - and passes the
other six:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `reason-never-published` | text | `unavailable-is-not-quota` |
| `reason-wrong-value` | payload | `numeric-code-is-quota`, `quota-is-reported-as-quota` |
| `numeric-codes-are-unavailable` | payload | `numeric-code-is-quota` |

## How the layers are separated

A source fact is the table above. The desk's acceptance is `bash run.sh`, which runs `node files/check.mjs`: four checks on the
pinned baseline, seven on the candidate, one green fixture and the three arms above; `reason-wrong-value` breaks two checks by design, because a wrong reason is both a wrong reason and a wrong quota answer, and its row names both. The runtime checks extract `write` and
`recoveryStatus` from the candidate bytes and drive them with a stubbed `localStorage` that throws a named quota error, then a
security error, then succeeds, reading the published object each time.

## What it must not break

`read`, `profileScope`, `recPut`, `recAll`, `recoveryAcknowledge`, `recoveryRecordsScoped`, the existing `quota` and `broken` fields
and the `records`/`unack` shape, the recovery-changed event, `REC_MAX`/`REC_BYTES`, and every caller of `write`.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-write-failure-reaches-its-reader.patch`, applicable to the pinned `sync.js`, carrying the
acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed
`desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, the acceptance tests named above, and one LEDGER row.
