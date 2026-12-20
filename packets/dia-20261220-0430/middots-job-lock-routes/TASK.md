# middots-job-lock-routes: the transcribe job lock serves exactly five named routes: acquire, release, rec-get, rec-put, rec-del

Cut 2026-12-20 04:31 (+03). For: in2. Class: product card (real product slice; the acceptance is the product tree's own lines, not a fixture the desk wrote).
Accountable: the middots lane lead.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## The claim

The transcribe job lock serves exactly five named routes: acquire, release, rec-get, rec-put, rec-del.

## Pins

Read off `goreda/middots main 40cad86e`. Every anchor is the line's own text, trimmed.

| pin | file:line | anchor | role |
| --- | --- | --- | --- |
| `p1` | `service/src/transcribe/job-lock.mjs:25` | `if (url.pathname === '/acquire') {` | target |
| `p2` | `service/src/transcribe/job-lock.mjs:32` | `if (url.pathname === '/release') {` | target |
| `p3` | `service/src/transcribe/job-lock.mjs:46` | `if (url.pathname === '/rec-get') {` | target |
| `p4` | `service/src/transcribe/job-lock.mjs:50` | `if (url.pathname === '/rec-put') {` | target |
| `p5` | `service/src/transcribe/job-lock.mjs:54` | `if (url.pathname === '/rec-del') {` | target |

## Acceptance

Run with `PRODUCT_TREE` pointing at a checkout of that tree:

- `PRODUCT_TREE=<tree> python3 files/check-middots-job-lock-routes.py files/pins.tsv TASK.md` -> `middots-job-lock-routes_ANCHORS_OK rows=5 checked=5`, exit 0.
- A row whose anchor is not on its line -> `REFUSED ANCHOR_NOT_ON_LINE <path>:<line>`, exit 1.
- A file that is not in the tree -> `REFUSED FILE_NOT_IN_TREE <path>`, exit 1.
- Without `PRODUCT_TREE` the checker checks the table's shape only and says `middots-job-lock-routes_STRUCT_OK rows=5`; that is not the claim.
- The card's own `run.sh` prints `ALL_CHECKS_PASS n=5`, and no other control count appears in this card.

## What the desk did not measure

`service/src/transcribe/job-lock.mjs` is not in the only middots snapshot on the bridge, so the desk resolved no anchor. The anchored run is the lab's.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is the checker, `files/pins.tsv` and `run.sh`; no product file and no product
bytes travel with it.

- Every answer is backed by a printed line and an exit status.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
