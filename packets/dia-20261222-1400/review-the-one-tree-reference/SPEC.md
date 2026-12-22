# review-the-one-tree-reference

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into product source. No patch, no LEDGER row.

Base: gorav unreproducible (no slice: this card ships none; checked on main at af9e5f9b6: SPEC.md is 2193 B and never moved, the MANIFEST row had written 2192)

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

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-the-one-tree-reference checks=3 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=5 answered=5 failures=0

## Acceptance

Write one line per claim to files/answers.txt in the form CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>], a settled claim always carrying a file:line citation, and answer the card by returning that file: bash run.sh prints three PASS lines and RECEIPT card=review-the-one-tree-reference checks=3 fail=0, and python3 files/check.py files/answers.txt prints RECEIPT claims=5 answered=5 failures=0 on the returned answer.

Executable acceptance: the desk runs `bash run.sh` in this packet and its output stands alone: three PASS lines and `RECEIPT card=review-the-one-tree-reference checks=3 fail=0`, which measures the checker on a complete placeholder answer and on an empty one and proves the checker, not the tree; on the returned `files/answers.txt`, `python3 files/check.py files/answers.txt` prints `RECEIPT claims=5 answered=5 failures=0`.
