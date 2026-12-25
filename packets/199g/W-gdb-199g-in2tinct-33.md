# W-gdb-199g-in2tinct-33 - Reject inconsistent subtitle appearance batches
state: OPEN / unclaimed

LIVE-CALLER BOUND: MetalPresenter.swift lines145/149 creates and consumes SubtitleCueConsumer. Entire subtitle source dependency set compiles. Malformed public ingress hardening, not a claim that current producer constructs mismatched cue identities.
lab: in2tinct

SubtitleCueConsumer.consume must preflight all appeared events before changing generation/sequence/reset/current slots. Cue index must equal identity.cueIndex; cue interval must be finite with end>start. Malformed batch returns false atomically, does not consume sequence, and cannot clear a valid visible cue through reset. Preserve valid same/future-generation resets, disappearance identity matching, and terminal fencing. MetalPresenter uses consumer at lines145/149. Full subtitle source dependency inputs are read-only, including prior leased sources; only delivery source is edit scope.

All listed production files compile in full; dependencies are read-only, not edit leases.

PATH-CONTRACT: top-level fixtures -> Tests/Fixtures; kits -> archive/kits. No directory moves, root-path cleanup, old packet source overlap or product/delivery-ref changes. One production source plus own tests. Test-only changes count0. English only. Missing compiler is77 NOT_RUN. Base for A is isolated S2 b603, not delivery; preserve later BuildID/launch-identity rebase changes. Native/UI/runtime and full provider build NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199g-in2tinct-33",
  "lab": "in2tinct",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "scope": "product",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "SubtitleCueConsumer.consume must preflight all appeared events before changing generation/sequence/reset/current slots. Cue index must equal identity.cueIndex; cue interval must be finite with end>start. Malformed batch returns false atomically, does not consume sequence, and cannot clear a valid visible cue through reset. Preserve valid same/future-generation resets, disappearance identity matching, and terminal fencing. MetalPresenter uses consumer at lines145/149. Full subtitle source dependency inputs are read-only, including prior leased sources; only delivery source is edit scope.",
    "ownership_lifetime": "Only listed production source and own tests. Coordinator resolves lease claim; no host/shared/ref expansion.",
    "caller": "LIVE-CALLER BOUND: MetalPresenter.swift lines145/149 creates and consumes SubtitleCueConsumer. Entire subtitle source dependency set compiles. Malformed public ingress hardening, not a claim that current producer constructs mismatched cue identities.",
    "callee": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199g/W-gdb-199g-in2tinct-33.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1 after successful actual Swift compilation. Acceptance requires production fix and green semantic regression, plus writer edge cases and native module validation."
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199g-in2tinct-33",
    "paths": [
      "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
      "Tests/Architecture/199g/W-gdb-199g-in2tinct-33.py",
      "Tests/Architecture/199g/W-gdb-199g-in2tinct-33.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199g/W-gdb-199g-in2tinct-33.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "full-source-inputs",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "compile_exit=0",
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
        "block": "source1",
        "sha256": "c0def67c2c6320c899be4b612cb30e4ba4f23a327e6c05d9608e3a048cf7a6e4",
        "read_only_dependency": false
      },
      {
        "path": "Sources/GorAVSubtitles/ASSParser.swift",
        "block": "source2",
        "sha256": "4c16b99f1e1e78c7bd84346b35b0be6d670dff2df193bc9f69ac2a0ddc7d18f6",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SRTParser.swift",
        "block": "source3",
        "sha256": "49ab4d1258dc63529700a6e560ff1cefb6e287f65e267fc3f9befcafb0f5a653",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleAutoLoad.swift",
        "block": "source4",
        "sha256": "bdf2a96b5fd4b1a09f7a7cd269304d8dcff479215cd7e75d360f1e8e8d4f36e0",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleController.swift",
        "block": "source5",
        "sha256": "7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCue.swift",
        "block": "source6",
        "sha256": "2311ed3052c4a66f2d7942d23624b693faa52dc509354e22fbff148aa3abaa40",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCueOutput.swift",
        "block": "source7",
        "sha256": "c25b9d57173dcd41582d116ef3c480917444fa53bdd2dc80132e76b8148e6457",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitlePlan.swift",
        "block": "source8",
        "sha256": "ab71ef7425c33dfbbe93e558b8797139260fa1aff449369724fcad45b9dce696",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleSchedule.swift",
        "block": "source9",
        "sha256": "dd2afbc48525765a33777c758cb10df4b1629dfc85fd11e69fbbd896f12b2f22",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
        "block": "source10",
        "sha256": "f39eadb0dddd92f330f20bdc55fdd9da0a7a5a1223225817edad5581fcc858f7",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleTrack.swift",
        "block": "source11",
        "sha256": "d0e635a1ec87e20d75cfdb59dd75fb4f9aec24f7c54a2f88f84dab154518b969",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/VTTParser.swift",
        "block": "source12",
        "sha256": "3354ef321604169f9b3f4c926565be5e7869d54712d287d70aa53b46b0f0425f",
        "read_only_dependency": true
      },
      {
        "path": "Tests/Architecture/199g/W-gdb-199g-in2tinct-33.py",
        "block": "fixtures1",
        "sha256": "ca73de002a7ea6df0372f590d1eead763fa38702b16e21455076dcf870d2dcae"
      },
      {
        "path": "Tests/Architecture/199g/W-gdb-199g-in2tinct-33.json",
        "block": "fixtures2",
        "sha256": "e3cdbeca7ee4205443198689d3ae55d882fc6d18c3693ddd46fd146eee6ab326"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "401e1ab91e1915c5cb832fc601b0de6f069a16a68444fc4b71cd6899262aa239",
    "last_5_lines": [
      "PASS valid batch",
      "FAIL inconsistent cue identity refused",
      "FAIL malformed reset preserves current cue",
      "FAIL refusal does not burn sequence",
      ""
    ]
  },
  "classification": "LIVE-CALLER BOUND: MetalPresenter.swift lines145/149 creates and consumes SubtitleCueConsumer. Entire subtitle source dependency set compiles. Malformed public ingress hardening, not a claim that current producer constructs mismatched cue identities."
}
```

```swift id=source1
[product source removed 2026-12-25: 86 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source3
[product source removed 2026-12-25: 87 lines of product code; BLOCK 2536(a)]
```

```swift id=source4
[product source removed 2026-12-25: 52 lines of product code; BLOCK 2536(a)]
```

```swift id=source5
[product source removed 2026-12-25: 87 lines of product code; BLOCK 2536(a)]
```

```swift id=source6
[product source removed 2026-12-25: 28 lines of product code; BLOCK 2536(a)]
```

```swift id=source7
[product source removed 2026-12-25: 78 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source9
[product source removed 2026-12-25: 44 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source11
[product source removed 2026-12-25: 52 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
[product source removed 2026-12-25: 29 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
{
  "source": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
  "markers": [],
  "wrapper": "",
  "support": "",
  "deps": [
    "Sources/GorAVSubtitles/ASSParser.swift",
    "Sources/GorAVSubtitles/SRTParser.swift",
    "Sources/GorAVSubtitles/SubtitleAutoLoad.swift",
    "Sources/GorAVSubtitles/SubtitleController.swift",
    "Sources/GorAVSubtitles/SubtitleCue.swift",
    "Sources/GorAVSubtitles/SubtitleCueOutput.swift",
    "Sources/GorAVSubtitles/SubtitlePlan.swift",
    "Sources/GorAVSubtitles/SubtitleSchedule.swift",
    "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
    "Sources/GorAVSubtitles/SubtitleTrack.swift",
    "Sources/GorAVSubtitles/VTTParser.swift"
  ],
  "test_source": "import Foundation\nvar failures=0\nfunc check(_ ok:Bool,_ label:String){ print((ok ? \"PASS \":\"FAIL \")+label); if !ok {failures+=1} }\nvar c=SubtitleCueConsumer(session:1)\nlet id=SubtitleController.CueIdentity(trackContentID:1,cueIndex:1)\nlet good=SubtitleCue(index:1,startSeconds:0,endSeconds:2,lines:[\"good\"])\ncheck(c.consume(SubtitleCueBatch(session:1,generation:0,sequence:1,reset:true,events:[.appeared(slot:.primary,identity:id,cue:good)])),\"valid batch\")\nlet bad=SubtitleCue(index:2,startSeconds:0,endSeconds:2,lines:[\"bad\"])\ncheck(!c.consume(SubtitleCueBatch(session:1,generation:0,sequence:2,reset:true,events:[.appeared(slot:.primary,identity:id,cue:bad)])),\"inconsistent cue identity refused\")\ncheck(c.primary?.cue == good,\"malformed reset preserves current cue\")\ncheck(c.consume(SubtitleCueBatch(session:1,generation:0,sequence:2,reset:false,events:[])),\"refusal does not burn sequence\")\nexit(failures==0 ? 0:1)\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=1
PASS valid batch
FAIL inconsistent cue identity refused
FAIL malformed reset preserves current cue
FAIL refusal does not burn sequence


```


Publication caveat: NONQUALIFIED. Own replay NOT_RUN; supplied starter is Linux source-only RED, not native/full caller execution. Read-only caller bindings independently checked at cf3: ShellFrameSource ledger/bridge; MetalPresenter cue consumer; FFmpegSoftwareDecoder demux policy/lease table. B32 reduced wrapper/provider double and B31/B34 declaration extraction only, no full module claim. B33-35 malformed ingress hardening, not observed runtime incidents. Single production path plus own test, no adoption or runtime closure.
