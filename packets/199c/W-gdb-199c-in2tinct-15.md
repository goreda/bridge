# W-gdb-199c-in2tinct-15 - Invalid crop config cannot clear a stable crop
state: OPEN / unclaimed
lab: in2tinct

## Product change
CropDetectionPump.poll must treat invalid BorderScanConfig as rejected input before changing hysteresis state or spending the poll clock. It must not reinterpret invalid config as a no-bars clear vote. Preserve valid no-bar clearing and rate limiting. Test-local DTO declarations below are exact read-only NormalizedRect/CropSuggestion source, not a detector mock.

## Grounded gap and boundary
U2 crop detection pipeline prerequisite. Source inspection at the exact pin below exposes the condition covered by the starter test. This is a prerequisite defect fix only. It does not implement normal U2 menus, native wiring, rendering or runtime parity.

Exactly one production source file may change. Own test paths below are allowed. All other inline source files are READ-ONLY compile inputs, not edit authority. Do not touch Package.swift, existing test consumers, U2 host writers, lane-b overlays, existing lab A leases, or root fixtures/kits cleanup sources. No product/delivery ref changes. Return patch, exact compiler version, test argv/output and a source-change summary for coordinator review.

## PATH-CONTRACT
Top-level fixtures belong at Tests/Fixtures and kits at archive/kits. This packet moves neither directory. Preserve nested test and kit-local fixtures. Tests use temporary data only. No root fixture path replacement is requested.

## Reviewed test argv
`python3 Tests/Architecture/199c/W-gdb-199c-in2tinct-15.py`

Set SWIFTC only if swiftc is not on PATH. Run from an exact-pin materialization with all inline source/test files at their declared paths. The test compiles the actual production source, not a Python model. A missing compiler is NOT_RUN (77), not PASS. The provided starter result is BASELINE_DEFECT_REPRODUCED, exit 1; acceptance requires exit0 after a meaningful production change. No Mac/native/UI/runtime result is claimed. For lab A, b603 is the supplied isolated S2 candidate base, not a claim that it is published on delivery.

```packet-json
{
  "packet_id": "W-gdb-199c-in2tinct-15",
  "lab": "in2tinct",
  "writer": "in2tinct",
  "code_owner": "Claiming lab owns only the one listed production source and its own test paths. Integrator owns shared wiring and composition.",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/TapCropDetector.swift",
      "excerpt_block": "source1"
    }
  ],
  "scope": "product",
  "classification": "U2/S2 prerequisite defect fix, not U2 parity",
  "interface": {
    "signatures": "CropDetectionPump.poll must treat invalid BorderScanConfig as rejected input before changing hysteresis state or spending the poll clock. It must not reinterpret invalid config as a no-bars clear vote. Preserve valid no-bar clearing and rate limiting. Test-local DTO declarations below are exact read-only NormalizedRect/CropSuggestion source, not a detector mock.",
    "types": "Preserve existing public API except the explicitly additive SRT limits API. Read-only dependencies are not leases.",
    "ownership_lifetime": "One production source per packet. Existing 198z source leases remain untouched. Coordinator resolves claims and expiry.",
    "caller": "U2 crop detection pipeline prerequisite",
    "callee": "Sources/GorAVPlaybackCore/TapCropDetector.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199c/W-gdb-199c-in2tinct-15.py",
    "expected": "After production fix: compile_exit=0, semantic_exit=0, all checks PASS. Extend these tests with the stated edge cases. Starter is deliberately RED and is not product acceptance.",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2"
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199c-in2tinct-15",
    "paths": [
      "Sources/GorAVPlaybackCore/TapCropDetector.swift",
      "Tests/Architecture/199c/W-gdb-199c-in2tinct-15.py",
      "Tests/Architecture/199c/W-gdb-199c-in2tinct-15.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199c/W-gdb-199c-in2tinct-15.py",
    "system": "Linux Swift 6.0.3",
    "clean_checkout": false,
    "kind": "semantic-red-starter",
    "expected_exit": 1,
    "exit_code": 1,
    "ran_at": "2026-11-18T00:13:47.863994+00:00",
    "expected_log_contains": "compile_exit=0",
    "log_block": "actual_run_log",
    "log_sha256": "69c8387f9753700f4c3ebde9c462e61b5ac8276145be72d1209f958dfd5460b1",
    "last_5_lines": [
      "FAIL invalid config preserves crop",
      "FAIL valid full frame clears",
      "semantic failures=3",
      "",
      ""
    ],
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/TapCropDetector.swift",
        "block": "source1",
        "sha256": "648d03d4fd0cdfff34cabd7f52e97e6c8282963b8ba2e6cab018ab6892423f53",
        "read_only_dependency": false
      },
      {
        "path": "Tests/Architecture/199c/W-gdb-199c-in2tinct-15.py",
        "block": "fixtures1",
        "sha256": "e03d358b27bdbfa400e7bd95e500b213ee6b06958a804bc46767d841bd95d8b0"
      },
      {
        "path": "Tests/Architecture/199c/W-gdb-199c-in2tinct-15.json",
        "block": "fixtures2",
        "sha256": "d17450524d3d09c5eff9cffc838ae32c1e053e88bf4a54d8241db7117c30bb8f"
      }
    ],
    "receipt_sha256": "ddeaab40cff8c95cd96bae50a755af953a930f55f7a794f14ab4790b8984d797"
  },
  "starter_status": "BASELINE_DEFECT_REPRODUCED"
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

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
    "Sources/GorAVPlaybackCore/TapCropDetector.swift"
  ],
  "test_source": "import Foundation\npublic struct NormalizedRect: Equatable, Sendable {\n    public let x: Double, y: Double, w: Double, h: Double\n    public init?(x: Double, y: Double, w: Double, h: Double) {\n        guard x.isFinite, y.isFinite, w.isFinite, h.isFinite, w > 0, h > 0,\n              x >= 0, y >= 0, x + w <= 1.0 + 1e-9, y + h <= 1.0 + 1e-9 else { return nil }\n        self.x = x; self.y = y; self.w = w; self.h = h\n    }\n    public static let full = NormalizedRect(x: 0, y: 0, w: 1, h: 1)!\n}\npublic struct CropSuggestion: Equatable, Sendable {\n    public let rect: NormalizedRect\n    public let confidence: Double\n    public init?(rect: NormalizedRect, confidence: Double) {\n        guard confidence.isFinite, confidence > 0, confidence <= 1 else { return nil }\n        self.rect = rect; self.confidence = confidence\n    }\n}\nvar failures=0\nfunc check(_ ok: Bool,_ name: String) { print((ok ? \"PASS \" : \"FAIL \")+name); if !ok { failures += 1 } }\nlet bytes = (0..<12).flatMap { y in (0..<12).map { _ in UInt8(y < 2 || y >= 10 ? 0 : 200) } }\nlet bars=LumaPlane(bytes: bytes,width: 12,height: 12,strideBytes: 12)!\nlet full=LumaPlane(bytes: Array(repeating: 200,count: 144),width: 12,height: 12,strideBytes: 12)!\nvar p=CropDetectionPump(minInterval: 0,requiredAgreement: 1)!\ncheck(p.poll(clock: 0,plane: bars,config: BorderScanConfig(sampleStride: 1)) != nil,\"stable crop established\")\nlet before=p.lastEmitted\ncheck(p.poll(clock: 1,plane: bars,config: BorderScanConfig(sampleStride: 0)) == nil,\"invalid config emits nothing\")\ncheck(p.lastEmitted == before,\"invalid config preserves crop\")\ncheck(p.poll(clock: 2,plane: full,config: BorderScanConfig(sampleStride: 1))?.rect == .full,\"valid full frame clears\")\nprint(\"semantic failures=\\(failures)\")\nexit(failures == 0 ? 0 : 1)\n"
}

```

```text id=actual_run_log
compile_exit=0


semantic_exit=1
PASS stable crop established
FAIL invalid config emits nothing
FAIL invalid config preserves crop
FAIL valid full frame clears
semantic failures=3



```

Claim lease:2h under the existing earliest-claim workflow, refreshed by verified writer progress. This packet is OPEN/unclaimed; no write authority outside its listed source/test paths.
