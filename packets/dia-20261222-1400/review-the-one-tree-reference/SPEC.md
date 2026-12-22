# review-the-one-tree-reference

Kind: review. Read-only: no product source writes, no patch, no LEDGER row, no base commit.

Lab: 1ns. Tree under review: the current main of the gorav package, which the lab can read.

## Surface

the source files of the package the lab compiles, set against the files a second tree carries

## Question

Would a file that only one tree references break a build that does not carry it, and how would a reader tell before the build says so?

## What a correct answer looks like

For at least three files the reader selects, the referencing file:line (or an explicit not referenced) and a verdict needed or inert; then the rule the reader would use to decide the rest, stated so another reader could apply it, and whether the sample is representative and why. The reader chooses the files; the card names none of them.

## Out of scope

Changing either tree, product behaviour, any list of which files differ.

## The claims the answer must settle

- R1: the first file the reader selects: referencing file:line or not referenced, and a verdict
- R2: the second file, same shape
- R3: the third file, same shape
- R4: the rule the reader would use to decide the remaining files, stated so another reader could apply it
- R5: whether the sample is representative, and why

## Acceptance

Run bash run.sh: it must print three PASS lines and RECEIPT card=review-the-one-tree-reference checks=3 fail=0, which measures the checker and not the tree. Then write the answer to files/answers.txt, one line per claim:

    CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>]

and run python3 files/check.py files/answers.txt, which must print RECEIPT claims=5 answered=5 failures=0.

A settled claim without a file:line citation is not an answer. A claim the reader could not settle is answered not-settled with the reason, and that is a legitimate answer: this card asks what the tree says, not for a verdict the tree does not support.
