# implement-the-admission-table-refuses-malformed-facts

What this image is: a change card for the admission table. It carries the table of answers the decision must give, the
baseline capture of what the base answers today, and the target capture the change owes. No product bytes, no base
identity, no patch in this packet: those travel in the private bundle.

Run it with `bash run.sh`; it needs nothing outside this directory. Run `bash run.sh <capture>` to measure a capture of
your own - the phase line inside the capture decides which column it is measured against.

| file | what it is |
| --- | --- |
| `SPEC.md` | the table's shape, the eleven rule names, the two malformed rules, the out-of-scope, the acceptance |
| `run.sh` | the measurement: both captures green in their phases, each arm red on its own check, one receipt |
| `files/table.tsv` | the table: nineteen rows, eleven today, eight missing |
| `files/fixtures/before.txt` | the baseline capture: the answers the base gives today |
| `files/fixtures/after.txt` | the target capture: the answers the change must give |
| `files/check.py` | the checker the capture is measured with |
| `files/arms.tsv` | which rule each arm breaks, and which file the arm edits |
| `files/mutate.py` | the arms as one-cell edits, applied to a capture or to the table |
| `files/pins.tsv` | the table and the captures, each with its byte count and sha256 |
| `files/claim-fields.txt` | the fields the claim names |
| `files/receipt.txt` | the wrapper's own output for this image and its rc |
