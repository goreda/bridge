# W-gdb-198y-in2tinct-19
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVPlaybackCore/ControlBus.swift in shipping-path engine station GorAVPlaybackCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-19.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-19",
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
    "signatures": "Source-only characterization script reads Sources/GorAVPlaybackCore/ControlBus.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: ParameterBlockRevision, NormalizedRect, ModeToken, EffectValue, RoutePlan, ViewOrientation, ControlCommand, ControlRefusal, ControlOutcome, ControlState, ControlBus, FilmFrameGeometry",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-19.py",
    "callee": "Sources/GorAVPlaybackCore/ControlBus.swift owning station GorAVPlaybackCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-19.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-19.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-19.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:20.963166+00:00",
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
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-19.py",
        "block": "fixtures1",
        "sha256": "8913bd933a6b2c43c37bccfe5a5cb00bcd2a6375c682d25f1dd1428e5988fae0"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "82a53dd8d17c1857b166748ae93f28262067ccc5566d245f719b210738eb574e",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-19: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "14659baec403be6cf918d4160499d5b2c32cf29cc2d5b913bba76bcdca06afad"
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
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-19: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-19: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
