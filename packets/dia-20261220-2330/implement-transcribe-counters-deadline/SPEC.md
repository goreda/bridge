# implement-transcribe-counters-deadline

Project: middots. Kind: change, implementation packet. Independent reviewer: in2.

## Why this packet exists

The 22:43 card `bound-transcribe-counters-read` came back as a static verdict: the shown read carries no local
deadline, a separate caller signal does not cover it, and the lab named the missing half - changed source, a
source-backed time budget and a run. This packet is the delivery base for that change. It supersedes the 22:43 card;
the 22:43 verdict is not re-opened.

## The deadline is a chosen policy

**`COUNTERS_DEADLINE_MS = 5000`, chosen by the owner. It is not derived from source.**

The reason, in the owner's terms: the counters read is one small JSON GET, anything past five seconds is already a
failure from the person waiting on the panel, and five seconds sits far inside the 60 s budget window so the two
numbers can never be read as the same thing again.

An earlier draft of this packet took the budget module's `windowMs = 60000` as the deadline. That was a category
error: 60000 is a rolling rate-limit window, not a request timeout. It is not the deadline here.

## Scope: the fetch, and nothing else

This card bounds the counters fetch. It does not bound lock acquisition: the module's signal checks do not cancel a
pending `locks.request` (`admin-transcribe-budget.js:8`, `:12`), so that is out of scope. A non-urgent budget overrun
already returns without waiting - it throws a `localDeferred` error carrying `retryAfterMs` (`:22`) - so there is
nothing to bound there either.

## The rate-limit facts, kept as rate limits

These are the budget module's behaviour, carried for context and labelled for what they are. None of them is the
deadline.

| what | where | value |
| --- | --- | --- |
| rolling window and ceiling | `admin-transcribe-budget.js:3` | `windowMs=60000`, `ceiling=50` |
| the reservation takes a signal | `admin-transcribe-budget.js:10-11` | `reserve(kind, job='', {signal}={})` |
| the non-urgent limit | `admin-transcribe-budget.js:18` | `limit = urgent ? ceiling : ceiling - 8` = 42 requests per window |
| a non-urgent overrun | `admin-transcribe-budget.js:22` | throws `localDeferred` with `retryAfterMs`; it does not wait |
| the read's own reservation | `app.js:1319-1320` | `createRequestBudget({scope})`, then `reserve('other')` |
| the unbounded read | `app.js:1322` | the counters `fetch(...)` passes no signal |
| `poll` gate | `admin-transcribe-budget.js:16`, `:20` | 4 s per job, skipped while the tab is hidden |
| `recovery` | `admin-transcribe-budget.js:15` | skipped while a capture is live |
| capture marker | `admin-transcribe-budget.js:14` | 15 minutes |

## Delivery base

- base SHA: `6db97946cd9b8c7259b32967a625376397b3632c` (middots lane-1 snapshot). It carries the shown read; it is not the newest export, and the
  implementation must say which base it applied the patch to.
- full source, shipped byte-exact: `files/src/app.js`, 3146 lines, sha256 `6ac2b5dcbc7117ee94d4907bfff8fa429f03847784a3a818183e00efa1a52bb3`.
- the budget module, shipped and hashed: `files/src/admin-transcribe-budget.js`, 27 lines, sha256 `b03a58a1d4faf2b24698ad9beda402ca8493c759ab939a20c89c9a103ff0c3b4`,
  received from the middots repo root at `6db97946cd9b8c7259b32967a625376397b3632c`, recorded in `files/desk-sources.tsv` because it is not on the
  bridge. `sh run.sh` verifies the packet copy against that record and prints `desk=1`.
- pins and anchors: `files/pins.tsv`, `files/anchors.tsv`.
- the test skeleton `files/tests/transcribe-counters-deadline.test.mjs` runs on Linux with node only, and is
  NOT_RUN.

## Requested change

- Give the counters fetch a local deadline of `COUNTERS_DEADLINE_MS = 5000` with one `AbortSignal`, and clear it on
  success, non-OK and timeout alike.
- Treat a budget refusal (the `localDeferred` error at `:22`) as the existing "no mount" fallback, with no network
  call at all.
- Keep the success-gated import at `:1325`, the fallback at `:1330` and the cleanup at `:1331` unchanged. No retry,
  no new network access, no change to any other fetch in the page.
- Extract the read into a small exported function so it can be driven by a test with an injected fetch and clock.

## Product acceptance (NOT_RUN)

- `files/tests/transcribe-counters-deadline.test.mjs`: T1-T6 as named in the skeleton - fast success, non-OK, a
  fired deadline at `COUNTERS_DEADLINE_MS`, cleanup on all three, a budget refusal that falls back without a network
  call, and a negative control that leaves the timer armed after success.
- Use a fake clock; the test asserts the armed value equals the chosen constant, and the constant equals 5000.

## The LEDGER line

The return fills `files/LEDGER-template.tsv`. Its `ledger_line` names every base SHA the patch was applied to, and
`deadline_ms` says **CHOSEN POLICY** - the value is a decision, not a measurement or a value read off a module.

## What the desk verified, and what it did not

Verified at `6db97946cd9b8c7259b32967a625376397b3632c`: the seven `app.js` lines above, the module lines above, the absence of a signal on
`app.js:1322`, the module's hash, and every byte in `files/src/` against `files/pins.tsv` and
`files/desk-sources.tsv`. Not verified: any runtime behaviour and any test result. The desk ran only `sh run.sh`.
