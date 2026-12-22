# review-the-witness-scope-lines

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into product source. No patch, no LEDGER row.

Base: gorav unreproducible (no slice: this card ships none; checked on main at af9e5f9b6: SPEC.md is 2488 B and never moved, the MANIFEST row had written 2487)

## Surface

Sources/speed-observation-tests/main.swift, Sources/load-pause-tests/main.swift, Sources/rate-command-tests/main.swift, Sources/track-observation-tests/main.swift, Sources/chapter-observation-tests/main.swift, Sources/admission-malformed-tests/main.swift

## Question

Does each witness state its own scope unconditionally on every run, and does any check assert something the witness cannot show?

## What a correct answer looks like

Per witness: the check count, the scope or NOT_RUN line quoted with its line number, and a verdict honest or misleading with the reason. A witness that prints a green count with no scope line is a defect in this reading even when every check passes.

## Out of scope

Running the witnesses, the rig output.

## The claims the answer must settle

- W1: speed-observation-tests: check count, scope line with its line number, verdict
- W2: load-pause-tests: check count, scope line with its line number, verdict
- W3: rate-command-tests: check count, scope line with its line number, verdict
- W4: track-observation-tests: check count, scope line with its line number, verdict
- W5: chapter-observation-tests: check count, scope line with its line number, verdict
- W6: admission-malformed-tests: check count, scope line with its line number, verdict
- W7: verdict: no witness asserts a fact it cannot show, or the check that does

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-the-witness-scope-lines checks=3 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=7 answered=7 failures=0

## Acceptance

Write one line per claim to files/answers.txt in the form CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>], a settled claim always carrying a file:line citation, and answer the card by returning that file: bash run.sh prints three PASS lines and RECEIPT card=review-the-witness-scope-lines checks=3 fail=0, and python3 files/check.py files/answers.txt prints RECEIPT claims=7 answered=7 failures=0 on the returned answer.

Executable acceptance: the desk runs `bash run.sh` in this packet and its output stands alone: three PASS lines and `RECEIPT card=review-the-witness-scope-lines checks=3 fail=0`, which measures the checker on a complete placeholder answer and on an empty one and proves the checker, not the tree; on the returned `files/answers.txt`, `python3 files/check.py files/answers.txt` prints `RECEIPT claims=7 answered=7 failures=0`.
