# implement-scale-refusal-names-which-bound

What this image is: `files/card.patch` is the change that gives the subtitle scale a named refusal (`ScaleRefusal`/`ScaleOutcome`, the two bounds carrying the target they saw) while `adjustedScale` keeps its signature, its accepted value and its `nil`. The packet carries the patch, the three arm patches, the witness and the manifest; base and candidate bytes travel by private channel.

Run it with `bash run.sh`. It prints one `TEXT CHECK` line per check, two `PASS` lines for the patch shape, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the rules, the package and the acceptance sentence |
| `files/card.patch` | the change, one file, applicable to `gorav 4b651d8d` |
| `files/arm1.patch` | the two bounds collapse into one refusal |
| `files/arm2.patch` | the shipped read answers a value where it used to refuse |
| `files/arm3.patch` | the target is clamped instead of refused |
| `files/witness/main.swift` | the witness (eight checks) |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the patch checks |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
