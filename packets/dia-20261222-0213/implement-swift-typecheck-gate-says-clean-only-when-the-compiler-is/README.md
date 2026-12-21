# implement-swift-typecheck-gate-says-clean-only-when-the-compiler-is

What this image is: `files/gate/swift-typecheck-gate.sh` is the desk's reference gate - it runs `swiftc -typecheck` and
reports what the compiler said; the four fixtures are the real cases from the owner's build today (out-of-scope `win` and
`railClip`, the recorded "unable to type-check this expression in reasonable time" line at `PPController-Crop.swift:1570:20`,
a clean file, and a failure with no location). The product is NOT_RUN; the compiler here is the Linux toolchain.

Run it with `bash run.sh`. It runs the gate over the fixtures, prints one `PASS`/`FAIL` line per check, the two text checks,
one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

| file | what it is |
| --- | --- |
| `SPEC.md` | the ask, the four rules, the package and the acceptance sentence |
| `files/gate/swift-typecheck-gate.sh` | the desk's reference gate |
| `files/fixture/scope-error.swift` | the out-of-scope case: `win`, `railClip` |
| `files/fixture/clean.swift` | a file the compiler accepts |
| `files/fixture/timeout-diagnostics.txt` | the recorded build failure from `PPController-Crop.swift:1570:20` |
| `files/fixture/unclassified-diagnostics.txt` | a failure with no location |
| `files/fixture/arm1/` | the gate drops the location |
| `files/fixture/arm2/` | the gate drops the timeout diagnostic |
| `files/fixture/arm3/` | the gate calls what it did not parse clean |
| `files/arms.tsv` | arm to the check it must break |
| `files/check.py` | the two text checks |
| `files/claim-fields.txt` | the fields this card's claim names |
| `files/pins.tsv` | source, bytes and sha256 of each carried fixture |
| `MANIFEST.tsv` | every file above with its bytes and sha256 |
