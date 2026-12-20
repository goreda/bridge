# cap-the-unsent-store

Project: middots. Kind: change.

The ask: give the unsent 401 store a bound. `unsent-keep.js` keeps one localStorage key per distinct snapshot
(`:18-23`), decides identity by exact serialized bytes (`:7`, `:16`), removes a failed write only when its own readback
fails (`:22`), and has no cap, no age and no eviction anywhere in the file. Every distinct snapshot a page fails to push
adds a key that nothing ever removes, and `resetRemoves` at `:29-32` deliberately keeps them across a reset.

| what | value |
| --- | --- |
| identity | `:7` `body = (snap) => JSON.stringify({ ...snap, at: 0 })`, compared at `:16` |
| one key per distinct snapshot | `:18-23` |
| a cap constant | 0 in the file |
| eviction | 0 (`removeItem` appears once, at `:22`, for the failed write) |
| keys the reset keeps | `:32` every `middots-unsent-401-` key |

## What the change must do

1. Bound the store by count and by age, with both numbers named as constants in this module, and evict oldest-first when a
   new snapshot would cross either bound.
2. Evict only keys this module owns (`UNSENT_PREFIX`), and never the key being written.
3. Return what was evicted, so the caller can say a kept copy was dropped rather than losing it silently - `keepUnsent`'s
   result shape gains one field and keeps `ok`/`kept`/`key` as they are.

## What it must not break

Exact-bytes identity (`:7`, `:16`) and the `'same'` answer for a duplicate; the rollback at `:22`; `resetRemoves`'s
guarantee at `:29-32` that a reset keeps unsent keys and the whole-device wipe removes everything. Nothing here may delete a
key it did not create.

The scope is desk-read: the file ships whole (33 lines) at `e64098d5` with its whole-file sha256 in `files/pins.tsv`. The
desk check proves the gap exists at the pin; the tests are the lab's. Reverse arms in `files/arms.tsv`: `arm1` adds a cap
constant, `arm2` adds an eviction loop.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
