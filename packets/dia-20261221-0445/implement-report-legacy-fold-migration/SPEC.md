# implement-report-legacy-fold-migration

Project: middots. Kind: change.
Base: middots a9bb2dfc

**Which landed card this completes, and which surface it changes.** It completes none of the read/safety cards already on the
tree: 0334 changed `share-ops.js`'s share-URL memory, 0402 changed `release-watch.js`'s reload guard, and 0417 changed
`admin-mailing.js`'s save and read paths. This card changes `ui-presets.js` and the one line of `app.js` that calls it.

**Scope: this patch touches `ui-presets.js` only.** The caller lines below are evidence that the caller was measured, not patch
targets: no patch to `app.js`, and the caller adaptation is the desk's work after this card. A patch that edits `app.js` is out of
scope.

**The caller, measured.** `migrateAdminFolds` is imported at `app.js:7` and called at `app.js:2436`, inside a
`setUiPresets(previous => ...)` updater that keeps the old state when `JSON.stringify(next) === JSON.stringify(previous)`
(`app.js:2437`). That comparison is why the status cannot ride on the return value: a status that does not change the presets is
invisible there. No other file in the tree imports it - the desk searched the repository for `migrateAdminFolds` and for
`ui-presets.js`, and the root importers are `app.js` and `admin.js`, of which `admin.js:1` imports the context and the two doc
helpers only.

The ask, from the desk's own read of middots main `a9bb2dfc` (04:45 +0300): `migrateAdminFolds` reads the old
`middots-admin-folds` key and answers `next` - the presets unchanged - for three different situations: the key is absent (`:13`),
the read throws (`:12`), and the stored value does not parse (`:15`). An admin whose legacy record is corrupt is never migrated
and is never told; the same unreadable record is retried on every call because `legacyFoldsMigrated` is only set on success
(`:25`), and the old key is never altered (`:22`).

| what | value |
| --- | --- |
| the legacy key | `:12` `middots-admin-folds` |
| a read that throws | `:12` `catch { return next; }` |
| an absent key | `:13` `if (raw == null) return next;` |
| a value that does not parse | `:15` `catch { return next; }` |
| the flag set on success only | `:25` `next.admin.legacyFoldsMigrated = true;` |
| the old key is never written | no `setItem` in the file |
| the folds that may migrate | `:17` shelf, logo, code, mailing, changes, history |
| the one caller | `app.js:2436`, import at `app.js:7` |

The scan scope, named: `ui-presets.js` whole, 28 lines at `a9bb2dfc`, and the two root files that import it (`app.js`,
`admin.js`) searched for `migrateAdminFolds`: one import, one call. Nothing else was searched; the panels that would show a status
are NOT_RUN on this side.

## What the change must do

1. `migrateAdminFolds` keeps its public return exactly: the cleaned presets object, unchanged in shape and content, so every
   caller that ignores the status behaves as today.
2. The outcome travels on a second, source-local export - `lastFoldMigration()` - answering the last **real** attempt's status as
   one of `migrated`, `absent`, `unreadable`, `unparsable`. It is a plain module export, not a field added to the presets and not a
   second enum type. A profile that is already migrated returns early at `:10` and that early return is not a new migration: it
   does not overwrite the status the previous real attempt left.
3. The old key is still never written, and a value that could not be read stays exactly where it is: this change reports, it does
   not repair and does not discard. `legacyFoldsMigrated` is still set only when a migration actually happened, so a record that
   becomes readable later is still migrated.

## What it must not break

The migration's result for a valid legacy record: every allowed fold reaches all three device lanes with the durable choices
winning (`:23-24`), `legacyFoldsMigrated` becomes true, and the presets are otherwise untouched; the allowed fold list (`:17`);
the cleaner call at `:9`; the early return for an already-migrated profile (`:10`); the JSON comparison at `app.js:2437` keeps
working because the returned object is the same shape; and this function still writes no storage.

Acceptance is measurable in five parts: a corrupt stored value answers `unparsable`, and the presets it returns equal
`cleanUiPresets(value)` - the post-cleaner baseline, not the raw input - with the old key byte-identical; a storage whose
`getItem` throws answers `unreadable` with the same baseline and the same guarantee; an absent key answers `absent`, returns the
baseline and writes nothing; a valid legacy record answers `migrated`, moves every allowed fold into all three lanes, sets the
flag and leaves the old key in place; the return value is the presets object in every case, so `app.js:2437`'s comparison still decides whether to update state; an
already-migrated profile returns early and `lastFoldMigration()` still answers the previous real attempt's status, not a new one;
and the patch touches `ui-presets.js` only - an edit to `app.js` is out of scope and is not an acceptance.

## Payload (private)

The source this card reads is not on this public surface. It travels in the private
assignment with the card, with a line naming the file, the pin and the authority to use it; that payload is
the only source for this card. The public half carries the card's text, the acceptance shape and the desk's
own tools, and `bash run.sh` without a payload prints `PRIVATE_PAYLOAD_REQUIRED` and exits 3 rather than
passing on files it cannot read.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `a9bb2dfc`, the acceptance tests named above, and one LEDGER row.
