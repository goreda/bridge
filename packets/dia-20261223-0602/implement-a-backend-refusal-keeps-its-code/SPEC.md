# implement-a-backend-refusal-keeps-its-code

Kind: change. This card is the claim and its line, not the file: the base, the file the change sits in and the lines it
touches travel to the lab over its own private channel (rule 196). Return: one patch to that file and one LEDGER row.

Base: gorav unreproducible (no slice: the base, the file and the lines travel over the private channel)

Integrator: the in2 seat. Target tree: goreda/gorav main. This is the re-cut of the 22 Dec card of the same name; the file
moved between two source directories since that cut, and the defect moved with it. Which file and which lines is in the
private assignment.

**What is being changed.** The converter's create entry answers with a code value, and one catch inside it turns every
error thrown by the backend into `.unsupported`. The code type carries nine distinct codes - arg, nomem, nospc, unsupported,
stale, version, swr, flushed, range - so a backend that refuses with a specific code is reported as one generic code and the
caller cannot act on the difference.

On this base that catch is the only place where a thrown error is swallowed into a code; the guards beside it return their
own codes directly and are not part of this change.

## The question this card answers

when the backend's `make` throws, does the returned code keep the code the backend named, instead of arriving as
`.unsupported`?

## Acceptance, written one by one

1. a thrown backend error that carries a `LabSwrCode` comes back as that code;
2. a thrown error that carries none still comes back as a refusal, and it is not reported as success;
3. the accepted path is unchanged: a successful `make` still returns the converter with `.ok`;
4. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=codepreserved site=the-site-the-private-assignment-names`
line, and one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

`reset`, `convert`, the flush path and the Swift/FFmpeg backend that throws are not exercised: this card is about the
one catch the private assignment names and the code it returns.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the file the private assignment names, in the lab's own clone: the catch keeps the code the backend named, and an
error that names none still returns a refusal. Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, the callers that read the code, and behaviour beyond the question
above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
