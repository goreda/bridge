# W-gdb-062 concurrency race witnesses (product suite)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-062

```packet-json
{
  "packet_id": "W-gdb-062",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
  "touched_files": [
    {
      "path": "Sources/race-witness-tests/RaceArms2.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "product test target race-witness-tests",
    "types": "see excerpt",
    "ownership_lifetime": "product sources at the pinned sha",
    "caller": "lab run-proof gate",
    "callee": "race-witness-tests (product target on main)"
  },
  "test": {
    "command": "swift run race-witness-tests",
    "expected": "exit 0; final line 'ALL RACE WITNESSES PASS (incl RW34/RW35)'",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/race-witness-tests/"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/race-witness-tests/RaceArms2.swift",
        "block": "rf1"
      },
      {
        "path": "Sources/race-witness-tests/main.swift",
        "block": "rf2"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run race-witness-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:59:17.468787+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "ALL RACE WITNESSES PASS (incl RW34/RW35)",
    "inline_files": [
      {
        "path": "Sources/race-witness-tests/RaceArms2.swift",
        "block": "rf1",
        "sha256": "5172fac0e70123865f771261b0d8960e68e308e1227f67ad68a09850159592a5"
      },
      {
        "path": "Sources/race-witness-tests/main.swift",
        "block": "rf2",
        "sha256": "fe6d3db1afd2ba606d4fec82f1dcd60c53504f17c1ec9da29b5f34538b701842"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "08c1653b4d265cf681ddc07fee515302a79a11f39c6a37455c0fd1e69b3afe60",
    "last_5_lines": [
      "PASS RW35/B the wait is the pts delta off the anchor, never a wall-absolute",
      "PASS RW35/C decider: exactly-on-pts shows (the anchor-frame case)",
      "PASS RW35/C decider: half-frame-late drops (the double-sample failure mode)",
      "PASS RW35/C decider: early frame waits its delta",
      "ALL RACE WITNESSES PASS (incl RW34/RW35)"
    ],
    "receipt_sha256": "ac8f47b774fd5b0503ff345f66c661387d23758e7f83844702bb017f1791bf46"
  }
}
```

## problem (what fails for the user)
playback races surface as random hangs or corrupted frames for the owner; the product race witnesses pin the interleavings

## reproducer
- repo: goreda/gorav @ 91a359f7b38cc0e6c4974661d85f389ef6041b1f (branch main).
- real source: Sources/race-witness-tests/RaceArms2.swift (product target sources inlined below).
- real test command: swift run race-witness-tests (product's own target on main, Linux).

## expected behaviour
exit 0 with the product suite's summary line 'ALL RACE WITNESSES PASS (incl RW34/RW35)'; any regression fails with its row id.

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=fixtures1
fixtures are embedded in the product target sources (inlined above).
```

```text id=actual_run_log
[product source removed 2026-12-25: 161 lines of product code; BLOCK 2536(a)]
                                ~~~~^~~
                                _
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:574:9: warning: variable 'bytes' was never mutated; consider changing to 'let' constant
    var bytes = [UInt8](repeating: 0xAB, count: 12)
    ~~~ ^
    let
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:584:9: warning: variable 'five' was never mutated; consider changing to 'let' constant
    var five = [UInt8](repeating: 1, count: 20)
    ~~~ ^
    let
/tmp/packet-proof-cwwu6xna/tree/Sources/race-witness-tests/main.swift:587:9: warning: variable 'tail' was never mutated; consider changing to 'let' constant
    var tail = [UInt8](repeating: 2, count: 10)
    ~~~ ^
[product source removed 2026-12-25: 321 lines of product code; BLOCK 2536(a)]
```
