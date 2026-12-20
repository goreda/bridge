# recovery-store-bounded

Project: middots. Kind: measure.

One claim: the recovery store is bounded twice and drops the oldest rather than the newest. `sync-recovery.js:7` sets
`CAP = 6` for the on-disk list; `:19` sets `FALLBACK_CAP = 3` for the in-memory list used when storage refuses; the write at
`:10` walks from `Math.min(list.length, CAP)` downwards and stores the longest prefix it can, so a full quota costs the oldest
entry and never the one just written; `:30` unshifts the new entry so it is the first to be kept. Dropping an entry is
explicit at `:41`.

| what | value |
| --- | --- |
| on-disk cap | 6, `:7` |
| in-memory fallback cap | 3, `:19` |
| quota behaviour | store the longest prefix that fits, `:10` |
| newest entry position | first, `:30` |
| explicit drop | `dropRecovery(index)` at `:41` |

## What this card does not say

It does not say the store keeps everything worth keeping: the module's own header says it does not preserve root-scalar
differences, and six entries is a bound, not a guarantee. It says what the bound is and which end it sacrifices, which is the
fact a reader needs before treating a missing recovery entry as a lost one.

The file ships whole (132 lines). Reverse arms in `files/arms.tsv`: `arm1` removes the cap from the write loop, `arm2` raises
the in-memory cap.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
