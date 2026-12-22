# implement-the-proof-type-is-mintable-in-place

Kind: change. The tree this card is cut against is served privately and is not named in this packet.

Base: private unreproducible (the tree this card is cut against is not named here; its bytes travel in the private bundle, and the commit it was cut against is named in the private addendum)

**What is being changed.** A proof type exists once, in the module that already declares it, with an internal initialiser and no way to produce
a value, so the path that would use it is unreachable. The change makes it mintable in place, only by presenting the full
evidence set, gives each partial set its own name, and keeps the type where it is.

## The question this card answers

can a value be obtained only with the full evidence set, does every partial set have its own name, and does the module keep its file count?

## Acceptance

The lab builds the module with its own change and runs its own test target:

```
cd files && swift run run
```

The run prints one `CHECK name=<name> result=PASS` line per check and ends with `ALL_CHECKS_PASS n=4`. A run that prints
`n=0`, or a count that is not 4, is not a pass. The lab returns that output as the capture this card measures.

## What the capture carries

A capture is `EVIDENCE n=4` followed by one `CHECK name=<name> result=PASS` line per check. A line carries each field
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

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the private bundle carries, its own test target prints `ALL_CHECKS_PASS n=4`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
