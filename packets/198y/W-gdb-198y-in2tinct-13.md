# W-gdb-198y-in2tinct-13
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVFFmpegAdapter/FrameObservation.swift in shipping-path engine station GorAVFFmpegAdapter. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-13.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-13",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVFFmpegAdapter/FrameObservation.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVFFmpegAdapter/FrameObservation.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: PlaneObservation, FrameObservation, ObservationRefusal, CustomIOLogicalTeardown, SessionTraceKind, SessionTraceRecord, SessionTraceSnapshot",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-13.py",
    "callee": "Sources/GorAVFFmpegAdapter/FrameObservation.swift owning station GorAVFFmpegAdapter"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-13.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-13.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-13.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:19.324865+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVFFmpegAdapter/FrameObservation.swift",
        "block": "source1",
        "sha256": "be334edb495a9558371d20bde9b301a35071bb43c1e2521dcc0ce5791ff3fa8b"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-13.py",
        "block": "fixtures1",
        "sha256": "73927eb42fccdc5306153898db8f7053362df83a3b29eb4bd7fe974772fb4c5b"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "c98344f04583c328458d9036aaa117ddb8a0474f34a6ec742b8c5d1b0ac2a358",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-13: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "f0a10eb6253d618a8a31d5ff170f6c1b19b96d9e84e6087026860c427a18e3ed"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 63 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVFFmpegAdapter/FrameObservation.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='be334edb495a9558371d20bde9b301a35071bb43c1e2521dcc0ce5791ff3fa8b', 'pinned source changed: rebase and review, never bless silently'
for token in ['PlaneObservation', 'FrameObservation', 'ObservationRefusal', 'CustomIOLogicalTeardown', 'SessionTraceKind', 'SessionTraceRecord', 'SessionTraceSnapshot']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='be334edb495a9558371d20bde9b301a35071bb43c1e2521dcc0ce5791ff3fa8b'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-13: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-13: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
