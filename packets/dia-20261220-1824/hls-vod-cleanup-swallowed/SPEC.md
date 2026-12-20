# hls-vod-cleanup-swallowed

Project: gor. Kind: measure.

One claim: two preparation paths clean up their own temp files and neither can report a cleanup that failed.
`HLSVODSource.swift:75` is `defer { if !complete { for file in created { try? FileManager.default.removeItem(at: file) } } }`
and `:87` sets `complete = true` only on the success path, so every failure unwinds through a removal whose error is
discarded; `NodeSourcePreparation.swift:43` is the same shape for its directory
(`var success=false;defer{if !success {try? FileManager.default.removeItem(at:directory)}}`).

| what | value |
| --- | --- |
| the first site | `HLSVODSource.swift:75`, `defer` over `created` with `try?` |
| the success flag | `HLSVODSource.swift:74` (`complete = false`), set at `:87` |
| the second site | `NodeSourcePreparation.swift:43`, same shape for one directory |
| a count or flag for a removal that failed | 0 in either function |
| files the first site may leave | one per written segment (`:84` appends to `created`) |

The question: after a preparation fails, does anything know which temp files survived on disk, or does the caller see only
the error that stopped the preparation?

## What this card does not say

It does not say a removal fails in practice, and it does not ask for a retry or a scrubber. It does not measure what the
caller of either function does with its error, and it does not claim the temp directory grows without bound. It reports two
cleanup paths, both with the error discarded, and no record anywhere of what stayed.

The scope is desk-read: both files ship whole (161 and 149 lines) at `4b651d8d`, with their whole-file sha256 in
`files/pins.tsv`. Reverse arms in `files/arms.tsv`: `arm1` makes the first removal throw-visible, `arm2` records a failed
removal in a counter.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
