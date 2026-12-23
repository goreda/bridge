# implement-a-discard-that-cannot-be-accepted-is-counted

Kind: change. This card is the claim and its behaviour, not the file: the base file, its line, its pins and its bytes travel
to the lab over the private assignment channel, and the public card names none of them. Return: one patch to that file and
one LEDGER row.

Base: gorav unreproducible (no slice: the base is carried in the private assignment)

Integrator: the 1ns seat. Target tree: goreda/gorav main. The card is read against the module as it stands after tonight's
lease-table change; the private assignment names the base commit, the file, the line, the pins and the sizes.

**What is being changed.** A lease ledger records hand-offs and discards per session. A hand-off that arrives in a stage that
cannot accept it is counted as a violation, and the code says so in a comment: such an arrival is "a violation, not a
no-op". Its sibling - a discard request - does the opposite: when the stage cannot accept it, the method returns without
recording anything, so a discard requested on a released, unknown or already-discarded handle leaves no trace. It creates no
stage, so it reaches none of the counters: not the ledger's violation count, not the session's own violation list, and not
the leak list.

So two paths on one ledger treat the same class of event in two different ways, and the silent one is the one a teardown
path uses.

## The question this card answers

when a discard request arrives in a stage that cannot accept it, is it counted the way an illegal hand-off is, instead of
disappearing?

## Acceptance, written one by one

1. a discard request in a stage that cannot accept it increments the ledger's violation count and that session's own
   violation count, exactly as an illegal hand-off does today;
2. a discard request in the stage that accepts it still moves the stage to the discarded-requested state, and nothing about
   that path changes;
3. the public surface does not change: no new public property or method is added, and the existing public counters and
   queries keep their signatures and their answers - a refused discard creates no stage and removes none;
4. a test that is red without the change and green with it, and the base file is not in the packet.

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=discardcounted` line, and one
`CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

The hand-off path, the release paths, the deadline capability and the session interrupt slot are not exercised: this card is
about the one method that currently records nothing.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection string
or user datum is present. No product source is carried here. The line and its result are in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the file named in the private assignment, in the lab's own clone: a discard request that cannot be accepted is
recorded as a violation on the existing counters, with the accepted path and the public surface unchanged. Nothing else in
the file changes.

## Out of scope

Whether the change is the right one for the product, and whether the violation lists that the other paths keep should also
carry this one - that is a separate decision about the public surface.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Landing target: private assignment `PRIVATE-ASSIGNMENT-implement-a-discard-that-cannot-be-accepted-is-counted.md` (held by the desk, not published here; the public SPEC names no path, commit, line or symbol).

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
