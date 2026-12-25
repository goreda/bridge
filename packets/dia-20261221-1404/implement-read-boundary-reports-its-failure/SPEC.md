# implement-read-boundary-reports-its-failure

Project: middots. Kind: change.
Base: middots 6db9794

The card is cut on the **1157 merged base**: the lane snapshot `6db9794` with `implement-scope-hash-failure-is-not-a-null-scope`
applied, where `profileScope()` answers `{ scope, failed }`. The file the card reads is `sync.js`, its digest in the payload, 644 lines; the
patch must apply to exactly those bytes.

**What this card is, and what it is not.** It is the read boundary only: the recovery READ starts answering whether it failed, and
`recAll` keeps its array shape for every caller. It does **not** touch the 401 branch, the logout, `leave()` or the access review.
The 401 deferral that would consume this answer (`keepUnsentOn401` reaching `onUnsent` on a failed read) was rejected in in2 on
scope - "the requested deferral is not separate from logout and the access review" - and is held as a product decision in
`docs/bridge/BRIDGE-LOG.md` (2026-12-21), not downloaded, and not a card.

**Who calls this today (rule 172).** `recAll` is called by `recPut` (`:111`), `confirmRecovery` (`:131`), `recoveryStatus` (`:155`),
`recoveryAcknowledge` (`:168`) and `recoveryRecordsScoped` (`:632`); every one of them keeps the array shape this card preserves.

**Which cards it sits beside.** `implement-unreadable-status-is-not-nothing-held` (1355) changes `recoveryStatus` only. This card
changes `:122` and adds `recAllState` above it. Both were cut on the same merged base and replayed together (`node --check` clean).

**The ask, from the desk's read of the merged base.**

| what | where |
| --- | --- |
| the read | `:122` `const recAll = () => recTx('readonly', st => st.getAll()).catch(() => { recBroken = true; return []; });` |
| the storage call it wraps | `:94-98` `recTx(mode, fn)` - one IDB transaction, rejecting on `t.onerror` |
| the callers | `:111`, `:131`, `:155`, `:168`, `:632` |

A failed read and an empty store answer the same value, so every caller that needs to tell "cannot read" from "nothing held" has to
consult the sticky `recBroken` flag, which also carries write failures and says nothing about which read failed.

**Rule 173 and 174, stated plainly.** The fixture runs the real `recAllState` and the real `recAll` with `recTx` standing in for the
storage, and reads their answers: `{ records, failed }` from the state reader and an array from `recAll`. The claim is those
answers and no more - what any caller does with `failed` belongs to that caller.

## What the change must do

One behaviour: the read answers `failed` beside its records, and `recAll` projects the records so every existing caller still gets an
array. Six checks measure the patched bytes (two read the source, four run the read) and four the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` compares each arm's failing set with the set its row names:

| arm | kind | the checks it must fail |
| --- | --- | --- |
| `failure-is-an-empty-list` | text | `a-failed-read-is-reported` |
| `recall-loses-its-shape` | payload | `recAll-still-answers-an-array` |

## What it must not break

`recAll`'s array answer for all five callers, `recBroken`'s existing meaning, `recPut`, `confirmRecovery`, `recoveryStatus`,
`recoveryAcknowledge`, `recoveryRecordsScoped`, and every line of `pull`.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-read-boundary-reports-its-failure.patch`, applicable to the pinned `sync.js`, carrying the
acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed
`desk receipt:`.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `(digest in the payload)`, the acceptance tests named above, and one LEDGER row.
