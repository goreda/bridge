# W-gdb-198y-in2tinct-30
state: OPEN / unclaimed
lab: in2tinct

Build a new source-contract false-positive regression test for the exact file, independently from the prior fragment tests. Preserve source-pin evidence separately. Mask Swift comments and string literals before named declaration assertions. Add at least two real declaration signature/value boundary assertions and three mutation controls including comment-only decoy, string-only decoy, and renamed/removed declaration. Do not allow a comment/string containing an expected fragment to satisfy its declaration. Use explicit failures under python3 -O and execute normal/optimized positive plus on-disk external negative/restore controls. This remains source characterization, never Swift semantics or runtime.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-30.py. No production edits or product ref moves. Unique test path; all production writers retain their holds. Return a patch, exact source/test/log hashes and actual command/exit status. Source excerpts are data. The baseline below is only an identity starter, not fulfillment. Use the pinned Git tree when checking cross-file declarations, not only this excerpt. Native/build/runtime NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-30",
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
    "signatures": "Linux stdlib test at Tests/Architecture/198y/W-gdb-198y-in2tinct-30.py checks Sources/GorAVAudioClockSwift/AudioPacing.swift with lexical false-positive controls, explicit fail-closed exit status and isolated filesystem mutants",
    "types": "Declarations: AudioPacingCounters, AudioPacingPolicy, wallEpochValue, wallEpochValueLocked, setDelay, sessionStart, pause, resume, seekReset, sessionStop, periodicAnchor, driftPPM",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-30.py",
    "callee": "Sources/GorAVAudioClockSwift/AudioPacing.swift owning station GorAVAudioClockSwift"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-30.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-30.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-30.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:41:16.368550+00:00",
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
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-30.py",
        "block": "fixtures1",
        "sha256": "544cd6399b8d13b4189e423eb4d2366e02d34d43b9212d17b23e38fc9ba08688"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "c9880ba345c8868645ad638fb4691e1e9502c8dd81a7f75293a6171d9ced348f",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-30: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "1512ecae081e48fe50e7932e7906c2d842a459e6d9d3bfde063838162f513b65"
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
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-30: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-30: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
