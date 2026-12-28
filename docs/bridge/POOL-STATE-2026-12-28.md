# Pool state, 2026-12-28: the labs are idle because the queue has nothing to give them

The position, in the words it was given in:

> the pool has no card that is both unreturned and reproducible. Five reproducible, and all five are already
> returned - three cut today, two from 23 December. Five unreturned, and none of them reproducible. So the labs
> are idle because the queue has nothing to give them, not because nobody got round to it.

What stands behind each half, measured here today. The tool is `tools/base-reproducible.py`; the per-card record
is `docs/bridge/BASE-REPRODUCIBILITY.tsv`; the count is `BASE_REPRODUCIBLE ready=10 ready_reproducible=5
ready_not=5` at bridge `60e46c872`.

## The five reproducible

| card | lab | base, named in the card text | what proves the bytes |
|---|---|---|---|
| `runner-seek-case` | in2 | `gorav a1b15f6a3f5b35316a14e3441c43974c7c75171d` | 87 carried files compared byte for byte at that commit |
| `commentary-aware-default-audio-track` | 1ns | `gorav a1b15f6a3f5b35316a14e3441c43974c7c75171d` | 8 carried files compared byte for byte |
| `runner-stall-case` | 1ns | `gorav a1b15f6a3f5b35316a14e3441c43974c7c75171d` | 87 carried files compared byte for byte |
| `implement-expire-is-idempotent` | 1ns | `gorav 7a353238743367701e7d84fc97eee1791b5d6ffe` | base blob sha256 named in the card and verified at that commit |
| `implement-fetch-calls-carry-their-deadline` | in2 | `middots 9148d1f8deb3e85b0c8d4a7dd55007b285e8937b` | the base blob sha256 `288fbaa1...` named and verified at that commit |

Two of these carry a return in this repository: `implement-expire-is-idempotent` came back on 2026-12-23 and is
recorded `held-privately` (`RETURNS-1NS.md:172`); `implement-fetch-calls-carry-their-deadline` came back on
2026-12-23 and was superseded on 2026-12-26 (`docs/DISPATCH.tsv:1008`). The other three were cut today and have
no return record here; their work is already returned on the seat that did it - `runner-seek-case` asks for a case file on the headless runner, which in2 returned and the desk accepted - which is a report from the desk's channel and not a
row in this repository. That difference is the one place this record rests on a report rather than on a file.

## The five not reproducible

| card | lab | why its base cannot be stood on |
|---|---|---|
| `implement-an-issuer-names-why-it-refused` | in2 | its own text: `Base: private unreproducible` |
| `implement-a-check-that-cannot-check-does-not-exit-clean` | in2 | its own text: `Base: gor unreproducible` |
| `implement-a-gate-with-no-capture-is-not-clean` | in2 | no base commit named; `private payload, named not carried` |
| `implement-a-backend-refusal-keeps-its-code` | in2 | base `gorav 4b651d8d8` named and resolvable, but its `pins.tsv` claims a product source file under `files/Sources/GorAVCore/` which the packet does not carry |
| `implement-a-missing-transfer-is-not-an-out-of-route-value` | in2 | same shape: claims a product source file under `files/Sources/GorAVCore/`, absent from the packet |

## What makes the pool workable again

Not a filler card. Bases named in the card text, verified against bytes, and the carriage check behind them:
`tools/check-pins-carriage.py` refuses new work whose `pins.tsv` claims a path the packet does not contain, and
the standing debt it measures - 246 rows over 80 packets on 2026-12-28 - is printed on the round line as a
non-failing number so it can only fall.
