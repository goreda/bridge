card=7  base=601fb416  lines=478  sites=2  tree=41d94775  revision=r2

# Card 7 r2: `PhotonAdmission.Sender.sample` and `.ack` say which condition failed

Delta against the file as landed at `41d94775`: 478 lines, blob `601fb416...`, content sha256
`601fb416e365fd9df2a92ead20bd90f7ae6a4b3bef70bf3a49f865cb349f2160`. The card declares `ad4d4137`/434 lines,
which is the export before card 308 landed; the site lines below are the landed file's.

```
hunks=2 added=129 removed=18 outside_region=0  (numstat from the applied file, git diff --no-index)
patched_sha256 fafd5cc131be33d59b2b90b0f29bdc7b34c0fa9ff49f06911b2a437a860d94b7  lines=589
```

## Hunk map

| site | hunk |
|---|---|
| `LearningRefusal`, `SampleOutcome`, `AckRefusal`, `AckOutcome` declarations, above `ack` | 1 |
| `ackOutcome` + `ack` wrapper | 1 |
| `sampleOutcome` + `sample` wrapper | 1 |

Measured: 2 hunks. The declarations and `ackOutcome` are adjacent (the declarations sit directly above the
function), so they fall in one hunk; `sampleOutcome` is the second. No site is missing: all three are present.

## The two findings the card carries, implemented

- `sample`'s case 3 is `collected(samples:needed:)`, not a refusal. Three samples give `collected(1,3)`,
  `collected(2,3)`, then `learned(look:)`. The state machine, the `hold` reasons and the log lines are untouched.
- `ack`'s ten-condition guard is split into sequential guards, each with the same `hold(reason: "invalid-ack")`,
  so the state after a refusal is byte-identical; the return now names the condition.

## One discrepancy for the architect

Acceptance 1 says "no condition may share a case with another", but the declared shape gives the document
generation and the document name one case, `documentMismatch`. Implemented the declared shape; the test
exercises both sides (wrong generation, wrong name) against that one case. Splitting it into
`generationMismatch` / `documentNameMismatch` is the architect's call, and it would change `patched_sha256`.

## Measured in the desk's box (Swift 6.2.1)

- `swiftc -typecheck` over `GorAVPlaybackCore`: **0 errors**.
- `files/SAMPLE-tests.swift`: **ALL_CHECKS_PASS n=28** (nine sample refusals, eleven ack refusals, the
  collected-then-learned run, the boolean wrappers, the retryable table).
- `patch -p1 --dry-run` on the base copy: OK; applied sha256 equals the declared value.
