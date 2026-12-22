# implement-a-refused-selection-names-why

What this image is: a change card for one behaviour, carried as a neutral spec. No product source, no patch bytes and no
patched-input file are on a public path; the base bytes and the commit travel in the private bundle.

Run it with `bash run.sh`; it needs nothing outside this directory. Run `bash run.sh <capture>` to measure a capture of your own.

| file | what it is |
| --- | --- |
| `SPEC.md` | the behaviour, the question, the acceptance and the count |
| `run.sh` | the measurement: the shape capture green, each arm red on its own check |
| `files/check.py` | the checker a returned capture is measured with |
| `files/fixtures/capture-shape.txt` | the record the witness prints on a green path - shape only, not a run |
| `files/arms.tsv` | which rule each arm breaks |
| `files/mutate.py` | the arms as one-field edits of a capture |
| `files/pins.tsv` | the shape capture, with its byte count and sha256 |
| `files/claim-fields.txt` | the fields the claim names |
| `files/dependencies.txt` | the module, the test target and the build commands |
| `files/receipt.txt` | the wrapper's own output for this image and its rc |
