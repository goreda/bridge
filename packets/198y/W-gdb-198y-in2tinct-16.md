# W-gdb-198y-in2tinct-16
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVPlaybackCore/ArchiveItemSource.swift in shipping-path engine station GorAVPlaybackCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-16.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-16",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/ArchiveItemSource.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVPlaybackCore/ArchiveItemSource.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: ArchiveItemSourceError, ArchiveItemSource, identifier, fileComponents, downloadURL, set, ArchiveMetadataFetch, start, cancel, urlSession, urlSession, urlSession",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-16.py",
    "callee": "Sources/GorAVPlaybackCore/ArchiveItemSource.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-16.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-16.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-16.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:20.165029+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/ArchiveItemSource.swift",
        "block": "source1",
        "sha256": "b3ceab524aed7067e6744c6885cf14f343cf52b09300bb87e6a676ae4c5781bd"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-16.py",
        "block": "fixtures1",
        "sha256": "2ca834efc19eb8ea24b3556ba15f93d559c462e14fcb540f1d2d1bdcb7825043"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "da00fd3e0e3ef03f5d2977a34f52cf06f883af64346355477ce2287e27b95281",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-16: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "4820e6f5e802ddd7441dd6638d41ac421b19e4a29e403eaf50fb7baab4b4f2f3"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVPlaybackCore/ArchiveItemSource.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='b3ceab524aed7067e6744c6885cf14f343cf52b09300bb87e6a676ae4c5781bd', 'pinned source changed: rebase and review, never bless silently'
for token in ['ArchiveItemSourceError', 'ArchiveItemSource', 'identifier', 'fileComponents', 'downloadURL', 'set', 'ArchiveMetadataFetch', 'start', 'cancel', 'urlSession', 'urlSession', 'urlSession']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='b3ceab524aed7067e6744c6885cf14f343cf52b09300bb87e6a676ae4c5781bd'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-16: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-16: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
