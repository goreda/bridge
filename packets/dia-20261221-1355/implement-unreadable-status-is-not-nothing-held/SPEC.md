# implement-unreadable-status-is-not-nothing-held

Project: middots. Kind: change.
Base: middots 6db9794

The card is cut on the **1157 merged base**: the lane snapshot `6db9794` with `implement-scope-hash-failure-is-not-a-null-scope` applied, where `profileScope()` answers `{ scope, failed }` instead of a bare scope. The file the card reads is `sync.js`, sha256 `ee2fa691fc58cd660a50101181545bf241f57c00fa30aa226a8bafb7f98a382a`, 644 lines; the patch must apply to exactly those bytes.

**Who calls this today (rule 172).** `recoveryStatus()` is called from the account page's recovery rail at `account.js:233` (`refresh`, re-run on every `middots-recovery` event); its answer decides the rail's flag at `:240` and the held panel's button at `:503`. Reachable, so a product change.

**Which cards it sits beside.** `implement-unreadable-401-reaches-the-handler` (1356) changes `pull`'s 401 branch and adds `keepUnsentOn401`; this card changes `recoveryStatus` only (`:153-161`). Both were cut on the same merged base and replayed together (`node --check` clean).

**The ask, from the desk's read of the merged base.**

| what | where |
| --- | --- |
| the scope | `:154` `const { scope } = await profileScope();` |
| the filter | `:155` `.filter(r => scope && r.scope === scope)` |
| the published flag | `:157` `quota: quotaWriteFailed, broken: recBroken,` |
| the page's refresh | `account.js:233` `void recoveryStatus().then(st => { if (live) setRec(st); })`, with no catch |
| the page's flag | `account.js:240` `rec.broken || rec.quota || rec.unack > 0` |

A scope that is not there - a failed digest answers exactly `{ scope: null, failed: true }` - leaves `records` empty and `broken` false, so the page's flag is false and the held panel's button is not drawn: the owner's unconfirmed copies are invisible at the one moment the store could not be read. A store that throws never reaches the page at all: the promise rejects and the rail keeps its last state, because the page has no catch.

**Rule 173 and 174, stated plainly.** The surface this claim names is the object `recoveryStatus()` returns, and the fixture runs the real function and reads that object: a readable store reports its records, a missing scope and a throwing store both publish `broken: true`. The claim stops at that object. What the rail draws from `broken` - `account.js:240`'s flag and `:503`'s button - belongs to the page and is named here as outside this card.

## What the change must do

One behaviour: a profile scope that could not be computed - a failed digest answers exactly `{ scope: null, failed: true }` - answers `broken: true` instead of a quiet empty answer. A page with no token is not a failure, and the store's own failure already arrives as `recBroken` through `recAll`; both are measured as preservation, not claimed as new. Six checks measure the patched bytes (two read the source, four run the function) and four the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` requires exactly one FAIL per arm, its own check:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `scope-failure-is-ignored` | text | `a-failed-digest-is-flagged` |
| `logged-out-is-broken` | payload | `a-logged-out-page-stays-quiet` |

## What it must not break

The shape of the returned object (`quota`, `broken`, `records`, `unack`), each record's fields, the scope filter, `recAll`, `profileScope`, `recoveryAcknowledge` and the event that wakes the rail.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-unreadable-status-is-not-nothing-held.patch`, applicable to the pinned `sync.js`, carrying the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `ee2fa691fc58cd660a50101181545bf241f57c00fa30aa226a8bafb7f98a382a`, the acceptance tests named above, and one LEDGER row.
