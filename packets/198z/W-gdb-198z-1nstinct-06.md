# W-gdb-198z-1nstinct-06 - Source-bound snapshot expansion
state: OPEN / unclaimed
lab: 1nstinct

Typed optional audio selection, volume, audio delay, subtitle slots/delay/style, effective crop/color with source-generation identity; no invented defaults. Define snapshot fields without depending on unreturned lab interfaces.

Required acceptance: Observation-surface executable test: open A, mutate, seek, replace B, no A state leakage.

This is PRODUCT work: at least one listed Sources file must change with a meaningful behavior/path change and a test. Baseline-only or test-only returns count0. The executed starter proof is a clean source-only materialization of exact pinned blobs, not a full Swift package build. Full source below is read-only input until this packet is claimed. Earliest claim wins;2h lease expiry without holder commit. No product ref or billing changes. Return patch and exact logs. Preserve all existing supported behavior. Native compile queues after Linux verification; native/UI/runtime NOT_RUN unless actually executed.

```packet-json
{
  "packet_id": "W-gdb-198z-1nstinct-06",
  "lab": "1nstinct",
  "writer": "1nstinct",
  "code_owner": "Named lab owns only the listed production files for this packet; integrator owns host wiring and move composition",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ObservationSurface.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-bound snapshot expansion; Typed optional audio selection, volume, audio delay, subtitle slots/delay/style, effective crop/color with source-generation identity; no invented defaults. Define snapshot fields without depending on unreturned lab interfaces.",
    "types": "Existing declarations in exact full sources below; retain public APIs",
    "ownership_lifetime": "One writer per listed source file;2h lease expires without holder commit; no gor U2/S2 host edits",
    "caller": "Observation-surface executable test: open A, mutate, seek, replace B, no A state leakage.",
    "callee": "Sources/GorAVPlaybackCore/ObservationSurface.swift"
  },
  "scope": "product",
  "test": {
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-06.py",
    "expected": "Baseline source-pin proof exit0 only. Acceptance additionally requires a real production change plus executed semantic tests: Observation-surface executable test: open A, mutate, seek, replace B, no A state leakage.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "lane/lab-1nstinct-W-gdb-198z-1nstinct-06",
    "paths": [
      "Sources/GorAVPlaybackCore/ObservationSurface.swift",
      "Tests/Architecture/198z/W-gdb-198z-1nstinct-06.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-06.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:45:28.427163+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "BASELINE_SOURCE_PIN_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ObservationSurface.swift",
        "block": "source1",
        "sha256": "206cbc0e2af2bea0070e31212cc17a1af06a7f58e455f0244b540c5135cb53fd"
      },
      {
        "path": "Tests/Architecture/198z/W-gdb-198z-1nstinct-06.py",
        "block": "fixtures1",
        "sha256": "61bb6bad8faaea6bc761dd20f83333458a5263ef958d32847411d3582620dd09"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "e7f45a410403a539cc7a7b2a9a4b380d057c269a5be59c173bff1910185aa8af",
    "last_5_lines": [
      "BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-06; baseline only, product change and semantic test still required"
    ],
    "receipt_sha256": "6ea3f7405ba7684e2bbd14e52953d2950e91e1bfb428c8a181ec5f649a832acc"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 143 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
assert hashlib.sha256((ROOT/'Sources/GorAVPlaybackCore/ObservationSurface.swift').read_bytes()).hexdigest()=='206cbc0e2af2bea0070e31212cc17a1af06a7f58e455f0244b540c5135cb53fd'
print('BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-06; baseline only, product change and semantic test still required')
```

```text id=actual_run_log
BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-06; baseline only, product change and semantic test still required
```

secret scan: clean
