# W-gdb-198y-in2tinct-20
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVPlaybackCore/CoreSeekDriver.swift in shipping-path engine station GorAVPlaybackCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-20.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-20",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/CoreSeekDriver.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVPlaybackCore/CoreSeekDriver.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: CoreSeekProvider, currentBinding, tryBegin, CoreSeekAdmissionRefusal, CoreSeekOutcome, CoreSeekDriver, requestCancellationOfActive, nextIDs, seek",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-20.py",
    "callee": "Sources/GorAVPlaybackCore/CoreSeekDriver.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-20.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-20.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-20.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:21.220418+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/CoreSeekDriver.swift",
        "block": "source1",
        "sha256": "3fdb2fa68692956b72389c964dfb6dfee41f0a95581dc8928afa86cf6349adf5"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-20.py",
        "block": "fixtures1",
        "sha256": "cbb5f7591f047bf07480af2ec590bb3bcf754a2ec08d5488c9c9bcd8fa6eead6"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "485d721ed85137f3654011e584d3d15c90f0df5cd7a44d4b5a244747a59c4cd8",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-20: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "1bd6fffa0a916f706e5a125f22d5b044198b12245676d28d81a8e5c9d958ae63"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 99 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVPlaybackCore/CoreSeekDriver.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='3fdb2fa68692956b72389c964dfb6dfee41f0a95581dc8928afa86cf6349adf5', 'pinned source changed: rebase and review, never bless silently'
for token in ['CoreSeekProvider', 'currentBinding', 'tryBegin', 'CoreSeekAdmissionRefusal', 'CoreSeekOutcome', 'CoreSeekDriver', 'requestCancellationOfActive', 'nextIDs', 'seek']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='3fdb2fa68692956b72389c964dfb6dfee41f0a95581dc8928afa86cf6349adf5'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-20: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-20: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
