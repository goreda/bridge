# hls-state-stays-failed

Project: gor. Kind: measure.

One claim: `LabHLSPlaylist` has a state a refresh cannot leave. `fetchFailed` sets `state = "failed"` at `:327` when
`failures > maxFailures`, and `update` clears the counter at `:308` but revives only two states at `:309`
(`state == "init" || state == "reconnecting"`), so a playlist that failed permanently and then refreshes successfully returns
its segments at `:311` while `state` still reads `"failed"`. The five assignment sites are `:252`, `:309`, `:310`, `:327`,
`:328`; nothing reads `state == "failed"`, so no path resets it.

| what | value |
| --- | --- |
| the failure site | `:327` `if failures > maxFailures { state = "failed"; return nil }` |
| the counter reset | `:308` `failures = 0` |
| the revival condition | `:309` `if state == "init" \|\| state == "reconnecting" { state = "playing" }` |
| every assignment to `state` | `:252`, `:309`, `:310`, `:327`, `:328` |
| assignments to `"playing"` | 1, at `:309` |

The question: after a permanent failure, what tells a reader that the playlist is playing again, given that `update` returns
segments and leaves `state` at `"failed"`?

## What this card does not say

It does not say the retry ladder is wrong (`:325-330` is not this card), and it does not say `"failed"` should be reachable
again by every refresh. It does not measure whether a caller exists in the shipped tree that reads `state` and acts on
`"failed"`: it reports that `update`'s revival set is two states, that the failure state is not one of them, and that no
other site writes `"playing"`.

The scan is desk-run over the file shipped whole at `4b651d8d` and ships as `files/slices/scan.tsv`. Reverse arms in
`files/arms.tsv`: `arm1` adds `"failed"` to the revival condition, `arm2` writes `"playing"` from the failure path.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
