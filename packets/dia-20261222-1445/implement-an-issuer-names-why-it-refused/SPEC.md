# implement-an-issuer-names-why-it-refused

Kind: change. The tree this card is cut against is served privately and is not named in this packet.

Base: private unreproducible (the tree this card is cut against is not named here; its bytes travel in the private bundle, and the commit it was cut against is named in the private addendum)

**What is being changed.** A monotonic identity issuer answers one answer, nil, for two different causes: the atomic cell it
issues from was never allocated, and the epoch space it issues from is spent. A caller holding that nil cannot tell a run that
ran out of identities from a run whose allocation failed, and both are silent. The change keeps the shipped answer for callers
that only need success or failure, and adds an answer that names the cause: two distinct refusals, stable under a second ask,
with the last issueable identity still issued and no wrap and no recycled identity.

## The question this card answers

does the issuer name which of the two causes refused it, while the ordinary path still issues the same sequence it issued before?

## Acceptance

The lab builds the module with its own change and runs its own test target:

```
cd files && swift run run
```

The run prints one `CHECK name=<name> result=PASS` line per check and ends with `ALL_CHECKS_PASS n=17`. A run that prints
`n=0`, or a count that is not 17, is not a pass. The lab returns that output as the capture this card measures.

## What the capture carries

A capture is `EVIDENCE n=17`, one `CLAIM public-api=unchanged` line, and one `CHECK name=<name> result=PASS` line per check.
A line carries each field once; a field carried twice is a malformed line whatever its two values are. The check names are
the lab's own: this card does not name them, because naming them would name the tree's internals on a public path. The count
is the contract.

The CLAIM line is the card's second claim and the checker refuses a capture without it: the shipped public API did not move.
The seam the test drives is internal to the module and the test reaches it with `@testable import`; a patch that widens the
public surface to make its own test reach a symbol does not answer this card.

## What the test links against

The module under test declares one dependency of its own, an atomic-cell target the package declares as a target with a
public headers path. That target exists in the package at the base commit, the base file imports it, and the test's package
must link it exactly as the base file's import names it. The private addendum names the target, its path and the package
line that declares it.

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

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the private bundle carries, its own test target prints `ALL_CHECKS_PASS n=17`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
