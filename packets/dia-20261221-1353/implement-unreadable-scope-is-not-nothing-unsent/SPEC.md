# implement-unreadable-scope-is-not-nothing-unsent

Project: middots. Kind: change.
Base: middots 6db9794

The base is middots main `39e0dd75` **with the lane commit `6db9794` on top**: the card is cut against the lane snapshot on the
bridge at `snapshots/middots-lane1-6db9794`; the file the card reads is `sync.js`, its digest in the payload, and the patch must apply to
exactly those bytes.

**Who calls this today (rule 172).** `recoveryRecordsScoped()` is called by `pull()` at `:447`, inside the `401` branch, to decide
whether this device holds unsent edits; the same branch then calls `leave()` (`:451`), which clears the device copy. The function is
also exported as `recoveryRecords` at `:638`.

**Which landed card this completes.** None. The write-failure card changed `write` and `recoveryStatus`; this one adds a state
reader beside `recoveryRecordsScoped` and changes one decision in `pull`'s 401 branch. No public enum case is added.

**Scope: this patch touches `sync.js` only.**

**The ask, from the desk's read of the lane snapshot `sync.js` (2026-12-21 13:53 +0300).**

| what | where |
| --- | --- |
| the scoped reader | `:625-628` `return (await recAll()).filter(r => scope && r.scope === scope);` |
| the caller | `:447` `if (!unsent) { try { unsent = (await recoveryRecordsScoped()).length > 0; } catch { unsent = true; } }` |
| what follows | `:451-453` `leave(); onGone(unsent);` |
| the promise | `:443-445` the comment: unsent edits "are never wiped by this" |
| the same rule elsewhere | `:118-120` `recBroken` is set rather than a silent empty list |

When the scope cannot be read - no token, an unreadable store, a failed digest - `:627` drops every record and answers an empty
list, so `:447` concludes there is nothing unsent and `:451` clears the device copy. That is the one path the file's own comment
promises will never happen, and it fails open in the case it exists for.

The scan scope, named: `sync.js` whole, 639 lines, its digest in the payload, searched for the scoped reader (1), its caller (1), the leave
path (2) and the comment (1). Nothing else was searched.

## What the change must do

One behaviour: an unreadable scope answers "cannot tell" instead of "nothing unsent" - a state reader beside the existing one
reports `known: false` - and the 401 branch treats that as unsent, so the device copy is kept. A readable scope answers
`known: true` with only its own records, and the existing reader keeps answering an array. Six checks measure the patched bytes
(two read the source, four run the extracted functions and read the value the caller acts on) and four measure the pinned baseline.

**Rule 173.** The checks read `recoveryRecordsScopedState()`'s answer and the caller's own expression - the value the decision is
made from - not a private counter.

**The red arms, and what each is evidence of.** `run.sh` enforces that a red arm fails exactly one check - its own - and passes the
other five:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `caller-still-counts` | text | `caller-fails-closed` |
| `known-is-a-literal` | payload | `unreadable-scope-says-unknown` |

## How the layers are separated

A source fact is the table above. The desk's acceptance is `bash run.sh`, which runs `node files/check.mjs`: four checks on the
pinned baseline, six on the candidate, one green fixture and the two arms above. The runtime checks extract the two readers from the
candidate bytes and drive them with a stubbed `profileScope()` and `recAll()`.

## What it must not break

`recoveryRecordsScoped`'s own answer (an array), the `recoveryRecords` export, `recAll`, `profileScope`, `recPut`, `confirmRecovery`,
`recoveryStatus`, `recoveryAcknowledge`, `leave`, `onUnsent`/`onGone`, and the rest of `pull`'s 401 branch.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-unreadable-scope-is-not-nothing-unsent.patch`, applicable to the pinned `sync.js`, carrying
the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed
`desk receipt:`.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `(digest in the payload)`, the acceptance tests named above, and one LEDGER row.
