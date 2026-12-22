# report-the-witness-scope-test-blind-to-scope

Kind: finding. The lab writes a test and returns it. Nothing is written into product source: no patch, no LEDGER row, no edit to the packet.

Base: gorav unreproducible (the tree this card is cut against is served privately and is not named in this packet; slice digest sha256=3b78b68d4dfaac826360c9668fbe8202829aae9706c77b55fee07d6513e8d4d1)

## The finding

Behaviour under review: the witness prints what it did and did not open before it prints a green count.

The acceptance test that is supposed to guard this behaviour compares the green count (`count == len(case.CHECKS)`) and never the scope line that says what the witness did and did not open. It sits at `files/weak.py:13`, the line `ok = count == len(case.CHECKS)          # ASSERTS`. Everything the defect changes happens in a column that line does not read.

## The mutation it fails to catch

`CASE_MUTANT=scope-off` stops the witness printing its scope line while the check count and the exit code stay exactly as they were. Nothing else changes: the case file is otherwise the same bytes.

Measured in this packet: `files/weak.py` is green as written (rc=0) and still green with the mutation injected (rc=0), so the test cannot tell the two versions apart. `bash run.sh` prints both lines and the count of rows that do differ under the mutation, which is how a test that reads the right column would see it.

## The work

Write `answers/test.py`: a test of the same mechanism that is green on the shipped mechanism and red under `CASE_MUTANT=scope-off`. It may `import case` (verify.py puts `files/` on the path). It must not read the mutation switch itself: a test that knows which version it runs on proves nothing, and `files/check.py` rejects one that does. State the assertion in the test's own words in a comment above it.

## Dispatch

- Command: `bash run.sh`
- Expected line: `RECEIPT card=report-the-witness-scope-test-blind-to-scope checks=3 fail=0`
- Where the answer goes: `answers/test.py`, returned as one file
- Expected line on the returned answer: `RECEIPT as_written_green=yes mutant_caught=yes failures=0`

Executable acceptance: `bash run.sh` prints `RECEIPT card=report-the-witness-scope-test-blind-to-scope checks=3 fail=0`, and `python3 files/check.py answers/test.py` prints `RECEIPT as_written_green=yes mutant_caught=yes failures=0`; this card is a report, so no patch is asked for and no product source is touched.
