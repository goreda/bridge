# W-gdb-198y-in2tinct-07
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVCore/AdmissionTable.swift in shipping-path engine station GorAVCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-07.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-07",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVCore/AdmissionTable.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVCore/AdmissionTable.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: AdmissionTable, remoteScheme, isAdmittedRemoteURL, isAdmittedSource, isAdmittedMuxedAudio, shouldAttemptHardware, shouldArmVTZeroCopy",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-07.py",
    "callee": "Sources/GorAVCore/AdmissionTable.swift owning station GorAVCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-07.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-07.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-07.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:17.683642+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVCore/AdmissionTable.swift",
        "block": "source1",
        "sha256": "ed59ce0f6b3a89fc2290fb5a11ae71f30ded122d99caea68f5962d7c19ab049a"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-07.py",
        "block": "fixtures1",
        "sha256": "4ddb69a4ce5fadf24d339b330a0ebed6399419ada827353b36ea49852402c0a5"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "6309e6ca81a624ed8c2b704c66a0651c4ea7772db7ce5de6e6c2d649f09ccdc4",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-07: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "da6d06569b275c44d1f9149b63cf4132d332270dd149246039518f44b16ec3f0"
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
p=ROOT/'Sources/GorAVCore/AdmissionTable.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='ed59ce0f6b3a89fc2290fb5a11ae71f30ded122d99caea68f5962d7c19ab049a', 'pinned source changed: rebase and review, never bless silently'
for token in ['AdmissionTable', 'remoteScheme', 'isAdmittedRemoteURL', 'isAdmittedSource', 'isAdmittedMuxedAudio', 'shouldAttemptHardware', 'shouldArmVTZeroCopy']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='ed59ce0f6b3a89fc2290fb5a11ae71f30ded122d99caea68f5962d7c19ab049a'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-07: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-07: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
