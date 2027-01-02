# returns/1ns-four-20270102 - the desk's verdict

**Label: (b) measured, and the behaviour is already in the delivery tree.** All four cards. Recorded 2027-01-02,
same day as the return (main's same-day rule).

**No landing, because a landing would be a re-application.** Each return's patch adds behaviour that the delivery
tree already carries; applying it again would not be a landing, it would be a second copy of the same code.

| card | what the return claims | where it already is |
| --- | --- | --- |
| `implement-late-handoff-is-a-recorded-violation` | a hand-off that arrives in a stage that cannot accept it is counted as a violation, not swallowed | `NativeProbe.swift:76` `private var lateHandoffList: [UInt64] = []`; `:90-94` the else-branch incrementing `violationCount` and `violationsBySession[session]` and appending under the 64 cap |
| `implement-impossible-headroom-is-not-published` | an `edrActive` headroom that is not finite and greater than 1.0 is refused at publish rather than published | `HDRSurfaceState.swift:193` `case impossibleHeadroom(revision: UInt64, headroom: Double)`; `:229-231` the publish gate that returns it |
| `implement-cadence-window-is-one-clock` | the cadence window expires on the completion clock, not on a wall clock | `FrameCadence.swift:36` paired `ptsSamples`, `:58` the append, `:74` the expiry filter on `$0.completed` |
| `implement-work-line-counts-its-own-samples` | the FRAME-WORK line prints its own sample count | `FrameCadence.swift:89` `count`, printed by FRAME-WORK at `:138-139`, beside FRAME-INTERVAL at `:130-131` |

**Measured twice, and the second time is the one this verdict rests on.** The gor lane measured the tree at
`f2a104a87` at 04:12 +03; the desk re-measured the two `NativeProbe`/`HDRSurfaceState` positions in its own copy of
the tree at 06:51 +03 rather than copying its own record forward.

**What is not claimed here:** no product build and no runtime - this box has no Swift toolchain, and the four
returns' `run.sh` replays are the desk's measurement of the return bytes, not of the product. The per-return replay
digests, the `SHA256SUMS` checks and the fixture restoration are in `DESK-ACCEPTANCE.md` beside this file; the
custody rerun that produced the two `FrameCadence` readings is in `CUSTODY-RERUN-2027-01-02.md`.
