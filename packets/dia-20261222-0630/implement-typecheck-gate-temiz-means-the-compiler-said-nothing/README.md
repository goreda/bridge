# implement-typecheck-gate-temiz-means-the-compiler-said-nothing

What this image is: `files/gate/typecheck-gate.sh` is the desk's reference type-check gate with one behaviour changed - it
prints `TEMIZ` only when the compiler said nothing, reports a warning-only run as `WARN` lines plus `WARNS <n> <tag>` and
does not call that run clean, while warnings still do not fail the run. `files/fixture/` carries four captured compiler
outputs; `files/fixture/arm1..arm3` are the three negative arms.

Run it with `bash run.sh`. It runs the gate over the four captures, prints one `PASS`/`FAIL` line per check, one `REVERSE`
line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the four rules, the package and the acceptance sentence |
| `files/gate/typecheck-gate.sh` | the candidate gate |
| `files/fixture/warn-only.txt` | a warning-only compiler capture |
| `files/fixture/error.txt` | an error with a location |
| `files/fixture/clean.txt` | a silent compiler |
| `files/fixture/unclassified-error.txt` | the recorded failure with no location |
| `files/fixture/arm1/` | warnings fall through to `TEMIZ` |
| `files/fixture/arm2/` | warnings fail the run |
| `files/fixture/arm3/` | an unclassified error loses its name |
| `files/arms.tsv` | arm to the check it must break |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried file |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
