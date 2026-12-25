# W-gdb-198z-1nstinct-02 - Subtitle inventory/selection
state: OPEN / unclaimed
lab: 1nstinct

Stable local-sidecar IDs; distinguish unsupported embedded subtitles. Primary, secondary and off with generation receipt.

Required acceptance: Sources/subtitle-tests/SubtitleTrackTests.swift plus real sidecar select/seek/replace fixture.

This is PRODUCT work: at least one listed Sources file must change with a meaningful behavior/path change and a test. Baseline-only or test-only returns count0. The executed starter proof is a clean source-only materialization of exact pinned blobs, not a full Swift package build. Full source below is read-only input until this packet is claimed. Earliest claim wins;2h lease expiry without holder commit. No product ref or billing changes. Return patch and exact logs. Preserve all existing supported behavior. Native compile queues after Linux verification; native/UI/runtime NOT_RUN unless actually executed.

```packet-json
{
  "packet_id": "W-gdb-198z-1nstinct-02",
  "lab": "1nstinct",
  "writer": "1nstinct",
  "code_owner": "Named lab owns only the listed production files for this packet; integrator owns host wiring and move composition",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SubtitleTrack.swift",
      "excerpt_block": "source1"
    },
    {
      "path": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
      "excerpt_block": "source2"
    }
  ],
  "interface": {
    "signatures": "Subtitle inventory/selection; Stable local-sidecar IDs; distinguish unsupported embedded subtitles. Primary, secondary and off with generation receipt.",
    "types": "Existing declarations in exact full sources below; retain public APIs",
    "ownership_lifetime": "One writer per listed source file;2h lease expires without holder commit; no gor U2/S2 host edits",
    "caller": "Sources/subtitle-tests/SubtitleTrackTests.swift plus real sidecar select/seek/replace fixture.",
    "callee": "Sources/GorAVSubtitles/SubtitleTrack.swift, Sources/GorAVSubtitles/SubtitleSidecarSession.swift"
  },
  "scope": "product",
  "test": {
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-02.py",
    "expected": "Baseline source-pin proof exit0 only. Acceptance additionally requires a real production change plus executed semantic tests: Sources/subtitle-tests/SubtitleTrackTests.swift plus real sidecar select/seek/replace fixture.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "lane/lab-1nstinct-W-gdb-198z-1nstinct-02",
    "paths": [
      "Sources/GorAVSubtitles/SubtitleTrack.swift",
      "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
      "Tests/Architecture/198z/W-gdb-198z-1nstinct-02.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198z/W-gdb-198z-1nstinct-02.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:45:28.346067+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "BASELINE_SOURCE_PIN_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/SubtitleTrack.swift",
        "block": "source1",
        "sha256": "d0e635a1ec87e20d75cfdb59dd75fb4f9aec24f7c54a2f88f84dab154518b969"
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
        "block": "source2",
        "sha256": "f39eadb0dddd92f330f20bdc55fdd9da0a7a5a1223225817edad5581fcc858f7"
      },
      {
        "path": "Tests/Architecture/198z/W-gdb-198z-1nstinct-02.py",
        "block": "fixtures1",
        "sha256": "3a2ff6d95065f481c448adafd623d933f7a4835edea9544c0cc9be2e4adbb66f"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "23fe91051da65c02481ddfea9126f2d5c6189739980eda3bfc58facab91bf6fe",
    "last_5_lines": [
      "BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-02; baseline only, product change and semantic test still required"
    ],
    "receipt_sha256": "bb8090e9599ee46773ebcc9a21ad0c4c58ebd082ad7db42de0fad9a9c3bf26b8"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 52 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
assert hashlib.sha256((ROOT/'Sources/GorAVSubtitles/SubtitleTrack.swift').read_bytes()).hexdigest()=='d0e635a1ec87e20d75cfdb59dd75fb4f9aec24f7c54a2f88f84dab154518b969'
assert hashlib.sha256((ROOT/'Sources/GorAVSubtitles/SubtitleSidecarSession.swift').read_bytes()).hexdigest()=='f39eadb0dddd92f330f20bdc55fdd9da0a7a5a1223225817edad5581fcc858f7'
print('BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-02; baseline only, product change and semantic test still required')
```

```text id=actual_run_log
BASELINE_SOURCE_PIN_PASS W-gdb-198z-1nstinct-02; baseline only, product change and semantic test still required
```

secret scan: clean
