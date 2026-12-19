# 1ns-harness-01 - synthetic subtitle conformance harness

Cut by the desk at 2026-12-19 08:51 +03. This is not a card and not a return: it is the harness the
1ns lab asked for in G1327, under the scope we offered in our G1325 answer.

## The five pins

- **Bridge revision:** `93da729b` (origin/main when this packet was cut).
- **Packet path:** `packets/dia-20261219-0855/1ns-harness-01/`.
- **Exact test scope:** 11 manifest rows over 4 synthetic fixtures - ASS timestamps and colours
  (`timestamps.ass`), two ASS colour refusals (`refusals.ass`), SRT cue timings (`basic.srt`),
  WebVTT cue timings (`basic.vtt`). Each row names the format-specification sentence its expected
  value comes from; the checker re-derives that value from the cited sentence and asserts the
  manifest agrees. Plus 2 checks per fixture (present, and carries every input its rows name) and
  1 count check. Pointed at a candidate (`--candidate answers.json`) it adds one comparison per
  row.
- **Run command:** `sh run.sh` (it runs `python3 check.py`; standard library only).
- **Expected checks:** `ALL_CHECKS_PASS n=20`. With a candidate: `n=31`.

## What this is not

- It does not validate any product. The expected values come from the format specification, not
  from any parser's behaviour, so a green run says the corpus is sound - nothing about a product.
- It is not a rerun of 1ns-414 or 1ns-414-r2, and no result here counts as one.
- It carries no product code, no real media, no held inputs, and no dependency outside this
  directory.

## Why the expected values are specification-derived

A corpus recorded from a parser's own answers can only prove that the parser agrees with itself -
bugs included. It would be a mirror, not a test: green would mean "same as the parser", not
"correct". A corpus derived from the specification can go red against a wrong parser, which is the
harness's only job. Every row therefore carries its `spec` sentence, so the question "why is this
the expected value" is answered inside the file.

## Files

- `files/harness/README.md` - what it is, how to run it, how to point it at a candidate.
- `files/harness/check.py` - the specification rules and the runner.
- `files/harness/manifest.tsv` - the 11 rows: id, fixture, rule, input, expected, spec sentence.
- `files/harness/fixtures/` - the four synthetic fixtures.

Return path `returns/1ns-harness-01/`.
