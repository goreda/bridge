# implement-a-leak-is-named-not-counted

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196). Return: one patch to `Sources/GorAVNativeProbeKit/LeaseTable.swift` and one LEDGER row.

Base: gorav 2ddfc14e

Integrator: the 1ns seat. Target tree: goreda/gorav main.

**What is being changed.** `LeaseTable`'s own doc comment at `Sources/GorAVNativeProbeKit/LeaseTable.swift:9`-`:10` says a
leak is "recorded, never silently dropped". Nothing in the class records one: at teardown a caller can read
`outstandingCount` at `:68` and `currentOutstandingBytes` at `:69`, which are counts, and `entry(handle:)` at `:64` answers
for a handle the caller already knows. So the table can say that a buffer leaked and cannot say which one, and the doc
sentence describes a record that does not exist.

The refusal paths are part of the same gap: `release(handle:)` at `:56` answers `false` for an unknown handle at `:58`
and keeps no trace of it, so a double release is exactly the silent drop the comment says does not happen.

## The question this card answers

at teardown, can a caller name the handles that were never released, instead of only counting them?

## Acceptance, written one by one

1. a module-internal read names the handles still owned - handle, bytes and owner for each, ordered by handle - so a
   teardown can report the leak it found;
2. the public surface does not change: `acquire`, `transfer`, `release`, `entry` and the two counters keep their
   signatures and their answers (owner decision 2026-12-23 on the sibling card: the typed outcome is module-internal and
   the public `Bool` answers stay);
3. `release(handle:)` of an unknown handle still answers `false`, and that handle does not appear in the new read;
4. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=leaknamed site=LeaseTable.swift:9` line, and
one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

The locking discipline, the overflow path and the callers of the table are not exercised: this card is about naming what
is still owned at teardown, and the acquire refusals belong to the 0557 card.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVNativeProbeKit/LeaseTable.swift` in the lab's own clone: a module-internal read that names the
handles still owned, with the public surface unchanged and an unknown release still answering `false`. Nothing else in
the file changes.

## Out of scope

Whether the change is the right one for the product, what the caller does with the leak report, and behaviour beyond the
question above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
