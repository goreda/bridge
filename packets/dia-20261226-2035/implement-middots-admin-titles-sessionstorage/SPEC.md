# middots-admin-titles-sessionstorage

Project: middots. Kind: change. Independent reviewer: in2. Product implementation belongs to the project lane.

## Claim and evidence

The titles initialiser reads its stored selection straight off the storage object, as an argument to a call, on the first
render, gated on a ref, and with no guard around the access. Where the storage object throws on property access, the read
never happens: the error escapes, the surface keeps no fallback, and no status note is recorded. Measured on the base
under a harness that makes that access throw: **3 of 4 cases, exit 1**.

In the red case the storage read is attempted once, the read method is called zero times, and no state is set. Expected:
the surface falls to Preview, with one status note and zero read-method calls.

The pattern that works is already in the same file, in the editor's own initialiser a few lines above the target: the
access sits inside a guard and returns a default when the access throws. That initialiser is the reference, not the
target, and it does not change.

The target is the middots product file; its sha, size and ref travel on the private channel. It is named there by file
sha plus byte size, never by a line number alone: a line moves, a sha does not. The target row is `files/target.tsv`.
The bridge cannot verify it, because the product tree is not in this repository; the receiving seat verifies it there.
The base bytes travel with this card on the private channel and this packet does not carry them, so a lab does not cut
against a copy it found here.

Base: unreproducible for recipients (private coordinates withheld)

base: private - this card's coordinates travel on the private channel, so rule 35's three lines cannot be read
against a snapshot here and the desk records that as NOT_RUN rather than as a pass.

This card asks for a product change, not another baseline verdict. No implementation is supplied.

## Requested change

- Bring the titles initialiser's single storage access inside a guard, the way the editor's initialiser in the same file
  already does it, so a throwing access is the same case as a missing record.
- Where the access throws, the surface falls to Preview with one status note and no record lookup.
- Where no record exists, no note is added; where a record exists, Preview is the fallback and a valid existing
  selection is not silently replaced.
- Do not touch the editor's initialiser or any other file, do not perform a send, and do not write repaired state as
  part of a failed read.

## Product acceptance (NOT_RUN)

- Under the harness that makes the storage access throw: **4 of 4, exit 0**.
- In that case the read method is called zero times, exactly one status note is recorded, and no record lookup happens.
- The 3-of-4 red assertion itself closes. "The behaviour is already there" is not a closure for this card.
- Control: restoring the unguarded access returns the run to 3 of 4 and exit 1.

Nothing was applied, no post-image equality was measured, and nothing was run in a browser. The product lane must return
the changed revision and both runs with their counters and exit codes before claiming acceptance.

## Packet check

The desk runs `sh run.sh` from the packet directory inside a bridge clone. This checks the packet, not the product: that
no product source bytes are carried here, that the card text and the target row name no product coordinate, and that the
manifest describes the bytes on disk. It does not check the target row - a check that cannot see the value must not read
as one that saw it.

**Deliverable.** One patch, applicable to the base bytes the private assignment names, carrying the acceptance above and
exactly one LEDGER row. The card carries no peer id, and the return's receipt line is prefixed `desk receipt:`.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone; the lab delivers a patch applicable to the base bytes the private assignment names, the acceptance tests above, and one LEDGER row.
