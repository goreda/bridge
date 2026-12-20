# report-what-cleanup-left

Project: gor. Kind: change.

The ask, from the `hls-vod-cleanup-swallowed` return (18:34): make both preparation paths say what their cleanup left behind.
`HLSVODSource.swift:75` removes each tracked segment with `try?` inside a `defer` whose `complete` flag is set only at `:87`,
and `NodeSourcePreparation.swift:43` removes its directory the same way; `:57-58` discards the same error on the second path.
The lab narrowed the claim to the first `defer` of each and to the tracked files, which is exactly the scope of the change.

| what | value |
| --- | --- |
| the first site | `HLSVODSource.swift:75`, `defer` over `created`, `try?` |
| its success flag | `:74` `complete = false`, set at `:87` |
| the second site | `NodeSourcePreparation.swift:43`, one directory, `try?` |
| a cleanup record either path returns | 0 |
| the preparation error today | still propagates (`throw HLSVODSourceError...`) |

## What the change must do

1. Each cleanup keeps the files it could not remove and hands that list back with the failure, so the caller can name what
   stayed on disk instead of only the error that stopped the preparation.
2. The list is built from the files the path created - `created` in `HLSVODSource`, the one directory in
   `NodeSourcePreparation` - and nothing else is touched.
3. The preparation's own error still propagates unchanged; the cleanup record rides beside it and never replaces it.

## What it must not break

The error types both files already throw, the `defer`'s guarantee that cleanup runs on every failure path, and the success
path (`complete = true` at `:87`) which must clean nothing up.

The scope is desk-read: both files ship whole (161 and 149 lines) at `4b651d8d` with their whole-file sha256 in
`files/pins.tsv`. The desk check proves the gap at the pin; the build and the tests are the lab's. Reverse arms in
`files/arms.tsv`: `arm1` adds a cleanup record to the first path, `arm2` stops the preparation error propagating.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
