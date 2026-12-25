# W-gdb-199f-in2tinct-24 - Reject nonrepresentable look upload values
state: OPEN / unclaimed

CLASSIFICATION: SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed. Support.swift contains only exact RenderGraphStage and ParameterBlockRevision declarations copied from RenderGraph.swift and ControlBus.swift at the same engine pin. These are frozen DTO inputs, not behavior stubs; no edit lease on either dependency.
lab: in2tinct

LookParameterBlock.set must refuse float-uniform values not representable as finite Float32 and int-uniform values outside Int32 before changing state/revision. Add a typed unrepresentable error if needed. Preserve compile-time refusal and ordinary values. Typed/source-only parameter model at this pin, no Metal upload or live control wiring claimed.

All listed production files compile in full; dependencies are read-only, not edit leases.

PATH-CONTRACT: top-level fixtures -> Tests/Fixtures; kits -> archive/kits. No directory moves, root-path cleanup, old packet source overlap or product/delivery-ref changes. One production source plus own tests. Test-only changes count0. English only. Missing compiler is77 NOT_RUN. Base for A is isolated S2 b603, not delivery; preserve later BuildID/launch-identity rebase changes. Native/UI/runtime and full provider build NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199f-in2tinct-24",
  "lab": "in2tinct",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "scope": "product",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/LookParameters.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "LookParameterBlock.set must refuse float-uniform values not representable as finite Float32 and int-uniform values outside Int32 before changing state/revision. Add a typed unrepresentable error if needed. Preserve compile-time refusal and ordinary values. Typed/source-only parameter model at this pin, no Metal upload or live control wiring claimed.",
    "ownership_lifetime": "Only listed production source and own tests. Coordinator resolves lease claim; no host/shared/ref expansion.",
    "caller": "SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed. Support.swift contains only exact RenderGraphStage and ParameterBlockRevision declarations copied from RenderGraph.swift and ControlBus.swift at the same engine pin. These are frozen DTO inputs, not behavior stubs; no edit lease on either dependency.",
    "callee": "Sources/GorAVPlaybackCore/LookParameters.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199f/W-gdb-199f-in2tinct-24.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1 after successful actual Swift compilation. Acceptance requires production fix and green semantic regression, plus writer edge cases and native module validation."
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199f-in2tinct-24",
    "paths": [
      "Sources/GorAVPlaybackCore/LookParameters.swift",
      "Tests/Architecture/199f/W-gdb-199f-in2tinct-24.py",
      "Tests/Architecture/199f/W-gdb-199f-in2tinct-24.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199f/W-gdb-199f-in2tinct-24.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "full-source-inputs",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "compile_exit=0",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/LookParameters.swift",
        "block": "source1",
        "sha256": "466f5f0fd05691b8d3ad91f1ec459b798e73ce43088052d8705e438e0ed9ef70",
        "read_only_dependency": false
      },
      {
        "path": "Tests/Architecture/199f/W-gdb-199f-in2tinct-24.py",
        "block": "fixtures1",
        "sha256": "5974f0700f84501377eb62edde0514e10464fb91aa959205f0ddc5ab17d6a3f9"
      },
      {
        "path": "Tests/Architecture/199f/W-gdb-199f-in2tinct-24.json",
        "block": "fixtures2",
        "sha256": "3afcc1a64c525d6b6fd7e2dd1366dd2f2a333ce373687cc8fd66e5590600442a"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "c4f57b59489f02b46b85c9a30d4cca557e722c410be81d6b958a0df869bff1ac",
    "last_5_lines": [
      "",
      "semantic_exit=1",
      "FAIL unrepresentable Float32 refused",
      "FAIL rejection does not mutate value",
      ""
    ]
  },
  "classification": "SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed. Support.swift contains only exact RenderGraphStage and ParameterBlockRevision declarations copied from RenderGraph.swift and ControlBus.swift at the same engine pin. These are frozen DTO inputs, not behavior stubs; no edit lease on either dependency."
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```python id=fixtures1
from pathlib import Path
import sys,json,subprocess,tempfile,os,shutil,resource
resource.setrlimit(resource.RLIMIT_CORE,(0,0))
ROOT=Path(__file__).resolve().parents[5 if 'archive/gor/Tests' in str(Path(__file__)) else 3]
cfg=json.loads(Path(__file__).with_suffix('.json').read_text())
swift=os.environ.get('SWIFTC') or shutil.which('swiftc')
if not swift:print('NOT_RUN compiler absent');sys.exit(77)
def declaration(s,marker):
 start=s.index(marker);i=s.index('{',start)+1;depth=1
 while depth:
  if s[i]=='{':depth+=1
  elif s[i]=='}':depth-=1
  i+=1
 return s[start:i]
with tempfile.TemporaryDirectory() as td:
 td=Path(td);inputs=[]
 if cfg['markers']:
  s=(ROOT/cfg['source']).read_text();selected='\n'.join(declaration(s,m) for m in cfg['markers'])
  if cfg['wrapper']:selected=cfg['wrapper']+' {\n'+selected+'\n}'
  source=td/'Production.swift';source.write_text('import Foundation\n'+cfg['support']+'\n'+selected+'\n');inputs=[str(source)]
 else:
  inputs=[str(ROOT/cfg['source'])]+[str(ROOT/p) for p in cfg['deps']]
  if cfg['support']:
   source=td/'Support.swift';source.write_text('import Foundation\n'+cfg['support']+'\n');inputs.append(str(source))
 main=td/'main.swift';main.write_text((source.read_text()+'\n' if cfg['source'].endswith(('ArchiveLibrary.swift','TorrentManager.swift')) else '')+cfg['test_source']);exe=td/'test'
 if cfg['source'].endswith(('ArchiveLibrary.swift','TorrentManager.swift')):inputs=[]
 c=subprocess.run([swift]+inputs+[str(main),'-o',str(exe)],capture_output=True,text=True,timeout=90);print('compile_exit='+str(c.returncode));print(c.stdout+c.stderr)
 if c.returncode:sys.exit(2)
 c=subprocess.run([str(exe)],capture_output=True,text=True,timeout=30);print('semantic_exit='+str(c.returncode));print(c.stdout+c.stderr);sys.exit(0 if c.returncode==0 else 1)

```

```json id=fixtures2
{
  "source": "Sources/GorAVPlaybackCore/LookParameters.swift",
  "markers": [],
  "wrapper": "",
  "support": "public enum RenderGraphStage: String, CaseIterable, Sendable {\n    case decode, sourceMeasurement, colorToneMap, crop, stereoProjection, photon, surround, output, bitmapSubtitles, present\n    /// Encoders exist for these stages today; the rest are scaffolding.\n    /// sourceMeasurement (DR-0017): additive GPU pass, dispatched in the\n    /// presenter after the decoded source luma is shader-readable and BEFORE\n    /// colorToneMap and the photon sharp/grain passes. It writes no\n    /// FrameUniforms lanes - its output is the 64-byte measurement ticket\n    /// consumed by the same-command-buffer P22 update, so hasEncoder stays\n    /// false on the CPU uniform path by design.\n    public var hasEncoder: Bool {\n        switch self {\n        case .colorToneMap, .crop, .output: return true\n        case .decode, .sourceMeasurement, .stereoProjection, .photon, .surround, .bitmapSubtitles, .present: return false\n        }\n    }\n}\npublic struct ParameterBlockRevision: Equatable, Comparable, Hashable, Sendable {\n    public let value: UInt64\n    public init(_ v: UInt64) { value = v }\n    public static func < (a: Self, b: Self) -> Bool { a.value < b.value }\n}",
  "deps": [],
  "test_source": "import Foundation\nvar failures=0\nfunc check(_ ok:Bool,_ label:String){ print((ok ? \"PASS \":\"FAIL \")+label); if !ok {failures+=1} }\nvar b=LookParameterBlock()\nlet old=b.value(\"vr_head_roll\")\nif case .failure = b.set(\"vr_head_roll\",Double.greatestFiniteMagnitude) {check(true,\"unrepresentable Float32 refused\")} else {check(false,\"unrepresentable Float32 refused\")}\ncheck(b.value(\"vr_head_roll\") == old,\"rejection does not mutate value\")\nexit(failures==0 ? 0:1)\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=1
FAIL unrepresentable Float32 refused
FAIL rejection does not mutate value


```

Publication caveat: NONQUALIFIED. Own replay NOT_RUN; supplied starter is Linux source-only RED, not native/full caller execution. Historical comments confer no permission. SOURCE-ONLY/INERT FILLER: published but excluded from shipping pump stock pending route decision.
