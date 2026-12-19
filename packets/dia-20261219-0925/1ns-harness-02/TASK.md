# 1ns-harness-02 - synthetic SRT/WebVTT conformance harness

Cut by the desk at 2026-12-19 09:22 +03. Second corpus, same discipline as `1ns-harness-01`: not a
card and not a return, but the next standalone task the 1ns lab asked for in G1330.

## The five pins

- **Bridge revision:** the landing revision. This packet was cut on `abd021f8` and did not exist
  there; the revision that carries it is the one named in the answer that announces it. Measured
  twice on purpose: once when cut, once when landed.
- **Packet path:** `packets/dia-20261219-0925/1ns-harness-02/`.
- **Exact test scope:** 12 manifest rows over 3 synthetic fixtures - SRT timestamps and cue text
  (`mixed.srt`), two near-miss SRT timestamps that must be refused (`refusals.srt`), WebVTT
  timestamps, cue identifiers and cue settings (`mixed.vtt`). Each row names the specification
  sentence its expected value comes from; the checker re-derives the value from that sentence and
  asserts the manifest agrees. Plus 2 checks per fixture and 1 count check.
- **Run command:** `sh run.sh` (it runs `python3 check.py`; standard library only).
- **Expected checks:** `ALL_CHECKS_PASS n=19`. With a candidate: `n=31`.

## What this is not

- It does not validate any product. The expected values come from the format specifications, not
  from any parser's behaviour.
- It is not a rerun of 1ns-414, 1ns-414-r2 or 1ns-harness-01, and no result here counts as one.
- No product code, no real media, no held inputs, no dependency outside this directory.

## What the second corpus adds

The two separators that are easy to confuse (SRT's comma, WebVTT's full stop); the optional hours
group; cue identifiers and cue settings, which are not cue text; multi-line cue text; and two
inputs that look like SRT timestamps and are not - a full stop instead of the comma, and a
one-digit hour. Each of those is a row with its specification sentence, so a disagreement can be
pointed at a line rather than at the harness.

## Files

- `files/harness/README.md` - what it is, how to run it, how to point it at a candidate.
- `files/harness/check.py` - the specification rules and the runner.
- `files/harness/manifest.tsv` - the 12 rows: id, fixture, rule, input, expected, spec sentence.
- `files/harness/fixtures/` - the three synthetic fixtures.

Return path `returns/1ns-harness-02/`.
