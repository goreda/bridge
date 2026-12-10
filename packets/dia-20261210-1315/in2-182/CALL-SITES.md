# in2-182 call sites (goreda/gorav main, read 2026-12-10 12:55 +03, tip 5cb5d9a)

- Repository root, as the spec names it: `python3 scripts/check-decls.py --dup` and `python3 scripts/check-decls.py --missing`.
- The gate entry point: the place that runs `arch-check --integrity-only` today. The desk does not hold its path and the architect does not either, so the card requires the lab to name it as file:line in the commit and in the return.
- `architecture.py --emit` produces the `delivery.tsv` and `manifest.tsv` rows for new files. The desk could not confirm those paths in the repository read, so the card says: name what you find, and if one is absent say so rather than inventing it.
- `swift package dump-package` is the only subprocess, run with `shell=False`.

No Swift file is touched, so there is no base copy in files/.
