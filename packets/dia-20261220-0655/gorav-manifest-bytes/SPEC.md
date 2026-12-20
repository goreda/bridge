# gorav-manifest-bytes

Project: gorav. Kind: guard.

One claim: FILES.tsv's `bytes` column is the size on disk of the file its row names, for all 149 rows, and every row carries the same five columns (path, bytes, sha256, git_blob_sha1, ref).

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

FILES.tsv is the record of what this snapshot holds, and every card cut from the tree quotes its sizes from that column. Nothing re-reads the file: a capture that trims or rewrites one file leaves a size that no longer describes the bytes, and the row still reads as measured.

## What is on the bridge today

`snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv` holds 149 data rows under `path  bytes  sha256  git_blob_sha1  ref`; every row has five cells; every row's `bytes` equals the size on disk of the path it names.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `BYTES_OK 149/149 rows, 0 findings`, exit 0.
- Red: the first data row's `bytes` cell edited to `999` in a copy that is green first -> `BYTES_MISMATCH Sources/GorAVCAtomics/gorav_atomics.c 999 164`, `BYTES_FAIL 148/149 rows, 1 finding`, exit 1.
- The count base is rows, not files: `148/149` counts rows whose size matched against rows read, and the findings are counted separately beside it. A row that names a file which is gone is one finding and is not counted as a match.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Limits

The scope is one number per row - the size of the file that row names - and nothing here reads the bytes themselves: a file rewritten to the same byte count passes.

## Pin candidate

- `snapshots/main-bytes/gorav-4b651d8d-modules/FILES.tsv:2` anchor `Sources/GorAVCAtomics/gorav_atomics.c` - the first data row, the row the red arm edits

Pin generation stays with ops; this is the candidate, read off the tree named above.
