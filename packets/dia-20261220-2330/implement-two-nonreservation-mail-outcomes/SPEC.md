# implement-two-nonreservation-mail-outcomes

Project: middots. Kind: change, implementation packet. Independent reviewer: in2. Packet copy: REDACTED.

## Why this packet exists

The 22:43 card `record-two-nonreservation-mail-outcomes` came back as a static verdict: the two sites are outside
the existing reservation outcome path, and the lab named the missing half - changed source, an outcome schema and
event counts, and a run. This packet is the delivery base for that change. It supersedes the 22:43 card as the thing
to act on; the 22:43 verdict is not re-opened.

## Delivery base

- base SHA: `e64098d537c69678251124e13d3faa963dc8ec88` (middots export). Every line below is from that base.
- full source, shipped in `files/src/`:
  - `service/src/magic-link-routes.mjs`, 407 lines - **REDACTED at line 91**, see `README.md` and `files/redactions.tsv`
  - `service/src/magic-link-core.mjs` (callee, `reserveLink`), 66 lines, byte-exact
- pins, per-line hashes and the one redaction: `files/pins.tsv`, `files/anchors.tsv`, `files/redactions.tsv`.
  `sh run.sh` proves the source bytes, every anchor, and that the copy differs from source only at line 91.
- the test skeleton `files/tests/mail-outcomes.test.mjs` runs on Linux with node only, and is NOT_RUN.

## The two sites

| site | line | what it is |
| --- | --- | --- |
| A | `magic-link-routes.mjs:126` | the `deliver` closure inside `start()`; its result reaches `reserveLink` (`magic-link-core.mjs:51`), which answers `{accepted:false,reason:'delivery indeterminate'}` at `:52` |
| B | `magic-link-routes.mjs:226` | `gone()`, the notice enqueue, which returns the transport answer directly and records nothing |

The reservation path already records itself at `:127`, `:137` and `:138`. Those three stay as they are and must not
gain a second event.

## Requested change

- One bounded local outcome label per outcome at each of A and B - a fixed vocabulary chosen by the implementation
  (for example accepted / refused / transport-error), never a claim that a recipient received anything.
- No recipient identity, address, link, token, job id, body or raw exception text in the event.
- No extra mail call, no retry, no change to the returned or raised result at either site.
- Reuse the existing record path where it fits (`deliveryOutcomeLine` at `:74`, the registry row at `:138`) rather
  than inventing a second sink; if a new sink is needed, it is injected, not a new global.

## Product acceptance (NOT_RUN)

- `files/tests/mail-outcomes.test.mjs`: T1-T5 as named in the skeleton - fake success and fake failure at each site
  produce exactly one event, no extra transport call and an unchanged answer; the reservation case gains no
  duplicate; a negative control that removes one new emission fails.
- The lab's earlier limits stand: event counts, schema compatibility and runtime behaviour are unproven until the
  implementation returns a changed revision and the test output.

## The LEDGER line

The return fills `files/LEDGER-template.tsv`. Its `ledger_line` names every base SHA the patch was applied to - a
patch carried onto a second base names both.

## What the desk verified, and what it did not

Verified at `e64098d537c69678251124e13d3faa963dc8ec88`: the two site lines, the reservation records at `:127`/`:137`/`:138`, `reserveLink`'s
indeterminate answer at `:52`, every byte of `magic-link-core.mjs`, and that the routes copy differs from source only
at line 91. Not verified: that a shipped sink exists for a new event, the event schema the implementation will
choose, any runtime behaviour, and any test result. The desk ran only `sh run.sh`.
