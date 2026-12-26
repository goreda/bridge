card=8  base=5603de2f  lines=1526  sites=2  files=1  tree=5e35bcb1  revision=r6  gates=macos_only  after=9

# Card 8 r6: `MetalPresenter.show`, both overloads

Gate A only. `GorAVMetalPresenter` links Metal and AppKit; nothing here claims a compile, a run or a behaviour
measurement.

## Base, verified, and it is card 9's result

`Sources/GorAVMetalPresenter/core/MetalPresenter.swift`, blob `[product blob]`, **1,526 lines**, content sha256
`baeaacde...` - the file as it stands after card 9 landed. Cut on this, not on the card's `3477b7f5`/1522: the
card says `after=9`, and a delta against the pre-9 bytes would revert `closeResidualPending` and
`residual.pendingCount`.

## The delta

```
hunks=12 added=94 removed=20  patched_sha256 eb5147c929630cfa...  lines=1600
```

The card maps six sites; the measured diff has **twelve hunks** because the two functions are rewritten in
interleaved pieces (each `return` becomes its own hunk). All six mapped sites are present, none is extra:

| site | where it landed |
|---|---|
| `ShowRefusal`, `ShowOutcome` declarations | :1046-1080, above the unticketed `show` |
| unticketed: policy, payload, closed, identity, upload | `showOutcome(_:)` :1090-1130 |
| unticketed: no layer, stereo refusal, present result | :1158 (`.accepted`), :1174 (`.refused(.stereoBindingRefused)`), :1186-1196 |
| unticketed wrapper | :1200-1205 |
| ticketed: the six pre-commit causes plus `commitRefused` | `showOutcome(_:admission:)` :1210-1330 |
| ticketed: `committedNothingAssigned` and the wrapper | :1334 (`guard assigned, let identity = assignedIdentity else { return .committedNothingAssigned }`), :1340-1345 |

## Textual checks (Gate A)

- The stereo-refusal path returns `.refused(.stereoBindingRefused(reason:))`, never `true`; the refusal event is
  still emitted and the counter still moves.
- No layer is `.accepted(identity:)`, never `.shown`, in both overloads.
- `commitRefused` takes **`CancelCommit.FrameCommitRefusal`** - the card's `CommitRefusal` name is stale, and this
  is the third card where a type name in the card text was wrong (306, 309, now 8).
- Both `Bool` wrappers are derived from the outcome and treat `committedNothingAssigned` as false.
- The patch applies to the declared base; the applied file's sha256 is the value above (1,600 lines).
- Card 9's lines survive: `residual.pendingCount` (2) and `closeResidualPending` (1) are still there.

## Not claimed

No compile, no run. The twelve path tests, the ticket-consumed assertion for row 6, the eight telemetry counters
and the byte-identical presenter output are all macOS-only.
