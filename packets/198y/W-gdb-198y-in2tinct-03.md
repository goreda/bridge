# W-gdb-198y-in2tinct-03
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVPlaybackCore/ObservationSurface.swift in shipping-path engine station GorAVPlaybackCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-03.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-03",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ObservationSurface.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVPlaybackCore/ObservationSurface.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: ObservationValue, ObservationProperty, ObservationChange, ObservationToken, cancel, ObservationStore, Counters, read, publish, observe, remove",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-03.py",
    "callee": "Sources/GorAVPlaybackCore/ObservationSurface.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-03.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-03.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-03.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:16.560357+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ObservationSurface.swift",
        "block": "source1",
        "sha256": "206cbc0e2af2bea0070e31212cc17a1af06a7f58e455f0244b540c5135cb53fd"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-03.py",
        "block": "fixtures1",
        "sha256": "bd1ca4cacb553831268b274963e4a458bf73d97262e69f3cd6839478158cd149"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "f6fac8e690d156838cbbf3ece62288b717ffa71cb9282a3a77f73c0634a0ba1d",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-03: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "274956dcc63372570298517b80588d78af0e67d70243bb16fd9c1568855cdbb4"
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
p=ROOT/'Sources/GorAVPlaybackCore/ObservationSurface.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='206cbc0e2af2bea0070e31212cc17a1af06a7f58e455f0244b540c5135cb53fd', 'pinned source changed: rebase and review, never bless silently'
for token in ['ObservationValue', 'ObservationProperty', 'ObservationChange', 'ObservationToken', 'cancel', 'ObservationStore', 'Counters', 'read', 'publish', 'observe', 'remove']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='206cbc0e2af2bea0070e31212cc17a1af06a7f58e455f0244b540c5135cb53fd'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-03: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-03: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
