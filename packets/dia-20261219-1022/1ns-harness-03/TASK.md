# 1ns-harness-03 - a negative corpus for the checker

Cut by the desk at 2026-12-19T10:23:29+0300. Standalone harness task, requested by G1333 and decided by the owner (option a):
the third corpus tests the checker itself, not another subtitle case.

Lab 1ns. Synthetic inputs only: no product source, no real media, no dependency outside the packet.
Platform: Python 3 standard library.

## Scope

Two synthetic fixtures (`mixed.srt`, `mixed.vtt`) and sixteen manifests over them:

- three that must be **accepted**: the good manifest, one with an extra valid row, and one whose
  expected value is a refusal (`refuse`) for an input the rule refuses;
- thirteen that must be **refused with a named reason code**: a row with no spec sentence, an
  unimplemented rule, a missing column, a declared row count that disagrees, a duplicate row id, a
  fixture that is not in the packet, an input that is not in its fixture, a value claimed where the
  rule refuses, a refusal claimed where the rule returns a value, and four wrong values (number,
  cue text, identifier, settings).

The runner asserts on the reason code, never on a printed sentence, so no diagnostic text is
predicted anywhere in this packet. Three structural checks ride along: every case names a code the
checker can emit; a wrong number is a mismatch and not a refusal; the runner measured every case the
corpus names.

## Build and run

    sh run.sh        # or: cd files/harness && python3 run_corpus.py

Expected: `ALL_CHECKS_PASS n=19`.

## What a green run means

The checker refuses the manifests it should refuse, accepts the ones it should accept, and names the
rule it refused on. It does **not** validate any product, and it does not audit whether the packet's
rules are the right reading of SRT or WebVTT: the rules under test are the packet's own. That limit
is the reason this corpus exists - the first two corpora compared expected values against those same
rules, so the checker was its own oracle; here the checker is the thing under test.

## Files

- `files/harness/rules.py`
- `files/harness/check.py`
- `files/harness/run_corpus.py`
- `files/harness/cases/cases.tsv` and the sixteen manifests beside it
- `files/harness/fixtures/mixed.srt`, `files/harness/fixtures/mixed.vtt`
- `files/harness/fixtures.sha256`

## Correction, 2026-12-19 - the manifest row count

The first cut of this packet listed 26 payload rows over 24 files: two `harness/__pycache__/*.pyc`
entries were written by a local run of the corpus, got listed in `MANIFEST.tsv`, and were never in
the tree that carries the packet. `MANIFEST.tsv` now carries 24 rows, one per file that exists, and
`run.sh` runs with `PYTHONDONTWRITEBYTECODE=1` so no cache is written beside the payload again.

`feed.py check-packet` now refuses a packet whose manifest and on-disk payload disagree in either
direction, whose bytes or sha256 disagree, or that carries any entry under `__pycache__` or ending
in `.pyc`. The run verdict is unchanged: `ALL_CHECKS_PASS n=19`.

Return path `returns/1ns-harness-03/`.
