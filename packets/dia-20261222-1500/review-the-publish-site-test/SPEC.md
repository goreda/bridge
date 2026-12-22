# review-the-publish-site-test

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into product source. No patch, no LEDGER row.

Base: gorav unreproducible (the tree this card is cut against is served privately and is not named in this packet); slice digest sha256=b934204b144356b7f631769d04843e3bc9f5f372edaa43768f99e723011fb011

## Surface

The packet carries the case: files/case.py holds a synthetic mechanism, the acceptance test that is being reviewed, and the defect probe the test is measured against. No private source is needed to answer.

## Question

Does this acceptance test fail when a property gains a second publish site, or does it only check that a site exists?

## The probe

`python3 files/case.py extra=chapter` injects the defect (a second publish site added for chapter). `bash run.sh` runs both directions and prints the two MEASURED lines.

## The claims the answer must settle

- C1: what the test asserts about the number of publish sites per property
- C2: whether the second-site mutant is caught, and why or why not
- C3: the assertion that would catch it, written as it would appear in the test
- C4: whether the test also checks the witness side, and what is missing there
- C5: which surface properties the fixture omits, if any, and what that hides

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-the-publish-site-test checks=2 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=5 answered=5 failures=0

Acceptance: `bash run.sh` prints the two MEASURED lines and `RECEIPT card=review-the-publish-site-test checks=2 fail=0`, and `python3 files/check.py files/answers.txt` prints `RECEIPT claims=5 answered=5 failures=0` on the returned answer.
