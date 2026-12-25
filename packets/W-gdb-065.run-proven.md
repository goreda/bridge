# W-gdb-065 d8 frame-time gate harness (M2-picture/window lane)
> rev 2026-11-16-r3: pin rolled 8786bfe3 -> a34e2cd (arch-197e item 5 self-decision; the delta is docs/LEDGER.tsv only, every excerpt body re-verified byte-identical and excerpt_sha256_8 unchanged). Supersedes the r2 receipts once a fresh gate-flow run_proof binds at a34e2cd.


New stock from open product work (arch-196z item 3): the PLAN.md P8 gate
verdict as production code (`GorAVPlaybackCore/FrameTimeGate.swift`) plus a
fixed-vector harness. The gate predicate lives in the product, matching the
repo convention that tests never re-derive verdicts (TimingLedger finding 5).
Vectors include the CI 42308323802 failure shape named in P8 (31/249 frames
over 40 ms), the p95-equals-interval pass boundary, a nearest-rank pair at
n=100, and typed refusals for invalid fps and non-finite samples. The
MetalRenderer GORAV_D8_PROBES logs are the future caller; this packet proves
the verdict math itself.
v2 (2026-11-16): strict-2x boundary mutation rows G9/G10 - a frame exactly at 2x interval is not over; one step over fails.

```packet-json
[product source removed 2026-12-25: 95 lines of product code; BLOCK 2536(a)]
```

## excerpts (verbatim from product_sha)

```text id=ex_gate_text
P8 (d8) | Frame-time gate before any EDR work: both-flags run, present-time p95 <= frame interval at fixture fps, 0 frames > 2x interval | CI run 42308323802: 31/249 frames > 40 ms fails it; the embed cost is fixed first | decided | architect (189q) | a both-flags run meets the gate with embed on
```

## run recipe files

```swift id=fx_frame_time_gate
[product source removed 2026-12-25: 46 lines of product code; BLOCK 2536(a)]
```

```swift id=fx_frame_time_tests
[product source removed 2026-12-25: 45 lines of product code; BLOCK 2536(a)]
```

```swift id=merged_package
[product source removed 2026-12-25: 209 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
[product source removed 2026-12-25: 2236 lines of product code; BLOCK 2536(a)]
```
