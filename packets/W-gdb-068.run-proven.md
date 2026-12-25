# W-gdb-068 P28 spring sizing port (M2-picture/window lane)
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


New stock from open product work (arch-196z item 3, P28): the gor-fit window
spring ported to Swift as `GorAVPlaybackCore/FitSpring.swift`. Semantics
derived from gor-fit.lua@d8b677b (internal source, NOT bridged - referenced
by line numbers only in the file header): critically damped spring per
component, dt clamped to 0.05 s, retarget keeps position and velocity with
toward-speed capped at OMEGA*distance (the line-145 crossing rule), window
settle at |d|<0.5 px and |v|<6 px/s, display rounding floor(pos+0.5) with a
minimum of 1 on size, OMEGA=16. Harness vectors were fixed by an independent
Python port of the same integrator. The lua source is not reproduced in this
packet per the internal-use rule.
v4 (2026-11-16): G0814 fix - retarget refreshes the stored distance, so a settled spring unsettles on retarget instead of jumping displayed to the new target. Mutation rows W8.

```packet-json
[product source removed 2026-12-25: 95 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```swift id=ex_plan
P28 (arch-195b) | Host window: gor owns the window and its motion; the gor-fit.lua spring sizing, keepaspect handling, pip zoom and held-key pan/zoom move to Swift; the CGWindowList lookup of mpv's window and the overlay-over-mpv window retire on gorav | gor-fit.lua@d8b677b; AppDelegate overlayWin | decided | architect | none
```

## run recipe files

```swift id=fx_fit_spring
[product source removed 2026-12-25: 93 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2238 lines of product code; BLOCK 2536(a)]
```
