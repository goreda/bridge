# review-the-token-ledger-the-headers-scope

What this image is: a read-only review card. It asks for findings on a transition table, a chain of calls and their checker, not
for an implementation: no patch, no LEDGER row, no product bytes, no base identity.

Run it with `bash run.sh`; it needs nothing outside this directory. Run `bash run.sh <capture>` to measure a capture of your own.

| file | what it is |
| --- | --- |
| `SPEC.md` | the table and the chain under review, the scope sentence (the occurrence rule covers the call lines, the header is metadata), the out-of-scope sentence, the five questions and the acceptance sentence |
| `run.sh` | the measurement: the correct capture green, each arm red on its own check, the scope sentence measured on a copy with it taken out, one receipt |
| `files/check.py` | the checker the review is asked to judge |
| `files/arms.tsv` | which rule each arm breaks |
| `files/mutate.py` | the same arms as one-field edits, so any capture can be measured |
| `files/pins.tsv` | the capture and the arms, each with its byte count and sha256 |
| `files/claim-fields.txt` | the fields the statement names |
| `files/fixtures/control.txt` | the positive control: the same six pairs, with the commit-after-release row reached by the route reserved, then release, then commit |
| `files/fixtures/correct.txt` | the correct capture: eight calls over three reservations, all six pairs, a chain each, each refusal carried by its own chain |
| `files/fixtures/arm1.txt` ... `arm10.txt` | the field arms as captures |
| `files/fixtures/arm12.txt`, `arm13.txt` | one field carried twice in a row, the copy agreeing with the correct capture second |
| `files/fixtures/arm11.txt` | the capture emptied, so every rule has to be red on its own evidence condition |
| `files/receipt.txt` | the wrapper's own output for this image and its rc |
