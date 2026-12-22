# review-the-observation-surface-publish-sites

Kind: review. This card is review only: the lab reports a reading, the work is read-only, and nothing is written into product source. No patch, no LEDGER row.

Base: gorav unreproducible (no slice: this card ships none; checked on main at af9e5f9b6: SPEC.md is 2357 B and never moved, the MANIFEST row had written 2356)

## Surface

Sources/GorAVPlaybackCore/ObservationSurface.swift, the product publish sites, and the witness targets speed-observation-tests, load-pause-tests, rate-command-tests, track-observation-tests, chapter-observation-tests

## Question

For every property the surface names, is there exactly one product publish site, and does each property have a witness check?

## What a correct answer looks like

One row per property: the property name and its raw value, the publish site as file:line or an explicit no publish site, and the witness check name or an explicit no check. Then two counts (properties in the surface, properties with both a site and a check) and the list of gaps.

## Out of scope

Behaviour, mpv parity beyond the surface's own cases.

## The claims the answer must settle

- S1: every property the surface names is enumerated with its raw value
- S2: each property has a publish site as file:line, or an explicit no publish site
- S3: each property has a witness check, or an explicit no check
- S4: the two counts: properties in the surface, properties with both a site and a check
- S5: the gap list: properties missing a site, missing a check, or carrying more than one site

## Dispatch

- Command: bash run.sh
- Expected line: RECEIPT card=review-the-observation-surface-publish-sites checks=3 fail=0
- Where the answer goes: files/answers.txt in this packet, returned as one file
- Expected line on the returned answer: RECEIPT claims=5 answered=5 failures=0

## Acceptance

Write one line per claim to files/answers.txt in the form CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>], a settled claim always carrying a file:line citation, and answer the card by returning that file: bash run.sh prints three PASS lines and RECEIPT card=review-the-observation-surface-publish-sites checks=3 fail=0, and python3 files/check.py files/answers.txt prints RECEIPT claims=5 answered=5 failures=0 on the returned answer.

Executable acceptance: the desk runs `bash run.sh` in this packet and its output stands alone: three PASS lines and `RECEIPT card=review-the-observation-surface-publish-sites checks=3 fail=0`, which measures the checker on a complete placeholder answer and on an empty one and proves the checker, not the tree; on the returned `files/answers.txt`, `python3 files/check.py files/answers.txt` prints `RECEIPT claims=5 answered=5 failures=0`.
