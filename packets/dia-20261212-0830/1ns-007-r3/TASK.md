card=7  base=0dde498f  lines=479  sites=2  tree=81465226  revision=r3

# Card 7 r3: `PhotonAdmission.Sender.sample` and `.ack` say which condition failed

Delta against the file as it stands in the lane after the 308 tail fix landed: 479 lines, content sha256
`0dde498fb5c2235216313d8557a00433bcd2c252b0e305ac0a1c46d030b5ebae`. The card declares `ad4d4137`/434 lines,
which is the export before cards 308 and its tail fix landed; this cut is against the lane's current bytes, per
rule 62's continuation (the declared base is compared with the lane's blob at application time, and a moved base
means a re-cut, not a new acceptance value).

```
hunks=2 added=134 removed=18 outside_region=0  (numstat from the applied file, git diff --no-index)
patched_sha256 c988854d8ec61bde042ba944cffc665495634262d6429d96cf51751e1f988f91  lines=595
```

Neither hunk touches the tail-fix region: `var tail: String?` is still there once, and the tail read stays inside
`withCString`.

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

## The r2 discrepancy is closed here

r2's shape gave the document generation and the document name one case, `documentMismatch`, while acceptance 1
said no condition may share a case. r3 splits them - `generationMismatch(expected:got:)` and
`documentNameMismatch(expected:got:)`, each carrying both numbers - and the test drives both directions: a
receipt whose generation matches and whose name does not, and the reverse.

## Measured in the desk's box (Swift 6.2.1)

- `swiftc -typecheck` over `GorAVPlaybackCore`: **0 errors**.
- `files/SAMPLE-tests.swift`: **ALL_CHECKS_PASS n=29** (nine sample refusals, twelve ack refusals, the
  collected-then-learned run, the boolean wrappers, the retryable table).
- `patch -p1 --dry-run` on the base copy: OK; applied sha256 equals the declared value.
