# gorav-two-digests
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

Project: gorav. One claim: In every row of the closure's FILES.tsv, both digests (`sha256` and `git_blob_sha1`) describe the file that row names.

## The gap

The manifest carries two independent digests per file and nothing recomputes either. A file that drifts, or a row edited by hand, leaves a record that still looks complete: the second digest is the only cross-check the record has, and it has never been run.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `DIGESTS_OK 149/149`, exit 0
- Red: one space appended to `Sources/GorAVCore/Boundary.swift` in a copy that is green first -> `sha256 mismatch ...` and `blob mismatch ... manifest=<sha1> computed=<sha1>`, `DIGESTS_FAIL 148/149`, exit 1
- `run.sh` prints `ALL_CHECKS_PASS n=2` and prints, for every case, the captured lines (`out| ...`) and the exit status it observed.
- The red arm proves the copy green before it tampers: a red result from a copy that was never green proves nothing.

## Pin candidate

- `snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv:6` anchor `Sources/GorAVCore/Boundary.swift` - the row the red arm tampers; its two digests are what the checker recomputes

Pin generation stays with ops; this is the candidate, read off the snapshot named above.
