# W-gdb-071 P28 window geometry proposal (M2-picture/window lane)
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


New stock from open product work (arch-196z item 3, P28): the gor-fit size
proposal ported to Swift as `GorAVPlaybackCore/FitGeometry.swift`. Semantics
cited by lua line number only (internal source, not reproduced): metrics
validation, shrink-only centered contain, FLOOR_FRACTION 0.40 /
TALL_HEIGHT_FRACTION 0.90 with sqrt growth past 1280, chrome offsets, the
160x90 minimum, backing-scale conversion. Harness: 12 checks (G1-G12),
vectors fixed by an independent Python port of the same arithmetic.
v3 (2026-11-16): G0817 fix - all Int conversions are range-guarded BEFORE conversion (gorFloorInt), so finite huge metrics refuse as nil instead of trapping; gorFitProposal is now failable. Mutation rows G13-G16.

```packet-json
[product source removed 2026-12-25: 95 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```swift id=ex_plan
P28 (arch-195b) | Host window: gor owns the window and its motion; the gor-fit.lua spring sizing, keepaspect handling, pip zoom and held-key pan/zoom move to Swift; the CGWindowList lookup of mpv's window and the overlay-over-mpv window retire on gorav | gor-fit.lua@d8b677b; AppDelegate overlayWin | decided | architect | none
```

## run recipe files

```swift id=fx_fit_geometry
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

```swift id=fx_fit_geometry_tests
[product source removed 2026-12-25: 47 lines of product code; BLOCK 2536(a)]
```

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2241 lines of product code; BLOCK 2536(a)]
```
