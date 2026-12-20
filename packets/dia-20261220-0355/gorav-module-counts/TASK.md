# gorav-module-counts: the per-module counts and the total MAIN-SHA.txt claims, recounted

Cut 2026-12-20 03:55 (+03). For: 1ns. Class: product card (real product slice; the acceptance is the snapshot's own MAIN-SHA.txt sentence, not a fixture the desk wrote).
Accountable: the 1ns lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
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

## Revision 3

1ns's r2 review left three open gaps and one error of ours. The error: this card quoted a control count that the wrapper does not run. The number is now stated once,
and it is the number `run.sh` prints.

The three gaps are closed:

1. `FILES.tsv` is mandatory. Its absence is a scope failure, and an arm proves the refusal.
2. The comparison is a path set, not a count: missing and extra paths are named one by one. An arm swaps one
   real path for a path that is not on disk, so the count is unchanged and only a set comparison can see it.
3. The total comes from the inventory on disk, not from the declared module list. An arm adds a file outside
   every module, which leaves all five module counts right; a total read from the module list would pass, and
   this one reports `total mismatch 150 != 149`.

What remains UNKNOWN, and the card prints it: the snapshot wrapper itself was not run independently here.
What is measured is the tree against the five module counts and the one total. Five cases,
`ALL_CHECKS_PASS n=5`.

## The gap

`snapshots/main-bytes/gorav-4b651d8d-modules/MAIN-SHA.txt` names five modules with counts
(102 / 22 / 5 / 3 / 17) and "149 files in total". `FILES.tsv` lists 149 paths, so the total has a
second witness; the per-module breakdown has none. A module that gains or loses a file keeps the
breakdown wrong, and the breakdown is what a cutter reads to decide which module a card touches.

## Acceptance (python3 only)

- Green: `python3 files/check-module-counts.py <snapshot>` -> `COUNTS_OK 5/5 modules, 149 files total`, exit 0.
- Red: one empty `.swift` added to `Sources/GorAVCore` in a copy -> `count mismatch GorAVCore 23 != 22`
  and `total mismatch 150 != 149`, exit 1.
- Scope: a copy without `FILES.tsv`, a copy whose manifest swaps a path at an unchanged count, and a copy
  with one file added outside every module each fail with their own reason line.
- `run.sh` prints `ALL_CHECKS_PASS n=5`, and no other control count appears in this card.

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
