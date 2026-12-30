# make-the-queue-admission-gate-say-what-it-judged - `--ref HEAD` judges nothing and prints OK

Block dia-20261230-1210, cut by the croupier on 2026-12-30 at 12:10 +03; card `make-the-queue-admission-gate-say-what-it-judged`. Module: bridge desk. Size S2. integrator: desk
target tree: `goreda/bridge`
toolchain: python3, the bridge's own tools
result line: `QUEUE_ADMISSION_REF_OK bare=<n> head=<judged|refused> dir=<n> silent_green=<n>`
runnable: yes - it runs the gate three ways and reads the verdict each time

**The one sentence this card exists for.** Called as `--ref HEAD`, the queue-admission gate judged zero packets, printed
`verdict=OK`, and exited 0 - so its green meant "I looked at nothing", which is indistinguishable from a pass.

## The measurement, and where it came from

Run on 2026-12-30 at 12:07 +03, in this tree:

- `python3 tools/check-queue-admission.py --ref HEAD` printed `QUEUE_UNKNOWN HEAD no readable cut date, so this run did
  not judge it`, then `judged=0 ok=0 red=0 ... verdict=OK ... exit=0`.
- `python3 tools/check-queue-admission.py --ref` with no path printed `judged=1 red=1` and the real refusal.

So the flag means two different things depending on what follows it: with no path it means "the packets this push adds",
and with a path it means "judge this". A caller that writes `--ref HEAD` intending the first meaning gets the second, and
the second is a silent green.

## What this card does not ask for

It does not ask for the gate to judge a commit it cannot read. A commit whose packets cannot be resolved is a legitimate
"nothing to judge", and the gate must still say so in a form a caller cannot mistake for a pass.

## Acceptance

(a1) A run that judged zero packets does not print a pass verdict and does not exit 0. It names the population it judged
     (`judged=0`) and the reason in one line, the way the gate already does for `QUEUE_UNKNOWN`.
(a2) `--ref` with no path keeps its current meaning: the packets this push adds. That behaviour is pinned by an arm, so a
     later change to the flag cannot quietly turn the push's own call into a no-op.
(a3) `--ref <commit>` either resolves the packets that commit adds and judges them, or refuses with a non-zero exit and a
     line naming the commit and what it could not resolve. Both arms are in the gate's own self-test.
(b) The gate's self-test gains the three arms: bare, a commit that adds a packet, and a commit that adds none. The
    existing arms stay; this card adds, and removes nothing.
(c) `verdict=` is printed once per run and carries the population it read - `judged=<n>` next to it - so a green can never
    be read without the count that produced it.

## Instrument

`bash run.sh` from the packet root: it runs the gate three ways, prints each verdict with its `judged=` count, and fails
if any form reports a pass while judging zero packets.

## Landing condition

Additive only to the gate's vocabulary: one refusal form, three self-test arms, and the population printed beside the
verdict. No existing arm is removed, and no gate is disabled.
