# middots-main-sha-blobs (revision 2)

Project: middots. Work: prove the three blob sha1s `MAIN-SHA.txt` claims.

## The gap, and why it is not "there is no checker"

`snapshots/middots-lane1-6db9794/MAIN-SHA.txt` states, in prose, that three blobs were compared
"three ways" and names their git blob sha1s: `account.js 4e26e159`, `app.js acc818c4`, and
`service/src/magic-link-routes.mjs 0e4f5826`. Every later middots claim leans on that sentence.
Nothing in the tree recomputes those three values, so a byte that drifts from `app.js` leaves the
sentence true-looking and false in fact.

## What revision 2 adds, and why

- The claim list is checked as a list: three claims are expected, a duplicate name is named, and a
  parser that found two of three can no longer print `BLOBS_OK 2/2`.
- The scope is printed before the answer: each claimed file's size, the total bytes read, and the
  method labelled for what it is - a literal byte comparison that computes the git blob sha1 without
  reading any repository. What it proves is that the tree matches the claim; it does not prove the
  claim's original three-way comparison happened, and the line says so.
- The fixture copy is proven green before the tamper: a red result from a copy that was never green
  proves nothing, so that case fails as `FIXTURE_NOT_GREEN_<rc>` instead of passing.

## Acceptance (python3 only, no node, no Swift, no git)

- Green: `python3 files/check-main-sha-blobs.py <snapshot>` -> `BLOBS_OK 3/3`, exit 0.
- Short list: one claim line removed from `MAIN-SHA.txt` -> `claim count 2 != 3` and `BLOBS_FAIL`, exit 1.
- Red: one byte appended to `app.js` in a copy that is green first ->
  `blob mismatch app.js claim=acc818c4f77206723561def6bab9fdf883cd1a7e computed=<sha1>`,
  `BLOBS_FAIL 2/3`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=3`.
