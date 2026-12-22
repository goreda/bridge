# review-the-malformed-fact-precheck

What this image is: a read-only review card. It asks four questions about a pre-check that refuses malformed facts by name, and
about the witness that lands with it. No implementation, no patch, no LEDGER row, no product bytes.

Run it with `bash run.sh`; it needs nothing outside this directory. Run `bash run.sh <verdict>` to measure a verdict of your own.

| file | what it is |
| --- | --- |
| `SPEC.md` | the four questions, the out-of-scope, the verdict's shape and the acceptance |
| `run.sh` | the measurement: the shape fixture green, the template red on its three content rules, each arm red on its own check |
| `files/verdict-template.txt` | the shape a verdict is returned in |
| `files/check.py` | the checker a returned verdict is measured with |
| `files/arms.tsv` | which rule each arm breaks |
| `files/mutate.py` | the arms as one-field edits of a verdict |
| `files/fixtures/verdict-shape.txt` | a well-formed verdict whose answers are placeholders, not the desk's verdict |
| `files/pins.tsv` | the fixture and the template, each with its byte count and sha256 |
| `files/claim-fields.txt` | the fields the claim names |
| `files/receipt.txt` | the wrapper's own output for this image and its rc |
