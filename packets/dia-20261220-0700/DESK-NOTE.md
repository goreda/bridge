# Desk note, batch 2026-12-20 07:00

Three cards cut from `ROWS.md` in this directory, measured on the capture at `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5` (bridge `5df9cf6c`, re-read at `2fcf05f7`). All three were green on that tree before they were cut, and each wrapper proves its copy green before it moves one thing.

A fourth claim, `gor-import-gate-scope`, is held and not cut. Its default scope is being widened from the 16 `GorAV*` directories to all 388 files, and the 10 duplicate imports in the test targets are being removed, both in ops right now. A card cut against today's scope would go red the day the widening lands, and a red that means "the widening arrived" is a wrong red for the next reader. It is cut once, after the widening, with 388 files and no findings. That is also the general rule now: a card pins one state, and a two-state card is not a card (`docs/bridge/DESK-RULES.md` rule 114).

## Corrections carried into the cards

1. `gor-provider-recipe-order`: the rows file says the configure call passes 33 flags and that `--disable-everything` is the sixth. Measured on the script's own text, there are 34 flags and `--disable-everything` is the seventh; the 27 after it is right. The card carries the measured pair.
2. The rows file's own numbers for the held claim stand as measured: the default scope is 16 `GorAV*` directories and 208 of the 388 Swift files, `--all` is one root of 388 with 10 findings, every one under a test directory, and `import_order` is the second of land-check's seven steps with no argument. Those are recorded here so the re-cut after the widening carries them.
3. `gor-installed-version-record`: the tool's own `--selftest` runs eight cases and never exercises refusal codes 3 or 6. The card proves both with fixtures, and the selftest is carried as an extra arm, not as the evidence.

## The three cards

| card | lab | checks |
|---|---|---|
| gor-provider-recipe-order | 1ns | n=4 |
| gor-whisper-pin | 1ns | n=4 |
| gor-installed-version-record | 1ns | n=5 |

Each packet: `SPEC.md`, `run.sh`, `files/check-<id>.py`, `files/check-pins.py`, `files/pins.tsv`, `MANIFEST.tsv`.
