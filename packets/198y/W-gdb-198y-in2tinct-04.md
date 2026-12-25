# W-gdb-198y-in2tinct-04
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVPlaybackCore/PreparedShotSession.swift in shipping-path engine station GorAVPlaybackCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-04.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-04",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/PreparedShotSession.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVPlaybackCore/PreparedShotSession.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: SourceRef, hash, PreparedShot, PreparedShotCommitReceipt, PreparedShotError, PreparedShotSourceValidator, canBind, audioSurvivesVideoReplace, PreparedShotSessionBackend, prepare, replaceVideo, currentReceipt",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-04.py",
    "callee": "Sources/GorAVPlaybackCore/PreparedShotSession.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-04.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-04.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-04.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:16.833770+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/PreparedShotSession.swift",
        "block": "source1",
        "sha256": "d7e6636475d4e1565e43b9741d7946e8d6615642ec92325c457ffd079d3ffb74"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-04.py",
        "block": "fixtures1",
        "sha256": "db0a6ff605a99943484ae1a2603b04b470abe6c70d84bf86889a1e5569298b0f"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "46a3ee46dbe3f6b394db4222ebadc386a2639a58a22358f1a067dc0a067738d8",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-04: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "a1b7b13f1a6e743c1f73d15f8829897b4e88a4cdd5112c8676f3445a42a02379"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVPlaybackCore/PreparedShotSession.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='d7e6636475d4e1565e43b9741d7946e8d6615642ec92325c457ffd079d3ffb74', 'pinned source changed: rebase and review, never bless silently'
for token in ['SourceRef', 'hash', 'PreparedShot', 'PreparedShotCommitReceipt', 'PreparedShotError', 'PreparedShotSourceValidator', 'canBind', 'audioSurvivesVideoReplace', 'PreparedShotSessionBackend', 'prepare', 'replaceVideo', 'currentReceipt']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='d7e6636475d4e1565e43b9741d7946e8d6615642ec92325c457ffd079d3ffb74'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-04: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-04: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
