# implement-a-gate-with-no-capture-is-not-clean

What this image is: a change card for one behaviour, with the gate it changes carried inside the packet (`files/gate/swift-typecheck-gate.sh`).

Run it with `bash run.sh`; it needs bash and python3, nothing else. `bash files/witness.sh [gate]` runs the six situations against
any gate.

| file | what it is |
| --- | --- |
| `SPEC.md` | the behaviour, the question, the acceptance, the count and the provenance of the worked example |
| `run.sh` | the measurement: the witness green, the shape capture green, each arm red on its own check |
| `files/gate/swift-typecheck-gate.sh` | the gate this card changes |
| `files/witness.sh` | the six situations, one CHECK line each |
| `files/fixture/` | the captures: empty, a diagnostic, an unclassified error, and the Swift file the compiler-absent case names |
| `files/arms/`, `files/arms.tsv` | one broken gate per rule, and which check each must turn red |
| `files/check.py` | the checker a returned capture is measured with |
| `files/fixtures/capture-shape.txt` | the record the witness prints on a green path |
| `files/pins.tsv` | the gate, the witness and the captures, with byte counts and sha256 |
| `files/claim-fields.txt` | the fields the claim names |
| `files/dependencies.txt` | what the witness needs |
| `files/SECRET-SCAN.txt` | the scan line and its result |
