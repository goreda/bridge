# W-gdb-198y-in2tinct-10
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVAudioClockSwift/AudioPacing.swift in shipping-path engine station GorAVAudioClockSwift. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-10.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-10",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVAudioClockSwift/AudioPacing.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVAudioClockSwift/AudioPacing.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: AudioPacingCounters, AudioPacingPolicy, wallEpochValue, wallEpochValueLocked, setDelay, sessionStart, pause, resume, seekReset, sessionStop, periodicAnchor, driftPPM",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-10.py",
    "callee": "Sources/GorAVAudioClockSwift/AudioPacing.swift owning station GorAVAudioClockSwift"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-10.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-10.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-10.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:18.533227+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVAudioClockSwift/AudioPacing.swift",
        "block": "source1",
        "sha256": "d52e3f5e977f954717f63b65942782f4232c1dcbe1826e47bcbefe0bda717b3f"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-10.py",
        "block": "fixtures1",
        "sha256": "90a7ada4651f91eefd3bf0f362ed6ff35e11515cc3aed2ac83e81b8f992a47ff"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "c5038889aa7ea8cb59c742fa2a9cff20b1dd1655b6286afc97730ce23eb209ff",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-10: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "eebc1189feb2e86b34dd3e1843276e6da7d981501a9eef52c100e44468cdbd72"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVAudioClockSwift/AudioPacing.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='d52e3f5e977f954717f63b65942782f4232c1dcbe1826e47bcbefe0bda717b3f', 'pinned source changed: rebase and review, never bless silently'
for token in ['AudioPacingCounters', 'AudioPacingPolicy', 'wallEpochValue', 'wallEpochValueLocked', 'setDelay', 'sessionStart', 'pause', 'resume', 'seekReset', 'sessionStop', 'periodicAnchor', 'driftPPM']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='d52e3f5e977f954717f63b65942782f4232c1dcbe1826e47bcbefe0bda717b3f'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-10: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-10: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
