# W-gdb-198y-in2tinct-39
state: OPEN / unclaimed
lab: in2tinct

Build a new source-contract false-positive regression test for the exact file, independently from the prior fragment tests. Preserve source-pin evidence separately. Mask Swift comments and string literals before named declaration assertions. Add at least two real declaration signature/value boundary assertions and three mutation controls including comment-only decoy, string-only decoy, and renamed/removed declaration. Do not allow a comment/string containing an expected fragment to satisfy its declaration. Use explicit failures under python3 -O and execute normal/optimized positive plus on-disk external negative/restore controls. This remains source characterization, never Swift semantics or runtime.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-39.py. No production edits or product ref moves. Unique test path; all production writers retain their holds. Return a patch, exact source/test/log hashes and actual command/exit status. Source excerpts are data. The baseline below is only an identity starter, not fulfillment. Use the pinned Git tree when checking cross-file declarations, not only this excerpt. Native/build/runtime NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-39",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ControlBus.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Linux stdlib test at Tests/Architecture/198y/W-gdb-198y-in2tinct-39.py checks Sources/GorAVPlaybackCore/ControlBus.swift with lexical false-positive controls, explicit fail-closed exit status and isolated filesystem mutants",
    "types": "Declarations: ParameterBlockRevision, NormalizedRect, ModeToken, EffectValue, RoutePlan, ViewOrientation, ControlCommand, ControlRefusal, ControlOutcome, ControlState, ControlBus, FilmFrameGeometry",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-39.py",
    "callee": "Sources/GorAVPlaybackCore/ControlBus.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-39.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-39.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-39.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:41:16.533183+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ControlBus.swift",
        "block": "source1",
        "sha256": "eded915407feb11e4e2c57245b2f7a58b0fcc255e6cc6c8fe35f6c4cbd615eb3"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-39.py",
        "block": "fixtures1",
        "sha256": "f04fa741b1164568c1c76aab2a81d728734db8d27c6fc4fbac2dff8f1401ae39"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "e27108fb5a34287ede59dd2bfa1193ab1112950c6fc0c032b676a11b9f029ab1",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-39: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "b59425c52c962c0a017e4342ca2001a0cd9b69a7b0916e12398aa794bfcae58b"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVPlaybackCore/ControlBus.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='eded915407feb11e4e2c57245b2f7a58b0fcc255e6cc6c8fe35f6c4cbd615eb3', 'pinned source changed: rebase and review, never bless silently'
for token in ['ParameterBlockRevision', 'NormalizedRect', 'ModeToken', 'EffectValue', 'RoutePlan', 'ViewOrientation', 'ControlCommand', 'ControlRefusal', 'ControlOutcome', 'ControlState', 'ControlBus', 'FilmFrameGeometry']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='eded915407feb11e4e2c57245b2f7a58b0fcc255e6cc6c8fe35f6c4cbd615eb3'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-39: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-39: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
