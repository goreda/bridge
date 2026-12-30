# name-the-queue-admission-asymmetry - one empty population, two verdicts

Block dia-20261230-1228, cut by the croupier on 2026-12-30 at 12:28 +03; card `name-the-queue-admission-asymmetry`. Module: bridge desk. Size S2. integrator: desk
target tree: `goreda/bridge`
toolchain: python3, the bridge's own tools
result line: `QUEUE_ADMISSION_ONE_VERDICT_OK branches=2 value=<v> empty_ref=<v> full_run=<v> exit_codes=<n>`
runnable: yes - it runs the gate in both empty shapes and reads the two verdicts

**The one sentence this card exists for.** The same fact - no packet was judged - takes two different verdicts in one
file: `verdict=OK` with exit 0 when `--ref` finds nothing to read, and `verdict=GAP` with exit 2 when a full run finds no
packet directory. One of those two is wrong about the same fact.

This card replaces `make-the-queue-admission-gate-say-what-it-judged`, which is withdrawn: it asked for `judged=` beside
`verdict=`, which the file already prints at both branches, so it would have landed as a no-op.

## Measured, in this tree

- `--ref` with nothing after it reaches the branch that prints `QUEUE_ADMISSION packets=0 judged=0 ...` and then
  `verdict=OK ... exit 0`.
- A full run with no packet directory reaches the branch that prints `verdict=GAP ... exit 2`.
- Both branches are reached when no packet directory was found. The words differ, the exit codes differ, the fact does not.

## What this card asks for

One verdict for one fact. The card does not invent a third word: it picks the value the tree already uses for "nothing to
judge" and says which branch it applies to. The two branches stay distinct where they are genuinely distinct - a push that
adds no packet is not the same event as a tree that holds none - but neither may report a pass while judging nothing, and
neither may report a gap when the caller asked a question whose answer is "none".

## Acceptance

(a1) The two empty branches print the same verdict value and the same exit code, and each names which branch it reached.
(a2) A run that judged zero packets never exits 0 with a pass value. Whichever value is chosen for "nothing to judge", it is
     not the value that means "judged and passed".
(a3) `judged=<n>` keeps travelling beside `verdict=` at both branches; this card adds no arm for behaviour that already
     holds.
(b) The gate's self-test gains an arm for each empty shape, so a later change cannot restore the asymmetry.

## Instrument

`bash run.sh` from the packet root: it runs both empty shapes and prints the two verdicts with their exit codes, and fails
if the two disagree on the same fact.

## Landing condition

Additive: one verdict value aligned across two branches, a branch name on each, and two self-test arms. No gate is
disabled and no existing arm is removed.
