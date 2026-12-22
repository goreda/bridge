# implement-witness-meets-the-evidence-threshold

What this image is: an evidence threshold for a lab's own in-module witness, stated over six synthetic cases. The card opens
no product file and carries no diff; the lab writes the harness, and the desk measures the shape of the transcript it prints.

Run it with `bash run.sh`; it needs nothing outside this directory.

| file | what it is |
| --- | --- |
| `SPEC.md` | the threshold, the fixture, the acceptance and the sentence |
| `files/fixture/cases.tsv` | six synthetic cases: the rules each payload breaks |
| `files/fixture/witness-correct.txt` | a transcript that meets the threshold |
| `files/fixture/witness-arm1.txt` .. `witness-arm4.txt` | the four arms as transcripts |
| `files/model/guards.py` | the guard-order model the acceptance runs |
| `files/check.py` | the six threshold checks over a transcript |
| `files/arms.tsv` | arm to the one check it must break |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | the bytes of the fixture and the model |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
