# W-gdb-198z-1nstinct-07 - Typed unsupported-control contract
state: OPEN / unclaimed
lab: 1nstinct

Distinct typed tokens/outcomes for frame step, chapter, speed, loops, playlist, camera/VR/stereo depth, shader/Lua. Refusal has no side effects. Preserve existing supported operations.

Required acceptance: Sources/controlbus-tests/main.swift and Tests/PlayerControlPlaneTests/PlayerControlPlaneTests.swift: refusal token and state unchanged for each unsupported family.

This is PRODUCT work: at least one listed Sources file must change with a meaningful behavior/path change and a test. Baseline-only or test-only returns count0. The executed starter proof is a clean source-only materialization of exact pinned blobs, not a full Swift package build. Full source below is read-only input until this packet is claimed. Earliest claim wins;2h lease expiry without holder commit. No product ref or billing changes. Return patch and exact logs. Preserve all existing supported behavior. Native compile queues after Linux verification; native/UI/runtime NOT_RUN unless actually executed.

```packet-json
{
  "packet_id": "W-gdb-198z-1nstinct-07",
  "lab": "1nstinct",
  "writer": "1nstinct",
  "code_owner": "Named lab owns only the listed production files for this packet; integrator owns host wiring and move composition",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ControlBus.swift",
      "excerpt_block": "source1"
    },
    {
      "path": "Sources/GorAVPlaybackCore/PlayerControlPlane.swift",
      "excerpt_block": "source2"
    }
  ],
  "interface": {
    "signatures": "Typed unsupported-control contract; Distinct typed tokens/outcomes for frame step, chapter, speed, loops, playlist, camera/VR/stereo depth, shader/Lua. Refusal has no side effects. Preserve existing supported operations.",
    "types": "Existing declarations in exact full sources below; retain public APIs",
    "ownership_lifetime": "One writer per listed source file;2h lease expires without holder commit; no gor U2/S2 host edits",
    "caller": "Sources/controlbus-tests/main.swift and Tests/PlayerControlPlaneTests/PlayerControlPlaneTests.swift: refusal token and state unchanged for each unsupported family.",
    "callee": "Sources/GorAVPlaybackCore/ControlBus.swift, Sources/GorAVPlaybackCore/PlayerControlPlane.swift"
  },
  "scope": "product",
  "test": {
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-07.py",
    "expected": "Baseline source-pin proof exit0 only. Acceptance additionally requires a real production change plus executed semantic tests: Sources/controlbus-tests/main.swift and Tests/PlayerControlPlaneTests/PlayerControlPlaneTests.swift: refusal token and state unchanged for each unsupported family.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "lane/lab-1nstinct-W-gdb-198z-1nstinct-07",
    "paths": [
      "Sources/GorAVPlaybackCore/ControlBus.swift",
      "Sources/GorAVPlaybackCore/PlayerControlPlane.swift",
      "Tests/Architecture/198z/W-gdb-198z-1nstinct-07.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-07.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:45:28.448483+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "BASELINE_SOURCE_PIN_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ControlBus.swift",
        "block": "source1",
        "sha256": "eded915407feb11e4e2c57245b2f7a58b0fcc255e6cc6c8fe35f6c4cbd615eb3"
      },
      {
        "path": "Sources/GorAVPlaybackCore/PlayerControlPlane.swift",
        "block": "source2",
        "sha256": "39b9a597dc994ff60b37c2c890604b6cda7277e9a297b142e3a365ada1e601a2"
      },
      {
        "path": "Tests/Architecture/198z/W-gdb-198z-1nstinct-07.py",
        "block": "fixtures1",
        "sha256": "1e6f8e77abe02d61ca4e5687c98c5384bc530019ffe95929a58d062502e37aae"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "e6aaf40a84c34f6988b833ed9586c57b9e50dd61cb3097526c91364bf9c28433",
    "last_5_lines": [
      "BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-07; baseline only, product change and semantic test still required"
    ],
    "receipt_sha256": "772e740729c41432a92f3f602e849f6c7c73f9f365a19b72b3556edcd5f5fc88"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source2
[product source removed 2026-12-25: 87 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
assert hashlib.sha256((ROOT/'Sources/GorAVPlaybackCore/ControlBus.swift').read_bytes()).hexdigest()=='eded915407feb11e4e2c57245b2f7a58b0fcc255e6cc6c8fe35f6c4cbd615eb3'
assert hashlib.sha256((ROOT/'Sources/GorAVPlaybackCore/PlayerControlPlane.swift').read_bytes()).hexdigest()=='39b9a597dc994ff60b37c2c890604b6cda7277e9a297b142e3a365ada1e601a2'
print('BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-07; baseline only, product change and semantic test still required')
```

```text id=actual_run_log
BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-07; baseline only, product change and semantic test still required
```

secret scan: clean
