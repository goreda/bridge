# measure-which-gate-in-the-push-stack-asks-a-question-twice - the stack is 39 gates and every one of them is right

Block dia-20261230-1210, cut by the croupier on 2026-12-30 at 12:10 +03; card `measure-which-gate-in-the-push-stack-asks-a-question-twice`. Module: bridge desk. Size S3. integrator: desk
target tree: `goreda/bridge`
toolchain: python3, the bridge's own tools, no product tree needed
result line: `GATE_STACK_FILES_OK gates=<n> paths_read=<n> shared_paths=<n> push_seconds=<n>`
runnable: yes - it reads `tools/bridge-prepush.sh` and runs the gates it names

**The one sentence this card exists for.** A card cut at 11:55 landed at 12:08, and not one of the gates that held it was
wrong: each refused something real, in sequence, one push at a time.

This card does not ask for a gate to be removed. It asks which gate asks a question another gate has already answered in
the same push, and what the second answer adds.

## What was measured, and where

- `tools/bridge-prepush.sh` names 39 gates; the file is 393 lines.
- One push on 2026-12-30 cost about 85 seconds of gate time, four times over, because each refusal surfaced only after the
  previous gate had run to completion.
- Four refusals in that hour, each correct: a packet manifest that disagreed with the files it holds, a locator carried on
  a surface that resolves nothing, a card whose landing had no input, and before them a cut that had not reached the queue.

## The question, in the form that can be measured

Which files does each gate open, and which files are opened by more than two gates in one push?

The reads are taken with `strace -f -e trace=%file`, one gate at a time, restricted to paths inside this repository and
excluding the object store. A gate's own output is not evidence of what it read: this measures the opens, not the claims.

A path opened by three or more gates is named with the gates that opened it. Two gates reading the same file is not by
itself a defect - a gate that reads `docs/DISPATCH.tsv` to count rows and a gate that reads it to check a column are
different questions. What this card reports is the list, and for each shared path the question each gate asks of it.

## Acceptance

(a1) Run the gates the push runs, and record for each the set of repository files it opened. The gate list is read from
     `tools/bridge-prepush.sh`, never hand-typed; the reads come from `strace`, not from the gate's own report.
(a2) A script invoked more than once in one push is listed with its count - `check-ledger-pins.py` is invoked twice, once
     against the remote and once offline, and this card says what the second run adds rather than assuming it adds nothing.
(a3) Every path opened by three or more gates is named, with the gates that opened it and the question each of them asks
     of that path. Where two gates ask the same question of the same file, the card says which of the two could be
     dropped without losing a fact; where they ask different questions, the card says what the second one asks.
(b) The gates that opened no file in this repository are named - a gate that read nothing here measured nothing here,
    and that is a finding on its own, separate from any duplicate.
(c) The push's wall time is measured on this tree, once, and reported with its scope.

## Instrument

`bash run.sh` from the packet root: it parses the gate list, runs each gate under `strace -f -e trace=%file` with a
30-second bound, and prints one `GATE_SHARED_FILE` line per shared path plus the result line. A gate that times out is
counted as `timed_out`, never as a pass. Without `strace` the run says it measured nothing and exits 3.

## Landing condition

Additive only: the measurement, and the list it produces. No gate is deleted, disabled, reordered or weakened by this card.
