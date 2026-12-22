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

The run prints one `CHECK name=<name> result=PASS` line per check and ends with `ALL_CHECKS_PASS n=7`. A run that prints
`n=0`, or a count that is not 7, is not a pass. The lab returns that output as the capture this card measures.

## What the capture carries

A capture is `EVIDENCE n=7`, one `CLAIM existing-api=unchanged additions=issueOutcome,IssueRefusal` line, and one `CHECK name=<name> result=PASS` line per check.
A line carries each field once; a field carried twice is a malformed line whatever its two values are. The check names are
the lab's own: this card does not name them, because naming them would name the tree's internals on a public path. The count
is the contract.

The CLAIM line is the card's second claim and the checker refuses a capture without it, and it is written to be literally
true and falsifiable: the existing public API is unchanged - same signatures, nothing removed, nothing altered - and the
additions are `issueOutcome()` and `IssueRefusal`, which are this card's subject.

## What this card does not test, and says so

Two states are not reachable through the public surface, so this card does not test them and does not claim them: the
unallocated-cell refusal, because the cell is created by a private initializer, and exhaustion of the epoch space, because
reaching it would take 2^64 issues. The capture's count is 7 rather than the 17 an earlier revision asked for, and it fell
because the seeded cases that reached those two states needed a construction seam, and this card does not move the
construction boundary at all. A smaller honest count beats a larger one that cannot be proved.

## What the test links against

The module under test, the dependency the test target links, the test target's name and kind, the build and run commands and
the shipping configuration are listed in `files/dependencies.txt`. The package declaration lines that prove each target exists
are in the private annex, because this packet is neutral on its public path; the file is part of the packet, and a card whose
dependencies are not pointable at is not startable.

## Out of scope

Whether the change is the right one for the product, what a caller does with the new answer, and behaviour beyond the question
above. A change that also rewrites the surrounding code is not this card.

## What the packet carries

`files/check.py` measures a returned capture, `files/fixtures/capture-shape.txt` is the record the witness prints on a green
path - shape only, not a run, and without the closing `ALL_CHECKS_PASS` line the checker does not read - `files/arms.tsv` says
which rule each arm breaks, and `files/mutate.py` applies an arm.
`bash run.sh` measures the shape capture green and each arm red on its own check alone. Run `bash run.sh <capture>` to
measure a capture of your own.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the private bundle carries, its own test target prints `ALL_CHECKS_PASS n=7`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
