# implement-a-ledger-pin-that-does-not-resolve-is-red

A ledger pin that the repository cannot resolve is a cell that names nothing, and every gate that compares pins was green
while one sat in `docs/DISPATCH.tsv`. This card asks for the gate that resolves them, and ships the fixtures its witness
measures: a clean ledger, a ledger with a dangling pin, and a ledger with a pin that resolves to a blob instead of a commit.

Run `bash run.sh`. At the cut, checks 2, 3, 5 and 6 are red: 5 and 6 because the gate does not exist yet, and 2 and 3 because two fixture cells carried the placeholders `[product pin]` and `[product blob]` where a pin belongs, which the witness reads as PIN_MALFORMED. The re-cut of 2026-12-27 14:05 fills them with objects this repository holds - a commit and a blob - so the two checks measure the resolution rule rather than the placeholder.
