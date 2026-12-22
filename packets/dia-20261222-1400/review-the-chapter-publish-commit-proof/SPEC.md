# review-the-chapter-publish-commit-proof

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into product source. No patch, no LEDGER row.

Base: gorav unreproducible (no slice: this card ships none; checked on main at af9e5f9b6: SPEC.md is 2261 B and never moved, the MANIFEST row had written 2260)

## Surface

Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift (navigateChapter) and Sources/GorAVPlaybackCore/ChapterObservation.swift

## Question

Is there any path where the chapter observation is published although the seek did not commit, the session was torn down or replaced, or a superseding seek ran?

## What a correct answer looks like

The guard clauses in order with line numbers, the publish line, and a verdict, either that the publish is dominated by the commit proof or a named path that reaches the publish without it. State also whether the published index is the committed chapter read from the inventory rather than a pre-seek guess.

## Out of scope

Mac compile, runtime behaviour.

## The claims the answer must settle

- G1: the guard clauses in order, each with its line number
- G2: the publish line, with its line number
- G3: verdict: the publish is dominated by the commit proof, or a named counterexample path
- G4: the published index is the committed chapter from the inventory, not a pre-seek guess
- G5: the teardown, replacement and superseding-seek paths, each named with its line

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-the-chapter-publish-commit-proof checks=3 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=5 answered=5 failures=0

## Acceptance

Write one line per claim to files/answers.txt in the form CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>], a settled claim always carrying a file:line citation, and answer the card by returning that file: bash run.sh prints three PASS lines and RECEIPT card=review-the-chapter-publish-commit-proof checks=3 fail=0, and python3 files/check.py files/answers.txt prints RECEIPT claims=5 answered=5 failures=0 on the returned answer.

Executable acceptance: the desk runs `bash run.sh` in this packet and its output stands alone: three PASS lines and `RECEIPT card=review-the-chapter-publish-commit-proof checks=3 fail=0`, which measures the checker on a complete placeholder answer and on an empty one and proves the checker, not the tree; on the returned `files/answers.txt`, `python3 files/check.py files/answers.txt` prints `RECEIPT claims=5 answered=5 failures=0`.
