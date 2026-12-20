# Ledger note

revision 2 of this card (2026-12-20): a `Limits` section was added under its own heading, naming what the check
does not cover - it reads the cache token textually in the eight shipped files, it does not fetch any of them over
HTTP, and it does not prove a browser resolves a fresh token at runtime. The claim, the pins, the return rule and
`run.sh` are unchanged; SPEC.md and MANIFEST.tsv are the only files that moved, and the manifest was updated to
match (run.sh checks=4 fails=0 on the new bytes).
