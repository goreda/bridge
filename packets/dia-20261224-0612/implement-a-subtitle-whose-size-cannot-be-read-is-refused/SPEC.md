# implement-a-subtitle-whose-size-cannot-be-read-is-refused

Kind: change. This card is the claim and its line, not the file: the base, the file the change sits in and the lines it
touches travel to the lab over its own private channel (rule 196). Return: one patch to that file and one LEDGER row.

Base: gorav unreproducible (no slice: the base, the file and the lines travel over the private channel)

Integrator: the 1ns seat. Target tree: goreda/gorav main. Cut by the desk at 2026-12-24 06:13 against the vendored tree the
product builds; which file and which lines is in the private assignment.

**What this card asks for.** A subtitle file whose size cannot be read is refused, instead of being read whole as though it
were small. Today the size bound that protects the reader is applied only when the file's attributes can be read: when they
cannot, the bound is skipped and the whole file is loaded anyway. A file under the limit loads as it does today, and a file
over the limit is still refused for its size.

## The question this card answers

when a subtitle file's size cannot be read, does loading refuse it, instead of reading the whole file as though it were
small?

## Acceptance, written one by one

1. a file whose size cannot be read comes back refused, with the refusal that says the file could not be read;
2. a file under the limit still loads, with its cues unchanged;
3. a file over the limit is still refused for its size;
4. a file that does not exist is still refused as unreadable;
5. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

The shape of a capture is the one the packet's own checker reads; this card does not restate it.

## What this card does not test, and says so

The parsers behind the load and the cue output are not exercised: this card is about the size bound and what happens when
it cannot be measured.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the file the private assignment names, in the lab's own clone: a size that cannot be read is refused, and the
three behaviours beside it - under the limit, over the limit, missing file - keep what they do today. Nothing else in the
file changes.

## Out of scope

Whether the change is the right one for the product, the callers that read the refusal, and behaviour beyond the question
above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` in the packet directory.
