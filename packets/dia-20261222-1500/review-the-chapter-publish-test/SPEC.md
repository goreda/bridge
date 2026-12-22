# review-the-chapter-publish-test

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into product source. No patch, no LEDGER row.

Base: gorav unreproducible (the tree this card is cut against is served privately and is not named in this packet); slice digest sha256=90d07a6830c70bee82323e35ac43eae5418baef2f39d211c89f364445681d07d

## Surface

The packet carries the case: files/case.py holds a synthetic mechanism, the acceptance test that is being reviewed, and the defect probe the test is measured against. No private source is needed to answer.

## Question

Does this acceptance test fail when the chapter observation is published before the commit proof, or does it only look at the returned outcome?

## The probe

`python3 files/case.py publish_on=seek` injects the defect (publish moved before the commit proof). `bash run.sh` runs both directions and prints the two MEASURED lines.

## The claims the answer must settle

- B1: what the test asserts about publication (the returned outcome, or the published value)
- B2: whether the publish-before-commit mutant is caught, and by which row
- B3: the row that would catch it if the assertion were tightened, written as it would appear
- B4: whether any row exercises a publish that must NOT happen (P2 to P5), and what each proves
- B5: what the test cannot show at all, even when green

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-the-chapter-publish-test checks=2 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=5 answered=5 failures=0

Acceptance: `bash run.sh` prints the two MEASURED lines and `RECEIPT card=review-the-chapter-publish-test checks=2 fail=0`, and `python3 files/check.py files/answers.txt` prints `RECEIPT claims=5 answered=5 failures=0` on the returned answer.
