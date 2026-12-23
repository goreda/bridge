# implement-a-missing-transfer-is-not-an-out-of-route-value

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196). Return: one patch to `Sources/gor/Picture/ExportColour.swift` and one LEDGER row.

Base: gor 2ddfc14e

Integrator: the in2 seat. Target tree: goreda/gor main. This is the re-cut of the 22 Dec card of the same name: its base
file `Sources/GorAVCore/PhotonExportReadback.swift` is not in the snapshot at any path, and the class it named is still
here under another name.

**What is being changed.** `ExportColourEvidence.probe(from:decoded:contract:)` at
`Sources/gor/Picture/ExportColour.swift:69` states a transfer at `:73`. When the decoded probe carries no tag
(`decoded.sourceTag == nil`) the line falls back to `decoded.transfer` and answers a value, so a transfer that was not
read arrives as one that was.

The comment above the function, at `:61`-`:63`, says `transferIsProbed` is the caller's proof that the value was read and
that false maps to a typed unknown. There is no such property in the tree at this base: the string appears in that
comment and nowhere else, so the guard the comment promises does not exist, and the fallback at `:73` is what runs.

## The question this card answers

when the transfer tag was never read, does the answer say unresolved, instead of arriving as a value the export then
treats as read?

## Acceptance, written one by one

1. a missing transfer tag answers unresolved, and the answer does not fall back to a value;
2. the comment at `:61`-`:63` stops promising a check that was never written: it either describes what the code does
   now, or it goes. A comment that names a guard nobody wrote is worse than no comment, because it stops the next
   reader from looking;
3. a tag that was read still decides the transfer, unchanged, including the case where the tag and mpv's trc disagree;
4. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=unresolvednamed site=ExportColour.swift:73`
line, and one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

The colour planner at `:87`, the render statement and the encoder's route check are not exercised: this card is about
the one transfer field at `:73` and the comment that describes it.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/gor/Picture/ExportColour.swift` in the lab's own clone: the transfer at `:73` answers unresolved when
no tag was read, a read tag still decides, and the comment matches what the code does. Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, the export encoder's qualified route, and behaviour beyond the
question above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
