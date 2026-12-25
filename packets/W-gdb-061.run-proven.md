# W-gdb-061 control bus witness (product suite, P24)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-061

```packet-json
{
  "packet_id": "W-gdb-061",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
  "touched_files": [
    {
      "path": "Sources/controlbus-tests/main.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "product test target controlbus-tests",
    "types": "see excerpt",
    "ownership_lifetime": "product sources at the pinned sha",
    "caller": "lab run-proof gate",
    "callee": "controlbus-tests (product target on main)"
  },
  "test": {
    "command": "swift run controlbus-tests",
    "expected": "exit 0; final line 'controlbus-tests: all pass'",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/controlbus-tests/"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/controlbus-tests/main.swift",
        "block": "rf1"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run controlbus-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:59:04.248153+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "controlbus-tests: all pass",
    "inline_files": [
      {
        "path": "Sources/controlbus-tests/main.swift",
        "block": "rf1",
        "sha256": "2f92e561c99bfeaf42c1bbd7c99d62213b965af19049212a74b0be3af65722d9"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "77337bc9e8d5ddec8a64983cee5301c3077391a84795958e829a34aef893d2b1",
    "last_5_lines": [
      "PASS L12 stale-generation receipt dropped",
      "PASS L13 new generation may carry a lower revision and sequence",
      "PASS L14 a receipt from a newer generation starts it implicitly",
      "PASS L15 frames counted only when recorded or counted as regression",
      "controlbus-tests: all pass"
    ],
    "receipt_sha256": "e7a679b910970bc3aea4b63ef2c5b0ea02b9edfbf9900cf9d7148e6d897baea8"
  }
}
```

## problem (what fails for the user)
the control bus is the only gor<->gorav channel (P24); a dropped or misrouted call desyncs look state for the owner

## reproducer
- repo: goreda/gorav @ 91a359f7b38cc0e6c4974661d85f389ef6041b1f (branch main).
- real source: Sources/controlbus-tests/main.swift (product target sources inlined below).
- real test command: swift run controlbus-tests (product's own target on main, Linux).

## expected behaviour
exit 0 with the product suite's summary line 'controlbus-tests: all pass'; any regression fails with its row id.

```text id=rf1
[product source removed 2026-12-25: 84 lines of product code; BLOCK 2536(a)]
```

```text id=source1
[product source removed 2026-12-25: 84 lines of product code; BLOCK 2536(a)]
```

```text id=fixtures1
fixtures are embedded in the product target sources (inlined above).
```

```text id=actual_run_log
[product source removed 2026-12-25: 198 lines of product code; BLOCK 2536(a)]
```
