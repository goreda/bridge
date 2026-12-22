# ARMS-PRESENT.tsv: does a packet carry its own proof?

One row per packet that carries card text (`SPEC.md` or `TASK.md`), measured 2026-12-22T18:21Z by
`tools/check-arm-colours.py` over the whole tree: 965 rows.

**How to join it.** Join to `docs/DISPATCH.tsv` on `card`. A card that is in DISPATCH and absent from this table is a
packet with no card text - 153 packet directories carry neither `SPEC.md` nor `TASK.md` - and it is **not** a packet that
failed. Only a row with `verdict=red` is a failure, and its `reason` names which of the three conditions it broke.

**What the columns promise.** `arms_present` is `files/arms.tsv` on disk. `wrapper_present` is `run.sh` on disk.
`wrapper_green` and `arm_red` are the packet's own wrapper reporting each colour; `-` means the wrapper never got that
far, and the `reason` says why. `verdict=green` needs both colours and a zero exit.

**The number on 2026-12-22T18:21Z:** 1,118 packet directories, 965 with card text, 116 with `files/arms.tsv`. All 116 pass
once `implement-swift-typecheck-gate-says-clean-only-when-the-compiler-is` had its missing capture restored. The 849 red
rows are history: 596 packets have no `run.sh` at all and 253 have a wrapper but no `arms.tsv`, and both predate the rule.
No packet that carries arms and a wrapper fails.
