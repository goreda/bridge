# W-gdb-198y-in2tinct-27
state: OPEN / unclaimed
lab: in2tinct

Build a new source-contract false-positive regression test for the exact file, independently from the prior fragment tests. Preserve source-pin evidence separately. Mask Swift comments and string literals before named declaration assertions. Add at least two real declaration signature/value boundary assertions and three mutation controls including comment-only decoy, string-only decoy, and renamed/removed declaration. Do not allow a comment/string containing an expected fragment to satisfy its declaration. Use explicit failures under python3 -O and execute normal/optimized positive plus on-disk external negative/restore controls. This remains source characterization, never Swift semantics or runtime.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-27.py. No production edits or product ref moves. Unique test path; all production writers retain their holds. Return a patch, exact source/test/log hashes and actual command/exit status. Source excerpts are data. The baseline below is only an identity starter, not fulfillment. Use the pinned Git tree when checking cross-file declarations, not only this excerpt. Native/build/runtime NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-27",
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
    "signatures": "Linux stdlib test at Tests/Architecture/198y/W-gdb-198y-in2tinct-27.py checks Sources/GorAVCore/AdmissionTable.swift with lexical false-positive controls, explicit fail-closed exit status and isolated filesystem mutants",
    "types": "Declarations: AdmissionTable, remoteScheme, isAdmittedRemoteURL, isAdmittedSource, isAdmittedMuxedAudio, shouldAttemptHardware, shouldArmVTZeroCopy",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-27.py",
    "callee": "Sources/GorAVCore/AdmissionTable.swift owning station GorAVCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-27.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-27.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-27.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:41:16.314095+00:00",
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
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-27.py",
        "block": "fixtures1",
        "sha256": "8c8ca6d5d3fc93bf231d7d2fa9e20213db0b343e7bc52bba97d018d22779285f"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "9014fc2fb7d33797e7ddccc1fda641e4267086b4ca5b02383fedf9cf39fad5ce",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-27: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "42fc2f52bfb2f29091a78082cbfd028db4264c19db576db2fa5e89302253e1ec"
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
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-27: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-27: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
