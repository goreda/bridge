# W-gdb-199c-in2tinct-18 - Nontrapping subtitle content identity
state: OPEN / unclaimed
lab: in2tinct

## Product change
SubtitlePlanContentID.compute must not trap converting arbitrary public cue times to Int64 milliseconds. Preserve every currently representable finite millisecond hash exactly. For nonfinite or out-of-range values use explicit tagged deterministic bit-pattern encoding, distinguish positive/negative infinity and distinct finite out-of-range inputs, document it, and add golden tests for unchanged valid identities. No rasterizer or host change.

## Grounded gap and boundary
U2 subtitle import/style identity prerequisite. Source inspection at the exact pin below exposes the condition covered by the starter test. This is a prerequisite defect fix only. It does not implement normal U2 menus, native wiring, rendering or runtime parity.

Exactly one production source file may change. Own test paths below are allowed. All other inline source files are READ-ONLY compile inputs, not edit authority. Do not touch Package.swift, existing test consumers, U2 host writers, lane-b overlays, existing lab A leases, or root fixtures/kits cleanup sources. No product/delivery ref changes. Return patch, exact compiler version, test argv/output and a source-change summary for coordinator review.

## PATH-CONTRACT
Top-level fixtures belong at Tests/Fixtures and kits at archive/kits. This packet moves neither directory. Preserve nested test and kit-local fixtures. Tests use temporary data only. No root fixture path replacement is requested.

## Reviewed test argv
`python3 Tests/Architecture/199c/W-gdb-199c-in2tinct-18.py`

Set SWIFTC only if swiftc is not on PATH. Run from an exact-pin materialization with all inline source/test files at their declared paths. The test compiles the actual production source, not a Python model. A missing compiler is NOT_RUN (77), not PASS. The provided starter result is BASELINE_DEFECT_REPRODUCED, exit 1; acceptance requires exit0 after a meaningful production change. No Mac/native/UI/runtime result is claimed. For lab A, b603 is the supplied isolated S2 candidate base, not a claim that it is published on delivery.

```packet-json
{
  "packet_id": "W-gdb-199c-in2tinct-18",
  "lab": "in2tinct",
  "writer": "in2tinct",
  "code_owner": "Claiming lab owns only the one listed production source and its own test paths. Integrator owns shared wiring and composition.",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVSubtitles/SubtitlePlan.swift",
      "excerpt_block": "source1"
    }
  ],
  "scope": "product",
  "classification": "U2/S2 prerequisite defect fix, not U2 parity",
  "interface": {
    "signatures": "SubtitlePlanContentID.compute must not trap converting arbitrary public cue times to Int64 milliseconds. Preserve every currently representable finite millisecond hash exactly. For nonfinite or out-of-range values use explicit tagged deterministic bit-pattern encoding, distinguish positive/negative infinity and distinct finite out-of-range inputs, document it, and add golden tests for unchanged valid identities. No rasterizer or host change.",
    "types": "Preserve existing public API except the explicitly additive SRT limits API. Read-only dependencies are not leases.",
    "ownership_lifetime": "One production source per packet. Existing 198z source leases remain untouched. Coordinator resolves claims and expiry.",
    "caller": "U2 subtitle import/style identity prerequisite",
    "callee": "Sources/GorAVSubtitles/SubtitlePlan.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199c/W-gdb-199c-in2tinct-18.py",
    "expected": "After production fix: compile_exit=0, semantic_exit=0, all checks PASS. Extend these tests with the stated edge cases. Starter is deliberately RED and is not product acceptance.",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2"
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199c-in2tinct-18",
    "paths": [
      "Sources/GorAVSubtitles/SubtitlePlan.swift",
      "Tests/Architecture/199c/W-gdb-199c-in2tinct-18.py",
      "Tests/Architecture/199c/W-gdb-199c-in2tinct-18.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199c/W-gdb-199c-in2tinct-18.py",
    "system": "Linux Swift 6.0.3",
    "clean_checkout": false,
    "kind": "semantic-red-starter",
    "expected_exit": 1,
    "exit_code": 1,
    "ran_at": "2026-11-18T00:13:51.215024+00:00",
    "expected_log_contains": "compile_exit=0",
    "log_block": "actual_run_log",
    "log_sha256": "78241898d80b0a0245e174b9b4b7cb208793cb5dc365fb7ef15706a23c943ba8",
    "last_5_lines": [
      "0x00007f9ad6000000\u20130x00007f9ad6595930 b9f29f81b467904a40bdaaa0b0f84468865569b7 libswiftCore.so /tmp/swift-6.0.3-RELEASE-ubuntu22.04/usr/lib/swift/linux/libswiftCore.so",
      "",
      "Backtrace took 0.01s",
      "",
      ""
    ],
    "inline_files": [
      {
        "path": "Sources/GorAVSubtitles/SubtitlePlan.swift",
        "block": "source1",
        "sha256": "ab71ef7425c33dfbbe93e558b8797139260fa1aff449369724fcad45b9dce696",
        "read_only_dependency": false
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleTrack.swift",
        "block": "source2",
        "sha256": "d0e635a1ec87e20d75cfdb59dd75fb4f9aec24f7c54a2f88f84dab154518b969",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCue.swift",
        "block": "source3",
        "sha256": "2311ed3052c4a66f2d7942d23624b693faa52dc509354e22fbff148aa3abaa40",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCueOutput.swift",
        "block": "source4",
        "sha256": "c25b9d57173dcd41582d116ef3c480917444fa53bdd2dc80132e76b8148e6457",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/ASSParser.swift",
        "block": "source5",
        "sha256": "4c16b99f1e1e78c7bd84346b35b0be6d670dff2df193bc9f69ac2a0ddc7d18f6",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/VTTParser.swift",
        "block": "source6",
        "sha256": "3354ef321604169f9b3f4c926565be5e7869d54712d287d70aa53b46b0f0425f",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
        "block": "source7",
        "sha256": "c0def67c2c6320c899be4b612cb30e4ba4f23a327e6c05d9608e3a048cf7a6e4",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
        "block": "source8",
        "sha256": "f39eadb0dddd92f330f20bdc55fdd9da0a7a5a1223225817edad5581fcc858f7",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SRTParser.swift",
        "block": "source9",
        "sha256": "49ab4d1258dc63529700a6e560ff1cefb6e287f65e267fc3f9befcafb0f5a653",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleSchedule.swift",
        "block": "source10",
        "sha256": "dd2afbc48525765a33777c758cb10df4b1629dfc85fd11e69fbbd896f12b2f22",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleAutoLoad.swift",
        "block": "source11",
        "sha256": "bdf2a96b5fd4b1a09f7a7cd269304d8dcff479215cd7e75d360f1e8e8d4f36e0",
        "read_only_dependency": true
      },
      {
        "path": "Sources/GorAVSubtitles/SubtitleController.swift",
        "block": "source12",
        "sha256": "7695cee46f59b071b8f315019ad42f15dec6ceab6975a0ddc3bd1e81f2db1897",
        "read_only_dependency": true
      },
      {
        "path": "Tests/Architecture/199c/W-gdb-199c-in2tinct-18.py",
        "block": "fixtures1",
        "sha256": "e03d358b27bdbfa400e7bd95e500b213ee6b06958a804bc46767d841bd95d8b0"
      },
      {
        "path": "Tests/Architecture/199c/W-gdb-199c-in2tinct-18.json",
        "block": "fixtures2",
        "sha256": "4784bd4e1a64a9baf200c28f931a7d9d8a92782def2ffc9d2d5525ed01b36621"
      }
    ],
    "receipt_sha256": "61a82f823fc42466c7bf712768376b2582c2ef477a4c6669496188d9947ab21e"
  },
  "starter_status": "BASELINE_DEFECT_REPRODUCED"
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source2
[product source removed 2026-12-25: 52 lines of product code; BLOCK 2536(a)]
```

```swift id=source3
[product source removed 2026-12-25: 28 lines of product code; BLOCK 2536(a)]
```

```swift id=source4
[product source removed 2026-12-25: 78 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source7
[product source removed 2026-12-25: 86 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source9
[product source removed 2026-12-25: 87 lines of product code; BLOCK 2536(a)]
```

```swift id=source10
[product source removed 2026-12-25: 44 lines of product code; BLOCK 2536(a)]
```

```swift id=source11
[product source removed 2026-12-25: 52 lines of product code; BLOCK 2536(a)]
```

```swift id=source12
[product source removed 2026-12-25: 87 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
from pathlib import Path
import os,subprocess,tempfile,sys,json,resource,shutil
resource.setrlimit(resource.RLIMIT_CORE,(0,0))
ROOT=Path(__file__).resolve().parents[3]
CFG=json.loads(Path(__file__).with_suffix('.json').read_text())
swift=os.environ.get('SWIFTC') or shutil.which('swiftc')
if not swift:
 print('NOT_RUN: Swift compiler unavailable'); sys.exit(77)
with tempfile.TemporaryDirectory() as d:
 d=Path(d); main=d/'main.swift'; main.write_text(CFG['test_source']); exe=d/'test'
 args=[swift]+[str(ROOT/p) for p in CFG['sources']]+[str(main),'-o',str(exe)]
 c=subprocess.run(args,capture_output=True,text=True,timeout=90)
 print('compile_exit='+str(c.returncode)); print(c.stdout); print(c.stderr)
 if c.returncode: sys.exit(2)
 c=subprocess.run([str(exe)],capture_output=True,text=True,timeout=15)
 print('semantic_exit='+str(c.returncode)); print(c.stdout); print(c.stderr)
 sys.exit(0 if c.returncode==0 else 1)

```

```json id=fixtures2
{
  "sources": [
    "Sources/GorAVSubtitles/SubtitlePlan.swift",
    "Sources/GorAVSubtitles/SubtitleTrack.swift",
    "Sources/GorAVSubtitles/SubtitleCue.swift",
    "Sources/GorAVSubtitles/SubtitleCueOutput.swift",
    "Sources/GorAVSubtitles/ASSParser.swift",
    "Sources/GorAVSubtitles/VTTParser.swift",
    "Sources/GorAVSubtitles/SubtitleCueDelivery.swift",
    "Sources/GorAVSubtitles/SubtitleSidecarSession.swift",
    "Sources/GorAVSubtitles/SRTParser.swift",
    "Sources/GorAVSubtitles/SubtitleSchedule.swift",
    "Sources/GorAVSubtitles/SubtitleAutoLoad.swift",
    "Sources/GorAVSubtitles/SubtitleController.swift"
  ],
  "test_source": "import Foundation\n\nvar failures=0\nfunc check(_ ok: Bool,_ name: String) { print((ok ? \"PASS \" : \"FAIL \")+name); if !ok { failures += 1 } }\nfunc id(_ t: Double)->UInt64 { SubtitlePlanContentID.compute(cues: [SubtitleCue(index: 1,startSeconds: t,endSeconds: 2,lines: [\"x\"])],styles: [],playResX: nil,playResY: nil,unsupportedOverrides: [],skippedStyles: []) }\nlet normal=id(1)\ncheck(normal == 1807606080477934772 && normal == id(1),\"normal golden identity unchanged\")\ncheck(id(.infinity) != id(-.infinity),\"infinity signs distinct\")\ncheck(id(Double.greatestFiniteMagnitude) != id(-Double.greatestFiniteMagnitude),\"out-of-range signs distinct\")\ncheck(id(.nan) == id(.nan),\"same NaN bits deterministic\")\nprint(\"semantic failures=\\(failures)\")\nexit(failures == 0 ? 0 : 1)\n"
}

```

```text id=actual_run_log
compile_exit=0


semantic_exit=-4

Swift/IntegerTypes.swift:10995: Fatal error: Double value cannot be converted to Int64 because it is either infinite or NaN

*** Signal 4: Backtracing from 0x7f9ad615fd14... done ***

*** Program crashed: Illegal instruction at 0x00007f9ad615fd14 ***

Thread 0 "test" crashed:

0      0x00007f9ad615fd14 closure #1 in closure #1 in closure #1 in _assertionFailure(_:_:file:line:flags:) + 308 in libswiftCore.so
1 [ra] 0x00007f9ad615fac2 closure #1 in closure #1 in _assertionFailure(_:_:file:line:flags:) + 257 in libswiftCore.so
2 [ra] 0x00007f9ad615f97d closure #1 in _assertionFailure(_:_:file:line:flags:) + 380 in libswiftCore.so
3 [ra] 0x00007f9ad62e2e76 _assertionFailure(_:_:file:line:flags:) + 229 in libswiftCore.so
4 [ra] 0x000055abc1f5c93c static SubtitlePlanContentID.compute(cues:styles:playResX:playResY:unsupportedOverrides:skippedStyles:) + 1931 in test
5 [ra] 0x000055abc1f9bf37 id(_:) + 374 in test
6 [ra] 0x000055abc1f9c2ad main + 188 in test


Registers:

rax 0x0000000000000000  0
rdx 0x0000000000000001  1
rcx 0x0000000000000005  5
rbx 0x000000055abdaa42  22997215810
rsi 0x0000000000000007  7
rdi 0x000055abdaa30010  04 00 04 00 02 00 02 00 02 00 01 00 00 00 01 00  ················
rbp 0x00007ffef9ed6610  50 66 ed f9 fe 7f 00 00 c2 fa 15 d6 9a 7f 00 00  Pfíùþ···Âú·Ö····
rsp 0x00007ffef9ed6600  4e 00 00 00 00 00 00 00 f3 2a 00 00 00 00 00 00  N·······ó*······
 r8 0x000055abdaa42c30  42 aa bd 5a 05 00 00 00 77 93 c1 c2 90 24 b6 df  Bª½Z····w·ÁÂ·$¶ß
 r9 0x00007ffef9ed63f0  46 61 74 61 6c 20 65 72 72 6f 72 3a 20 44 6f 75  Fatal error: Dou
r10 0x0000000000000000  0
r11 0xdfb62490c2c19377  16120112120380625783
r12 0x00007ffef9ed7188  3f 7c ed f9 fe 7f 00 00 00 00 00 00 00 00 00 00  ?|íùþ···········
r13 0x00007f9ad659cfd0  00 02 00 00 00 00 00 00 84 26 5e d6 9a 7f 00 00  ·········&^Ö····
r14 0x0000000000000001  1
r15 0x0000000000000001  1
rip 0x00007f9ad615fd14  0f 0b 48 83 ec 08 48 8d 05 3f e0 46 00 48 8d 3d  ··H·ì·H··?àF·H·=

rflags 0x0000000000010206  PF

cs 0x0033  fs 0x0000  gs 0x0000


Images (18 omitted):

0x000055abc1f4e000–0x000055abc1fa4e90 <no build ID>                            test            /tmp/tmpopcdll7v/test
0x00007f9ad6000000–0x00007f9ad6595930 b9f29f81b467904a40bdaaa0b0f84468865569b7 libswiftCore.so /tmp/swift-6.0.3-RELEASE-ubuntu22.04/usr/lib/swift/linux/libswiftCore.so

Backtrace took 0.01s



```

Claim lease:2h under the existing earliest-claim workflow, refreshed by verified writer progress. This packet is OPEN/unclaimed; no write authority outside its listed source/test paths.
