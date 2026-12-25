# W-gdb-072 P28 display-follow rotation + keepaspect release/restore (M2-picture/window lane)

New stock from open product work (arch-196z item 3, P28): the follow_display_aspect
decision and the keepaspect-window release/restore lock ported to Swift as
`GorAVPlaybackCore/FitFollow.swift`. Semantics cited by lua line number only
(internal source, not reproduced): guard order (gor-owned window flags, demux
validity), quarter-turn swap with floored modulo, 2% aspect deadband,
fresh-file record-only, crop/fullscreen/metrics guards, throttle retry, and
the exactly-once release/restore lock. Harness: 24 checks (F1-F19, K1-K5),
vectors fixed by an independent Python port of the same arithmetic; the swap rule matches W-gdb-069's demux-dims handling.

```packet-json
[product source removed 2026-12-25: 95 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```swift id=ex_plan
P28 (arch-195b) | Host window: gor owns the window and its motion; the gor-fit.lua spring sizing, keepaspect handling, pip zoom and held-key pan/zoom move to Swift; the CGWindowList lookup of mpv's window and the overlay-over-mpv window retire on gorav | gor-fit.lua@d8b677b; AppDelegate overlayWin | decided | architect | none
```

## run recipe files

```swift id=fx_fit_follow
[product source removed 2026-12-25: 90 lines of product code; BLOCK 2536(a)]
```

```swift id=fx_fit_follow_tests
[product source removed 2026-12-25: 59 lines of product code; BLOCK 2536(a)]
```

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2249 lines of product code; BLOCK 2536(a)]
```
