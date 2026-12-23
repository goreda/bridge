# implement-a-discard-that-cannot-be-accepted-is-counted

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196). Return: one patch to `Sources/GorAVNativeProbeKit/NativeProbe.swift` and one LEDGER row.

Base: gorav 97dd3dfdb4

Integrator: the 1ns seat. Target tree: goreda/gorav main. The base is post-0557: this is the module as it stands after
tonight's LeaseTable change, read from the module archive taken at that commit; `NativeProbe.swift` is 188 lines, 10952
bytes, sha256 96a02c6cf05f6a34.

**What is being changed.** `FrameLeaseLedger.handedToPresenter(_:session:)` at
`Sources/GorAVNativeProbeKit/NativeProbe.swift:64` counts a hand-off that arrives in a stage that cannot accept it as a
violation, and the comment at `:69`-`:70` states the principle: such an arrival is "a violation, not a no-op". Its
sibling `discardRequested(_:session:)` at `:75` does the opposite - when the stage is not `.allocated` the method returns
without recording anything at `:78`, so a discard requested on a released, unknown or already-discarded handle leaves no
trace: not in `violations` at `:101`, not in `violations(session:)` at `:103`, and not in `leaks(session:)` at
`:104`, because no stage was created.

So two methods on the same ledger treat the same class of event in two different ways, and the silent one is the one a
teardown path uses.

## The question this card answers

when a discard request arrives in a stage that cannot accept it, is it counted the way an illegal hand-off is, instead of
disappearing?

## Acceptance, written one by one

1. a discard request in a stage that cannot accept it increments the ledger's violation count and that session's own
   violation count, exactly as an illegal hand-off does today;
2. a discard request in `.allocated` still moves the stage to `.discardRequested`, and nothing about that path changes;
3. the public surface does not change: no new public property or method is added, and `violations`, `violations(session:)`,
   `leaks(session:)`, `outstanding`, `stage(handle:session:)` and `close(session:)` keep their signatures and their
   answers - a refused discard creates no stage and removes none;
4. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=discardcounted site=NativeProbe.swift:75` line,
and one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

The hand-off path, the release paths, the deadline capability and the session interrupt slot are not exercised: this card
is about the one method that currently records nothing.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVNativeProbeKit/NativeProbe.swift` in the lab's own clone: a discard request that cannot be
accepted is recorded as a violation on the existing counters, with the accepted path and the public surface unchanged.
Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, and whether the violation lists that the other paths keep should
also carry this one - that is a separate decision about the public surface.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
