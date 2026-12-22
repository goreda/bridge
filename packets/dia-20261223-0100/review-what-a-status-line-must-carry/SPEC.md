# review-what-a-status-line-must-carry

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into
product source. No patch, no LEDGER row.

Base: bridge 87b904e00

Revision reviewed: the bridge's own tree at 87b904e00 - the three files this card ships are that tree's own bytes, and
nothing else is needed to answer it.

Not shipped: the 0030 answer itself. It is the lab's own return, held privately and never published - the card names it by
file name and sha256 instead. Nothing else is withheld: the gate and the twelve lines are in the packet, and the claims are
answerable from those two files alone.

## Surface

- `files/gate.py` - 19507 B, sha256 `2cbe28fef419712bdbf4bfbb81e9fe980560e184d3c7de65ece7813a08386bf6` - the receipt gate as the bridge serves it at 87b904e00
- `files/receipt-lines.tsv` - 12 lines, sha256 `e09d1c56bceffc4914d61a206b78d1fab757ffc4595533ef2db2de5a3ee91676` - the same twelve status cells the 0030 card carried,
  copied unedited from `docs/DISPATCH.tsv`, one per line, each with the card it belongs to
- the 0030 answer (`answers.txt` from the 0030 card) - 5547 B, sha256 `a6bd911336636e3b2c338f0e69e18e4620c36de3cf4391b0837b06b94723b4a2` - NOT shipped: it is the lab's return,
  held privately. The card names it so a reader knows what the earlier finding was and can ask for it, and it is not needed
  to answer this card. Its finding is narrower than a verdict on the original lines: it says what these extracts cannot carry, not
  that the work they describe did not happen. Read it that way.

## Question

What must a status line carry for the gate in `files/gate.py` to resolve the image it measured, and which of the twelve
lines can be repaired by adding that, as against re-taken because the record itself does not hold it?

## What a correct answer looks like

The required fields named, each with the rule in `files/gate.py` that requires it and that rule's line number; the
corroborating field the private-reference lines omit; then, for each group of four lines, repairable or re-taken with the
reason taken from what the packet holds; then one sentence a desk can apply to the next status line it writes.

## Out of scope

Editing the gate or the twelve lines, judging whether the work those lines describe happened, and the original gate run -
this card is about the status lines, not about the run.

## The claims the answer must settle

- S1: the fields a status line must carry for the gate to resolve the image, each named with the rule in files/gate.py that requires it
- S2: the corroborating field the private-reference lines omit, and the rule that needs it
- S3: for lines 1-4 (status-only or truncated): repairable by adding what is missing, or must be re-taken, and why from the packet's own files
- S4: for lines 5-8 (private references): repairable or must be re-taken, and why
- S5: for lines 9-12: whether any repair applies at all, and why not
- S6: the one-line rule the ledger should follow from now on, stated so another desk can apply it without this card
- V1: how many of the twelve are repairable from what this packet holds, and which

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-what-a-status-line-must-carry checks=3 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=7 answered=7 failures=0

## Acceptance

Write one line per claim to files/answers.txt in the form CLAIM <id> verdict=<settled|not-settled|not-applicable>
evidence=<file:line[;file:line]> [reason=<text>], a settled claim always carrying a file:line citation, and answer the
card by returning that file: `bash run.sh` prints three PASS lines and `RECEIPT card=review-what-a-status-line-must-carry checks=3 fail=0`, and
`python3 files/check.py files/answers.txt` prints `RECEIPT claims=7 answered=7 failures=0` on the returned answer.
Executable acceptance: the desk runs `bash run.sh` in this packet and its output stands alone: three PASS lines and `RECEIPT card=review-what-a-status-line-must-carry checks=3 fail=0`, which measures the checker on a complete placeholder answer and on an empty one and proves the checker, not the reading; on the returned `files/answers.txt`, `python3 files/check.py files/answers.txt` prints `RECEIPT claims=7 answered=7 failures=0`, and it refuses an answer that leaves a claim unanswered, gives a verdict the card does not name, or cites a path the card does not declare or a line outside the count it declares.
