# prop-playback-state-unread

Project: gor. Kind: measure.

One claim: in the shipped 146-file module snapshot at `4b651d8d`, the surface carries `time-pos` and `eof-reached` and no code
asks it for either. `ObservationSurface.swift:25` is `case timePos = "time-pos"` and `:28` is `case eofReached = "eof-reached"`,
inside the twenty-case enum at `:25-:44`; the desk scan of that snapshot records zero member references for both names outside
their declarations.

| what | value |
| --- | --- |
| the two cases | `:25` and `:28` |
| member references to `timePos` / `eofReached` outside the declarations | 0 / 0 |
| Swift files scanned | 146 |

## What this card does not say

It does not say playback position or end-of-file is unavailable in the product: the pump and the pace anchor carry both, and a
reader could exist outside this snapshot. It says the observation surface is not that reader, in this tree, today.

The scan is desk-run over the snapshot named above and ships as `files/slices/scan.tsv`; the surface ships whole. Reverse arms
named in `files/arms.tsv`: `arm1` records one reference to `timePos`, `arm2` renames the `eofReached` case.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
