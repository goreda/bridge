card=5  base=c99229f0  lines=1588  sites=2  files=1  tree=4b651d8d  revision=r4  gates=macos_only

# Card 5: `AudioUnitSink.setVolume` and `resetRingForSeek`

Gate A only. `GorAVMacShell` links AudioToolbox, so nothing here claims a compile, a run or a behaviour
measurement; the five acceptance causes and the `resetButStopped` seam are the runner's.

## Base, verified

`Sources/GorAVMacShell/AudioUnitSink.swift`, 94,024 B, 1,588 lines, blob `[product blob]`, content sha256 `ee4e72f7...`
(from `snapshots/gorav-lane-5e35bcb1-cards-5-1c-8/`). My earlier copy was `f98e3497`/1585, three lines behind.

## The delta

```
hunks=4 added=76 removed=14  patched_sha256 cf886a0fad0b5d1a...  lines=1650
```

Card maps five hunks; four were measured. The two `resetRingForSeek` body sites (the four pre-stop causes and the
restart failure) sit inside one function a few lines apart, so they fall in one hunk. No path is missing:
`VolumeRefusal`/`VolumeSetOutcome` (:914, :927), `setVolumeOutcome` (:933), the `setVolume` wrapper (:960),
`RingResetRefusal`/`RingResetOutcome` (:966, :979), `resetRingForSeekOutcome` (:985), the `resetRingForSeek`
wrapper (:1060).

- `VolumeRefusal.retryable` is true only for `halRefused(kAudioUnitErr_CannotDoInCurrentContext)`.
- `RingResetRefusal.retryable` is true for `deviceUnavailable` and `sessionStopping`, false for the other two.
- The HAL status is carried, not thrown away; the ledger notes and their order are unchanged.
- The restart failure returns `resetButStopped(generation:status:)`: the fence generation advanced, the ring and
  events were reset, and the unit is stopped, all three stated by the outcome alone.
- Both wrappers keep their signatures. One deliberate consequence, and the card asks for it: `resetRingForSeek`
  now answers the new generation on the restart-failure path instead of `nil`, because the fence did advance.

## Gate A, measured here

- The patch applies to the declared base; the applied file's sha256 is the value above (1,650 lines).
- Textual checks: the four declarations exist; the wrappers are derived from the outcomes; no `return false` or
  `return nil` remains in the two named functions; `kAudioUnitErr_CannotDoInCurrentContext` is the only retryable
  HAL status named.

## Not claimed

No compile, no run, and no test for `resetButStopped`'s seam: whether the harness can make `AudioOutputUnitStart`
fail is the runner's question, and if it cannot, that case is reported as untested rather than dropped.
