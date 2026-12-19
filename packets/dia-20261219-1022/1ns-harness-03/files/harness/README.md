# 1ns-harness-03 - a negative corpus for the checker

The first two corpora asked whether a manifest re-derives from its spec sentence. This one asks the
other question: does the checker refuse a manifest that should not pass, and does it say which rule
it refused on. Every case is a synthetic manifest over the same two synthetic fixtures; the
expected verdict and the expected reason code are in `cases/cases.tsv`, and the runner asserts on
the code, never on a printed sentence.

`python3 check.py <manifest.tsv> <fixtures-dir>` prints the codes for one manifest.
`sh run.sh` runs the whole corpus.
