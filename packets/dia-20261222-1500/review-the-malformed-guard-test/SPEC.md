# review-the-malformed-guard-test

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into product source. No patch, no LEDGER row.

Base: gorav unreproducible (the tree this card is cut against is served privately and is not named in this packet); slice digest sha256=66a7b87de40c92c31f68653e49d1919b901b475fa326b567143ec949abf78b15

## Surface

The packet carries the case: files/case.py holds a synthetic mechanism, the acceptance test that is being reviewed, and the defect probe the test is measured against. No private source is needed to answer.

## Question

Can this acceptance test tell a malformed fact refused by its own rule from the same fact refused by whichever rule happens to read it next?

## The probe

`python3 files/case.py guards=none` injects the defect (all guards removed). `bash run.sh` runs both directions and prints the two MEASURED lines.

## The claims the answer must settle

- A1: what the test asserts about a refusal (verdict only, or verdict and rule)
- A2: the mutant the test still passes (name the probe and the rows)
- A3: the mutant the test catches, and why it catches that one
- A4: the one assertion that would close the gap, written as it would appear in the test
- A5: whether the ten rows cover both malformed shapes (empty and whitespace-only) and both count signs

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-the-malformed-guard-test checks=2 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=5 answered=5 failures=0

Acceptance: `bash run.sh` prints the two MEASURED lines and `RECEIPT card=review-the-malformed-guard-test checks=2 fail=0`, and `python3 files/check.py files/answers.txt` prints `RECEIPT claims=5 answered=5 failures=0` on the returned answer.
