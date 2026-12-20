# middots-mail-probe-endpoints: the mail-flows probe takes its three endpoints from the environment with named defaults, and prints `ALL FLOWS PASS` only when the failure count is zero

Cut 2026-12-20 04:31 (+03). For: in2. Class: product card (real product slice; the acceptance is the product tree's own lines, not a fixture the desk wrote).
Accountable: the middots lane lead.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## The claim

The mail-flows probe takes its three endpoints from the environment with named defaults, and prints `ALL FLOWS PASS` only when the failure count is zero.

## Pins

Read off `goreda/middots main 40cad86e7a5d49c7b61b55058c0526dad9cf64e2`. Every anchor is the line's own text, trimmed.

| pin | file:line | anchor | role |
| --- | --- | --- | --- |
| `p1` | `service/tools/mail-flows-probe.mjs:13` | `const SYNC = process.env.SYNC_URL \|\| 'https://middots-sync.middots.workers.dev';` | target |
| `p2` | `service/tools/mail-flows-probe.mjs:14` | `const SITE = process.env.SITE_URL \|\| 'https://middots.com';` | target |
| `p3` | `service/tools/mail-flows-probe.mjs:15` | `const MAIL = process.env.MAIL_URL \|\| 'https://middots-mailing.middots.workers.dev';` | target |
| `p4` | `service/tools/mail-flows-probe.mjs:87` | `console.log(failures === 0 ? 'ALL FLOWS PASS' : `${failures} FLOW(S) FAILED`);` | measurement |

## Acceptance

Run with `PRODUCT_TREE` pointing at a checkout of that tree:

- `PRODUCT_TREE=<tree> python3 files/check-middots-mail-probe-endpoints.py files/pins.tsv TASK.md` -> `middots-mail-probe-endpoints_ANCHORS_OK rows=4 checked=4`, exit 0.
- A row whose anchor is not on its line -> `REFUSED ANCHOR_NOT_ON_LINE <path>:<line>`, exit 1.
- A file that is not in the tree -> `REFUSED FILE_NOT_IN_TREE <path>`, exit 1.
- Without `PRODUCT_TREE` the checker checks the table's shape only and says `middots-mail-probe-endpoints_STRUCT_OK rows=4`; that is not the claim.
- The card's own `run.sh` prints `ALL_CHECKS_PASS n=5`, and no other control count appears in this card.

## What the desk did not measure

the desk holds no middots tree carrying `service/tools/mail-flows-probe.mjs`: the only middots snapshot on the bridge (`snapshots/middots-lane1-6db9794`) holds ten files and not this one, so the desk resolved no anchor. The anchored run is the lab's.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is the checker, `files/pins.tsv` and `run.sh`; no product file and no product
bytes travel with it.

- Every answer is backed by a printed line and an exit status.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
