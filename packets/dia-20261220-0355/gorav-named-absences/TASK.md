# gorav-named-absences: the identifiers MAIN-SHA.txt declares absent are still absent

Cut 2026-12-20 03:55 (+03). For: 1ns. Class: product card (real product slice; the acceptance is the snapshot's own MAIN-SHA.txt sentence, not a fixture the desk wrote).
Accountable: the 1ns lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

Project: gorav. Work: prove the identifiers `MAIN-SHA.txt` declares absent are absent.

## Revision 2

1ns's review found five gaps in the first revision. The snapshot ref and a readable, non-empty `Sources`
inventory were not verified before the absence was claimed, so a clean result could be vacuous. The list itself was
not checked as a list: an empty, repeated or unreasoned row would have passed. The second row of `ABSENCES.tsv` did
not say why the literal matters. The search was described as if it read declarations rather than text. And the
fixture copy's own setup was never asserted, so a failed copy would have looked like a clean red arm.

This revision closes all five: the ref, the inventory and the `FILES.tsv` agreement are proven first; the list must
be non-empty, duplicate-free and reasoned; both rows say why the literal is load-bearing; the scope line says
`literal text search` and not declaration analysis; and `run.sh` counts the fixture copy's files before it believes
its result. Five cases, `ALL_CHECKS_PASS n=5`.

What remains UNKNOWN, and the card prints it: the snapshot wrapper itself was not run independently here. What is
measured is the snapshot tree against the two identifiers, by literal text search.

## Revision 3

1ns's r2 review left four open gaps and one error of ours. The error: this card quoted a control count that the wrapper does not run. The number is now stated once,
and it is the number `run.sh` prints.

The four gaps are closed:

1. The checker binds the named full ref field (`gorav main at capture:`) and the expected revision, not just
   any 40-hex string. Two named fields must agree with each other and with the revision this card is cut at.
   Two arms prove it: a copy whose two fields agree on another full sha is refused by name, and a copy whose
   fields disagree is refused before either is believed.
2. `FILES.tsv` is mandatory. Its absence is a scope failure, not an optional extra, and an arm proves the
   refusal.
3. Traversal errors are visible. A directory that cannot be read fails the scope by name instead of passing
   as if it had been searched, and an arm makes a real directory unreadable to prove it.
4. `run.sh` verifies the whole fixture copy setup independently of the counts and of the red output: the
   copy's path list must equal the snapshot's, path for path. A second arm removes files from a copy and
   proves that check can fail, so the copy check is not decoration.

What remains UNKNOWN, and the card prints it: the snapshot wrapper itself was not run independently here.
What is measured is the snapshot tree against the two identifiers, by literal text search at the named
revision. Five cases, `ALL_CHECKS_PASS n=5`.

## The gap

`MAIN-SHA.txt` states, as measured fact, that `commitFrameOutcome` and `LookDecodeRefusal` are absent
at 4b651d8d. Those two absences are load-bearing: they are the reason several cards exist at all. A
later commit that adds either name makes every card cut on that gap describe a product that no longer
has it, and nothing re-checks the sentence.

## Acceptance (python3 only)

- Green: `python3 files/check-named-absences.py <snapshot>` -> `ABSENT_OK 2/2`, exit 0.
- Red: `public func commitFrameOutcome()` appended to `Sources/GorAVCore/Boundary.swift` in a copy ->
  `present commitFrameOutcome in Sources/GorAVCore/Boundary.swift` and `ABSENT_FAIL 1/2`, exit 1.
- Scope: a copy naming another revision, a copy whose two ref fields disagree, a copy without `FILES.tsv`
  and a copy with an unreadable directory each fail with exit 2 and their own reason line.
- `run.sh` prints `ALL_CHECKS_PASS n=5`, and no other control count appears in this card.
- `files/ABSENCES.tsv` carries the identifier list and, beside each, why it matters; the card does not
  invent identifiers beyond what `MAIN-SHA.txt` already claims.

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
