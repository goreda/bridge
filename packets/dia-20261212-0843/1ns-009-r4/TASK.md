card=9  base=100d0ddf  lines=2777  sites=3  files=3  tree=9da4d2f2  revision=r4  gates=linux+macos

# Card 9: the close path drops the measurement the transition path treats as a gate

Gate A only. `GorAVMetalPresenter` links Metal and AppKit, so nothing here claims a compile, a run or a behaviour
measurement; Gate B belongs to the macOS runner.

## Base, verified in the desk's box before cutting

| file | blob | lines | bytes | sha256 |
|---|---|---|---|---|
| `core/MetalRenderer.swift` | `[product blob]` | 2777 | 155205 | `0c741cbd...` |
| `core/MetalPresenter.swift` | `[product blob]` | 1522 | 87602 | `a2adba08...` |
| `core/MetalPresenterTelemetry.swift` | `[product blob]` | 136 | 6563 | `86147727...` |
| `cli/MetalCheck.swift` (not edited) | `[product blob]` | 547 | 33768 | `87feac97...` |

The first two come from `snapshots/main-bytes/gorav-lane-9da4d2f2-card9/`, the last two from the desk's own
export. `MetalCheck.swift` is untouched by this delta and keeps its blob; that is part of the acceptance.

## The delta

```
MetalRenderer.swift             hunks=2 added=25 removed=3   patched_sha256 a600b5a3da5e6614...  lines=2799
MetalPresenter.swift            hunks=2 added=6  removed=2   patched_sha256 baeaacde46ea5a12...  lines=1526
MetalPresenterTelemetry.swift   hunks=1 added=3  removed=0   patched_sha256 74adcaff47d8c69b...  lines=139
```

Applied counts declared at cut time (rule 19: an acceptance carries the result's numbers, not the base's). The
card's earlier revision quoted the base counts as if they were the result; the numbers above are what the applied
files measure.

- `CloseResidual` is declared in `MetalRenderer` with `sealPending`, `drainPending`, `pendingCount` and
  `quiesced`; `close(maxWaitSeconds:)` keeps its **name** and now returns it. No wrapper, no second close path.
- `counters.drainResidualEvents` sits beside `sealResidualEvents` and is incremented when the drain phase leaves
  readers in flight.
- `MetalPresenterTelemetry.closeResidualPending` is declared and written by `windowShouldClose`, which no longer
  discards the return.
- `MetalPresenter.close() -> Int` keeps its signature and returns `residual.pendingCount`, so `MetalCheck`'s
  `residual == 0` keeps its meaning and that file is not edited.

## Gate A, measured here

- All three patches apply to the declared bases; the applied files' sha256 are the values above, and the applied
  line counts are 2,799 / 1,526 / 139.
- `cli/MetalCheck.swift` after the patch: blob `[product blob]`, 547 lines - unchanged.
- Textual checks: `Error, Sendable, Equatable` on `CloseResidual`; `commitRefused` is not part of this card;
  `close` still has one name; `windowShouldClose` records `residual.pendingCount`.

## Not claimed

No typecheck, no run, no behaviour. B1-B4 (drain-timeout visibility, the seal counter's single increment, the
shared vocabulary, the clean-close direction) are macOS-only because every one of them constructs a renderer.
