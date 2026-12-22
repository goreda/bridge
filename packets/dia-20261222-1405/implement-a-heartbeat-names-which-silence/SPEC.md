# implement-a-heartbeat-names-which-silence

Kind: change. The tree this card is cut against is served privately and is not named in this packet.

Base: private unreproducible (the tree this card is cut against is not named here; its bytes travel in the private bundle, and the commit it was cut against is named in the private addendum)

**What is being changed.** A heartbeat line names which silence it is. The present line answers nothing for four different silences - nothing
noted yet, every sample aged out, every note dropped as invalid, and a time that is not a time - so a caller that stayed
silent cannot say which one it met. The change gives each silence its own answer and keeps the printed line unchanged when
there is one.

## The question this card answers

does each of the four silences answer with its own name, while the line a caller prints stays identical?

## Acceptance

The lab builds the module with its own change and runs its own test target:

```
cd files && swift run run
```

The run prints one `CHECK name=<name> result=PASS` line per check and ends with `ALL_CHECKS_PASS n=31`. A run that prints
`n=0`, or a count that is not 31, is not a pass. The lab returns that output as the capture this card measures.

## What the capture carries

A capture is `EVIDENCE n=31` followed by one `CHECK name=<name> result=PASS` line per check. A line carries each field
once; a field carried twice is a malformed line whatever its two values are. The check names are the lab's own: this card
does not name them, because naming them would name the tree's internals on a public path. The count is the contract.

The payload travels on the private channel: the base bytes at the commit the addendum names, and nothing else. This packet
carries no product source, no patch bytes and no patched-input file.

## Out of scope

Whether the change is the right one for the product, what a caller does with the new answer, and behaviour beyond the question
above. A change that also rewrites the surrounding code is not this card.

## What the packet carries

`files/check.py` measures a returned capture, `files/fixtures/capture-shape.txt` is a well-formed capture with placeholder
names (the shape, not a run), `files/arms.tsv` says which rule each arm breaks, and `files/mutate.py` applies an arm.
`bash run.sh` measures the shape capture green and each arm red on its own check alone. Run `bash run.sh <capture>` to
measure a capture of your own.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the private bundle carries, its own test target prints `ALL_CHECKS_PASS n=31`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
