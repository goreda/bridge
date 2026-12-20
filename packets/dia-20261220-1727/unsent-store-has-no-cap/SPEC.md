# unsent-store-has-no-cap

Project: middots. Kind: measure.

One claim: the store that keeps unsent 401 edits aside has no cap and no eviction, so every distinct snapshot keeps its own key
for as long as the browser keeps the storage. `unsent-keep.js:3` names the one prefix; `:16` decides identity by exact bytes, so
a stored copy with the same text is the same snapshot and a different one is not; `:18-:20` takes the next free key and `:21`
writes it. The only `removeItem` in the file is at `:22`, undoing the write whose read-back failed - not an eviction. There is no
cap constant, no `slice(-n)` and no `shift()`.

| what | value |
| --- | --- |
| prefix | `middots-unsent-401-`, `:3` |
| identity | exact serialized bytes, `:16` |
| key for a new snapshot | next free index, `:18-:20` |
| `removeItem` calls | 1, at `:22`, undoing a failed read-back |
| cap constant | none |
| eviction call | none |

## What this card does not say

It does not say the store grows without bound in practice: browser storage has its own quota and the write returns
`{ ok: false, reason: 'storage' }` when it is full, which the caller sees. It says there is no policy in this module that ever
deletes an old snapshot, so the number of kept copies is decided by the quota and the user's cleanup, not by this code.

The file ships whole (33 lines). Reverse arms in `files/arms.tsv`: `arm1` adds a cap, `arm2` adds an eviction call.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
