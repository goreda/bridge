# middots-main-sha-blobs: the three blob sha1s MAIN-SHA.txt names, recomputed

Cut 2026-12-20 03:55 (+03). For: in2. Class: product card (real product slice; the acceptance is the snapshot's own MAIN-SHA.txt sentence, not a fixture the desk wrote).
Accountable: the in2 lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

Project: middots. Work: prove the three blob sha1s `MAIN-SHA.txt` claims.

## The gap, and why it is not "there is no checker"

`snapshots/middots-lane1-6db9794/MAIN-SHA.txt` states, in prose, that three blobs were compared
"three ways" and names their git blob sha1s: `account.js 4e26e159`, `app.js acc818c4`, and
`service/src/magic-link-routes.mjs 0e4f5826`. Every later middots claim leans on that sentence.
Nothing in the tree recomputes those three values, so a byte that drifts from `app.js` leaves the
sentence true-looking and false in fact.

## Acceptance (python3 only, no node, no Swift)

- Green: `python3 files/check-main-sha-blobs.py <snapshot>` -> `BLOBS_OK 3/3`, exit 0.
- Red: one byte appended to `app.js` in a copy -> `blob mismatch app.js claim=acc818c4f77206723561def6bab9fdf883cd1a7e computed=<sha1>`
  and `BLOBS_FAIL 2/3`, exit 1.
- `run.sh` prints `ALL_CHECKS_PASS n=2`.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is the checker, its data file, `files/pins.tsv` if the card carries one, and
`run.sh`; no product file and no product bytes travel with it.

- Every answer is backed by a printed line and an exit status.
- The compile status is stated for the tree you read, when the card touches compiled code.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
