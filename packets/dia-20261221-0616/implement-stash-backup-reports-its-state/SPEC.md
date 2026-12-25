# implement-stash-backup-reports-its-state

Project: middots. Kind: change.
Base: middots a9bb2dfc

**Which landed card this completes, and which surface it changes.** It completes none of the read/safety cards on the tree: 0334
changed `share-ops.js`, 0402 `release-watch.js`, 0417 `admin-mailing.js`, the 0445 card `ui-presets.js`, the 0520 card `pieces.js`
and the 0531 card `sync-recovery.js`. This card changes `admin-shared.js` and nothing else.

**Scope: this patch touches `admin-shared.js` only.** The callers below are measured evidence, not patch targets; adapting a caller
is the desk's work after this card.

**The callers, measured.** `stashBackup` is imported at `admin-code.js:3` and called at `admin-code.js:640` and `admin-code.js:686`,
and imported at `admin.js:13` and called at `admin.js:727`. All three calls sit immediately before a code change is published, so
the stash is the return point of a publish that is about to happen.

**The ask, from the desk's own read of middots main `a9bb2dfc` (06:16 +0300).** `stashBackup` answers nothing: the arrow at `:17`
has no `return` anywhere in its body, so every call answers `undefined`. A healthy write, a write that throws, and a read that
throws all answer the same `undefined`, and the caller cannot tell "a backup exists" from "no backup", nor "storage unreadable"
from "storage empty". Worse, when the write throws the code retries with a truncated list (`:25-26`, `all.splice(1)`), so the
stored record is silently replaced by a shorter one instead of being left alone.

| what | value |
| --- | --- |
| the key | `:16` `middots-src-backups` |
| the stash | `:17-29`, one arrow, no `return` |
| the read | `:19` `JSON.parse(localStorage.getItem(SRC_BACKUPS_KEY) || '[]')` inside the outer `try` |
| the depth cap | `:21` `while (all.length > 3) all.pop();` |
| the first write | `:23` |
| the degraded retry | `:25-26`, writes again after `all.splice(1)` |
| the outer catch | `:28` `} catch { }` |
| the callers | `admin-code.js:640`, `admin-code.js:686`, `admin.js:727` |
| no answer distinguishes the cases | `stashBackupState` appears zero times |

The scan scope, named: `admin-shared.js` whole, 127 lines at `a9bb2dfc` (its digest in the payload), searched for reads of the backups key (1), writes of it (2),
catch blocks in the stash (3) and any answer the stash gives (1, which is "none"); plus the two caller files searched for
`stashBackup` (3 calls). Nothing else was searched.

## What the change must do

1. `stashBackup` answers a plain object instead of nothing, with exactly these three outcomes:
   - storage healthy: `{ ok: true, kept: 'new' }`, and the new entry is in the stored list under the depth cap;
   - the write throws (quota, private mode): `{ ok: false, reason: 'quota' }`, and the stored list is left exactly as it was.
     This removes the degraded retry at `:25-26` that writes a truncated list: a shorter list is a loss the caller never sees,
     and this card replaces that loss with the answer;
   - the read throws or the stored value does not parse: `{ ok: false, reason: 'unreadable' }`, and nothing is written at all.
2. The object is the whole answer: no second export, no field added to `SRC_FILES`, no change to the export list at `:31`.
3. Every caller that ignores the return value keeps working unchanged, because the function still keeps the record when it can.

## What it must not break

The key name (`:16`); the depth cap of three (`:21`) for a healthy write; the single-key write; the export list (`:31`, `:127`);
and the three call sites' behaviour when they ignore the answer.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `a9bb2dfc`, the acceptance tests named above, and one LEDGER row.
