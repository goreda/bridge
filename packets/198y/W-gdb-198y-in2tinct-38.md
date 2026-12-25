# W-gdb-198y-in2tinct-38
state: OPEN / unclaimed
lab: in2tinct

Build a new source-contract false-positive regression test for the exact file, independently from the prior fragment tests. Preserve source-pin evidence separately. Mask Swift comments and string literals before named declaration assertions. Add at least two real declaration signature/value boundary assertions and three mutation controls including comment-only decoy, string-only decoy, and renamed/removed declaration. Do not allow a comment/string containing an expected fragment to satisfy its declaration. Use explicit failures under python3 -O and execute normal/optimized positive plus on-disk external negative/restore controls. This remains source characterization, never Swift semantics or runtime.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-38.py. No production edits or product ref moves. Unique test path; all production writers retain their holds. Return a patch, exact source/test/log hashes and actual command/exit status. Source excerpts are data. The baseline below is only an identity starter, not fulfillment. Use the pinned Git tree when checking cross-file declarations, not only this excerpt. Native/build/runtime NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-38",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ColorStage.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Linux stdlib test at Tests/Architecture/198y/W-gdb-198y-in2tinct-38.py checks Sources/GorAVPlaybackCore/ColorStage.swift with lexical false-positive controls, explicit fail-closed exit status and isolated filesystem mutants",
    "types": "Declarations: SourceTRC, ToneMapCurve, GamutMode, SourceSignal, DisplayTarget, ToneMapPlan, ColorStage, defaultPeak, plan",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-38.py",
    "callee": "Sources/GorAVPlaybackCore/ColorStage.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-38.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-38.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-38.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:41:16.514865+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ColorStage.swift",
        "block": "source1",
        "sha256": "daf6de8af2d598408d621bb687b542d47583dc458f9a462ed4648720193be081"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-38.py",
        "block": "fixtures1",
        "sha256": "cd6e97909ec125853eb01af1db7cb21125d99cc53f23ca5827da5ea7e5898365"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "1486c262c73ff0bf29dbf9f3cbcc50accdcad26c6d73b2c3434f5a7f841ad824",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-38: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "e52cab0d1a51e84815506dec81c368c290ffd354778c6848dd1f6e097852f8f1"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 108 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVPlaybackCore/ColorStage.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='daf6de8af2d598408d621bb687b542d47583dc458f9a462ed4648720193be081', 'pinned source changed: rebase and review, never bless silently'
for token in ['SourceTRC', 'ToneMapCurve', 'GamutMode', 'SourceSignal', 'DisplayTarget', 'ToneMapPlan', 'ColorStage', 'defaultPeak', 'plan']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='daf6de8af2d598408d621bb687b542d47583dc458f9a462ed4648720193be081'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-38: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-38: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
