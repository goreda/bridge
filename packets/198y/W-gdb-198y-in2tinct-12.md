# W-gdb-198y-in2tinct-12
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVSubtitles/SubtitleTrack.swift in shipping-path engine station GorAVSubtitles. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-12.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-12",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SubtitleTrack.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVSubtitles/SubtitleTrack.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: SubtitleTrack, LoadError, Track, load",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-12.py",
    "callee": "Sources/GorAVSubtitles/SubtitleTrack.swift owning station GorAVSubtitles"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-12.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-12.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-12.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:19.050592+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/SubtitleTrack.swift",
        "block": "source1",
        "sha256": "d0e635a1ec87e20d75cfdb59dd75fb4f9aec24f7c54a2f88f84dab154518b969"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-12.py",
        "block": "fixtures1",
        "sha256": "2cbeae0bf0410d1466ab3911cefcad836cd8759b48aa5de81a6eccc11d5c395c"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "e817b5fd7597b334d4b48024305f5c0858658ac19cb54373b8dd20db1860502b",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-12: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "fb8ebacc758cd0e5384969c766adf61060025050bacb45a17948d24694c64d7e"
  }
}
```

```swift id=source1
[product source removed 2026-12-25: 52 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVSubtitles/SubtitleTrack.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='d0e635a1ec87e20d75cfdb59dd75fb4f9aec24f7c54a2f88f84dab154518b969', 'pinned source changed: rebase and review, never bless silently'
for token in ['SubtitleTrack', 'LoadError', 'Track', 'load']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='d0e635a1ec87e20d75cfdb59dd75fb4f9aec24f7c54a2f88f84dab154518b969'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-12: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-12: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
