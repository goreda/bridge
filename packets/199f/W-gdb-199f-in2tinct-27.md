# W-gdb-199f-in2tinct-27 - Reset clears stale music presentation
state: OPEN / unclaimed

CLASSIFICATION: SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed.
lab: in2tinct

reset must immediately publish a presentation matching cleared inventory and preserved explicit-toggle intent at the new generation, rather than exposing the old inventory-derived engineMode/background until evaluate. Preserve generation bump and explicit intent. Source-only lab classification seam; artwork/runtime wiring not claimed.

All listed production files compile in full; dependencies are read-only, not edit leases.

PATH-CONTRACT: top-level fixtures -> Tests/Fixtures; kits -> archive/kits. No directory moves, root-path cleanup, old packet source overlap or product/delivery-ref changes. One production source plus own tests. Test-only changes count0. English only. Missing compiler is77 NOT_RUN. Base for A is isolated S2 b603, not delivery; preserve later BuildID/launch-identity rebase changes. Native/UI/runtime and full provider build NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199f-in2tinct-27",
  "lab": "in2tinct",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "scope": "product",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/LabMusicMode.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "reset must immediately publish a presentation matching cleared inventory and preserved explicit-toggle intent at the new generation, rather than exposing the old inventory-derived engineMode/background until evaluate. Preserve generation bump and explicit intent. Source-only lab classification seam; artwork/runtime wiring not claimed.",
    "ownership_lifetime": "Only listed production source and own tests. Coordinator resolves lease claim; no host/shared/ref expansion.",
    "caller": "SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed.",
    "callee": "Sources/GorAVPlaybackCore/LabMusicMode.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199f/W-gdb-199f-in2tinct-27.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1 after successful actual Swift compilation. Acceptance requires production fix and green semantic regression, plus writer edge cases and native module validation."
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199f-in2tinct-27",
    "paths": [
      "Sources/GorAVPlaybackCore/LabMusicMode.swift",
      "Tests/Architecture/199f/W-gdb-199f-in2tinct-27.py",
      "Tests/Architecture/199f/W-gdb-199f-in2tinct-27.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199f/W-gdb-199f-in2tinct-27.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "full-source-inputs",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "compile_exit=0",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/LabMusicMode.swift",
        "block": "source1",
        "sha256": "9d958e1c85daeb927c0f3ebc099b554ab6cd5ecdf62edeb621e0f6c94b9f83bd",
        "read_only_dependency": false
      },
      {
        "path": "Tests/Architecture/199f/W-gdb-199f-in2tinct-27.py",
        "block": "fixtures1",
        "sha256": "5974f0700f84501377eb62edde0514e10464fb91aa959205f0ddc5ab17d6a3f9"
      },
      {
        "path": "Tests/Architecture/199f/W-gdb-199f-in2tinct-27.json",
        "block": "fixtures2",
        "sha256": "595f99dabaf1819db07609e2b4a6d5c0d1bdf70a6fd74149d58bafd4e72a88a9"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "2b48ce5b437f1851750f3f5077bc23014d30fa3f347c476c70d2266d1d2e980b",
    "last_5_lines": [
      "semantic_exit=1",
      "PASS audio inventory classified",
      "FAIL reset has no stale inventory presentation",
      "PASS explicit intent survives reset immediately",
      ""
    ]
  },
  "classification": "SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed."
}
```

```swift id=source1
[product source removed 2026-12-25: 83 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
[product source removed 2026-12-25: 29 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
{
  "source": "Sources/GorAVPlaybackCore/LabMusicMode.swift",
  "markers": [],
  "wrapper": "",
  "support": "",
  "deps": [],
  "test_source": "import Foundation\nvar failures=0\nfunc check(_ ok:Bool,_ label:String){ print((ok ? \"PASS \":\"FAIL \")+label); if !ok {failures+=1} }\nvar p=LabMusicModeSession();p.setTrackInventory(audioTracks:1,nonAttachedVideoTracks:0)\ncheck(p.evaluate().engineMode == .audioOnly,\"audio inventory classified\")\np.reset()\ncheck(p.presentation.engineMode == .video && p.presentation.background == .video,\"reset has no stale inventory presentation\")\np.setExplicitAudioOnly(true);p.reset()\ncheck(p.presentation.engineMode == .audioOnly,\"explicit intent survives reset immediately\")\nexit(failures==0 ? 0:1)\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=1
PASS audio inventory classified
FAIL reset has no stale inventory presentation
PASS explicit intent survives reset immediately


```

Publication caveat: NONQUALIFIED. Own replay NOT_RUN; supplied starter is Linux source-only RED, not native/full caller execution. Historical comments confer no permission. SOURCE-ONLY/INERT FILLER: published but excluded from shipping pump stock pending route decision.
