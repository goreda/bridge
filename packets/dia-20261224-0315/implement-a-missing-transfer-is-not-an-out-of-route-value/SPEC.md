# implement-a-missing-transfer-is-not-an-out-of-route-value

Kind: change. This card is the claim and the line it sits on, not the file: the base file travels to
the lab over its own private channel, with the private assignment that comes beside this packet. Return:
one patch to the file the assignment names, and one LEDGER row.

Base: private unreproducible (no slice: the coordinates travel in the private assignment)

Integrator: the in2 seat. Target tree: goreda/gor main.

This is the second cut of the 22 Dec card of the same name. The first cut named a base that does not carry the file, so it could not be answered; the base this card names is one that does. The
coordinates - the repository, the commit, the file, the lines and the names - are in the private
assignment and nowhere in this packet.

## The question this card answers

when a transfer tag was never read, does the answer say unresolved, instead of arriving as a value the
export then treats as read?

## What is being changed, in the assignment's terms

One function builds the metadata a later planner reads. Its transfer argument takes the branch that
reads the tag when the tag is present, and otherwise falls back to the decoded signal's own transfer
field. That field is non-optional and defaults to SDR, so a tag that was never read arrives at the
caller as a transfer that was. The comment above the function promises a property that is the caller's
proof the value was read; the property does not exist in the tree at this base, so the guard the
comment promises was never written.

## Acceptance, written one by one

1. a missing transfer tag answers unresolved, and the answer does not fall back to a value;
2. the comment stops promising a check that was never written: it either describes what the code does
   now, or it goes. A comment that names a guard nobody wrote is worse than no comment, because it
   stops the next reader from looking;
3. a tag that was read still decides the transfer, unchanged, including the case where the tag and the
   decoder's own value disagree;
4. a test that is red without the change and green with it, and the base file is not in the packet.

## What the capture carries

A capture is `EVIDENCE n=<count>`, one `CLAIM public-surface=unchanged site=<the line the assignment names>` line, and one `CHECK name=<name> result=PASS` line per check. The
site field is the assignment's line reference; this packet does not name it and does not check its
value, only that it is carried once.

## What this card does not test, and says so

The colour planner, the render statement and the encoder's route check are outside this change: this
card is about the one transfer answer and the comment that describes it.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private
key, connection string or user datum is present, and no product coordinate is carried here. The line
and its result are in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the file the assignment names, in the lab's own clone: a transfer tag that was not read
answers unresolved, and an answer that was read is unchanged. Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, the callers that read the answer, and behaviour
beyond the question above.

## What the packet carries

`files/check_packet.py`, `files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`,
`files/mutate.py`, `files/pins.tsv`, `files/claim-fields.txt`, `files/dependencies.txt`,
`files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures this packet's own text for product coordinates and the withheld-base form, then measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one the assignment names.
