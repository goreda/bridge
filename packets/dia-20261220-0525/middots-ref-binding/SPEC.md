# middots-ref-binding

Project: middots. Kind: guard.

One claim: Every row in middots FILES.tsv carries the capture ref printed in MAIN-SHA.txt.

Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.

## The gap

The ref column is what ties a row to a commit; a row carrying a different ref is a row from another capture, and nothing compares the two places the ref is written.

## What is on the bridge today

All 8 rows carry 6db97946cd9b8c7259b32967a625376397b3632c, which is the capture ref.

## Acceptance (python3 only; no node, no Swift, no Xcode, no git)

- Green: `REF_OK 8/8 rows on the capture ref`, exit 0
- Red: one row's ref changed in a copy -> `ref mismatch account.js 6db9794... != 6db97946cd9b...`, `REF_FAIL 7/8`, exit 1
- The red arm proves the copy green before it tampers; every case prints the lines it captured and the exit status it observed.

## Pin candidate

- `FILES.tsv:2` anchor `account.js`

Pin generation stays with ops, from the same tree.
