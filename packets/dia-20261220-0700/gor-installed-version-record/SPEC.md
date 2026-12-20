# gor-installed-version-record

Project: gor. Kind: guard.

One claim: `tools/record_installed_version.py` writes a row of exactly seven fields in the order `installed_at, delivery, tree, build, qualification, build_sh_sha256, receipt` and refuses with exit 2 (no delivery sha), 3 (malformed tree, build or installed_at), 4 (same delivery, other tree or build), 5 (`--sha` contradicts the receipt), 6 (record file not in the header shape) and 7 (`--check-only` with no record); `INSTALLED-VERSION.tsv`'s one row carries that header and names its receipt `41f4a0eca62c.txt`, the first twelve characters of its own delivery - a name the checker matches against the row's delivery, whose delivery/tree/build fields it compares to the row whenever the receipt file is in the tree, and which the landing receipt that recorded the row cites when it is not.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

This tool is the repository's only answer to "which build is installed". Each refusal code is a different disagreement, and a code that stops being reachable is a case that quietly starts recording something it should have refused.

## What is on the bridge today

Measured against fixtures: a good receipt exits 0 and writes seven columns; a receipt with no `delivery=` line exits 2; `tree=xyz` exits 3; an `installed_at` without the `Z` stamp exits 3; the same delivery with another tree exits 4; a contradicting `--sha` exits 5; a record whose header differs exits 6; `--check-only` with no record exits 7. Every refusal leaves the record file byte-identical. The shipped `INSTALLED-VERSION.tsv` header equals the tool's `HEADER` list in order, its receipt cell is `41f4a0eca62c.txt`, and that receipt's bytes are not in this tree - they are published on `refs/heads/install-receipts` - so the arm requires the landing receipt that recorded the row to cite the file by name.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `RECORD_OK cases=8 codes=0,2,3,4,5,6,7 header=7 receipt=ok cited=2498iv.txt`, exit 0.
- Red: the `--check-only`-with-no-record refusal changed from code 7 to code 6 in a copy that is green first -> `rc=6 expect=7 FAIL`, `RECORD_FAIL cases=8 codes=0,2,3,4,5,6 header=7 receipt=ok cited=2498iv.txt`, exit 1.
- The count base is cases, not codes: `cases=8` counts the fixture runs, `codes=` lists the distinct exit codes they produced, and the header and receipt arms are separate assertions on the shipped file. The tool's own `--selftest` runs eight cases and never exercises 3 or 6, so those two are proven by the fixtures above and the selftest is carried as an extra arm, not as the evidence.
- The red arm starts from a green copy: the tree as it stands is green, so the copy it moves one thing in is that same tree copied whole.
- `run.sh` prints `ALL_CHECKS_PASS n=5`, printing each case's captured lines and observed exit status, and proves the copy green before it tampers.

## Pin candidate

- `snapshots/bea7bd8d2404af0636dc4176d12bb923017fd6b5/archive/gor/INSTALLED-VERSION.tsv:2` anchor `2026-12-16T01:07:47Z` - the one row the header and receipt arms read

Pin generation stays with ops; this is the candidate, read off the tree named above.
