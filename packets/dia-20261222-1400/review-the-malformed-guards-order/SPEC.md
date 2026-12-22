# review-the-malformed-guards-order

Kind: review. Read-only: no product source writes, no patch, no LEDGER row, no base commit.

Lab: 1ns. Tree under review: the current main of the gorav package, which the lab can read.

## Surface

Sources/GorAVNativeProbeKit/DemuxerPolicy.swift (evaluate) and Sources/GorAVCore/AdmissionTable.swift (isMalformedName, isMalformedCount, malformedNameRule, malformedCountRule)

## Question

Do the malformed guards run before every rule that reads the same fact, and can any malformed fact still be answered by a container, codec, shape, source-class or scheme rule?

## What a correct answer looks like

The guards in execution order with line numbers; for each of the eight facts the first line that can refuse it; then a verdict, either that no malformed fact reaches a non-malformed rule, or the counterexample input and the line that answers it. Answer also whether a malformed container name masks a scheme refusal for a remote source, and whether the spec wording (before any admission rule reads the facts) requires that order.

## Out of scope

Product behaviour, compile, the caller of evaluate().

## The claims the answer must settle

- F1: container name: the first line that can refuse a malformed container name
- F2: video codec name: the first line that can refuse a malformed video codec name
- F3: audio codec name: the first line that can refuse a malformed audio codec name
- F4: video stream count: the first line that can refuse a negative video count
- F5: audio stream count: the first line that can refuse a negative audio count
- F6: other stream count: the first line that can refuse a negative other count
- F7: subtitle stream count: the first line that can refuse a negative subtitle count
- V1: verdict: no malformed fact reaches a non-malformed rule, or the counterexample input and its line
- V2: masking: whether a malformed container name masks a scheme refusal, and whether the spec requires that order

## Acceptance

Run bash run.sh: it must print three PASS lines and RECEIPT card=review-the-malformed-guards-order checks=3 fail=0, which measures the checker and not the tree. Then write the answer to files/answers.txt, one line per claim:

    CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>]

and run python3 files/check.py files/answers.txt, which must print RECEIPT claims=9 answered=9 failures=0.

A settled claim without a file:line citation is not an answer. A claim the reader could not settle is answered not-settled with the reason, and that is a legitimate answer: this card asks what the tree says, not for a verdict the tree does not support.
