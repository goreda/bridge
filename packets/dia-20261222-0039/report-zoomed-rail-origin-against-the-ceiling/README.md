# report-zoomed-rail-origin-against-the-ceiling

What this image is: `files/slices/PPController-Crop-1466-1540.swift` is the carried region, the only source in this packet -
the 3D zoom step and the grow chain; `files/harness/main.swift` is the desk's transcription of both, with a sweep over rail
positions. There is no candidate and no patch: this card measures a step the slice carries and a rail rect it does not.
The product is NOT_RUN.

Run it with `bash run.sh`. It compiles the harness and prints five `DETAIL` lines, one `PASS`/`FAIL` check and one
`MEASURE` line, then the four text checks, then one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the single claim, the slice table, the five questions and the acceptance sentence |
| `files/slices/PPController-Crop-1466-1540.swift` | lines 1466-1540 of the file the tree carries |
| `files/harness/main.swift` | the transcription and the sweep |
| `files/check.py` | the four text checks: the slice still carries the unclamped origin and the cap, the harness transcribes both steps and does not clamp |
| `files/fixture/arm1/` | the harness clamps the origin |
| `files/fixture/arm2/` | the harness drops the height cap |
| `files/fixture/arm3/` | the harness centres the box instead of keeping its midY |
| `files/arms.tsv` | arm to the check it must break |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, range, bytes and sha256 of the slice |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
