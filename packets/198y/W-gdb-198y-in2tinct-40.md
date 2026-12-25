# W-gdb-198y-in2tinct-40
state: OPEN / unclaimed
lab: in2tinct

Build a new source-contract false-positive regression test for the exact file, independently from the prior fragment tests. Preserve source-pin evidence separately. Mask Swift comments and string literals before named declaration assertions. Add at least two real declaration signature/value boundary assertions and three mutation controls including comment-only decoy, string-only decoy, and renamed/removed declaration. Do not allow a comment/string containing an expected fragment to satisfy its declaration. Use explicit failures under python3 -O and execute normal/optimized positive plus on-disk external negative/restore controls. This remains source characterization, never Swift semantics or runtime.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-40.py. No production edits or product ref moves. Unique test path; all production writers retain their holds. Return a patch, exact source/test/log hashes and actual command/exit status. Source excerpts are data. The baseline below is only an identity starter, not fulfillment. Use the pinned Git tree when checking cross-file declarations, not only this excerpt. Native/build/runtime NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-40",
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
    "signatures": "Linux stdlib test at Tests/Architecture/198y/W-gdb-198y-in2tinct-40.py checks Sources/GorAVPlaybackCore/CoreSeekDriver.swift with lexical false-positive controls, explicit fail-closed exit status and isolated filesystem mutants",
    "types": "Declarations: CoreSeekProvider, currentBinding, tryBegin, CoreSeekAdmissionRefusal, CoreSeekOutcome, CoreSeekDriver, requestCancellationOfActive, nextIDs, seek",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-40.py",
    "callee": "Sources/GorAVPlaybackCore/CoreSeekDriver.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-40.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-40.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-40.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:41:16.552434+00:00",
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
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-40.py",
        "block": "fixtures1",
        "sha256": "ab2c589bbabe39b70b916e50aa38e6ddd46513f8639ade3eb6f48475dc86c1d8"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "7e6adab4b3ca5a3abad662c537e8c86248170596507618dba2851ccfc430a2cd",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-40: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "6a944afa9b31fdf6a56ad37209f6b02e31056b048c305d46dea4fdb0472fe146"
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
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-40: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-40: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
