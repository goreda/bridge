# implement-write-failure-is-not-always-a-full-quota

Project: middots. Kind: change.
Base: middots 6db9794

The base is middots main `39e0dd75` **with the lane commit `6db9794` on top**, not main alone: the card is cut against the lane
snapshot on the bridge at `snapshots/middots-lane1-6db9794`. The file the card reads is `sync.js`, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, and the patch must
apply to exactly those bytes.

**Who calls this today (rule 172).** `write` is called from the sync flow in the same file: `:200-202` (`write(BASE_KEY, '')`,
`write(BASE_SCOPE_KEY, crypto.randomUUID())`, `write(TOKEN_KEY, next); write(REV_KEY, '0')`) and `:325-328` (the leave path). It is
on the login, adopt and leave paths the page runs today.

**Which landed card this completes.** None. The 1157 card changed `profileScope()` and `recPut`; this one changes `write(key, v)`.
No card adds a public enum case, so rule 171's caller scan does not apply.

**Scope: this patch touches `sync.js` only.**

**The ask, from the desk's read of the lane snapshot `sync.js` (2026-12-21 13:49 +0300).**

| what | where |
| --- | --- |
| the write | `:48-57` `write(key, v)` |
| the success path | `:49-52`, with `if (quotaWriteFailed) { quotaWriteFailed = false; recoveryChanged(); }` |
| the catch | `:53-56` `quotaWriteFailed = true; recoveryChanged();` |
| the flag's meaning | `:62` `let quotaWriteFailed = false;` |
| what reads it | `:149` `recoveryStatus()` returns `quota: quotaWriteFailed` |
| the contract it serves | `:54` comment: "Contract C(a): a full localStorage is no longer silent" |

`write` answers every exception with one fact: the store is full. A store that is disabled, that refuses the call for a security
reason, or that is gone entirely raises a different exception with a different name and code, and the module reports it as a full
quota. The chrome reads `quota` from `recoveryStatus()` and tells the owner their storage is full when it is not.

The scan scope, named: `sync.js` whole, 639 lines, sha256 `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, searched for the write body (1), the success path (1), the catch
(1), the flag (1), the reader (1) and the contract comment (1). Nothing else was searched.

## What the change must do

One behaviour: a write that fails reports why - `quota` for a full store, `unavailable` for anything else - while a full store still
sets `quotaWriteFailed`, a successful write still clears both, and the recovery-changed notification still fires on every failure.
Six checks measure the patched bytes (three read the source, three run the extracted `write` against a stubbed `localStorage`) and
four measure the pinned baseline.

**The red arms, and what each is evidence of.** `run.sh` enforces that a red arm fails exactly one check - its own - and passes the
other five:

| arm | kind | the one check it must fail |
| --- | --- | --- |
| `every-failure-is-quota` | text | `unavailable-is-not-quota` |
| `quota-called-unavailable` | payload | `quota-is-reported-as-quota` |

The text arm keeps the branch and answers `quota` for everything, so only the unavailable check sees it. The payload arm keeps the
branch and answers `unavailable` for everything, so only the quota check sees it.

## How the layers are separated

A source fact is the table above. The desk's acceptance is `bash run.sh`, which runs `node files/check.mjs`: four checks on the
pinned baseline, six on the candidate, one green fixture and the two arms above. The runtime checks extract `write` from the
candidate bytes and drive it with a stubbed `localStorage` that throws a named quota error, then a security error, then succeeds. The
lab's own tests are the runtime evidence for the rest of the file.

## What it must not break

`read`, `profileScope`, `recPut`, `recAll`, `recoveryStatus`, `recoveryAcknowledge`, `recoveryRecordsScoped`, the recovery-changed
event, `REC_MAX`/`REC_BYTES`, and every existing caller of `write`.

**Closing note (rule 165).** A return is the candidate plus the row, or the row says it carries no candidate.

**Deliverable.** One patch, `implement-write-failure-is-not-always-a-full-quota.patch`, applicable to the pinned `sync.js`, carrying
the acceptance tests named above and exactly one LEDGER row; the card carries no peer id, and the return's receipt line is prefixed
`desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `2cb67642319277e7c6f4456bc532612ef7f6af3773f8119b9254f3452e462744`, the acceptance tests named above, and one LEDGER row.
