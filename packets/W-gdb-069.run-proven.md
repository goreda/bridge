# W-gdb-069 display rotation + pixel aspect (M2-picture/window lane)
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


New stock from open product work (arch-196z item 3). Derived from
gor-fit.lua@d8b677b, no architect spec (marked per team-B instruction); the
lua is internal and is not reproduced here. `gorDisplaySize` applies the
demux pixel aspect (par > 1 stretches width, par < 1 stretches height) BEFORE
the quarter-turn swap (rotation mod 180 == 90, floored modulo so negative
rotations follow the source rule), and refuses non-positive demux sizes.
Harness: 10 checks (R1-R10).
v4 (2026-11-16): G0815 fix - the stretched size is range-guarded BEFORE the Int conversion, so a finite huge par refuses as nil instead of trapping. Mutation rows R11-R14.

```packet-json
[product source removed 2026-12-25: 95 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```swift id=ex_plan
- picture: video-crop + crop detection, video-aspect-override, zoom/pan/rotate, keep-open, image duration -> R8, N10, R10, G3
```

## run recipe files

```swift id=fx_display_rotation
[product source removed 2026-12-25: 29 lines of product code; BLOCK 2536(a)]
```

```swift id=fx_display_rotation_tests
[product source removed 2026-12-25: 32 lines of product code; BLOCK 2536(a)]
```

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2239 lines of product code; BLOCK 2536(a)]
```
