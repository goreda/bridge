# W-gdb-198y-in2tinct-37
state: OPEN / unclaimed
lab: in2tinct

Build a new source-contract false-positive regression test for the exact file, independently from the prior fragment tests. Preserve source-pin evidence separately. Mask Swift comments and string literals before named declaration assertions. Add at least two real declaration signature/value boundary assertions and three mutation controls including comment-only decoy, string-only decoy, and renamed/removed declaration. Do not allow a comment/string containing an expected fragment to satisfy its declaration. Use explicit failures under python3 -O and execute normal/optimized positive plus on-disk external negative/restore controls. This remains source characterization, never Swift semantics or runtime.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-37.py. No production edits or product ref moves. Unique test path; all production writers retain their holds. Return a patch, exact source/test/log hashes and actual command/exit status. Source excerpts are data. The baseline below is only an identity starter, not fulfillment. Use the pinned Git tree when checking cross-file declarations, not only this excerpt. Native/build/runtime NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-37",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ChromeStateModel.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Linux stdlib test at Tests/Architecture/198y/W-gdb-198y-in2tinct-37.py checks Sources/GorAVPlaybackCore/ChromeStateModel.swift with lexical false-positive controls, explicit fail-closed exit status and isolated filesystem mutants",
    "types": "Declarations: ChromeSceneSample, ChromeResolvedState, ChromeToggleEvent, ChromeToggleState, ChromeStateModel, clamp, lerpHue, hueCircularDist, smoothHue, asymSmooth",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-37.py",
    "callee": "Sources/GorAVPlaybackCore/ChromeStateModel.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-37.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-37.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-37.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:41:16.496345+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ChromeStateModel.swift",
        "block": "source1",
        "sha256": "d84e80064f7536d1135227044348ceee2377c9da3883fcbceac0544dd2d627e7"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-37.py",
        "block": "fixtures1",
        "sha256": "face0f158ceb85863e7ce13d43871d4febebd2693842d401687350985d211de4"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "fa4ff2842cb6521d67d92d7ba869e58fa2464df0a8952ae82aada308cfa30a80",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-37: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "852e9fdc0ec9cbade11e2daa1b7dbbca8dea279dba1d58c2037940dd9a34f05c"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVPlaybackCore/ChromeStateModel.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='d84e80064f7536d1135227044348ceee2377c9da3883fcbceac0544dd2d627e7', 'pinned source changed: rebase and review, never bless silently'
for token in ['ChromeSceneSample', 'ChromeResolvedState', 'ChromeToggleEvent', 'ChromeToggleState', 'ChromeStateModel', 'clamp', 'lerpHue', 'hueCircularDist', 'smoothHue', 'asymSmooth']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='d84e80064f7536d1135227044348ceee2377c9da3883fcbceac0544dd2d627e7'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-37: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-37: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
