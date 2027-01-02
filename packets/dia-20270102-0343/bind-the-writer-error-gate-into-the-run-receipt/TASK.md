# bind-the-writer-error-gate-into-the-run-receipt

## What is measured today

`kni/tools/writer_error_gate.py` reads a table with the columns `glyph, written_vs_otf, otf_vs_scan` and
prints `writer_error_gate rows=<n> violations=<n> threshold=<t>`. It can append one line to a receipt the
run already holds: `--append-to <receipt>` opens the file in append mode, so the engine's own lines are
never rewritten (landed in `goreda/kni` main `b85958e9e`, four tests OK, one of them planting two engine
lines and asserting they survive in order).

What it cannot do yet is measure a run. Nothing in `goreda/kni` computes `written_vs_otf` from a run's
own output: `rg written_vs_otf` finds the gate and the records, and no producer. The table that exists
today, `docs/engine/records/2027-01-02-writer-vs-otf.tsv` (168 rows), was produced by the capture
scripts, and the producer is not in the repository yet. The architect is landing it under `kni/tools/`,
with one test: it must reproduce the 168 rows from scratch.

So the binding waits on that landing, and the record says so in those words. It is not
`NOT_MEASURED reason=no-tool-computes-written_vs_otf`: the tool exists, it is outside the repository.

## The binding, when the producer lands

In the run that holds the receipt (`kni-kit/out8-runkit-v2/RUN.sh`, which builds and runs the engine and
writes `REPORT.txt`; the engine itself writes `$OUT/receipt-<Font>.txt`):

1. the engine finishes and `$OUT/<Font>.glyphs` and `$OUT/font.otf` are both present - `main.rs` writes the
   `.glyphs` in its `require_master` branch (1826-1832), beside the `.otf` it exported;
2. the producer reads that pair and computes `written_vs_otf` and `otf_vs_scan` per glyph;
3. the gate runs on the result and appends its line to the receipt:
   `master_glyphs_writer_error	ruler=written_vs_otf	rows=<the run's glyph count>	violations=<n>	threshold=0.0050	status=<PASS|FAIL>`.

If the pair is absent, the run writes
`writer_error=NOT_MEASURED reason=run-produces-no-glyphs-otf-pair` and does not invent a number.

## Arms

1. `arms=2` measured by the run's own receipt: the appended line is present, and the engine's own lines
   before it are byte-identical to the receipt the engine wrote.
2. `rows=` in that line equals the run's glyph count, taken from the `.glyphs` the producer read - not the
   corpus count 168, which is a record and not a run.

## Acceptance

The run's receipt carries the gate line with the run's own `rows=`, the engine's lines are unchanged, and
the producer's own test (168 rows reproduced from scratch) is the evidence that the number it computes is
the number the record carries.

This card is `packets/dia-20270102-0343/bind-the-writer-error-gate-into-the-run-receipt`; its acceptance is measured against that directory and its `run.sh`.
