# review-the-malformed-guards-order

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into product source. No patch, no LEDGER row.

Base: gorav unreproducible (no slice: this card ships none; checked on main at af9e5f9b6: SPEC.md is 2873 B and never moved, the MANIFEST row had written 2872)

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

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-the-malformed-guards-order checks=3 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=9 answered=9 failures=0

## Acceptance

Write one line per claim to files/answers.txt in the form CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>], a settled claim always carrying a file:line citation, and answer the card by returning that file: bash run.sh prints three PASS lines and RECEIPT card=review-the-malformed-guards-order checks=3 fail=0, and python3 files/check.py files/answers.txt prints RECEIPT claims=9 answered=9 failures=0 on the returned answer.

Executable acceptance: the desk runs `bash run.sh` in this packet and its output stands alone: three PASS lines and `RECEIPT card=review-the-malformed-guards-order checks=3 fail=0`, which measures the checker on a complete placeholder answer and on an empty one and proves the checker, not the tree; on the returned `files/answers.txt`, `python3 files/check.py files/answers.txt` prints `RECEIPT claims=9 answered=9 failures=0`.
