# in2-228-r4 - a refused feed leaves its own reason behind

Re-cut 2026-12-25 11:30 +03 from `packets/dia-20261219-0430/in2-228-r4`, which was cut in the 19 December self-building
batch and carried no manifest. The requirement is unchanged; the coordinates and the source now travel in the private
assignment, because a public packet may not carry product source.

## The defect

The feed machine answers **false** for five different refusals and leaves a state that names only two of them. A caller
that reads the answer and then asks the state can tell "full" from "everything else", and cannot tell "closed" from "past
EOF" from "negative size" from a contract violation. The type already declares the vocabulary it needs - three refusal
values are declared in the same file and thrown nowhere in the closure - and the machine never uses it.

## The change

The patched machine keeps its shipped signature and every one of its true and false answers, and records **which** refusal
it made in a public, lock-guarded field that an admitted packet and a reset both clear. The state still moves exactly
where it moved before: the two capacity refusals still saturate, close still closes and the EOF path still finishes. The
two capacity refusals are split so the packet budget and the byte budget are no longer one answer. The throwing vocabulary
is left untouched: this card does not make the feed throw.

## Acceptance

- Seven refusals are seven distinguishable answers: closed, past EOF, finished, a negative size, a byte-count overflow, a
  packet budget and a byte budget.
- A caller that reads only the boolean sees no change: every path that answered false still answers false, and every path
  that answered true still answers true.
- The record is live, not a log: an admitted packet clears it, and a reset clears it.
- The runner drives the public surface only, asserts the reason each refusal leaves and never the text of a message, and
  prints `ALL_CHECKS_PASS n=<count>` on success with a non-zero count. A run that prints `n=0` is not a pass.

## Payload (private)

The patched source, the runner and the package declaration travel in the private assignment with this card, with a line
naming the pin they were taken from and the authority to use them; that payload is the only source for this card. The
public half carries the card's text and the shape of a return. Nothing here is runnable from the public side, and a run
that has no payload must say so rather than pass on files it cannot read.

## Return

A patch applicable to the bytes the private payload names, the runner's own output with its count, and exactly one LEDGER
row. Report the environment you ran in; a platform that cannot express one of the cases reports that fact and marks the
case NOT_RUN rather than editing the check.
