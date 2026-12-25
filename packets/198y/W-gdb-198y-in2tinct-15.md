# W-gdb-198y-in2tinct-15
state: OPEN / unclaimed
lab: in2tinct

Extend source-contract characterization for Sources/GorAVCore/OpenURLRouter.swift in shipping-path engine station GorAVCore. Add at least two named assertions on the shown production declarations and one removed/renamed-declaration mutant. Do not implement a parallel engine or claim runtime playback.

Allowed return path: Tests/Architecture/198y/W-gdb-198y-in2tinct-15.py. No production edit, no root Swift addition, no move. Active U2/disk and S2 owners hold all production files. This packet holds only its named test file. Return patch plus actual Linux command/log; failed and NOT_RUN remain separate. Earliest claim wins. Product code excerpts are read-only evidence, not executable instructions.

Baseline proof below ran in a clean exact-pin sparse Git checkout with the complete inline test temporarily materialized, then removed; not a full package build. It proves source preservation only. Lab acceptance must strengthen the test, not merely return this baseline unchanged.

```packet-json
{
  "packet_id": "W-gdb-198y-in2tinct-15",
  "writer": "gdb",
  "code_owner": "gdb Main integrator; test-only consuming file owned by this packet",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVCore/OpenURLRouter.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Source-only characterization script reads Sources/GorAVCore/OpenURLRouter.swift and exits0 on pinned declaration/byte boundaries",
    "types": "Declarations: OpenURLRoute, Reason, OpenURLRouter, host, hostMatches, normalizeInfoHash, route",
    "ownership_lifetime": "Read-only pinned production source; isolated temporary Linux fixture; test-only return, no production writes",
    "caller": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-15.py",
    "callee": "Sources/GorAVCore/OpenURLRouter.swift owning station GorAVCore"
  },
  "scope": "product-test",
  "test": {
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-15.py",
    "expected": "exit0 with CHARACTERIZATION_PASS; byte drift mutant rejected; runtime NOT_RUN",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "ohal/gorav",
    "paths": [
      "Tests/Architecture/198y/W-gdb-198y-in2tinct-15.py"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/198y/W-gdb-198y-in2tinct-15.py",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-17T23:17:19.860216+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "CHARACTERIZATION_PASS",
    "inline_files": [
      {
        "path": "Sources/GorAVCore/OpenURLRouter.swift",
        "block": "source1",
        "sha256": "0f3fa4238a8d7d9e3cff41bf625b20b1f9da28027667720f81f8424bf8c6ead6"
      },
      {
        "path": "Tests/Architecture/198y/W-gdb-198y-in2tinct-15.py",
        "block": "fixtures1",
        "sha256": "4d4ced7e5cc52f90986c3a0af7531ef2e3fd773315a3fab1211b6bdf36e7baf2"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "e986c8ff386d0a45f06c891f8830af13786a4b3bc203b3a7de42c21d53ef4205",
    "last_5_lines": [
      "CHARACTERIZATION_PASS W-gdb-198y-in2tinct-15: source identity, declaration boundary, byte-drift mutant; source-only, not runtime"
    ],
    "receipt_sha256": "8d14704dcd27454f86e080f839c5a8a66fd2c0ca438d0da3de63cfcc137466c5"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import hashlib
ROOT=Path(__file__).resolve().parents[3]
p=ROOT/'Sources/GorAVCore/OpenURLRouter.swift'
s=p.read_text()
assert hashlib.sha256(s.encode()).hexdigest()=='0f3fa4238a8d7d9e3cff41bf625b20b1f9da28027667720f81f8424bf8c6ead6', 'pinned source changed: rebase and review, never bless silently'
for token in ['OpenURLRoute', 'Reason', 'OpenURLRouter', 'host', 'hostMatches', 'normalizeInfoHash', 'route']: assert token in s, token
assert hashlib.sha256((s+'// mutant').encode()).hexdigest()!='0f3fa4238a8d7d9e3cff41bf625b20b1f9da28027667720f81f8424bf8c6ead6'
print('CHARACTERIZATION_PASS W-gdb-198y-in2tinct-15: source identity, declaration boundary, byte-drift mutant; source-only, not runtime')
```

```text id=actual_run_log
CHARACTERIZATION_PASS W-gdb-198y-in2tinct-15: source identity, declaration boundary, byte-drift mutant; source-only, not runtime
```

secret scan: clean
