# W-gdb-199c-1nstinct-02-session-fix - Preserve original subtitle selection context
state: OPEN / requires session-API lease coordination
lab: 1nstinct

Make selection receipts originate from the original selection operation/context, never by accepting an arbitrary old selection and stamping live sourcePath/generation. Add a context-bound result/receipt API that captures original source revision, request ticket and slot before any await and returns the receipt atomically with the selection result. Refuse stale receipts after source replacement, seek/reset, close and superseding same-slot selection. Preserve normal source selection, real SRT parsing and primary/secondary isolation. Do not assert caller discipline as API enforcement. If retaining selectionReceipt(for:) for compatibility, document it as unsafe legacy conversion and ensure consumers cannot mistake its output for a proven current selection receipt; explain migration explicitly.

Session-API scope: this defect is in SubtitleSidecarSession.swift, not the open02 SubtitleTrack serialization fix or03 SubtitleController generation fix. This packet requests a separate coordinator-approved session-file lease. Do not concurrently edit that file under old A02. SubtitleTrack, SubtitleController, host call sites and receipt-schema consumers are read-only dependencies, not edit leases. If actual enforcement needs a caller or another file, return the exact proposed interface/path and stop that extension for coordination. A model-only session patch cannot claim end-to-end producer adoption.

The starter deliberately reproduces the old unsafe conversion using real pinned discovery, SRT parser and cue producer, not lab fixtures. It creates A media plus A.srt, obtains actual A selection, replaces with B, and demonstrates that restamping old outcome returns a receipt that claims current B. The fix writer must bind this scenario to the new context-preserving API, plus async replacement, seek/reset/close and slot-isolation tests. Do not merely change the reproducer or compare file paths in place of preserving origin.

PATH-CONTRACT: fixtures -> Tests/Fixtures, kits -> archive/kits. No directory moves; no host, native, serialization or controller edits. Test-only returns count0. No production/delivery ref changes. English only. G0901 was an untrusted lab lead, independently reproduced here against the exact imported02 source pin. Full-provider package/native/UI/runtime NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199c-1nstinct-02-session-fix",
  "lab": "1nstinct",
  "product_repo": "goreda/gorav",
  "product_sha": "4c70ecfc3b03de936723a6cc65700458136690e0",
  "scope": "product-fix",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
      "excerpt_block": "source10"
    }
  ],
  "test": {
    "command": "python3 Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1; writer must replace free restamping with context-bound receipt API and adapt test to preserved original context. Full source module build and producer integration still required."
  },
  "target": {
    "branch": "lane/lab-a-W-gdb-199c-1nstinct-02-session-fix",
    "paths": [
      "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
      "Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.py",
      "Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "4c70ecfc3b03de936723a6cc65700458136690e0",
    "command": "python3 Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "whole-subtitle-source-set semantic-red-starter",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "FAIL old A selection restamped as current B",
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/ASSParser.swift",
        "block": "source1",
        "sha256": "4c16b99f1e1e78c7bd84346b35b0be6d670dff2df193bc9f69ac2a0ddc7d18f6",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SRTParser.swift",
        "block": "source2",
        "sha256": "49ab4d1258dc63529700a6e560ff1cefb6e287f65e267fc3f9befcafb0f5a653",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleAutoLoad.swift",
        "block": "source3",
        "sha256": "bdf2a96b5fd4b1a09f7a7cd269304d8dcff479215cd7e75d360f1e8e8d4f36e0",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleController.swift",
        "block": "source4",
        "sha256": "7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCue.swift",
        "block": "source5",
        "sha256": "2311ed3052c4a66f2d7942d23624b693faa52dc509354e22fbff148aa3abaa40",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
        "block": "source6",
        "sha256": "c0def67c2c6320c899be4b612cb30e4ba4f23a327e6c05d9608e3a048cf7a6e4",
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
        "sha256": "8a3c2d081d4ef43600986a3fbf4f8023390f2f0788fa2839c5fed9f642f0d719",
        "read_only_dependency": false
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleTrack.swift",
        "block": "source11",
        "sha256": "ce40f8a2a0276b340224dd5bebacd286b72778795d7aed2ef8c4fe27a0cba554",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/VTTParser.swift",
        "block": "source12",
        "sha256": "3354ef321604169f9b3f4c926565be5e7869d54712d287d70aa53b46b0f0425f",
        "read_only_dependency": true
      },
      {
        "path": "Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.py",
        "block": "fixtures1",
        "sha256": "c22d91cea929a580a5bd4370d811635f62769534914b678a0f3b4b380f717b9e"
      },
      {
        "path": "Tests/Architecture/199c/W-gdb-199c-1nstinct-02-session-fix.json",
        "block": "fixtures2",
        "sha256": "d298ae4dfc0fef40ac551548f1d617d04d37cb1d2cee5ad4e040ca345a1764bb"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "2c14d1e77a6958bfe1fdfe174ebcd29159a2b41fdf11988ba50500aa5cc2d305",
    "last_5_lines": [
      "compile_exit=0",
      "",
      "semantic_exit=1",
      "FAIL old A selection restamped as current B",
      ""
    ],
    "receipt_sha256": "2024380fc5c3f6c5aba9da67432b323ae850ca8d5a871278efa2221fbf3ebf9d"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source2
[product source removed 2026-12-25: 87 lines of product code; BLOCK 2536(a)]
```

```swift id=source3
[product source removed 2026-12-25: 52 lines of product code; BLOCK 2536(a)]
```

```swift id=source4
[product source removed 2026-12-25: 87 lines of product code; BLOCK 2536(a)]
```

```swift id=source5
[product source removed 2026-12-25: 28 lines of product code; BLOCK 2536(a)]
```

```swift id=source6
[product source removed 2026-12-25: 86 lines of product code; BLOCK 2536(a)]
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
[product source removed 2026-12-25: 88 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import os,subprocess,tempfile,sys,json,shutil,resource
resource.setrlimit(resource.RLIMIT_CORE,(0,0))
HERE=Path(__file__).resolve().parent
cfg=json.loads(Path(__file__).with_suffix('.json').read_text())
swift=os.environ.get('SWIFTC') or shutil.which('swiftc')
if not swift: print('NOT_RUN: Swift compiler unavailable'); sys.exit(77)
root=Path(os.environ.get('PRODUCT_ROOT',str(Path(__file__).resolve().parents[3])))
with tempfile.TemporaryDirectory() as td:
 td=Path(td);main=td/'main.swift';main.write_text(cfg['test_source']);exe=td/'test'
 c=subprocess.run([swift]+[str(root/p) for p in cfg['compile_inputs']]+[str(main),'-o',str(exe)],capture_output=True,text=True,timeout=90)
 print('compile_exit='+str(c.returncode));print(c.stdout+c.stderr)
 if c.returncode:sys.exit(2)
 c=subprocess.run([str(exe)],capture_output=True,text=True,timeout=15);print('semantic_exit='+str(c.returncode));print(c.stdout+c.stderr);sys.exit(c.returncode)

```

```json id=fixtures2
{
  "compile_inputs": [
    "Sources/GorAVSubtitles/ASSParser.swift",
    "Sources/GorAVSubtitles/SRTParser.swift",
    "Sources/GorAVSubtitles/SubtitleAutoLoad.swift",
    "Sources/GorAVSubtitles/SubtitleController.swift",
    "Sources/GorAVSubtitles/SubtitleCue.swift",
    "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
    "Sources/GorAVSubtitles/SubtitleCueOutput.swift",
    "Sources/GorAVSubtitles/SubtitlePlan.swift",
    "Sources/GorAVSubtitles/SubtitleSchedule.swift",
    "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
    "Sources/GorAVSubtitles/SubtitleTrack.swift",
    "Sources/GorAVSubtitles/VTTParser.swift"
  ],
  "test_source": "import Foundation\nTask { @MainActor in\n let root=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)\n try FileManager.default.createDirectory(at:root,withIntermediateDirectories:true)\n defer {try? FileManager.default.removeItem(at:root)}\n let a=root.appendingPathComponent(\"A.mp4\"),b=root.appendingPathComponent(\"B.mp4\"),sub=root.appendingPathComponent(\"A.srt\")\n try Data().write(to:a);try Data().write(to:b)\n try Data(\"1\\n00:00:00,000 --> 00:00:10,000\\ntext\\n\".utf8).write(to:sub)\n let session=SubtitleSidecarSession(session:1,emit:{_ in})\n guard session.replaceSource(path:a.path) == nil else {print(\"SETUP_FAIL A\");exit(2)}\n let oldOutcome=await session.loadExactPrimary()\n guard case .selected = oldOutcome else {print(\"SETUP_FAIL actual SRT selection\");exit(2)}\n let original=session.selectionReceipt(for:oldOutcome)\n guard original.isCurrent(sourcePath:session.sourcePath,generation:session.generation) else {print(\"SETUP_FAIL initial receipt\");exit(2)}\n guard session.replaceSource(path:b.path) == nil else {print(\"SETUP_FAIL B\");exit(2)}\n let reissued=session.selectionReceipt(for:oldOutcome)\n let staleAccepted=reissued.isCurrent(sourcePath:session.sourcePath,generation:session.generation)\n print(staleAccepted ? \"FAIL old A selection restamped as current B\" : \"PASS old A selection remains stale\")\n session.close()\n exit(staleAccepted ? 1:0)\n}\ndispatchMain()\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=1
FAIL old A selection restamped as current B


```

Session API lease activated 2026-11-18 03:47 Europe/Istanbul through main scope decision; expires after2h without verified progress. Single production file only. Return origin-bound receipt atomically with selection. Preserve legacy API. Sequence integration after the A02serializationfix and A03controllerfix rebase, dependencies read-only. Full producer/host migration not in scope; NONQUALIFIED until measured gates.
