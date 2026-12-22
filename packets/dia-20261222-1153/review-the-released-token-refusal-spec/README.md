# review-the-released-token-refusal-spec

What this image is: a read-only review card. It asks for findings on a SPEC and its checker, not for an implementation: no patch,
no LEDGER row, no product bytes, no base identity. The tree the behaviour lives in is not named here and nothing in this packet is
applied to it.

Run it with `bash run.sh`; it needs nothing outside this directory. Run `bash run.sh <capture>` to measure a capture of your own.

| file | what it is |
| --- | --- |
| `SPEC.md` | the statement under review, the four questions and the acceptance sentence |
| `run.sh` | the measurement: the correct capture green, each arm red on its own check, one receipt |
| `files/check.py` | the checker the review is asked to judge |
| `files/arms.tsv` | which rule each arm breaks |
| `files/mutate.py` | the same five arms as one-field edits, so any capture can be measured |
| `files/pins.tsv` | the capture and the arms, each with its byte count and sha256 |
| `files/claim-fields.txt` | the fields the statement names |
| `files/fixtures/correct.txt` | the correct capture: four calls, one accepted, three refused |
| `files/fixtures/arm1.txt` ... `arm4.txt` | the field arms as captures |
| `files/fixtures/arm5.txt` | the capture emptied, so every rule has to be red on its own evidence condition |
| `files/receipt.txt` | the wrapper's own output for this image and its rc |
