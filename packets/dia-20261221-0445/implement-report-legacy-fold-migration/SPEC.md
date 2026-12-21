# implement-report-legacy-fold-migration

Project: middots. Kind: change.
Base: middots a9bb2dfc

**Which landed card this completes, and which surface it changes.** It completes none of the read/safety cards already on the
tree: 0334 changed `share-ops.js`'s share-URL memory, 0402 changed `release-watch.js`'s reload guard, and 0417 changed
`admin-mailing.js`'s save and read paths. This card changes `ui-presets.js`'s legacy fold migration, and nothing else.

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

The scan scope, named: this one file, `ui-presets.js`, 28 lines at `a9bb2dfc`. The desk searched it for reads of the legacy key
(1: `:12`), writes of it (0) and for the answers the migration can give (one shape, `next`). Nothing outside this file was
searched; the component that calls `migrateAdminFolds` is NOT_RUN on this side.

## What the change must do

1. The migration says which case it met: migrated, absent, unreadable, or unparsable. A caller can tell "there was nothing to
   migrate" from "there was something and it could not be read".
2. The old key is still never written, and a value that could not be read is left exactly where it is - this change reports, it
   does not repair and does not discard.
3. `legacyFoldsMigrated` is still set only when a migration actually happened, so a record that becomes readable later is still
   migrated.

## What it must not break

The migration's result for a valid legacy record: every allowed fold reaches all three device lanes with the durable choices
winning (`:23-24`), `legacyFoldsMigrated` becomes true, and the presets are otherwise untouched; the allowed fold list (`:17`);
the cleaner call at `:9`; the early return for an already-migrated profile (`:10`); and the fact that this function never writes
storage.

Acceptance is measurable in four parts: a corrupt stored value answers "unparsable" and leaves the presets and the old key
byte-identical; a storage whose `getItem` throws answers "unreadable" with the same guarantee; an absent key answers "absent" and
changes nothing; and a valid legacy record still migrates every allowed fold into all three lanes, sets the flag, and leaves the
old key in place.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `a9bb2dfc`, the acceptance tests named above, and one LEDGER row.
