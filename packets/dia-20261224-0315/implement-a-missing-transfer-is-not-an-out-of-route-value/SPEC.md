# implement-a-missing-transfer-is-not-an-out-of-route-value

Kind: change. This card is the claim and the shape of its return, not the file: the base, the file the
change sits in and the lines it touches travel to the lab over its own private channel, with the
private assignment that comes beside this packet. Return: one patch to the file the assignment names,
and one LEDGER row.

Base: private unreproducible (no slice: the coordinates travel in the private assignment)

Integrator: the in2 seat. Target tree: goreda/gor main.

This is the third cut of the 22 Dec card of the same name, and the first one written against a
mechanism that was measured. The first cut named a base that does not carry the file. The second
described a fallback inside the metadata builder; measured, the field it named is a typed unknown
there, not a default, so the second cut described a place that does not exist.

**What is being changed.** The encoder's configuration carries the transfer it will publish as a
non-optional value. That configuration is built holding the SDR value before a single parameter is
read, and the only thing that ever replaces it is the encoder argument that names the transfer: one
argument value maps to each of the three transfers, and any other value is refused. So an argument
list that does not carry that pair leaves the value at the default, and the HDR decision that runs
after the loop reads the default as a measured SDR signal. A transfer that was never read is
published as if it had been read, and the two decisions that hang off that reading - which codec may
carry HDR, and which bit depth it needs - are taken on it, except on the path where the argument list
does name the transfer, which is the case this change must keep working.

The tree records nothing about whether the value was actually probed. The comment above the metadata
builder promises a field that is the caller's proof the value was read; that name appears in the
comment and in no code anywhere in the tree, so the guard the comment promises was never written.

## The question this card answers

when the transfer was never read, does the encoder's configuration say so, instead of holding a value
the HDR decision then reads as measured?

## Acceptance, written one by one

1. a transfer that was not read is not published as a measured one: the configuration distinguishes
   "nothing was read" from "SDR was read", and the HDR decision does not treat the absence as a
   measurement;
2. a transfer that was read still decides the configuration, unchanged, including the case where the
   tag and the decoder's own value disagree;
3. the comment above the metadata builder stops promising a check that was never written: it either
   describes what the code does now, or it goes. A comment that names a guard nobody wrote is worse
   than no comment, because it stops the next reader from looking;
4. a test that is red without the change and green with it, and the base file is not in the packet.

## What the capture carries

The shape of a capture is the one the packet's own checker reads; this card does not restate it.

## What this card does not test, and says so

The half that decides whether the encoder argument is emitted is outside this card: the
property that half reads is not in the tree this card is measured against, so a card about it is a
card against a tree that carries that property. The colour planner, the render statement and the
route check are outside this change too.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private
key, connection string or user datum is present, and no product coordinate is carried here. The line
and its result are in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the file the private assignment names, in the lab's own clone: the configuration records
that the transfer was not read, and the HDR decision stops reading the default as a measurement.
Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, the callers that read the configuration, and
behaviour beyond the question above.

## What the packet carries

`files/check_packet.py`, `files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`,
`files/mutate.py`, `files/pins.tsv`, `files/claim-fields.txt`, `files/dependencies.txt`,
`files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` in the packet directory. The patch this card asks for is the one named above.
