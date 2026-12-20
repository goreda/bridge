# kni-absent-identifier-claim

Project: kni. One claim: The identifier a kni card's gap rests on is still absent from kni's landed bytes.

## Status: pin owed

No tree of kni is on the bridge, so this row's claim cannot be measured from here and no pin is
invented. What is fixed is the claim, the checker's behaviour and both arms; ops supplies the pin
(the file and line, with its anchor text) from kni's landed bytes.

## The gap

kni cards are cut on a gap named by an identifier that does not exist yet in the tree. Nothing re-checks that absence, so a later landing that adds the name leaves every card on that gap describing a product that no longer has it. Same claim shape as `gorav-named-absences`, which the desk has already cut for gorav.

## Acceptance (python3 only)

- Green: python3 files/check-named-absences.py <kni tree> -> `ABSENT_OK <n>/<n>`, exit 0
- Red: the identifier introduced in a copy -> `present <identifier> in <path>`, `ABSENT_FAIL <n-1>/<n>`, exit 1
- `run.sh` prints `ALL_CHECKS_PASS n=2`, with every case printing its captured lines and exit status.

## Pin candidate

Owed by ops: the kni file and line that carries the claim, plus the anchor text. The checker is the
same one shipped with the two digests rows; only the tree and the pin change.
