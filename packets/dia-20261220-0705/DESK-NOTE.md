# Desk note, 2026-12-20 07:05

One card, `gor-import-gate-scope`, cut on the widened gate. This is the card that was held at 07:00 and not cut while the widening was in flight: a card cut on the old scope would have gone red the day the widening landed, and a red that means "the widening arrived" is a wrong red for the next reader (rule 114).

## What it measures, and where the tree is

The gate files are at `snapshots/d13661aba-imports`; the Sources tree they judge is `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5` with the three files at `snapshots/d13661aba-imports-sources` laid over it, which is the Sources tree at `d13661aba`. The wrapper stages those three captures and measures the staged tree; it checks the overlay files' bytes and sha256 against their own manifest first, so the staging is the tree the card names and not an approximation of it.

## One count corrected

The sentence carried into the card compares the flat check and the branch-aware check. Measured on the tree the card names, the flat check reports 3 (the two `#else`-branch imports and the one string literal) and the branch-aware check reports 0. The 10 that was quoted alongside it belongs to the capture before the landing, which still carried the six redundant imports and the one real duplicate. Two numbers from two corpora are not a pair, so the card names one corpus and records the other separately.

## The card

| card | lab | checks |
|---|---|---|
| gor-import-gate-scope | 1ns | n=4 |
