# implement-subtitle-cue-delivery-names-its-nil

Kind: change. This card is the claim, not the private coordinates: the base and the private assignment travel to the
lab over its own private channel (rule 196). Return: one patch and one LEDGER row.

Integrator: the 1ns seat. Target tree: goreda/gorav main.

**What is being changed.** The producer that delivers subtitle cues answers the same empty answer when it has been closed,
when the caller reads a stale session or a stale generation, when the film time is not a number, and when there is simply
nothing to show at that instant. A caller that shows nothing therefore shows nothing for all of them, and nothing says which
one it was. This card gives the situations that are not "nothing to show" an answer that names them, and leaves the quiet
case as it is.

## The question this card answers

when the producer refuses to answer, can the caller tell that refusal apart from an instant with no cue, and does a live
sample that has a cue still deliver the same batch?

## Requirement

A producer that refuses to answer says why it refused, in answers a caller can tell apart, and a live sample with a cue
delivers the same batch.

## Base

Base: gorav unreproducible (no slice: the base, the file and the lines travel over the private channel)

The base revision and the private coordinates travel in the private assignment. They are not in this packet and not in
this repository.

## Why it is unmet

1. The refusal and the quiet instant arrive as the same answer, so a caller that has nothing to show cannot say whether it
   was refused.
2. The four refusal situations are not distinguishable from each other either: a closed producer and a stale read look the
   same to the caller.

## What would have to exist for the requirement to be met

- an answer that names the refusal, with each of the four situations its own name;
- the quiet instant still answerable, unchanged;
- a live sample that has a cue still answering the same batch.

## Acceptance, written one by one

1. A closed producer, a read with a stale session, a read with a stale generation, and a read whose film time is not a
   number each answer a refusal, and the four refusals are distinguishable from each other by their own name.
2. A live sample that has a cue at its instant answers the same batch as without the change, with the same session, generation,
   sequence, reset flag, closed flag and events.
3. A live sample with no cue at that instant keeps its answer unchanged.
4. The advance, the close and the sequence exhaustion check keep their behaviour, including the reset a seek returns and
   the terminal close.
5. A test that is red without the change and green with it, and the base file is not in this packet (rule 196).

## What must not change

- The batch a live sample answers: its session, generation, sequence, reset flag, closed flag and events.
- The reset an advance returns, and the terminal batch a close returns.
- The refusal a sequence that cannot advance any further answers.
- The quiet instant: a sample with no cue keeps its answer unchanged.

## The landing check

On the target tree, in the package root that holds the module the change sits in, the check is `swift test`. The run must
print the new refusal cases passing and the four preserved behaviours passing, and it must print its own counts. A run that
does not happen is `NOT_RUN` with the reason named, never a pass; a summary that does not say what was measured is not a
result. The row closes with that run's outcome and the commit that carries the change.

## Exclusion

The premise is measured by the lab in its own tree, at the base the private assignment names, before it writes the patch.
A manifest that matches the base proves the bytes are the ones this card was cut against; it does not prove the premise.
The premise's coordinates are in the private assignment and nowhere in this packet.

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM answer=named site=cue-delivery kept=sample-batch,advance-reset,close-terminal
public-surface=unchanged` line, and one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

The film clock that drives the sample, the controller's own cue state, the sidecar path and the demux tap are not
exercised: this card is about the answer a refusal gives and the batch a live sample delivers.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The scan line and the result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the file the private assignment names: the four refusal situations answered by name, the quiet instant
answering unchanged, and the delivered batch, the advance reset, the terminal close and the sequence exhaustion check
unchanged. Nothing else changes.

## Out of scope

Whether the change is the right one for the product, the callers that read the refusal, and behaviour beyond the question
above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` inside the packet. The patch this card asks for is the one named above.
