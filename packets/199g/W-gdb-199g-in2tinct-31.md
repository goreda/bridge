# W-gdb-199g-in2tinct-31 - Bounded UTF8 ledger notes and valid origin
state: OPEN / unclaimed

LIVE-CALLER BOUND: ShellFrameSource.swift lines614/655 constructs TimingLedger. Exact ledger enums/event/class and RTEvent DTO compile. GenerationFence and C atomic sections are excluded. Native audio path NOT_RUN.
lab: in2tinct

Make boundedNote return at most maxNoteUTF8 bytes INCLUDING its truncation suffix, with valid UTF8 and no split scalar expansion. A nonfinite origin must cause allowsSuccess to refuse from creation. Preserve publication ordering, export-budget-only semantics and finite stamps. File is used by ShellFrameSource at lines614/655; this isolates the actual ledger class, excluding unrelated GenerationFence/C atomic sections.

Selected production declarations are extracted verbatim at runtime from the listed complete source. No algorithm rewrite or model is compiled. This is an isolated shipping-helper semantic proof, not the full AppKit module. Native/module integration remains NOT_RUN.

PATH-CONTRACT: top-level fixtures -> Tests/Fixtures; kits -> archive/kits. No directory moves, root-path cleanup, old packet source overlap or product/delivery-ref changes. One production source plus own tests. Test-only changes count0. English only. Missing compiler is77 NOT_RUN. Base for A is isolated S2 b603, not delivery; preserve later BuildID/launch-identity rebase changes. Native/UI/runtime and full provider build NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199g-in2tinct-31",
  "lab": "in2tinct",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "scope": "product",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/TimingLedger.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Make boundedNote return at most maxNoteUTF8 bytes INCLUDING its truncation suffix, with valid UTF8 and no split scalar expansion. A nonfinite origin must cause allowsSuccess to refuse from creation. Preserve publication ordering, export-budget-only semantics and finite stamps. File is used by ShellFrameSource at lines614/655; this isolates the actual ledger class, excluding unrelated GenerationFence/C atomic sections.",
    "ownership_lifetime": "Only listed production source and own tests. Coordinator resolves lease claim; no host/shared/ref expansion.",
    "caller": "LIVE-CALLER BOUND: ShellFrameSource.swift lines614/655 constructs TimingLedger. Exact ledger enums/event/class and RTEvent DTO compile. GenerationFence and C atomic sections are excluded. Native audio path NOT_RUN.",
    "callee": "Sources/GorAVPlaybackCore/TimingLedger.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199g/W-gdb-199g-in2tinct-31.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1 after successful actual Swift compilation. Acceptance requires production fix and green semantic regression, plus writer edge cases and native module validation."
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199g-in2tinct-31",
    "paths": [
      "Sources/GorAVPlaybackCore/TimingLedger.swift",
      "Tests/Architecture/199g/W-gdb-199g-in2tinct-31.py",
      "Tests/Architecture/199g/W-gdb-199g-in2tinct-31.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199g/W-gdb-199g-in2tinct-31.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "verbatim-selected-production-declarations",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "compile_exit=0",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/TimingLedger.swift",
        "block": "source1",
        "sha256": "cfbcffdee47c245f98d0a6f203004df08c494bdf0ad17000bf562cecfaa77b16",
        "read_only_dependency": false
      },
      {
        "path": "Tests/Architecture/199g/W-gdb-199g-in2tinct-31.py",
        "block": "fixtures1",
        "sha256": "ca73de002a7ea6df0372f590d1eead763fa38702b16e21455076dcf870d2dcae"
      },
      {
        "path": "Tests/Architecture/199g/W-gdb-199g-in2tinct-31.json",
        "block": "fixtures2",
        "sha256": "de62b76626ef8c3a7214a4d696197221c87f9847e2ce499f8a3b020024aee0a2"
      },
      {
        "path": "Sources/GorAVPlaybackCore/SPSC.swift",
        "block": "frozen_dependency_0",
        "sha256": "fcba3646ae6ce3430069c5153f26e3653d9692b97f1be61c7353b4f04919415a",
        "read_only_dependency": true,
        "role": "Full original provenance for pinned declaration extraction; not an edit lease or an extra compile input."
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "cc23ce5a1f5d5c5bf2268fd3c0d5d2448ac7ffe24187f3312ccbab86da9fbc95",
    "last_5_lines": [
      "",
      "semantic_exit=1",
      "FAIL UTF8 note bound includes suffix",
      "FAIL invalid origin cannot back success",
      ""
    ]
  },
  "classification": "LIVE-CALLER BOUND: ShellFrameSource.swift lines614/655 constructs TimingLedger. Exact ledger enums/event/class and RTEvent DTO compile. GenerationFence and C atomic sections are excluded. Native audio path NOT_RUN."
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
  if cfg['wrapper']:selected=cfg['wrapper']+' {\n'+('private let fenceLock = NSLock()\nprivate var fence: SeekFenceBinding?\npublic init() {}\n' if cfg['source'].endswith('ShellSeekBridge.swift') else '')+selected+'\n}'
  source=td/'Production.swift';source.write_text('import Foundation\n'+cfg['support']+'\n'+selected+'\n');inputs=[str(source)]
 else:
  inputs=[str(ROOT/cfg['source'])]+[str(ROOT/p) for p in cfg['deps']]
  if cfg['support']:
   source=td/'Support.swift';source.write_text('import Foundation\n'+cfg['support']+'\n');inputs.append(str(source))
 main=td/'main.swift';main.write_text((source.read_text()+'\n' if cfg['source'].endswith('ArchiveLibrary.swift') else '')+cfg['test_source']);exe=td/'test'
 if cfg['source'].endswith('ArchiveLibrary.swift'):inputs=[]
 c=subprocess.run([swift]+inputs+[str(main),'-o',str(exe)],capture_output=True,text=True,timeout=90);print('compile_exit='+str(c.returncode));print(c.stdout+c.stderr)
 if c.returncode:sys.exit(2)
 c=subprocess.run([str(exe)],capture_output=True,text=True,timeout=30);print('semantic_exit='+str(c.returncode));print(c.stdout+c.stderr);sys.exit(0 if c.returncode==0 else 1)

```

```json id=fixtures2
{
  "source": "Sources/GorAVPlaybackCore/TimingLedger.swift",
  "markers": [
    "public enum LedgerSegment:",
    "public enum LedgerSubsystem:",
    "public enum LedgerKind:",
    "public struct LedgerEvent:",
    "public final class TimingLedger:"
  ],
  "wrapper": "",
  "support": "public struct RTEvent: Sendable, Equatable {\n    public enum Kind: UInt8, Sendable { case underrunStart = 1, underrunEnd = 2, staleFenced = 3 }\n    /// Unit-typed payload (v4-4): underrun events carry FRAMES;\n    /// staleFenced carries BYTES. The units are part of the type.\n    public enum Payload: Sendable, Equatable { case frames(UInt64), bytes(UInt64) }\n    public let kind: Kind\n    public let generation: UInt64   // session generation AT POST TIME (per-registration context)\n    public let tEvent: Double       // event-time stamp from the injected clock\n    public let payload: Payload\n    public init(kind: Kind, generation: UInt64, tEvent: Double, payload: Payload) {\n        self.kind = kind; self.generation = generation; self.tEvent = tEvent; self.payload = payload\n    }\n}",
  "deps": [],
  "test_source": "import Foundation\nvar failures=0\nfunc check(_ ok:Bool,_ label:String){ print((ok ? \"PASS \":\"FAIL \")+label); if !ok {failures+=1} }\nlet ledger=TimingLedger(clock:{1})\nledger.append(session:1,generation:0,segment:.open,subsystem:.core,kind:.ledgerOrigin,note:String(repeating:\"\ud83d\ude00\",count:100))\ncheck(ledger.snapshot()[0].note.utf8.count <= TimingLedger.maxNoteUTF8,\"UTF8 note bound includes suffix\")\nlet invalid=TimingLedger(clock:{Double.nan})\ncheck(!invalid.allowsSuccess,\"invalid origin cannot back success\")\nexit(failures==0 ? 0:1)\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=1
FAIL UTF8 note bound includes suffix
FAIL invalid origin cannot back success


```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

Publication caveat: NONQUALIFIED. Own replay NOT_RUN; supplied starter is Linux source-only RED, not native/full caller execution. Read-only caller bindings independently checked at cf3: ShellFrameSource ledger/bridge; MetalPresenter cue consumer; FFmpegSoftwareDecoder demux policy/lease table. B32 reduced wrapper/provider double and B31/B34 declaration extraction only, no full module claim. B33-35 malformed ingress hardening, not observed runtime incidents. Single production path plus own test, no adoption or runtime closure.
