# implement-a-backend-refusal-keeps-its-code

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

The file in `files/Sources/GorAVCore/LabSwrConverter.swift` is that commit's bytes with this card's change applied.

**What is being changed.** A converter factory opens a backend and answers a code. Today every error the backend throws
becomes `.unsupported`, so a backend refusing for a memory, range or version reason is reported as unsupported and the cause
is lost at the seam. The change lets a backend error name the code it stands for: an error conforming to a new
`LabSwrBackendRefusal` protocol is answered with that code; an error that does not conform keeps the shipped `.unsupported` answer.

## The question this card answers

does a backend error that names its code reach the caller as that code, while every other answer the factory gives stays exactly as it was?

## Acceptance

The lab builds the module with its own change and runs its own test target:

```
cd files && swift run run
```

The run prints one `CHECK name=<name> result=PASS` line per check and ends with `ALL_CHECKS_PASS n=6`. A run that prints
`n=0`, or a count that is not 6, is not a pass.

## What the capture carries

A capture is `EVIDENCE n=6`, one `CLAIM existing-api=unchanged additions=LabSwrBackendRefusal` line, and one
`CHECK name=<name> result=PASS` line per check. A line carries each field once; a field carried twice is a malformed line
whatever its two values are. Check names are single tokens, because the checker reads the first whitespace-delimited token
as the name. The count is the contract.

The CLAIM line is the card's second claim and the checker refuses a capture without it, written to be literally true: the
existing public API is unchanged - same signatures, nothing removed, nothing altered - and the addition is the backend
refusal protocol, which is this card's subject.

## What this card does not test, and says so

The converter's state machine (reset, flush, conversion, timestamps) is not exercised: this card is about the factory's
answer when the backend refuses. A capture that also drives conversion would be measuring a different card.

## Secret scan

Every file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection string
or user datum is present. Licensed fonts, captures and specimens are not carried here at all. The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVCore/LabSwrConverter.swift`: the protocol `LabSwrBackendRefusal` with its `swrCode` requirement, and the
factory's catch split so a conforming error's code is returned and any other error still answers `.unsupported`. Nothing else in
the file changes.

## Out of scope

Whether the change is the right one for the product, what a caller does with the new code, and behaviour beyond the question
above.

## What the packet carries

`files/Sources/GorAVCore/LabSwrConverter.swift` (the product file with the change), `files/witness-main.swift` (the test),
`files/check.py` (measures a returned capture), `files/fixtures/capture-shape.txt` (the record the witness prints on a green
path - shape only, without the closing line the checker does not read), `files/arms.tsv` and `files/mutate.py` (one arm per
rule), `files/pins.tsv`, `files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`.
`bash run.sh` measures the shape capture green and each arm red on its own check alone.

Executable acceptance: the desk runs `bash run.sh`, which finds the shape capture green and each arm red on its own check alone, and prints a receipt with zero failures; the lab returns a patch to the product file, builds it with its own test target, prints `ALL_CHECKS_PASS n=6`, and the capture it returns is measured by `files/check.py`; the change carries one LEDGER row recording the behaviour.
