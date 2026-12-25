# W-gdb-198y-in2tinct-11
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVSubtitles/SubtitleSidecarSession.swift in shipping-path engine station GorAVSubtitles. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-11.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-11",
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
    "signatures": "Source-only characterization script reads Sources/GorAVSubtitles/SubtitleSidecarSession.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: SubtitleSidecarRefusal, SubtitleSidecarSelection, SubtitleSidecarSession, replaceSource, loadExactPrimary, select, setDelay, setVisible, reset, setController, sample, seekBegan",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-11.py",
    "callee": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift owning station GorAVSubtitles"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-11.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-11.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-11.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:18.794246+00:00",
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
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-11.py",
        "block": "fixtures1",
        "sha256": "a08530e5e453a22796e30588c379412582b906650a379f9df4a3bb40c19b9706"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "8b8ec3686c1d678e43d6486a70cda1e08c69502f2285db602599940f5ec2ad53",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-11: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "f6934f1e46434e6552f91e1bdbf4c39df6378bf354716dbb54ffe62ca6374be0"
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
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-11: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-11: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
