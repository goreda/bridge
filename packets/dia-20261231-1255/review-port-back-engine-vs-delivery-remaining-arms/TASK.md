# review-port-back-engine-vs-delivery — the arms the partial return did not measure

Cut 2026-12-31 12:55 +03 by the croupier seat, from main's decision of 12:51: the partial verdict on
`review-port-back-engine-vs-delivery` is NOT accepted, because the card asks whether the port-back closed the difference
between the engine end and the delivery slice, and the returned answer covers three of eleven files.

## Where the partial came from, and what it actually measured

`returns/review-port-back-engine-vs-delivery/RETURN.md` keeps the 1ns return verbatim (received 2026-12-30 17:10 +03;
DISPATCH row `returned partial(5)`, `return_kind=review`). What it measured, and it stands:

- three files carry a byte-identical engine end `d5722e46` and delivery slice `53034522` (3/3);
- inventory and decoder use the same second-commentary-rule reading in those files;
- the new archive is 155,262 bytes, sha256 `fe19a8172fc29e80cc95d84f3150493313fea17f11c5fa4cff664e57615e827d`,
  manifest 6/6, internal checks 9/9.

Do not re-derive any of that. It was measured, and a second run of the same three files answers nothing new.

## The two arms

**Arm A — build the delivery slice at the return's sha, and write the build arm.** The return says `build NOT_RUN`, and a
`NOT_RUN` build on a delivered slice is a hole, not a boundary. Building it closes three of the named gaps at once - the
other eight files, the 25 hunks, and the whole tree - because all three are read through the same compiled slice. The
line this arm must leave names the command, the sha it built, and its exit code; a build that is described but not run
is the thing this arm exists to refuse.

**Arm B — the first delivery copy and `fc4ab1ec` enter the packet.** Without that copy the question the card asks cannot
be asked at all: "did the port-back close the difference to its first delivery copy" needs the copy. The return says
plainly that the copy and `fc4ab1ec` are not in the packet, so this arm is an artifact request, not a measurement. The
desk asks 1ns for it over i2i; the lab does not go looking for it in a tree that does not carry it.

## Acceptance

The acceptance of `packets/dia-20261231-1255/review-port-back-engine-vs-delivery-remaining-arms/`, both arms and
nothing less: **the build arm green at the return's sha, and the first delivery copy present in this packet.** Until both are in, this card is not written `nothing-to-land` - a `nothing-to-land` over a partial answer is
the sentence that ends the question without answering it.

## What stays exactly as it is

The return's seventh line - "commit order, sender's record, no independent repository read" - is a statement about a
source, not a measurement. This card does not try to close it and a reader should not read its presence as an open arm.

## What this card does not ask for

- No re-measurement of the 3/3 byte identity.
- No macOS runtime claim: `runtime behaviour on macOS NOT_RUN` sits behind Arm A, and a Linux build does not answer it.
- No product change. `acceptance` on the ledger row stays `nothing-to-land` until the acceptance above is met, and then
  it is the desk's to change, not the lab's.

delivers: the build arm's command and its exit code at the return's sha, plus the first delivery copy and
`fc4ab1ec` as bytes in this packet; from the 1ns lab over i2i, requested by the desk on 2026-12-31.
