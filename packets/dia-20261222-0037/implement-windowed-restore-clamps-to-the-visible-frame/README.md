# implement-windowed-restore-clamps-to-the-visible-frame

What this image is: `files/slices/WindowModeController.swift` is the file the tree carries, the NOT_RUN side of this card -
the base witness prints its two added checks red because the carried file has no clamp; `files/candidate/` is the changed
candidate, the desk's reference that clamps the restore into the visible frame; `files/fixture/arm1`, `arm2` and `arm3`
are that candidate with one property removed each. The product is NOT_RUN: the file is AppKit code, and the witness is
compiled geometry of the clamp, not a window.

Run it with `bash run.sh`. It compiles the witness against the candidate and prints two `PASS`/`FAIL` lines, prints the
three text checks, then the base's counts, then one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the change the card asks for, the pre-check, the package and the acceptance sentence |
| `files/witness/main.swift` | the two witnesses, compiled against the clamp in the file it is given |
| `files/witness/WindowFrame.swift` | the stub frame the clamp needs to compile |
| `files/witness/base/main.swift` | the base's answers: both added witness checks red by construction |
| `files/check.py` | the three text checks, read off the file it is given |
| `files/slices/` | the carried file, 168 lines |
| `files/candidate/` | the desk's reference candidate |
| `files/fixture/arm1/` | no clamp: the saved frame comes back untouched |
| `files/fixture/arm2/` | every restore takes the whole visible frame |
| `files/fixture/arm3/` | the clamp exists and is never applied |
| `files/arms.tsv` | arm to the check it must break |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
