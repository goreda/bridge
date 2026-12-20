# middots-line-counts
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

Project: middots. One claim: The `lines` column of FILES.tsv is the newline count of the file it sits beside.

## The gap

`lines` is a hand-kept column next to two machine digests. It is the number a reader uses to judge how big a file is and whether a capture is the one they expect; nothing recomputes it, so it drifts silently while the digests stay right.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `LINES_OK 8/8`, exit 0
- Red: one line appended to `account.js` in a copy that is green first -> `lines mismatch account.js 724 != 723`, `LINES_FAIL 7/8`, exit 1
- `run.sh` prints `ALL_CHECKS_PASS n=2` and prints, for every case, the captured lines (`out| ...`) and the exit status it observed.
- The red arm proves the copy green before it tampers: a red result from a copy that was never green proves nothing.

## Pin candidate

- `snapshots/middots-lane1-6db9794/FILES.tsv:2` anchor `account.js` - the row carrying lines=723, the count the red arm moves

Pin generation stays with ops; this is the candidate, read off the snapshot named above.
