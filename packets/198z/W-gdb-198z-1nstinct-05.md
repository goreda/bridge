# W-gdb-198z-1nstinct-05 - Color/effect parameters
state: OPEN / unclaimed
lab: 1nstinct

Range-checked brightness/contrast/saturation/gamma plus receipt. Grain and sharpness explicitly unsupported unless a real render stage applies them. Do not claim image application from values alone.

Required acceptance: Sources/color-stage-tests/main.swift and Sources/untagged-color-tests/main.swift: identity neutrality and range preservation; actual image delta stays native NOT_RUN unless executed.

This is PRODUCT work: at least one listed Sources file must change with a meaningful behavior/path change and a test. Baseline-only or test-only returns count0. The executed starter proof is a clean source-only materialization of exact pinned blobs, not a full Swift package build. Full source below is read-only input until this packet is claimed. Earliest claim wins;2h lease expiry without holder commit. No product ref or billing changes. Return patch and exact logs. Preserve all existing supported behavior. Native compile queues after Linux verification; native/UI/runtime NOT_RUN unless actually executed.

```packet-json
{
  "packet_id": "W-gdb-198z-1nstinct-05",
  "lab": "1nstinct",
  "writer": "1nstinct",
  "code_owner": "Named lab owns only the listed production files for this packet; integrator owns host wiring and move composition",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ColorStage.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Color/effect parameters; Range-checked brightness/contrast/saturation/gamma plus receipt. Grain and sharpness explicitly unsupported unless a real render stage applies them. Do not claim image application from values alone.",
    "types": "Existing declarations in exact full sources below; retain public APIs",
    "ownership_lifetime": "One writer per listed source file;2h lease expires without holder commit; no gor U2/S2 host edits",
    "caller": "Sources/color-stage-tests/main.swift and Sources/untagged-color-tests/main.swift: identity neutrality and range preservation; actual image delta stays native NOT_RUN unless executed.",
    "callee": "Sources/GorAVPlaybackCore/ColorStage.swift"
  },
  "scope": "product",
  "test": {
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-05.py",
    "expected": "Baseline source-pin proof exit0 only. Acceptance additionally requires a real production change plus executed semantic tests: Sources/color-stage-tests/main.swift and Sources/untagged-color-tests/main.swift: identity neutrality and range preservation; actual image delta stays native NOT_RUN unless executed.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "lane/lab-1nstinct-W-gdb-198z-1nstinct-05",
    "paths": [
      "Sources/GorAVPlaybackCore/ColorStage.swift",
      "Tests/Architecture/198z/W-gdb-198z-1nstinct-05.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-05.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:45:28.407048+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "BASELINE_SOURCE_PIN_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ColorStage.swift",
        "block": "source1",
        "sha256": "daf6de8af2d598408d621bb687b542d47583dc458f9a462ed4648720193be081"
      },
      {
        "path": "Tests/Architecture/198z/W-gdb-198z-1nstinct-05.py",
        "block": "fixtures1",
        "sha256": "9413e9e359dc83db53210bcbb064aa3755003b1a75d90c1d336789ac17406e8f"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "8add006d42ac9d4906e23d4b0155613e2f49d7f3b70162b642bd020a2144aad1",
    "last_5_lines": [
      "BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-05; baseline only, product change and semantic test still required"
    ],
    "receipt_sha256": "7d60680f48b63e85300fa2772d731f0d6727a7d61a3a779d91deab78b9001fcb"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 108 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
assert hashlib.sha256((ROOT/'Sources/GorAVPlaybackCore/ColorStage.swift').read_bytes()).hexdigest()=='daf6de8af2d598408d621bb687b542d47583dc458f9a462ed4648720193be081'
print('BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-05; baseline only, product change and semantic test still required')
```

```text id=actual_run_log
BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-05; baseline only, product change and semantic test still required
```

secret scan: clean
