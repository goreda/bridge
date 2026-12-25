# W-gdb-198z-1nstinct-03 - Subtitle presentation settings/readback
state: OPEN / unclaimed
lab: 1nstinct

Clamped font scale, vertical position, delay, reset/readback and stale-source rejection. Stereo depth stays a named refusal.

Required acceptance: Sources/subtitle-tests/SubtitleControllerTests.swift: sampled cue/style before/after seek and reset.

This is PRODUCT work: at least one listed Sources file must change with a meaningful behavior/path change and a test. Baseline-only or test-only returns count0. The executed starter proof is a clean source-only materialization of exact pinned blobs, not a full Swift package build. Full source below is read-only input until this packet is claimed. Earliest claim wins;2h lease expiry without holder commit. No product ref or billing changes. Return patch and exact logs. Preserve all existing supported behavior. Native compile queues after Linux verification; native/UI/runtime NOT_RUN unless actually executed.

```packet-json
{
  "packet_id": "W-gdb-198z-1nstinct-03",
  "lab": "1nstinct",
  "writer": "1nstinct",
  "code_owner": "Named lab owns only the listed production files for this packet; integrator owns host wiring and move composition",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SubtitleController.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Subtitle presentation settings/readback; Clamped font scale, vertical position, delay, reset/readback and stale-source rejection. Stereo depth stays a named refusal.",
    "types": "Existing declarations in exact full sources below; retain public APIs",
    "ownership_lifetime": "One writer per listed source file;2h lease expires without holder commit; no gor U2/S2 host edits",
    "caller": "Sources/subtitle-tests/SubtitleControllerTests.swift: sampled cue/style before/after seek and reset.",
    "callee": "Sources/GorAVSubtitles/SubtitleController.swift"
  },
  "scope": "product",
  "test": {
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-03.py",
    "expected": "Baseline source-pin proof exit0 only. Acceptance additionally requires a real production change plus executed semantic tests: Sources/subtitle-tests/SubtitleControllerTests.swift: sampled cue/style before/after seek and reset.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "lane/lab-1nstinct-W-gdb-198z-1nstinct-03",
    "paths": [
      "Sources/GorAVSubtitles/SubtitleController.swift",
      "Tests/Architecture/198z/W-gdb-198z-1nstinct-03.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-03.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:45:28.366106+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "BASELINE_SOURCE_PIN_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/SubtitleController.swift",
        "block": "source1",
        "sha256": "7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897"
      },
      {
        "path": "Tests/Architecture/198z/W-gdb-198z-1nstinct-03.py",
        "block": "fixtures1",
        "sha256": "1ab874d66359c3d73021087a212bdf66079ae2a8a3c01e00085cf014b0dbae63"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "948305dad8e143ad28b126bf862f02606e839fa8023c5ddc415162cbf6813561",
    "last_5_lines": [
      "BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-03; baseline only, product change and semantic test still required"
    ],
    "receipt_sha256": "0d53bbb3011c1cdddd142fbdf46ec1aa7d32fcb6add0717971cdd4e304460b7a"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 87 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
assert hashlib.sha256((ROOT/'Sources/GorAVSubtitles/SubtitleController.swift').read_bytes()).hexdigest()=='7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897'
print('BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-03; baseline only, product change and semantic test still required')
```

```text id=actual_run_log
BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-03; baseline only, product change and semantic test still required
```

secret scan: clean
