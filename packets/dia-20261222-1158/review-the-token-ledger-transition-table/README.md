# review-the-token-ledger-transition-table

What this image is: a read-only review card. It asks for findings on a transition table and its checker, not for an implementation:
no patch, no LEDGER row, no product bytes, no base identity.

Run it with `bash run.sh`; it needs nothing outside this directory. Run `bash run.sh <capture>` to measure a capture of your own.

| file | what it is |
| --- | --- |
| `SPEC.md` | the transition table under review, the five questions and the acceptance sentence |
| `run.sh` | the measurement: the correct capture green, each arm red on its own check, one receipt |
| `files/check.py` | the checker the review is asked to judge |
| `files/arms.tsv` | which rule each arm breaks |
| `files/mutate.py` | the same five arms as one-field edits, so any capture can be measured |
| `files/pins.tsv` | the capture and the arms, each with its byte count and sha256 |
| `files/claim-fields.txt` | the fields the statement names |
| `files/fixtures/correct.txt` | the correct capture: six calls over two reservations, covering all six pairs |
| `files/fixtures/arm1.txt` ... `arm4.txt` | the field arms as captures |
| `files/fixtures/arm5.txt` | the capture emptied, so every rule has to be red on its own evidence condition |
| `files/receipt.txt` | the wrapper's own output for this image and its rc |
