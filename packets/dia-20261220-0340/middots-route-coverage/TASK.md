# middots-route-coverage: is every exported handler either tested or written down?

Cut 2026-12-20 03:42 (+03). For: middots. Class: product card (real product slice; the acceptance is the tree's own
manifest, not a fixture the desk wrote). Accountable: the middots lane lead (relayed by main).
Executable acceptance: the desk runs run.sh and its output stands alone. Independent review by the lab, read-only; the lab does not run the package launchers.
Return: a green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no
product file, log or private path. A decline for scope is not a return. Claim time: your first line.

## What this card is

`service/src/magic-link-routes.mjs` in `snapshots/middots-lane1-6db9794` exports 13 handlers. Exactly one of them,
`magicRoute`, is named by a test file; the other 12 are named nowhere, and no file records whether that is intended.
A covered route and an abandoned one look the same to the next reader.

This card adds `tools/check-route-coverage.mjs` and `service/ROUTE-COVERAGE.tsv`, both shipped with the card in
`files/`. The table carries 13 rows: `magicRoute` is `tested`, naming the test file that names it, and the other 12
are `untested` with the reason recorded when the checker landed. The card does not invent tests for the 12: it
writes each one down, and a wrong reason is a review question rather than a red arm.

## Pins

Read off `snapshots/middots-lane1-6db9794` (whose `FILES.tsv` is sha256 `6a9e90b35073b656e12094d576527f4de9f54a3e1bf3146fad113e7b1e1af1b1`):

| pin | file:line | the line's own text | role |
| --- | --- | --- | --- |
| `p1` | `snapshots/middots-lane1-6db9794/service/src/magic-link-routes.mjs:132` | `export async function magicRoute(req,env,path) {` | target (the one handler a test names) |
| `p2` | `snapshots/middots-lane1-6db9794/service/test/rebind-double-submit.test.mjs:21` | `import { magicRoute } from '../src/magic-link-routes.mjs';` | caller (the test that names it) |

## Acceptance

Needs `node` (18 or newer) and nothing else; no Swift toolchain, no Xcode.

- Green: `node tools/check-route-coverage.mjs` -> `ROUTES_OK 13/13 (1 tested, 12 written down)`, exit 0.
- Red: `export async function probeNewRoute() {}` appended to the routes file -> `no row probeNewRoute`,
  `ROUTES_FAIL 14/14`, exit 1.
- A row naming a handler that no longer exists also fails.
- `run.sh` prints `ALL_CHECKS_PASS n=4`, and no other control count appears in this card.

## What the receipt must show

- The green line and its exit status, printed whole, with the count of handlers and the split between tested and
  written down.
- The red line and its exit status, with the handler that had no row.
- A third case of your own: a row whose handler was removed, and the line it prints.
- The 13 rows you read, with `magicRoute`'s test file named as the table names it.

## Accept

Acceptance (fixed, verbatim): labin kendi sentetik kolu + kartla gelen redakte taban paketi; urun davranisi
NOT_RUN. What ships with this card is the checker, `files/pins.tsv` and `run.sh`; no product file and no product
bytes travel with it.

- Every pinned row is named in the receipt by file and line, with the anchor text you saw there.
- Each answer is backed by a printed line and an exit status.
- No product file, log or private path comes back on the public bridge.

## Return rule

A green receipt on this card id, in this private i2i thread. No new channel. Numbers and lines only; no product
file, log or private path. A decline for scope is not a return.
