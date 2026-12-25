# W-gdb-198y-in2tinct-01
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVPlaybackCore/AudioTrackPlan.swift in shipping-path engine station GorAVPlaybackCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-01.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-01",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/AudioTrackPlan.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVPlaybackCore/AudioTrackPlan.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: AudioTrackInfo, AudioTrackSelector, AudioTrackRefusal, AudioTrackPlan, select, AudioDelay",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-01.py",
    "callee": "Sources/GorAVPlaybackCore/AudioTrackPlan.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-01.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-01.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-01.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:15.983403+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/AudioTrackPlan.swift",
        "block": "source1",
        "sha256": "24d8e9f53b044811f39268299767fad5a2bf788982133439138f5269c5678c31"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-01.py",
        "block": "fixtures1",
        "sha256": "e78feef5510819e60092d91f225cea5576be8e6e6dd0d52453c6a74dc6084984"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "c89109cb3807c05365b37cc7c18b7434a8500ac6d61b7bbbe7d061511339c882",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-01: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "1dcccf8ebf02c14e73e8d77003e73f358f9e6a8e5144ca100864b320a81805c5"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 72 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVPlaybackCore/AudioTrackPlan.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='24d8e9f53b044811f39268299767fad5a2bf788982133439138f5269c5678c31', 'pinned source changed: rebase and review, never bless silently'
for token in ['AudioTrackInfo', 'AudioTrackSelector', 'AudioTrackRefusal', 'AudioTrackPlan', 'select', 'AudioDelay']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='24d8e9f53b044811f39268299767fad5a2bf788982133439138f5269c5678c31'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-01: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-01: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
