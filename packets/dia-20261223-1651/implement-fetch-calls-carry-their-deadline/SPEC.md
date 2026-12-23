# implement-fetch-calls-carry-their-deadline

Project: the reader app the middots lab works in. Kind: change - two call sites gain a bound they do not have.

Base: private unreproducible (no slice: the file content travels in the private assignment)

The ask: the app makes its network calls from the reader's own code. Most of them carry a deadline. Two do not: if the peer
stalls, those two wait until the platform gives up, and the caller cannot cancel them when the view they belong to goes
away. Give those two a bound of their own, and leave the calls that already carry one exactly as they are.

The two halves of the acceptance, and why both:

1. A signal alone is not a deadline. If the call is only cancelled when the view tears down, a call made by a view that stays
   open still waits for the peer forever, which is the defect. So each of the two calls must end on its own after a bounded
   wait, with nothing tearing down.
2. The caller cancels the same bound when the view goes away. A second, unrelated cancellation is not this change.

A return that shows one half is not a return on this card. The calls that already carry a deadline keep theirs - a change
that re-times them has not done the work.

## The question this card answers

do the two calls that carry no deadline end on their own after a bounded wait, does the caller cancel the same bound when the
view goes away, and do the calls that already carry a deadline keep theirs?

## What the return delivers

A patch to the file the private assignment names, plus one LEDGER row. The private assignment carries the file content the
question needs and the base it was read at; this packet names no path, no line and no value from it.

## What the capture must carry

One `EVIDENCE n=` line, the `CLAIM` fields `files/claim-fields.txt` names, and one `CHECK name=<name> result=PASS` line per
check the return ran. The values in this packet are invented and state the shape of a return, not a measurement.

## What the packet carries

`files/claim-fields.txt`, `files/check.py`, `files/fixtures/`, `files/arms.tsv`, `files/mutate.py`, `files/dependencies.txt`,
`files/SECRET-SCAN.txt`, `files/receipt.txt`.

Executable acceptance: `bash run.sh` measures the fixture capture green and each arm red on its own check alone, and the
return is a patch that gives the two calls a bound of their own plus one LEDGER row.
