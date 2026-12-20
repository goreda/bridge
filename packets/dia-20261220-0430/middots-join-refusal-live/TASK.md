# middots-join-refusal-live: `/join` refuses a code that is not four characters with HTTP 400, reason `code-length`, and the route that reaches it is the `POST /join` branch of the worker

Cut 2026-12-20 04:31 (+03). For: in2. Class: product card (real product slice; the acceptance is the product tree's own lines, not a fixture the desk wrote).
Accountable: the middots lane lead.
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## The claim

`/join` refuses a code that is not four characters with HTTP 400, reason `code-length`, and the route that reaches it is the `POST /join` branch of the worker.

## Pins

Read off `goreda/middots main 40cad86e`. Every anchor is the line's own text, trimmed.

| pin | file:line | anchor | role |
| --- | --- | --- | --- |
| `p1` | `service/src/magic-link-routes.mjs:211` | `return reply({ error: `a code is exactly 4 characters (got ${codeLength})`, reason: 'code-length', codeLength }, 400);` | target |
| `p2` | `service/src/worker.ts:1192` | `if (path === "/join" && req.method === "POST") return join(env, req, h);` | caller |

## Acceptance

Run with `PRODUCT_TREE` pointing at a checkout of that tree:

- `PRODUCT_TREE=<tree> python3 files/check-middots-join-refusal-live.py files/pins.tsv TASK.md` -> `middots-join-refusal-live_ANCHORS_OK rows=2 checked=2`, exit 0.
- A row whose anchor is not on its line -> `REFUSED ANCHOR_NOT_ON_LINE <path>:<line>`, exit 1.
- A file that is not in the tree -> `REFUSED FILE_NOT_IN_TREE <path>`, exit 1.
- Without `PRODUCT_TREE` the checker checks the table's shape only and says `middots-join-refusal-live_STRUCT_OK rows=2`; that is not the claim.
- The card's own `run.sh` prints `ALL_CHECKS_PASS n=5`, and no other control count appears in this card.

## What the desk did not measure

`service/src/magic-link-routes.mjs` is on the bridge but `service/src/worker.ts` is not, so the desk did not resolve either anchor: a card is not cut on a half-read tree. The anchored run is the lab's.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is the checker, `files/pins.tsv` and `run.sh`; no product file and no product
bytes travel with it.

- Every answer is backed by a printed line and an exit status.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
