# review-the-witness-scope-lines

Kind: review. Read-only: no product source writes, no patch, no LEDGER row, no base commit.

Lab: 1ns. Tree under review: the current main of the gorav package, which the lab can read.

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

## Acceptance

Run bash run.sh: it must print three PASS lines and RECEIPT card=review-the-witness-scope-lines checks=3 fail=0, which measures the checker and not the tree. Then write the answer to files/answers.txt, one line per claim:

    CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>]

and run python3 files/check.py files/answers.txt, which must print RECEIPT claims=7 answered=7 failures=0.

A settled claim without a file:line citation is not an answer. A claim the reader could not settle is answered not-settled with the reason, and that is a legitimate answer: this card asks what the tree says, not for a verdict the tree does not support.
