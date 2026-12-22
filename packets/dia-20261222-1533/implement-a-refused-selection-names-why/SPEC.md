# implement-a-refused-selection-names-why

Kind: change. The tree this card is cut against is served privately and is not named in this packet.

Base: private unreproducible (the tree this card is cut against is not named here; its bytes travel in the private bundle, and the commit it was cut against is named in the private addendum)

**What is being changed.** Two calls on a session object answer a bare `false` for every refusal: selecting a stream that was
never registered, and registering a stream whose codec this build cannot decode. A caller holding that `false` cannot tell the
two apart, and cannot tell either from a refusal it has not been taught about yet. The change keeps both shipped answers and
adds an answer that names the cause: a selection refusal carries the index it refused, a registration refusal carries the
codec name it refused, a refused selection moves nothing (the previous selection and slot stay as they were), and the
existing counters are unchanged.

## The question this card answers

does a refused selection name the stream it refused and leave routing where it was, while the shipped answers and counters stay as they were?

## Acceptance

The lab builds the module with its own change and runs its own test target:

```
cd files && swift run run
```

The run prints one `CHECK name=<name> result=PASS` line per check and ends with `ALL_CHECKS_PASS n=8`. A run that prints
`n=0`, or a count that is not 8, is not a pass. The lab returns that output as the capture this card measures.

## What the capture carries

A capture is `EVIDENCE n=8`, one `CLAIM existing-api=unchanged additions=selectStreamOutcome,registerStreamOutcome,SelectionRefusal,RegistrationRefusal`
line, and one `CHECK name=<name> result=PASS` line per check. A line carries each field once; a field carried twice is a
malformed line whatever its two values are. Check names are single tokens, because the checker reads the first
whitespace-delimited token as the name. The count is the contract.

The CLAIM line is the card's second claim and the checker refuses a capture without it, written to be literally true: the
existing public API is unchanged - same signatures, nothing removed, nothing altered - and the additions are the two outcome
calls and their two refusal types, which are this card's subject.

## What this card does not test, and says so

The packet-fed cue path is not exercised here: this card is about the refusal of a selection and of a registration, and a
capture that also asserts cue delivery would be measuring a different card.

## What the test links against

The module under test, the test target's name and kind, the build and run commands and the shipping configuration are listed
in `files/dependencies.txt`. The package declaration lines that prove the target exists are in the private annex, because this
packet is neutral on its public path.

## Out of scope

Whether the change is the right one for the product, what a caller does with the new answer, and behaviour beyond the question
above. A change that also rewrites the surrounding code is not this card.

## What the packet carries

`files/check.py` measures a returned capture, `files/fixtures/capture-shape.txt` is the record the witness prints on a green
path - shape only, not a run, and without the closing `ALL_CHECKS_PASS` line the checker does not read - `files/arms.tsv` says
which rule each arm breaks, and `files/mutate.py` applies an arm. `bash run.sh` measures the shape capture green and each arm
red on its own check alone. Run `bash run.sh <capture>` to measure a capture of your own.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab's patch lands on the base bytes the private bundle carries, its own test target prints `ALL_CHECKS_PASS n=8`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
