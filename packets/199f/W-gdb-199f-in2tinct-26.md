# W-gdb-199f-in2tinct-26 - Closed decoder metadata cannot reopen
state: OPEN / unclaimed

CLASSIFICATION: Production lifecycle/ordering helper; callers not run by this isolated test. Contract hardening, not an observed live incident.
lab: in2tinct

mark must keep closed lifecycle terminal until explicit deregistration. Ignore attempted closed-to-open/draining/failed changes, preserving the closed snapshot and exclusion from activeSnapshots. Do not widen failed semantics or change identity registration. Production metadata registry has adapter callers; these callers are not executed by this isolated regression. This is terminal-lifecycle hardening, not a claim that an observed live adapter currently reopens decoders.

All listed production files compile in full; dependencies are read-only, not edit leases.

PATH-CONTRACT: top-level fixtures -> Tests/Fixtures; kits -> archive/kits. No directory moves, root-path cleanup, old packet source overlap or product/delivery-ref changes. One production source plus own tests. Test-only changes count0. English only. Missing compiler is77 NOT_RUN. Base for A is isolated S2 b603, not delivery; preserve later BuildID/launch-identity rebase changes. Native/UI/runtime and full provider build NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199f-in2tinct-26",
  "lab": "in2tinct",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "scope": "product",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/DecoderInventory.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "mark must keep closed lifecycle terminal until explicit deregistration. Ignore attempted closed-to-open/draining/failed changes, preserving the closed snapshot and exclusion from activeSnapshots. Do not widen failed semantics or change identity registration. Production metadata registry has adapter callers; these callers are not executed by this isolated regression. This is terminal-lifecycle hardening, not a claim that an observed live adapter currently reopens decoders.",
    "ownership_lifetime": "Only listed production source and own tests. Coordinator resolves lease claim; no host/shared/ref expansion.",
    "caller": "Production lifecycle/ordering helper; callers not run by this isolated test. Contract hardening, not an observed live incident.",
    "callee": "Sources/GorAVPlaybackCore/DecoderInventory.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199f/W-gdb-199f-in2tinct-26.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1 after successful actual Swift compilation. Acceptance requires production fix and green semantic regression, plus writer edge cases and native module validation."
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199f-in2tinct-26",
    "paths": [
      "Sources/GorAVPlaybackCore/DecoderInventory.swift",
      "Tests/Architecture/199f/W-gdb-199f-in2tinct-26.py",
      "Tests/Architecture/199f/W-gdb-199f-in2tinct-26.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199f/W-gdb-199f-in2tinct-26.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "full-source-inputs",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "compile_exit=0",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/DecoderInventory.swift",
        "block": "source1",
        "sha256": "f502dcdf89727f73c3836d5cdee5d609c53c6b853a731cf6b90424b42ba51d80",
        "read_only_dependency": false
      },
      {
        "path": "Tests/Architecture/199f/W-gdb-199f-in2tinct-26.py",
        "block": "fixtures1",
        "sha256": "5974f0700f84501377eb62edde0514e10464fb91aa959205f0ddc5ab17d6a3f9"
      },
      {
        "path": "Tests/Architecture/199f/W-gdb-199f-in2tinct-26.json",
        "block": "fixtures2",
        "sha256": "8cc4527f0f64e785add10537d5616505344976dfdbce8b57295f4eebd968c8d4"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "66846812f0425466ffb2ad1708e652450a07f42e94932216fff06760108cd49d",
    "last_5_lines": [
      "",
      "semantic_exit=1",
      "FAIL closed remains terminal",
      "FAIL closed decoder never reappears active",
      ""
    ]
  },
  "classification": "Production lifecycle/ordering helper; callers not run by this isolated test. Contract hardening, not an observed live incident."
}
```

```swift id=source1
[product source removed 2026-12-25: 139 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
[product source removed 2026-12-25: 29 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
{
  "source": "Sources/GorAVPlaybackCore/DecoderInventory.swift",
  "markers": [],
  "wrapper": "",
  "support": "",
  "deps": [],
  "test_source": "import Foundation\nvar failures=0\nfunc check(_ ok:Bool,_ label:String){ print((ok ? \"PASS \":\"FAIL \")+label); if !ok {failures+=1} }\nvar inv=DecoderInventory();let id=DecoderIdentity(session:1,handle:1)\n_ = inv.register(id,kind:.videoSoftware,codec:\"h264\")\ninv.mark(id,.closed);inv.mark(id,.open)\ncheck(inv.snapshot(id)?.lifecycle == .closed,\"closed remains terminal\")\ncheck(inv.activeSnapshots(session:1).isEmpty,\"closed decoder never reappears active\")\nexit(failures==0 ? 0:1)\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=1
FAIL closed remains terminal
FAIL closed decoder never reappears active


```

Publication caveat: NONQUALIFIED. Own replay NOT_RUN; supplied starter is Linux source-only RED, not native/full caller execution. Historical comments confer no permission. Single production path plus own test, no adoption or runtime closure.
