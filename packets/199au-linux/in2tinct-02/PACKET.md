# W-gdb-199au-in2tinct-02 - HLSCacheBudget validated construction, effective caps and exact prepare-time admission arithmetic
state: OPEN / unclaimed
lab: in2tinct
row: GORAV-CACHE-PARITY (A2)

Patch + tests authored by gdb (Ops, leg A) under arch-199au item 6; in2tinct verifies and ingests per the leg/lab rules. Real production change plus semantic Linux tests, both executed against the pin before publication (run proof below). Support-only: no native/UI/playback/Darwin claims, no gorav main ref change, no paid CI; integration lands on the target lane branch only after lab verification and integrator review.

PROBLEM. HLSCacheBudget accepted any values: zero/negative caps that refuse every fetch, and a whole-resource timeout shorter than the per-request timeout that aborts every transfer. The prepare-time total-budget guard existed only inline in HLSVODSource.prepare, untestable in isolation and free to drift from the pinned budget.

DECISION. Add HLSCacheBudget.validated(...) (failable, same validated-value style as CacheTuningPolicy.init?), effective cap accessors mirroring prepare's min(total, cap), and admitsNextSegment(initSegmentBytes:segmentBytes:fetchedSoFarBytes:) reproducing the exact per-segment guard arithmetic (initial <= total - fetched && bytes <= total - fetched - initial; init bytes join every segment). goravPinned now goes through validated. The memberwise init stays for source compatibility.

Scope boundaries: this packet touches only the listed files. It does not touch the returned/conflicting paths ABLoopPolicy.swift, SubtitleSelectionPolicy.swift, ASSParser.swift or the CacheAccounting.swift chain, and does not re-open their rows. No generic tooling, no label-only work, no fabricated evidence: every check below ran on this exact patch against the exact pin.

Repo goreda/gorav main pin 087c15cc068daf1e74112d436e63f07b3d254be4. Test toolchain: official Swift 6.2.3 (ubuntu22.04) on PATH, -swift-version 6 strict concurrency. Return full files on target branch lane/199au/hls-cache-budget-validation; the patch against the pin is derivable from the inline sources. Keep .build out of git.

```packet-json
{
  "packet_id": "W-gdb-199au-in2tinct-02",
  "lab": "in2tinct",
  "writer": "gdb",
  "code_owner": "gdb (Ops leg A) authored the patch and tests; goreda owns the gorav trunk integration decision; in2tinct verifies and ingests the listed files only",
  "product_repo": "goreda/gorav",
  "product_sha": "087c15cc068daf1e74112d436e63f07b3d254be4",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/CacheParity/HLSCacheBudget.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "HLSCacheBudget.validated(playlistCapBytes:initSegmentCapBytes:segmentCapBytes:totalBudgetBytes:requestTimeoutSecs:resourceTimeoutSecs:sharedURLCacheDisabled:) -> HLSCacheBudget?; effectiveInitSegmentCapBytes/effectiveSegmentCapBytes: Int; admitsNextSegment(initSegmentBytes:segmentBytes:fetchedSoFarBytes:) -> Bool",
    "types": "HLSCacheBudget (additive only; memberwise init preserved)",
    "ownership_lifetime": "Owned production path Sources/GorAVPlaybackCore/CacheParity/HLSCacheBudget.swift only.",
    "caller": "HLSVODSource.prepare(...) (Sources/GorAVPlaybackCore/HLSVODSource.swift:35) is the modeled call site; this packet wires nothing.",
    "callee": "Pure arithmetic over the budget fields; no fetch/URLSession coupling."
  },
  "scope": "product",
  "test": {
    "command": "swiftc -swift-version 6 -o /tmp/wgdb199au02 Sources/GorAVPlaybackCore/CacheParity/HLSCacheBudget.swift kits/199au/in2tinct-02/main.swift && /tmp/wgdb199au02",
    "expected": "exit 0; log ends 'SEMANTIC_PASS W-gdb-199au-in2tinct-02 17 checks'",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "lane/199au/hls-cache-budget-validation",
    "paths": [
      "Sources/GorAVPlaybackCore/CacheParity/HLSCacheBudget.swift",
      "kits/199au/in2tinct-02/main.swift"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/CacheParity/HLSCacheBudget.swift",
        "block": "source1"
      },
      {
        "path": "kits/199au/in2tinct-02/main.swift",
        "block": "fixtures1"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "087c15cc068daf1e74112d436e63f07b3d254be4",
    "command": "swiftc -swift-version 6 -o /tmp/wgdb199au02 Sources/GorAVPlaybackCore/CacheParity/HLSCacheBudget.swift kits/199au/in2tinct-02/main.swift && /tmp/wgdb199au02",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-20T20:39:42.368230+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "SEMANTIC_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/CacheParity/HLSCacheBudget.swift",
        "block": "source1",
        "sha256": "db6ff9f13769f0d386b2d5a023d7f8c3757fb9b4cb49ee4bbf1d95f5d60a5616"
      },
      {
        "path": "kits/199au/in2tinct-02/main.swift",
        "block": "fixtures1",
        "sha256": "340e562e4ec2753c04c0a9452416592c626d327faaf788454ff1385266b2a8d2"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "2f030faa11265e5f2451a43c187821529e55ea241a4bc86f993c5d68b3b55926",
    "last_5_lines": [
      "PASS A7 zero-byte segment and zero-byte init admit (no-op fetch)",
      "PASS D1 joined init-per-segment accumulation matches the guard",
      "PASS D2 a fourth 12 MiB joined part still fits",
      "PASS D3 exact fill at the budget admits, one more MiB refuses",
      "SEMANTIC_PASS W-gdb-199au-in2tinct-02 17 checks"
    ],
    "receipt_sha256": "ae52cfa655e0c6bca47b44fbc006884979fe2409e67370ca8b5e6a4424635d97"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 110 lines of product code; BLOCK 2536(a)]
```

```swift id=fixtures1
[product source removed 2026-12-25: 85 lines of product code; BLOCK 2536(a)]
```

```text id=actual_run_log
PASS V1 zero and negative caps refuse
PASS V2 non-finite and non-positive timeouts refuse
PASS V3 resource timeout below request timeout refuses
PASS V4 equal timeouts admit
PASS V5 the gorav pin passes validation and keeps its exact values
PASS E1 caps above the total budget are not refused (min semantics)
PASS E2 effective segment cap is min(total, cap)
PASS E3 effective init cap is min(total, cap)
PASS E4 effective caps equal the caps when below the budget
PASS A1 first segment with init fits
PASS A2 exact fit admits
PASS A3 one byte over refuses
PASS A4 running total is enforced
PASS A5 init segment alone over the remaining budget refuses
PASS A6 negative and over-budget inputs are not admissible
PASS A7 zero-byte segment and zero-byte init admit (no-op fetch)
PASS D1 joined init-per-segment accumulation matches the guard
PASS D2 a fourth 12 MiB joined part still fits
PASS D3 exact fill at the budget admits, one more MiB refuses
SEMANTIC_PASS W-gdb-199au-in2tinct-02 17 checks
```
