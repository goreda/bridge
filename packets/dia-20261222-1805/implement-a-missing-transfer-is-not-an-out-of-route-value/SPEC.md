# implement-a-missing-transfer-is-not-an-out-of-route-value

Kind: change. The product source this card is about travels **inside this packet** (`files/Sources/`). The authority it rests on
is the recipient grant: in2's 6 December product-development grant is explicit and standing, and it does not depend on where the
source sits.

Public placement of product source on the bridge is **under the owner's review and no approval for it is recorded**: the
17:58 remark was a question he was asking, which he said himself at 18:03 ("soru sordum"), and a block recording it as
settled is that block's reading, not his words. The re-cut plan until that is settled: the public side carries a manifest of
the private payload rather than the files, and the source travels in the private payload. This record states the plan; it
will state it as the current state once the re-cut is verified. **The re-cut described here has not been
performed: these cards are source-bearing on main today.**

Base: gorav 4b651d8d8ff6ae24b576a7ca4522f1fafb867bce

Integrator: the gorav architect. Target tree: goreda/gorav main. A return goes into that queue the day it comes back,
and the DISPATCH row gains the landing sha when the change is in the tree - "returned" and "integrated" are two
different states, and this card is not integrated until that sha exists.

The file in `files/Sources/GorAVCore/PhotonExportReadback.swift` is that commit's bytes with this card's change applied.

**What is being changed.** The qualified-route gate gates three separate colour tags - matrix, primaries, transfer - and each
has its own refusal. At the base, a matrix that could not be resolved throws `.unresolvedMatrix` (line 125) and a primaries
tag that could not be resolved throws `.unresolvedPrimaries` (line 127), but a transfer tag that could not be resolved throws
`.transferOutsideQualifiedRoute("unknown")` (line 129): the missing tag is reported as a value outside the route, and the
string "unknown" is invented at the call site to fill an associated value. The change adds `case unresolvedTransfer` to
`PhotonExportReadbackContract.Refusal` and throws it at line 129, so a missing transfer tag names itself. A transfer tag that
is present and outside the route still throws `.transferOutsideQualifiedRoute` with its own raw value.

## The question this card answers

does a missing transfer tag name itself as unresolved, while a transfer tag that is present and outside the route keeps
naming its value, and the other gates answer as they did?

## Acceptance

The lab builds the module with its own change and runs its own test target:

```
cd files && swift run run
```

The run prints one `CHECK name=<name> result=PASS` line per check and ends with `ALL_CHECKS_PASS n=7`. A run that prints
`n=0`, or a count that is not 7, is not a pass.

## What the capture carries

A capture is `EVIDENCE n=7`, one `CLAIM existing-api=unchanged additions=Refusal.unresolvedTransfer` line, and one
`CHECK name=<name> result=PASS` line per check. A line carries each field once. Check names are single tokens, because the
checker reads the first whitespace-delimited token as the name. The count is the contract.

The CLAIM line is the card's second claim and the checker refuses a capture without it, written to be literally true: no
existing case, signature or value of the public API changes, and the addition is one case on the refusal enum, which is this
card's subject. `Refusal` is a public enum, so a client that switches over it exhaustively gains an arm for the new case; the
card states that rather than hiding it.

## What this card does not test, and says so

The per-frame admission answers (`admits(compositedOverlay:)`, `admits(alpha:)`), the buffer layout and the payload span are
not exercised: this card is about the construction gate's answer for a missing transfer tag. A capture that also drove the
per-frame path would be measuring a different card.

## Secret scan

Every file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. Licensed fonts, captures and specimens are not carried here at all. The line and its
result are in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVCore/PhotonExportReadback.swift`: `case unresolvedTransfer` with its own doc comment beside the
other unresolved cases, and the line-129 throw changed to it. Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, what a caller does with the new case, and behaviour beyond the question
above.

## What the packet carries

`files/Sources/GorAVCore/PhotonExportReadback.swift` (the product file with the change), `files/witness-main.swift` (the
test), `files/check.py` (measures a returned capture), `files/fixtures/capture-shape.txt` (the record the witness prints on a
green path - shape only, without the closing line the checker does not read), `files/arms.tsv` and `files/mutate.py` (one arm
per rule), `files/pins.tsv`, `files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`.
`bash run.sh` measures the shape capture green and each arm red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab returns a patch to the product file, builds it with its own test target, prints `ALL_CHECKS_PASS n=7`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
