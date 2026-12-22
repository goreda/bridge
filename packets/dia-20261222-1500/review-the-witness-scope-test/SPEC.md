# review-the-witness-scope-test

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into product source. No patch, no LEDGER row.

Base: gorav unreproducible (the tree this card is cut against is served privately and is not named in this packet); slice digest sha256=cd85efe2b478556897f6001c1e148aedeccd55923a3615ef2a8134fc4702b77a

## Surface

The packet carries the case: files/case.py holds a synthetic mechanism, the acceptance test that is being reviewed, and the defect probe the test is measured against. No private source is needed to answer.

## Question

Does this acceptance test fail when the witness stops printing its scope line, or does it only read the green count and the exit code?

## The probe

`python3 files/case.py --no-scope` injects the defect (the scope line removed). `bash run.sh` runs both directions and prints the two MEASURED lines.

## The claims the answer must settle

- D1: what the test asserts about the witness output (exit code, count, or the scope line)
- D2: whether the missing-scope mutant is caught, and why or why not
- D3: the assertion that would catch it, written as it would appear in the test
- D4: whether a green count without a scope line is a defect in this reading, and why
- D5: what a correct answer must quote from the witness output, and from which line

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-the-witness-scope-test checks=2 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=5 answered=5 failures=0

Acceptance: `bash run.sh` prints the two MEASURED lines and `RECEIPT card=review-the-witness-scope-test checks=2 fail=0`, and `python3 files/check.py files/answers.txt` prints `RECEIPT claims=5 answered=5 failures=0` on the returned answer.
