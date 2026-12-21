# implement-present-record-refusal-names-its-reason

What this image is: `files/slices/PhotonExportReadbackCore.swift` is the file the tree carries, the NOT_RUN side of this
card - the witness compiles its query region and prints the base's own answers, with the two added checks red because the
base has no verdict to name a refusal with; `files/candidate/PhotonExportReadbackCore.swift` is the changed candidate, the
desk's reference that answers with a named refusal; `files/fixture/arm1`, `arm2` and `arm3` are that candidate with one
property removed each. The product is NOT_RUN; the witness is compiled source behaviour of the query region, not a product
run, and the caller chain is quoted from the regions supplied with the cut, not measured here.

Run it with `bash run.sh`. It compiles the witness against the candidate and prints five `PASS`/`FAIL` lines, prints the
three text checks, then the base's counts, then one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the change the card asks for, the six refusals with their lines, the caller chain, the pre-check and the acceptance sentence |
| `files/witness/cand/main.swift` | the five witnesses, compiled against the query region it is given |
| `files/witness/base/main.swift` | the base's own answers: the two added checks red by construction, the three preservation checks measured |
| `files/witness/FrameIdentity.swift` | the stub frame identity the region needs to compile |
| `files/check.py` | the three text checks, read off the file it is given |
| `files/slices/` | the carried file, 479 lines |
| `files/candidate/` | the desk's reference candidate |
| `files/fixture/arm1/` | every refusal reported as `noRecord` |
| `files/fixture/arm2/` | the overflow refusal answered `true` |
| `files/fixture/arm3/` | the accepted case refused |
| `files/arms.tsv` | arm to the check it must break |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
