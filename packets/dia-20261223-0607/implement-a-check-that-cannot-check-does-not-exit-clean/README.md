# implement-a-check-that-cannot-check-does-not-exit-clean

A card for in2: `check-structure.sh` says `drift unmeasurable` when `Packages/gorav/source-lock.json` is absent, and then, under `--warn-only`, exits 0 - the same status a clean tree exits with. Base gor 2ddfc14e; the base file is not in this packet (rule 196).

Run `bash run.sh` for the synthetic capture, or `bash run.sh <capture>` for a capture the lab supplies.
