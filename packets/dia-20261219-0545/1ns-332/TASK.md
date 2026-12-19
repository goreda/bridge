> **Renumbered 2026-12-19 05:45 +03: this card was cut as `1ns-327` at `packets/dia-20261219-0500/1ns-327/` and never reached the
> bridge; the automatic feed issued `1ns-327` for a different card (`docs/feed/specs/1ns-327/`), which landed
> first. The owner's ruling is that the desk keeps the 3xx block and the feed moves to 4xx, so this card is
> `1ns-332`. Nothing else changed: same base, same patched file, same checks.

card=332  base=c23a71f6  lines=139  sites=2  files=1  hunks=5  revision=r1  gates=linux

# 1ns-327: the cadence window prunes by time, so a second prune cuts the same window

`FrameCadence.expire(now:)` is supposed to drop samples that fell out of the 60-second window, "so a long session
does not average its whole history into a one-minute claim". It does not, after the first prune.

The samples are a bare `[Double]` of intervals, and the walk that prunes them restarts from `firstCompleted`
every call:

    var walked = first
    for dt in intervalSamples {
        walked += dt
        if walked >= cutoff { keepIntervals.append(dt) }
    }
    intervalSamples = keepIntervals

On the first call that is exact. On the second, the array no longer holds the dropped prefix, so `walked` starts at
the session's first present again and reaches the cutoff late by exactly the time the dropped prefix used to
account for. Every prune therefore keeps samples older than the window, and the error grows with the session.

## What that does to the number the gate reads

The two lines this type emits are the gate's input:

    FRAME-INTERVAL p95=<=1.10 cadences, no interval > 2.0 cadences
    FRAME-WORK     p95=<=0.50 cadence,  longest block <= 1 frame

The p95, the max and `n=` are computed over whatever `intervalSamples` holds, while `win=` is `windowAge(now:)`,
which is measured from the first present and is correct. So after a few prunes the line states a window and reports
statistics from a longer span than the window it states - a 60-second claim carrying more than 60 seconds of
samples, with nothing in the line saying so. `workSamples` is worse: it is truncated by **count**
(`suffix(intervalSamples.count + 1)`), never by time, so a slow block from the start of a session survives in
`max_ms` as long as the session keeps more work samples than intervals.

## Consumers, measured

`FrameCadence` has two live consumers in the 21-file module:

- `core/MetalPresenterTelemetry.swift:62` holds `private static var frameCadence = FrameCadence()`, calls
  `expire(now:)` at `:83`, gates on `windowAge` at `:75`, and resets the instance at `:104` - so a session that runs
  long enough to prune more than once is the normal case, not an edge.
- `core/MetalPresenter.swift:1455` calls `expire(now:)` on its own sampler.

## Base, verified

`Sources/GorAVMetalPresenter/core/FrameCadence.swift`, 139 lines, 6,267 bytes,
sha256 `c23a71f6ea1ec4cb63aa8c6bd30e2748abc9bae74879acd01f5b194c65cf0561`,
blob `9e090d6a8a98b6e57515fdb41643bd5ee6cc32cd`, at gorav main `7a353238743367701e7d84fc97eee1791b5d6ffe`
(`snapshots/main-bytes/gorav-7a3532387-modules/FILES.tsv`).

## The delta

```
hunks=5  added=24  removed=17  patched_sha256 dbd6d11fa936499685634990b9523f601abbaf29e4590ebb679876c9c62f8fa3
patched lines=141  patched bytes=6825
```

- Both sample arrays carry the completion time each sample belongs to: `[(at: Double, dt: Double)]` and
  `[(at: Double, v: Double)]`.
- `expire` filters by `at >= cutoff` and keeps the one sample that straddles the cutoff, so the oldest interval in
  the window is still counted once. Pruning no longer depends on what earlier prunes removed.
- `workSamples` is pruned by the same window instead of by count.
- `lines` maps the tuples to values for `p95`/`maximum`; the emitted format is byte-identical.
- No public signature changes: `note`, `expire`, `windowAge`, `count`, `measuredCadence` and `lines` are as they were.

## What this card does not do

It does not change what the gate accepts, the window length, the 8-sample floor, or the `short=yes` rule. It makes
the samples the line reports match the window the line states.

## The checks

`files/Sources/run/CADENCE-tests.swift`, 167 lines, sha256
`015803631dea434f48f9e9a0f1aa5e7ec11ec31e16a4672eedeb79a679ac610f`, **n=10**:

| # | What it proves |
| --- | --- |
| S1 | nothing noted, nothing claimed |
| S2 | a 30-second run is emitted and marked `short=yes`, not silently absent |
| S3 | after the first prune the window holds about one window of intervals (3601 +/-2 at 60 fps) |
| S4 | after a second prune it still does: the base file grows instead |
| S5 | pruning does not move the session age |
| S6 | the p95 is the window's, not the session's: 30 slow seconds then 90 fast ones, pruned, reads the fast tail |
| S7 | work samples are pruned by the same window, so a slow first block does not stay in `max_ms` |
| S8 | the straddling interval is counted once, and `n=` in the line equals the retained count |
| S9 | with enough deltas the line names `cadence_src=pts` and carries the measured cadence |
| S10 | with too few deltas the line says `cadence_src=none` with 0.000 ratios and invents nothing |

## Build and run, one command

    cd files && swift run run

Expected: ten `PASS` lines, `CADENCE CHECKS n=10 failures=0`, then `ALL_CHECKS_PASS n=10`, exit 0. On the base file
S4 fails: the second prune keeps the dropped prefix's time, so `count` grows past the window while `win=` still
says 60 s. That expectation is stated, not measured - see below.

## Evidence at the desk

**NOT_RUN.** No Swift toolchain on any seat this desk can reach. The patched file was produced by a script that
asserted the base sha256 before editing and then diffed the result: 24 added lines, 17 removed, every removed line
inside the five regions named above. That is a reading of the bytes, not a run.

## Return

`returns/1ns-332/` on goreda/bridge. Claim time is the lab's to record on the card's first line.
