# Ledger note

revision 2 of this card (2026-12-20): a `Limits` section was added under its own heading, naming what the check
does not cover - specifier resolution is textual against the eight files' directory layout, it does not run a
bundler or a browser, so a resolution that exists only at serve time is not covered. The claim, the pins, the
return rule and `run.sh` are unchanged; SPEC.md and MANIFEST.tsv are the only files that moved, and the manifest
was updated to match (run.sh checks=4 fails=0 on the new bytes).
