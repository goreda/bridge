# W-gdb-070 P28 move/hold picture motion (M2-picture/window lane)

New stock from open product work (arch-196z item 3, P28): the gor-fit
click-step and held-key picture motion ported to Swift as
`GorAVPlaybackCore/FitMotion.swift`. Semantics cited by lua line number only
(internal source, not reproduced): MOVE_OMEGA=20 spring, 1.5-step lead clamp
off the CURRENT value, PiP zoom floor 0, per-property settle thresholds,
HOLD_TAU=0.045 s speed easing, pan/zoom limits. Harness: 7 checks (M1-M5),
vectors fixed by an independent Python port.
v2 (2026-11-16): mid-motion cap mutation row M6 - a nudge after 5 in-flight steps clamps to the live cur + 1.5 steps (vector from the Python port).

```packet-json
[product source removed 2026-12-25: 95 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```swift id=ex_plan
P28 (arch-195b) | Host window: gor owns the window and its motion; the gor-fit.lua spring sizing, keepaspect handling, pip zoom and held-key pan/zoom move to Swift; the CGWindowList lookup of mpv's window and the overlay-over-mpv window retire on gorav | gor-fit.lua@d8b677b; AppDelegate overlayWin | decided | architect | none
```

## run recipe files

```swift id=fx_fit_motion
[product source removed 2026-12-25: 88 lines of product code; BLOCK 2536(a)]
```

```swift id=fx_picture_motion_tests
[product source removed 2026-12-25: 48 lines of product code; BLOCK 2536(a)]
```

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2233 lines of product code; BLOCK 2536(a)]
```
