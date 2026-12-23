# implement-lease-acquire-refusal-names-its-reason

Kind: change. This card is the claim and its line, not the file: the base file travels to the lab over its own private
channel (rule 196). Return: one patch to `Sources/GorAVNativeProbeKit/LeaseTable.swift` and one LEDGER row.

Base: gorav 052d96f6f7af

Integrator: the 1ns seat. Target tree: goreda/gorav main.

**What is being changed.** `LeaseTable.acquire(handle:bytes:owner:)` at `Sources/GorAVNativeProbeKit/LeaseTable.swift:34`
answers with a `Bool`, so three different refusals leave it as the same `false`: a negative byte count at `:37`, a handle
that is already in the table at `:38`, and a byte sum that overflows at `:41`. A caller holding that `false` cannot tell a
duplicate handle from an overflow, and on the overflow path the entry the call just inserted is removed again before the
answer goes out, so the table is back where it started and nothing says why.

On this base - gorav 052d96f6f7af, blob abdc3c430cc6 - those three returns are the only places where `acquire` refuses;
`transfer` at `:48` and `release` at `:56` each have their own single `false` and are out of scope for this card, which
does not touch them.

## The question this card answers

when `acquire` refuses, does the answer say which of the three conditions refused it - a negative byte count, a handle
already in the table, or a byte sum that overflows - while an accepted handle still comes back as accepted?

## Acceptance, written one by one

1. each refusal above comes back distinguishable at the call site: a negative byte count, a duplicate handle and a
   byte-sum overflow are three different answers, not one `false`;
2. the accepted path is unchanged: a fresh handle with a non-negative byte count stores its entry, adds its bytes and
   answers accepted;
3. the overflow case still leaves the table as it found it - the entry it inserted is removed - and its answer says
   overflow rather than duplicate;
4. a test that is red without the change and green with it, and the base file is not in the packet (rule 196).

## What the capture carries

A capture is `EVIDENCE n=5`, one `CLAIM public-surface=unchanged additions=refusalreason site=LeaseTable.swift:34` line,
and one `CHECK name=<name> result=PASS` line per check.

## What this card does not test, and says so

`transfer`, `release`, `entry` and the counters are not exercised: this card is about the three refusals of `acquire`,
and the other members of the table keep their behaviour untouched.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection
string or user datum is present. No product source is carried here (rule 196). The line and its result are in
`files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to `Sources/GorAVNativeProbeKit/LeaseTable.swift` in the lab's own clone: `acquire` returns an outcome that
names the refusing condition - negative bytes, duplicate handle, byte-sum overflow - with the accepted case carrying the
entry as before. Nothing else in the file changes.

## Out of scope

Whether the change is the right one for the product, the call sites that consume the answer, and behaviour beyond the
question above.

## What the packet carries

`files/check.py`, `files/fixtures/capture-shape.txt`, `files/arms.tsv`, `files/mutate.py`, `files/pins.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/SECRET-SCAN.txt`, `files/receipt.txt`.
Executable acceptance: `bash run.sh` measures the shape capture green and each arm red on its own check alone, and the patch this card asks for is the one named above.
