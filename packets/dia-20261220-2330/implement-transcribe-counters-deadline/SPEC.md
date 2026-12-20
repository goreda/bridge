# implement-transcribe-counters-deadline

Project: middots. Kind: change, implementation packet. Independent reviewer: in2.

## Why this packet exists

The 22:43 card `bound-transcribe-counters-read` came back as a static verdict: the shown read carries no local
deadline, a separate caller signal does not cover it, and the lab named the missing half - changed source, a
source-backed time budget and a run. This packet is the delivery base for that change, with the budget module's own
bytes pinned so the deadline has a source in hand. It supersedes the 22:43 card; the 22:43 verdict is not re-opened.

## Delivery base

- base SHA: `6db97946cd9b8c7259b32967a625376397b3632c` (middots lane-1 snapshot). This is the base that carries the shown read; it is not the newest
  export, and the implementation must say which base it applied the patch to.
- full source, shipped byte-exact: `files/src/app.js`, 3146 lines, sha256 `6ac2b5dcbc7117ee94d4907bfff8fa429f03847784a3a818183e00efa1a52bb3`.
- the budget module, shipped and hashed: `files/src/admin-transcribe-budget.js`, 27 lines, sha256 `b03a58a1d4faf2b24698ad9beda402ca8493c759ab939a20c89c9a103ff0c3b4`,
  received from the middots repo root at `6db97946cd9b8c7259b32967a625376397b3632c`. It is recorded in `files/desk-sources.tsv`, not in
  `files/pins.tsv`, because it is not on the bridge; `sh run.sh` verifies the packet copy against that record and
  prints `desk=1`.
- pins and per-line hashes: `files/pins.tsv`, `files/anchors.tsv` (app.js against the bridge; the module against the
  desk record). `sh run.sh` proves all of it.
- the test skeleton `files/tests/transcribe-counters-deadline.test.mjs` runs on Linux with node only, and is
  NOT_RUN.

## The deadline, and where the number comes from

| what | where | value |
| --- | --- | --- |
| the budget window | `admin-transcribe-budget.js:3` | `windowMs=60000`, `ceiling=50` |
| the reservation takes a signal | `admin-transcribe-budget.js:10-11` | `reserve(kind, job='', {signal}={})`, checked before and after the critical section |
| the non-urgent limit | `admin-transcribe-budget.js:18` | `limit = urgent ? ceiling : ceiling - 8` = 42 requests per window |
| a non-urgent overrun | `admin-transcribe-budget.js:22` | throws a `localDeferred` error carrying `retryAfterMs`; it does not wait |
| the read's own reservation | `app.js:1319-1320` | `createRequestBudget({scope})`, then `reserve('other')` - non-urgent |
| the unbounded read | `app.js:1322` | the counters `fetch(...)` passes no signal |

So the deadline is the module's own window: **60000 ms, from `admin-transcribe-budget.js:3`**. The reservation that
precedes the read is scoped to exactly that window, so a read that outlives it holds a slot that has already expired.
The desk did not pick this number; it is read off the module and the call site.

## Requested change

- Arm one `AbortSignal` with `windowMs` and hand it to both the reservation (`reserve('other','',{signal})`) and the
  counters fetch, so a stalled server ends the read inside the window that reservation belongs to.
- Treat a budget refusal (the `localDeferred` error at `:22`) as the existing "no mount" fallback, with no network
  call at all.
- Keep the success-gated import at `:1325`, the fallback at `:1330` and the cleanup at `:1331` unchanged. No retry,
  no new network access, no change to any other fetch in the page.
- Extract the read into a small exported function so it can be driven by a test with an injected fetch and clock.

## Facts worth carrying, not numbers to invent

- `poll` also has a 4 s per-job gate and is skipped while the tab is hidden (`admin-transcribe-budget.js:16`, `:20`).
- `recovery` is skipped while a capture is live (`:15`).
- the capture marker lives 15 minutes (`:14`).

## Product acceptance (NOT_RUN)

- `files/tests/transcribe-counters-deadline.test.mjs`: T1-T6 as named in the skeleton - fast success, non-OK, a
  fired deadline at `windowMs`, cleanup on all three, a budget refusal that falls back without a network call, and a
  negative control that leaves the timer armed after success.
- Use a fake clock; the test asserts the armed value equals `windowMs` from the module, not a literal the test chose.

## The LEDGER line

The return fills `files/LEDGER-template.tsv`. Its `ledger_line` names every base SHA the patch was applied to, and
`deadline_ms` names the `file:line` that carries the value.

## What the desk verified, and what it did not

Verified at `6db97946cd9b8c7259b32967a625376397b3632c`: the seven `app.js` lines above, the six module lines above, the absence of a signal on
`app.js:1322`, the module's hash, and every byte in `files/src/` against `files/pins.tsv` and `files/desk-sources.tsv`.
Not verified: any runtime behaviour and any test result. The desk ran only `sh run.sh`.
