# implement-bound-the-unsent-store

Project: middots. Kind: change.
Base: middots 53bb8f1d

The ask, from the `unsent-store-has-no-cap` return (20 Dec, 8/8 placement): on the shown write and rollback paths there is no
age or size bound - `unsent-keep.js` keeps one key per distinct snapshot, forever, and the comment at `:5-6` states it as the
design ("No hash, no cap, no eviction"). The rollback at `:22` removes only the key it just wrote, so a store that is full
stays full and every later keep fails with `{ ok: false, reason: 'readback' }` or `'storage'`. The store beside it, in the same
client, is bounded: `sync-recovery.js:7` `const CAP = 6;` and its write at `:9-14` drops the OLDEST entries and never the new
one, with `FALLBACK_CAP = 3` at `:19`.

| what | value |
| --- | --- |
| the store's own statement | `:5-6` "No hash, no cap, no eviction" |
| one key per snapshot | `:18-21` `const key = UNSENT_PREFIX + n` |
| the rollback | `:22` `storage.removeItem(key)` - the new key only |
| the sibling's cap | `sync-recovery.js:7` `const CAP = 6;` |
| the sibling's write | `sync-recovery.js:9-14` "quota full: drop the OLDEST entries, never the new one" |
| the sibling's fallback cap | `sync-recovery.js:19` `const FALLBACK_CAP = 3;` |
| what the reset preserves | `:32` `k.startsWith(UNSENT_PREFIX)` |

The scan scope, named: `unsent-keep.js` whole (33 lines) and `sync-recovery.js` lines 1-20, both at middots main `53bb8f1d`
(repository read 03:31 +0300). The desk searched the unsent store for a cap, an age bound or an eviction: none. The recovery
store's bound is read from the file beside it, not assumed. Nothing else was searched; callers of `keepUnsent` outside these
files are NOT_RUN on this side.

## What the change must do

1. The unsent store keeps at most six snapshots, newest first - the same bound and the same order as the recovery store beside
   it, because that is the client's own convention and not a new number.
2. A keep that would exceed the bound drops the OLDEST snapshot and writes the new one; a keep whose write fails for space
   drops the oldest until it fits, and never drops the snapshot it is keeping.
3. A snapshot identical to a stored one keeps returning `{ ok: true, kept: 'same', key }` and stores nothing, and a store that
   cannot take even one snapshot still returns `{ ok: false, reason }` with every existing key untouched.

## What it must not break

`UNSENT_PREFIX` (`:3`) and the key shape stay; `resetRemoves` keeps unsent keys on an automatic reset and removes everything
under an explicit whole-device wipe (`:29-33`); the returned shape stays `{ ok, kept, key }` or `{ ok: false, reason }`; the
store stays pure over an injected storage, so nothing reads `localStorage` directly; and a keep that succeeds still returns
the key it wrote.

Acceptance is measurable in three parts: seven distinct snapshots into a storage that holds everything leave six keys, the
oldest gone and the newest present, with the keep returning `ok` and its own key; a storage that refuses a full write accepts
the keep once the oldest are dropped, and refuses with `{ ok: false, reason }` leaving existing keys untouched when nothing
fits; and an identical snapshot still returns `kept: 'same'` with its existing key, while `resetRemoves` keeps unsent keys on
an automatic reset.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone. The lab delivers a patch applicable to `53bb8f1d`, the acceptance tests named above, and one LEDGER row.
