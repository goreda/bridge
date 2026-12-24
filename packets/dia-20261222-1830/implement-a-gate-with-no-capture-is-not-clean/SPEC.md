# implement-a-gate-with-no-capture-is-not-clean

Kind: change. The gate this card is about travels in the **private payload**, delivered with the card and named nowhere on a
public surface; the public side of this packet carries the capture the witness prints, not the gate itself. It needs private product source, and it travels to **in2**: in2 takes source-bearing work, and 1ns declined that
class in its own scope statement of 2026-12-19 21:26. Routing source-bearing work to the lab that accepts it is the desk's
call on that rule, not an owner grant - no grant is needed for it and none is claimed here.

Public placement of product source on the bridge is under the owner's review and no approval for it is recorded; that question
does not block this card, because the payload travels privately.

Base: gate unreproducible (the gate this card changes is the desk's own model of the checker; it travels in the private payload, and the public side of this packet does not carry it)

Integrator: the gorav architect. Target tree: goreda/gorav main. A return goes into that queue the day it comes back, and the
DISPATCH row gains the landing sha when the change is in the tree - "returned" and "integrated" are two different states.

**What is being changed.** The gate classifies a recorded compiler capture. Today, when `--diagnostics` is given a path that does
not exist, a path that is a directory, or a capture it cannot read, `cat` yields nothing, the classifier sees no diagnostic and
prints `TEMIZ`: the gate reports CLEAN about a capture it never read. The change makes a capture that cannot be read its own
refusal - `GATE no-capture <path>` and a non-zero exit - while a capture that exists, is readable and is empty stays the clean
case, because that is the compiler having printed nothing. The same rule applies one level up: a compiler that is not there has
said nothing either, and `GATE no-compiler <path>` is not CLEAN.

## The question this card answers

does the gate refuse a capture it has not read, while a readable empty capture stays clean and every classification it makes
today is unchanged?

## Acceptance

The lab runs the witness against its own gate:

```
bash files/witness.sh [path to the gate]
```

The witness prints one `CHECK name=<name> result=PASS` line per situation and ends with `ALL_CHECKS_PASS n=6`. A run that
prints `n=0`, or a count that is not 6, is not a pass.

## What the capture carries

A capture is `EVIDENCE n=6`, one `CLAIM existing-api=unchanged additions=GATE-no-capture,GATE-no-compiler` line, and one
`CHECK name=<name> result=PASS` line per situation. A line carries each field once. Check names are single tokens, because the
checker reads the first whitespace-delimited token as the name. The count is the contract.

## What this card does not test, and says so

The direct type-check path against a real compiler is not exercised beyond the compiler-absent case: the desk host has no Swift
toolchain, and a capture that is absent or unreadable is the subject. A capture that also compiled a file would be measuring a
different card.

## Provenance of the worked example, which is why this card exists

The gate was found this way on 2026-12-22, in the packet `implement-swift-typecheck-gate-says-clean-only-when-the-compiler-is`:
its own capture for the timeout case was missing from the packet, so the gate printed `TEMIZ` for a path that did not exist, and
the card's own arm could not turn its check red. The packet said CLEAN and nobody would have known except that an arm refused to
prove anything. The capture that packet now carries is a synthetic reconstruction, announced as synthetic in its first line, and
the earlier 546-byte capture is not recoverable - the pins row records the size change rather than hiding it.

## Secret scan

Every file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection string or
user datum is present. Licensed fonts, captures and specimens are not carried here. The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the gate: the `--diagnostics` path refuses a capture that is absent, is not a file, or is not readable, with
`GATE no-capture <path>` and a non-zero exit; the direct path refuses with `GATE no-compiler <path>` when the compiler is not
executable. Every classification the gate makes today is unchanged.

## Out of scope

Whether the change is the right one for the product, what a caller does with the two refusals, and behaviour beyond the question
above.

## What the packet carries

`files/PRIVATE-PAYLOAD.tsv` (the payload tarball's name, byte count and sha256; the gate, the witness, the captures and the four
broken-gate arms are inside it), `files/fixtures/capture-shape.txt` (the record the witness prints on a green path - shape only),
`files/check.py` (measures a returned capture), `files/arms.tsv` and `files/mutate.py` (one arm per rule, over that capture),
`files/pins.tsv`, `files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`.
`bash run.sh` measures the shape capture green and each arm red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the witness green, the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab applies the patch to its gate, runs the witness, prints `ALL_CHECKS_PASS n=6`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
