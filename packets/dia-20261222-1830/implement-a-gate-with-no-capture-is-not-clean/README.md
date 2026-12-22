# implement-a-gate-with-no-capture-is-not-clean

What this image is: a change card for one behaviour. The gate it changes travels in the private payload, named by digest in
`files/PRIVATE-PAYLOAD.tsv`; the public side carries that manifest, the capture and the checker.

Run it with `bash run.sh`; it needs bash and python3, nothing else. `bash files/witness.sh [gate]` runs the six situations against
any gate.

| file | what it is |
| --- | --- |
| `SPEC.md` | the behaviour, the question, the acceptance, the count and the provenance of the worked example |
| `run.sh` | the measurement: the witness green, the shape capture green, each arm red on its own check |
| `files/PRIVATE-PAYLOAD.tsv` | the payload tarball by name, byte count and sha256 - the gate, witness, captures and arms are inside |


| `files/arms.tsv`, `files/mutate.py` | one arm per capture rule, and which check each must turn red |
| `files/check.py` | the checker a returned capture is measured with |
| `files/fixtures/capture-shape.txt` | the record the witness prints on a green path |
| `files/pins.tsv` | the gate, the witness and the captures, with byte counts and sha256 |
| `files/claim-fields.txt` | the fields the claim names |
| `files/dependencies.txt` | what the witness needs |
| `files/SECRET-SCAN.txt` | the scan line and its result |
