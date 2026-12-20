# video-source-refusal-reasons

Project: gor. Kind: measure.

One claim: `PlaybackCore.replaceVideoSource` answers a bare `Bool`, and every refusal is the same `false`. The entry point
is at `PlaybackCore.swift:823`; inside its body there are five `guard` statements and two `catch` blocks, and all seven
refusal sites answer `return false` at `:826`, `:832`, `:836`, `:840`, `:844`, `:847` and `:849`. The success path answers
`return true` at `:857`. No error type and no `Result` appears in the body, so a caller that gets `false` cannot tell a
replacement already in flight from a seek barrier, an unusable target time, a paused pump, no film time yet, a cancelled
task, a moved revision, a refusing admission closure or an exhausted revision ceiling.

## The numbers, each recomputed in this run from the shipped file

| what | value |
| --- | --- |
| entry point | `:823` |
| refusal sites inside it | 7, at `:826`, `:832`, `:836`, `:840`, `:844`, `:847`, `:849` |
| of those, `guard` statements | 5 |
| of those, `catch` blocks | 2 |
| named refusal types in the body | 0 |
| success return | `return true` at `:857` |

## What this card does not say

It does not say the caller needs the distinction, and it does not say a named refusal is the only fix: a log line per guard
would answer the same question without changing the signature. It says the information is not there to carry, so the host
that swaps a video source and gets `false` has nothing to log but "the swap failed".

The file ships whole (1,690 lines at `4b651d8d`) so every count above is checked against the packet's own bytes. Reverse
arms, each named with the CHECK it exists to break in `files/arms.tsv`: `arm1` gives one refusal a named answer, `arm2`
changes the entry point to return a `Result`.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
