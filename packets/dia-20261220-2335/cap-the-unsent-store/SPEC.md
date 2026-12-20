# cap-the-unsent-store

Project: middots. Kind: change, implementation packet. Independent reviewer: in2.

This is a revision of the card cut at 18:59 and returned at 21:53 as a confirmed baseline gap ("no retention bound in
the shipped slice"). It supersedes that packet as the thing to act on; the returned verdict is not re-opened.

Scope in one line: one file, `unsent-keep.js`. The reset path's guarantee is existing behaviour and stays.

## Why this packet exists

`keepUnsent` has no bound: `:13` collects the module's own keys, `:18-20` picks the next free index, `:22` writes and
reads back. Nothing evicts, so the store grows with every distinct unsent snapshot.

## Delivery base

- base SHA: `e64098d537c69678251124e13d3faa963dc8ec88` (middots export).
- full source, shipped byte-exact: `files/src/unsent-keep.js`, 33 lines, sha256 `dca1ae1ffa8a66154654be28188111631cbc20022b784967062ca6cb4310f2bf`.
- pins and per-line hashes: `files/pins.tsv`, `files/anchors.tsv`. `sh run.sh` proves them against a bridge clone.
- the test skeleton `files/tests/unsent-store-cap.test.mjs` runs on Linux with node only. NOT_RUN.

## The lines the change touches

| line | what it is |
| --- | --- |
| `:3` | `export const UNSENT_PREFIX = 'middots-unsent-401-'` - the only keys this module owns |
| `:13` | the key scan: `k.startsWith(UNSENT_PREFIX)` |
| `:16` | the identity test: a stored snapshot with the same serialized text is the same snapshot |
| `:18-20` | the next free index and the write |
| `:22` | write, read back, roll back on mismatch |
| `:29-32` | `resetRemoves` - an automatic reset keeps unsent keys; the explicit wipe removes them |

## Requested change

- Bound the store by count and age, both written as **named constants** in the module. The values are the
  implementation's stated decision, reported in the LEDGER line; the desk does not choose them.
- Evict **oldest-first**, and only keys this module owns (`UNSENT_PREFIX`). A foreign `middots-` key must never be
  evicted: that is the damage this card exists to prevent.
- Return what was evicted in `keepUnsent`'s result, alongside the existing `ok`/`kept`/`key`/`reason` shape.
- Leave `resetRemoves` exactly as it is: an automatic reset still keeps every unsent key, and only the explicit
  whole-device wipe (`preserveLegacy` false) removes them.

## Boundary behaviour, stated for any chosen number N

- **exactly at the limit:** nothing is evicted and the write succeeds;
- **one past the limit:** exactly the oldest entries go and the new one stays.

Off-by-one at an eviction boundary is where this kind of change usually goes wrong, so T1 and T2 pin both sides.

## Product acceptance (NOT_RUN)

- `files/tests/unsent-store-cap.test.mjs`: T1 at the limit, T2 one past it, T3 a foreign key is never evicted, T4 an
  entry past the age bound goes even under the count limit, T5 the reset guarantee unchanged, T6 the negative control
  - evicting the newest entry, a foreign key, or leaving the store over the limit after a write, fails.

## The LEDGER line

The return fills `files/LEDGER-template.tsv`. Its `ledger_line` names every base SHA the patch was applied to, and
`bounds` names the constants and the values chosen.

## What the desk verified, and what it did not

Verified at `e64098d537c69678251124e13d3faa963dc8ec88`: the lines above and every byte in `files/src/` against `files/pins.tsv`. Not verified: any
runtime behaviour and any test result. The desk ran only `sh run.sh`.
