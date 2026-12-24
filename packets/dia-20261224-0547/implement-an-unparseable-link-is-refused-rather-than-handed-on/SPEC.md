# implement-an-unparseable-link-is-refused-rather-than-handed-on

Kind: change. This card is the claim and its line, not the file: the base, the file the change sits in and the lines it
touches travel to the lab over its own private channel (rule 196). Return: one patch to that file and one LEDGER row.

Base: gorav unreproducible (no slice: the base, the file and the lines travel over the private channel)

Integrator: the in2 seat. Target tree: goreda/gorav main. Cut by the desk at 2026-12-24 05:47 against the vendored tree
the product builds; which file and which lines is in the private assignment.

**What is being changed.** A link that is admitted by its scheme but whose components cannot be parsed is refused, and
the refusal says it could not be parsed. It is not handed on to the engine as a direct remote with the caller told
nothing: the parse failure reaches the caller as a refusal. A link whose components do parse keeps its route, and every
other refusal keeps its own answer; neither is part of this change.

## The question this card answers

when a link is admitted by its scheme but its components cannot be parsed, does routing refuse it, instead of handing it
on as a direct remote?

## Acceptance, written one by one

1. such a link comes back refused, with the refusal that says it could not be parsed;
2. a well-formed admitted link still comes back as a direct remote, seekable;
3. a link whose path ends in the torrent suffix still goes to the bridge, with the link as its subject;
4. an empty link is still refused as unparseable;
5. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

The shape of a capture is the one the packet's own checker reads; this card does not restate it.

## What this card does not test, and says so

The resolver paths and the engine's own open are not exercised: this card is about the one read that turns a parse
failure into a value, and the refusal that replaces it.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the file the private assignment names, in the lab's own clone: a link whose components cannot be parsed is
refused instead of being routed on, and a link that parses keeps its route. Nothing else changes.

## Out of scope

Whether the change is the right one for the product, the callers that read the answer, and behaviour beyond the question
above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` in the packet directory. The patch this card asks for is the one named above.
