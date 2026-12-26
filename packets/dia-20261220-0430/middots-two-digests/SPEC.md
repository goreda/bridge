# middots-two-digests
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

Project: middots. One claim: In every row of FILES.tsv, both `content_sha256` and `git_blob` describe the file that row names.

## The gap

Same shape as the gorav manifest, on the table the middots cards read. The two digests are independent witnesses of the same bytes and neither has ever been recomputed together, so a row can be half-right and look whole.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `DIGESTS_OK 8/8`, exit 0
- Red: one space appended to `app.js` in a copy that is green first -> `content_sha256 mismatch app.js` and `git_blob mismatch app.js manifest=[product blob]... computed=<sha1>`, `DIGESTS_FAIL 7/8`, exit 1
- `run.sh` prints `ALL_CHECKS_PASS n=2` and prints, for every case, the captured lines (`out| ...`) and the exit status it observed.
- The red arm proves the copy green before it tampers: a red result from a copy that was never green proves nothing.

## Pin candidate

- `snapshots/middots-lane1-6db9794/FILES.tsv:3` anchor `app.js` - the row carrying both digests the red arm breaks

Pin generation stays with ops; this is the candidate, read off the snapshot named above.
