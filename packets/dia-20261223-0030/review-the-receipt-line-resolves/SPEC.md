# review-the-receipt-line-resolves

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into
product source. No patch, no LEDGER row.

Base: bridge 8b22e1e44

Revision reviewed: the bridge's own tree at 8b22e1e44 - the two files this card ships are that tree's own bytes, and
nothing else is needed to answer it.

Not shipped: nothing is withheld. Both files the question needs travel in this packet, and no product source is involved.

## Surface

- `files/gate.py` - 19507 B, sha256 `2cbe28fef419712bdbf4bfbb81e9fe980560e184d3c7de65ece7813a08386bf6` - the receipt gate as the bridge serves it at 8b22e1e44
- `files/receipt-lines.tsv` - 12 lines, sha256 `e09d1c56bceffc4914d61a206b78d1fab757ffc4595533ef2db2de5a3ee91676` - twelve status cells copied unedited from
  `docs/DISPATCH.tsv` at the same commit, one per line, each with the card it belongs to

## Question

For each of the twelve lines: does it name the image it measured in a form the gate in `files/gate.py` resolves, and if
not, which rule would refuse it?

## What a correct answer looks like

One line per claim: resolves or does not, the rule in `files/gate.py` that decides it (named, with the line number in
that file), and for a line that resolves, what the gate compares the reference against. Then the count of lines the gate
would refuse and which they are, and the one line whose reference is private rather than a digest and what the gate does
with it.

## Out of scope

Changing the gate, editing any of the twelve lines, judging whether the work those lines describe actually happened.

## The claims the answer must settle

- R1: line 1 (in2-facade-surface-01): resolves or not, and the rule in files/gate.py that decides it
- R2: line 2 (in2-facade-regen-01): resolves or not, and the rule in files/gate.py that decides it
- R3: line 3 (in2-facade-ledger-01): resolves or not, and the rule in files/gate.py that decides it
- R4: line 4 (1ns-harness-17): resolves or not, and the rule in files/gate.py that decides it
- R5: line 5 (report-what-cleanup-left): resolves or not, and the rule in files/gate.py that decides it
- R6: line 6 (implement-hls-state-recovery): resolves or not, and the rule in files/gate.py that decides it
- R7: line 7 (implement-recoverable-fence-refusal): resolves or not, and the rule in files/gate.py that decides it
- R8: line 8 (report-what-cleanup-left): resolves or not, and the rule in files/gate.py that decides it
- R9: line 9 (199bx-standing-queues): resolves or not, and the rule in files/gate.py that decides it
- R10: line 10 (199by-standing-queues): resolves or not, and the rule in files/gate.py that decides it
- R11: line 11 (COUNTING-RUNNER.md): resolves or not, and the rule in files/gate.py that decides it
- R12: line 12 (README): resolves or not, and the rule in files/gate.py that decides it
- V1: how many of the twelve lines the gate would refuse, and which
- V2: the line whose reference is private rather than a digest, and what the gate does with it

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-the-receipt-line-resolves checks=3 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=14 answered=14 failures=0

## Acceptance

Write one line per claim to files/answers.txt in the form CLAIM <id> verdict=<settled|not-settled|not-applicable>
evidence=<file:line[;file:line]> [reason=<text>], a settled claim always carrying a file:line citation, and answer the
card by returning that file: `bash run.sh` prints three PASS lines and `RECEIPT card=review-the-receipt-line-resolves checks=3 fail=0`, and
`python3 files/check.py files/answers.txt` prints `RECEIPT claims=14 answered=14 failures=0` on the returned answer.
Executable acceptance: the desk runs `bash run.sh` in this packet and its output stands alone: three PASS lines and `RECEIPT card=review-the-receipt-line-resolves checks=3 fail=0`, which measures the checker on a complete placeholder answer and on an empty one and proves the checker, not the reading; on the returned `files/answers.txt`, `python3 files/check.py files/answers.txt` prints `RECEIPT claims=14 answered=14 failures=0`, and it refuses an answer that leaves a claim unanswered, gives a verdict the card does not name, or cites a path the card does not declare or a line outside the count it declares.
