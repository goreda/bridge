# implement-lease-acquire-refusal-names-its-reason

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196). Return: one patch to `Sources/GorAVNativeProbeKit/LeaseTable.swift` and one LEDGER row.

Base: gorav 052d96f6f7af

Integrator: the 1ns seat. Target tree: goreda/gorav main.

This is the 06:42 re-cut of the 05:57 card of the same name. Only the shape and the acceptance changed - the owner's
decision on the API. The card, the base and the line are the same; the packet this one replaces is named in its own
`SUPERSEDED.md`, and the manifest here is the one to work from.

**What is being changed.** `LeaseTable.acquire(handle:bytes:owner:)` at `Sources/GorAVNativeProbeKit/LeaseTable.swift:34`
answers with a `Bool`, so three different refusals leave it as the same `false`: a negative byte count at `:37`, a handle
that is already in the table at `:38`, and a byte sum that overflows at `:41`. A caller holding that `false` cannot tell a
duplicate handle from an overflow, and on the overflow path the entry the call just inserted is removed again before the
answer goes out, so the table is back where it started and nothing says why.

On this base - gorav 052d96f6f7af, blob abdc3c430cc6 - those three returns are the only places where `acquire` refuses;
`transfer` at `:48` and `release` at `:56` each have their own single `false` and are out of scope for this card, which
does not touch them.

**The shape this card asks for, and the shape it refuses.** The public surface does not change: `acquire(handle:bytes:owner:)`
keeps its signature and its `Bool` return, and becomes a thin wrapper over one new typed path that is internal to the
module. The `Bool` method calls the typed one and maps its three refusals to `false` - one logic path, no second
implementation, no duplicated table logic.

A public typed entry point is rejected, and the reason belongs in the record: it is a widening, and this card's own
surface statement says the public surface is unchanged; changing the `Bool` signature would break the call sites, which
this card puts out of scope. Internal is enough because the card's goal is that the three refusals stop arriving as one
`false`, and that is observable inside the module where the checker and the tests live.

## The question this card answers

when `acquire` refuses, does the answer say which of the three conditions refused it - a negative byte count, a handle
already in the table, or a byte sum that overflows - while an accepted handle still comes back as accepted?

## Acceptance, written one by one

1. the three refusals come back distinguishable through the internal typed path, and each names itself: a negative byte
   count, a handle already in the table, and a byte-total overflow;
2. `acquire`'s `Bool` return is `false` for all three, exactly as it is today;
3. the accepted path is unchanged: a fresh handle with a non-negative byte count stores its entry, adds its bytes and
   answers accepted;
4. the overflow path leaves the table as it found it - the entry it inserted is removed - and its answer is overflow,
   not duplicate;
5. a test that is red on the base and green with the patch, and the base file is not in the packet (rule 196).

## What the capture carries

The capture is the lab's own declaration of what its run measured; the checker measures that the declaration is
complete, internally consistent and shaped the way this card requires. The lab's test is what proves the behaviour, and
its red-then-green line is what item 5 asks for.

A capture is `EVIDENCE n=6`, one `CLAIM` line, and one `CHECK name=<name> result=PASS` line per check. The claim carries
`public-surface=unchanged`, `additions=refusalreason`, `site=LeaseTable.swift:34`, `typed-path=internal`,
`bool-answer=unchanged`, `accepted-path=unchanged`, `overflow-answer=overflow`, `red-on-base=yes` and
`green-with-patch=yes`. The six checks are the five acceptance items above plus one guard that the capture counts and
names its own checks.

## What this card does not test, and says so

`transfer`, `release`, `entry` and the counters are not exercised: this card is about the three refusals of `acquire`,
and the other members of the table keep their behaviour untouched. The call sites that consume the `Bool` are out of
scope: the wrapper keeps their answer the same, and whether a caller should read the typed path is a later decision.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVNativeProbeKit/LeaseTable.swift` in the lab's own clone: one internal typed outcome that names
the refusing condition - negative bytes, duplicate handle, byte-sum overflow - with the accepted case carrying the entry
as before, and `acquire` kept as a `Bool` wrapper that calls it and maps the three refusals to `false`. Nothing else in
the file changes.

## Out of scope

Whether the change is the right one for the product, the call sites that consume the answer, and behaviour beyond the
question above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.
Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
