# implement-unreadable-401-reaches-the-handler

Project: middots. Kind: change.
Base: middots 6db9794

The card is cut on the **1157 merged base**: the lane snapshot `6db9794` with `implement-scope-hash-failure-is-not-a-null-scope`
applied, where `profileScope()` answers `{ scope, failed }`. The file the card reads is `sync.js`, sha256 `ee2fa691fc58cd660a50101181545bf241f57c00fa30aa226a8bafb7f98a382a`, 644 lines; the
patch must apply to exactly those bytes.

**This card replaces the desk's own 1353 in2 cut. That packet never shipped to the lab.** The four objections below came back as
internal review on 2026-12-21 13:55, opened by i2i and confirmed on the main seat; the lab never received the packet and returned
nothing. The desk wrote "returned by the lab" in the first draft of this SPEC and in the queue row, which was wrong, and it is
corrected here and in that row.

| the internal review's point | what this cut does |
| --- | --- |
| the claim was wider than the fixture - it said the device copy is kept, while the fixture only saw `unsent` become true and `onUnsent` was stubbed at its permissive default | the claim is the decision and the call it makes: the handler is reached, and a refusal leaves the profile alone. The copy's survival after the handler answers belongs to the page's callback and is named outside (rule 174) |
| the checker searched `pull`'s expression instead of running the 401 path | the branch is one callable function, `keepUnsentOn401(stillCurrent)`, and the fixture runs it for real against a stubbed storage, counting the handler calls |
| `recAll` answers `[]` on a failed read, so "cannot tell" and "nothing unsent" were the same answer | the read itself now answers whether it failed (`recAllState()`), and a failed read reaches `onUnsent`; `recAll` keeps its shape for every other caller |
| the 1157 merged base answers `{ scope, failed }` | the decision destructures both, and a failed digest answers unsent without reading the store |

**Who calls this today (rule 172).** `pull` is the sync poll, called from `app.js`; its 401 branch is reached when the code was
changed on another device. `onUnsent` is registered by the page through `onUnsentKeep` (`:425`) and answers whether it could keep
the presets.

**Which cards it sits beside.** `implement-unreadable-status-is-not-nothing-held` (1355) changes `recoveryStatus` only; this one
changes the read (`:122`), adds `keepUnsentOn401` and replaces `pull`'s 401 branch. Both were cut on the same merged base and
replayed together (`node --check` clean).

**The ask, from the desk's read of the merged base.**

| what | where |
| --- | --- |
| the read | `:122` `const recAll = () => recTx('readonly', st => st.getAll()).catch(() => { recBroken = true; return []; });` |
| the branch | `:450-460` |
| the decision | `:452` `if (!unsent) { try { unsent = (await recoveryRecordsScoped()).length > 0; } catch { unsent = true; } }` |
| the handler | `:455` `if (unsent && !(await onUnsent())) return null;` |
| the leave | `:457` `leave();` |

The read turns a storage error into an empty list, so `:452` reads "nothing unsent" for both an empty store and a store that would
not read; with a valid scope and a storage failure, `some()` stays false and `leave()` runs - the profile is left on a device whose
recovery store could not be read, the one case the branch exists for. The 1157 base's `failed` flag is never consulted there either.

**Rule 173 and 174, stated plainly.** The fixture runs the real read (`recAllState`) and the real decision, with `recTx` standing in
for the storage, and observes what the page's registered callback sees: was `onUnsent` called, was `leave` called, what did `onGone`
receive. The claim is that observation and no more. Whether the copy is kept once the handler answers - the handler's own work,
registered by the page - is outside this card and named here as the page callback's. `stillCurrent()` is passed in by `pull`, so the
same-tick check keeps the caller's closure.

## What the change must do

One behaviour: a 401 with a failed digest or a failed read hands the decision to `onUnsent` and, if the handler refuses, leaves the
profile untouched; a readable store with no record of its own still leaves with unsent false. Six checks measure the patched bytes
(two read the source, four run the read and the decision) and four the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` requires exactly one FAIL per arm, its own check:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `scope-failure-is-empty` | text | `an-unreadable-scope-reaches-the-handler` |
| `read-failure-is-empty` | payload | `a-failed-read-reaches-the-handler` |

## What it must not break

`recAll`'s answer for every other caller (an array), `recoveryRecordsScoped` and its `recoveryRecords` export, `pull`'s other
branches, `noteState('401')`, `onUnsentKeep`, `onGone`, `leave`, `clearPending`, and the same-tick `stillCurrent` checks on both
sides of the handler call.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-unreadable-401-reaches-the-handler.patch`, applicable to the pinned `sync.js`, carrying the
acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed
`desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `ee2fa691fc58cd660a50101181545bf241f57c00fa30aa226a8bafb7f98a382a`, the acceptance tests named above, and one LEDGER row.
