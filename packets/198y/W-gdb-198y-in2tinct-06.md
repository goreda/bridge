# W-gdb-198y-in2tinct-06
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVPlaybackCore/TapCropDetector.swift in shipping-path engine station GorAVPlaybackCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-06.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-06",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/TapCropDetector.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVPlaybackCore/TapCropDetector.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: LumaPlane, BorderScanConfig, TapCropDetector, scan, detect, isBarRow, isBarColumn, CropDetectionPump, Counters, agrees",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-06.py",
    "callee": "Sources/GorAVPlaybackCore/TapCropDetector.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-06.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-06.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-06.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:17.403880+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/TapCropDetector.swift",
        "block": "source1",
        "sha256": "648d03d4fd0cdfff34cabd7f52e97e6c8282963b8ba2e6cab018ab6892423f53"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-06.py",
        "block": "fixtures1",
        "sha256": "b384b5726f1e977ff9609968d7fd6ee8f79f151bf8578c2a02c65315765c99be"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "c15ac00b6dd7eed0d5b2e5ead23f9c4214cf6017e0a3d517899c01c1166ce024",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-06: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "8fa1c13b0dfe4113e983af0b13d843741ff13ddc0a0f69b0bb8c4b35b060f793"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVPlaybackCore/TapCropDetector.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='648d03d4fd0cdfff34cabd7f52e97e6c8282963b8ba2e6cab018ab6892423f53', 'pinned source changed: rebase and review, never bless silently'
for token in ['LumaPlane', 'BorderScanConfig', 'TapCropDetector', 'scan', 'detect', 'isBarRow', 'isBarColumn', 'CropDetectionPump', 'Counters', 'agrees']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='648d03d4fd0cdfff34cabd7f52e97e6c8282963b8ba2e6cab018ab6892423f53'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-06: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-06: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
