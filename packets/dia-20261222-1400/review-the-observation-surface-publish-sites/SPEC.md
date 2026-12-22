# review-the-observation-surface-publish-sites

Kind: review. Read-only: no product source writes, no patch, no LEDGER row, no base commit.

Lab: 1ns. Tree under review: the current main of the gorav package, which the lab can read.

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

## Acceptance

Run bash run.sh: it must print three PASS lines and RECEIPT card=review-the-observation-surface-publish-sites checks=3 fail=0, which measures the checker and not the tree. Then write the answer to files/answers.txt, one line per claim:

    CLAIM <id> verdict=<settled|not-settled|not-applicable> evidence=<file:line[;file:line]> [reason=<text>]

and run python3 files/check.py files/answers.txt, which must print RECEIPT claims=5 answered=5 failures=0.

A settled claim without a file:line citation is not an answer. A claim the reader could not settle is answered not-settled with the reason, and that is a legitimate answer: this card asks what the tree says, not for a verdict the tree does not support.
