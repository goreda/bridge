# W-gdb-198y-in2tinct-17
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVPlaybackCore/ChromeStateModel.swift in shipping-path engine station GorAVPlaybackCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-17.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-17",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ChromeStateModel.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVPlaybackCore/ChromeStateModel.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: ChromeSceneSample, ChromeResolvedState, ChromeToggleEvent, ChromeToggleState, ChromeStateModel, clamp, lerpHue, hueCircularDist, smoothHue, asymSmooth",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-17.py",
    "callee": "Sources/GorAVPlaybackCore/ChromeStateModel.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-17.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-17.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-17.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:20.429307+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ChromeStateModel.swift",
        "block": "source1",
        "sha256": "d84e80064f7536d1135227044348ceee2377c9da3883fcbceac0544dd2d627e7"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-17.py",
        "block": "fixtures1",
        "sha256": "2a07a1acb26a8c4e7847d03830edc9de7d6614a0ba5958866fa5c5c8a136f813"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "7a7e30cdcd48f62f0f16c9320976a27feb94454f4eb0dfb95414085e75a439fd",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-17: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "a771b2adc73416c30884630d6ee04a2e5a138378f6e6e243b798f1aaeda48332"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVPlaybackCore/ChromeStateModel.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='d84e80064f7536d1135227044348ceee2377c9da3883fcbceac0544dd2d627e7', 'pinned source changed: rebase and review, never bless silently'
for token in ['ChromeSceneSample', 'ChromeResolvedState', 'ChromeToggleEvent', 'ChromeToggleState', 'ChromeStateModel', 'clamp', 'lerpHue', 'hueCircularDist', 'smoothHue', 'asymSmooth']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='d84e80064f7536d1135227044348ceee2377c9da3883fcbceac0544dd2d627e7'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-17: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-17: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
