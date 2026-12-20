# gorav-module-counts: the per-module counts and the total MAIN-SHA.txt claims, recounted

Cut 2026-12-20 03:55 (+03). For: 1ns. Class: product card (real product slice; the acceptance is the snapshot's own MAIN-SHA.txt sentence, not a fixture the desk wrote).
Accountable: the 1ns lane lead (relayed by main).
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

Project: gorav. Work: prove the per-module file counts and the total `MAIN-SHA.txt` claims.

## Revision 2

1ns's review found four gaps in the first revision. The total was only checked if the prose happened to carry one,
instead of being a required single claim printed in the receipt. Module lines were not proven unique, so a module
counted twice would have passed. The inventory was not measured independently of the claim it checks. And the
positive total never appeared in the receipt, only the mismatch did.

This revision closes all four: exactly one total claim is required and printed (`TOTAL 149 files, claimed 149`),
duplicate module lines fail the scope, the `Sources` inventory is counted on disk and compared with `FILES.tsv`
before any count is compared, and the receipt carries the positive total. The red arm now keeps the copy's manifest
consistent with the added file, so it exercises the claimed breakdown rather than the scope gate. Five cases,
`ALL_CHECKS_PASS n=5`.

What remains UNKNOWN, and the card prints it: the snapshot wrapper itself was not run independently here. What is
measured is the tree against the five module counts and the one total.

## The gap

`snapshots/main-bytes/gorav-4b651d8d-modules/MAIN-SHA.txt` names five modules with counts
(102 / 22 / 5 / 3 / 17) and "149 files in total". `FILES.tsv` lists 149 paths, so the total has a
second witness; the per-module breakdown has none. A module that gains or loses a file keeps the
breakdown wrong, and the breakdown is what a cutter reads to decide which module a card touches.

## Acceptance (python3 only)

- Green: `python3 files/check-module-counts.py <snapshot>` -> `COUNTS_OK 5/5 modules, 149 files total`, exit 0.
- Red: one empty `.swift` added to `Sources/GorAVCore` in a copy -> `count mismatch GorAVCore 23 != 22`
  and `total mismatch 150 != 149`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=2`.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is the checker, its data file, `files/pins.tsv` if the card carries one, and
`run.sh`; no product file and no product bytes travel with it.

- Every answer is backed by a printed line and an exit status.
- The compile status is stated for the tree you read, when the card touches compiled code.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
