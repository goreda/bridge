# report-the-malformed-guard-test-borrowed-verdict

Kind: finding. The lab writes a test and returns it. Nothing is written into product source: no patch, no LEDGER row, no edit to the packet.

Base: gorav unreproducible (the tree this card is cut against is served privately and is not named in this packet; slice digest sha256=2b64a4b867cee36e502cc0d7e27789da776522a0f2e2c0b3da9f232d19248341)

## The finding

Behaviour under review: an admission decision refuses a malformed fact by its own malformed rule, not by whichever rule happens to read it next.

The acceptance test that is supposed to guard this behaviour compares the verdict (`got != want`) and never the rule that produced it (`rule != want_rule`). It sits at `files/weak.py:10`, the line `if got != want:                     # ASSERTS`. Everything the defect changes happens in a column that line does not read.

## The mutation it fails to catch

`CASE_MUTANT=names-off` removes the malformed-name guard and leaves every other rule in place, so M1 to M4 are still refused, now by container-not-admitted, video-codec-not-admitted and muxed-audio-profile. Nothing else changes: the case file is otherwise the same bytes.

Measured in this packet: `files/weak.py` is green as written (rc=0) and still green with the mutation injected (rc=0), so the test cannot tell the two versions apart. `bash run.sh` prints both lines and the count of rows that do differ under the mutation, which is how a test that reads the right column would see it.

## The work

Write `answers/test.py`: a test of the same mechanism that is green on the shipped mechanism and red under `CASE_MUTANT=names-off`. It may `import case` (verify.py puts `files/` on the path). It must not read the mutation switch itself: a test that knows which version it runs on proves nothing, and `files/check.py` rejects one that does. State the assertion in the test's own words in a comment above it.

## Dispatch

- Command: `bash run.sh`
- Expected line: `RECEIPT card=report-the-malformed-guard-test-borrowed-verdict checks=3 fail=0`
- Where the answer goes: `answers/test.py`, returned as one file
- Expected line on the returned answer: `RECEIPT as_written_green=yes mutant_caught=yes failures=0`

Executable acceptance: `bash run.sh` prints `RECEIPT card=report-the-malformed-guard-test-borrowed-verdict checks=3 fail=0`, and `python3 files/check.py answers/test.py` prints `RECEIPT as_written_green=yes mutant_caught=yes failures=0`; this card is a report, so no patch is asked for and no product source is touched.
