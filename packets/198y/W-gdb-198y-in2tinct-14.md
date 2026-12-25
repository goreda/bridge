# W-gdb-198y-in2tinct-14
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVCore/Boundary.swift in shipping-path engine station GorAVCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-14.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-14",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVCore/Boundary.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVCore/Boundary.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: SessionID, PlaybackIdentityAuthority, issue, PresentationRevision, bump, SourceDescriptor, Kind, StopReason, Lifecycle, SessionSnapshot, PlaybackBackend, open",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-14.py",
    "callee": "Sources/GorAVCore/Boundary.swift owning station GorAVCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-14.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-14.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-14.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:19.598597+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVCore/Boundary.swift",
        "block": "source1",
        "sha256": "29e29ac1cf6dbb2e4a0552c9016347b2a3a5a4aaacceecda6d1b50b8c58fdfef"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-14.py",
        "block": "fixtures1",
        "sha256": "11a1e916c4fabcd7462d063e4fc1c1480655aefa6934bc140d6a1eb8c433fcc3"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "9b4c968501f25798ec0a8dcdd37dd896b1ce41b17b5c3e6072b5a1c5f46bed84",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-14: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "618c06f267d65a60205d91f5bbdb9ed9b03bc527b89687363024c6074abc318f"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 92 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVCore/Boundary.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='29e29ac1cf6dbb2e4a0552c9016347b2a3a5a4aaacceecda6d1b50b8c58fdfef', 'pinned source changed: rebase and review, never bless silently'
for token in ['SessionID', 'PlaybackIdentityAuthority', 'issue', 'PresentationRevision', 'bump', 'SourceDescriptor', 'Kind', 'StopReason', 'Lifecycle', 'SessionSnapshot', 'PlaybackBackend', 'open']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='29e29ac1cf6dbb2e4a0552c9016347b2a3a5a4aaacceecda6d1b50b8c58fdfef'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-14: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-14: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
