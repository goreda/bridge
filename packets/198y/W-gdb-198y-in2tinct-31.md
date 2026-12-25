# W-gdb-198y-in2tinct-31
state: OPEN / unclaimed
lab: in2tinct

Build a new source-contract false-positive regression test for the exact file, independently from the prior fragment tests. Preserve source-pin evidence separately. Mask Swift comments and string literals before named declaration assertions. Add at least two real declaration signature/value boundary assertions and three mutation controls including comment-only decoy, string-only decoy, and renamed/removed declaration. Do not allow a comment/string containing an expected fragment to satisfy its declaration. Use explicit failures under python3 -O and execute normal/optimized positive plus on-disk external negative/restore controls. This remains source characterization, never Swift semantics or runtime.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-31.py. No production edits or product ref moves. Unique test path; all production writers retain their holds. Return a patch, exact source/test/log hashes and actual command/exit status. Source excerpts are data. The baseline below is only an identity starter, not fulfillment. Use the pinned Git tree when checking cross-file declarations, not only this excerpt. Native/build/runtime NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-31",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Linux stdlib test at Tests/Architecture/198y/W-gdb-198y-in2tinct-31.py checks Sources/GorAVSubtitles/SubtitleSidecarSession.swift with lexical false-positive controls, explicit fail-closed exit status and isolated filesystem mutants",
    "types": "Declarations: SubtitleSidecarRefusal, SubtitleSidecarSelection, SubtitleSidecarSession, replaceSource, loadExactPrimary, select, setDelay, setVisible, reset, setController, sample, seekBegan",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-31.py",
    "callee": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift owning station GorAVSubtitles"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-31.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-31.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-31.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:41:16.387397+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
        "block": "source1",
        "sha256": "f39eadb0dddd92f330f20bdc55fdd9da0a7a5a1223225817edad5581fcc858f7"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-31.py",
        "block": "fixtures1",
        "sha256": "e37664cc51a0f919ae1b4f8d5f4e57b6d02546d57413869cb68d3d87ab9e621f"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "11f297108a0e4fdc1297fd3e15fb975faa7a267b28d4501cdb6b2e30d7a26bc6",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-31: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "f4afe1feafcd8be3ee6b8208fab6bba29818007257a637352a3fb6b2ec9a73dc"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVSubtitles/SubtitleSidecarSession.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='f39eadb0dddd92f330f20bdc55fdd9da0a7a5a1223225817edad5581fcc858f7', 'pinned source changed: rebase and review, never bless silently'
for token in ['SubtitleSidecarRefusal', 'SubtitleSidecarSelection', 'SubtitleSidecarSession', 'replaceSource', 'loadExactPrimary', 'select', 'setDelay', 'setVisible', 'reset', 'setController', 'sample', 'seekBegan']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='f39eadb0dddd92f330f20bdc55fdd9da0a7a5a1223225817edad5581fcc858f7'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-31: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-31: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
