# W-gdb-199f-in2tinct-23 - Overflow-safe crop frame stride admission
state: OPEN / unclaimed

CLASSIFICATION: SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed.
lab: in2tinct

LabCropFrame.init must use checked stride-times-row-count plus row-width arithmetic before comparing plane count. Overflow returns nil, never traps. Keep existing format/dimension bounds and valid padded stride behavior. This is a source-only additive lab crop model, not the live TapCropDetector adapter. No runtime binding claimed.

All listed production files compile in full; dependencies are read-only, not edit leases.

PATH-CONTRACT: top-level fixtures -> Tests/Fixtures; kits -> archive/kits. No directory moves, root-path cleanup, old packet source overlap or product/delivery-ref changes. One production source plus own tests. Test-only changes count0. English only. Missing compiler is77 NOT_RUN. Base for A is isolated S2 b603, not delivery; preserve later BuildID/launch-identity rebase changes. Native/UI/runtime and full provider build NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199f-in2tinct-23",
  "lab": "in2tinct",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "scope": "product",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/LabCropEngine.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "LabCropFrame.init must use checked stride-times-row-count plus row-width arithmetic before comparing plane count. Overflow returns nil, never traps. Keep existing format/dimension bounds and valid padded stride behavior. This is a source-only additive lab crop model, not the live TapCropDetector adapter. No runtime binding claimed.",
    "ownership_lifetime": "Only listed production source and own tests. Coordinator resolves lease claim; no host/shared/ref expansion.",
    "caller": "SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed.",
    "callee": "Sources/GorAVPlaybackCore/LabCropEngine.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199f/W-gdb-199f-in2tinct-23.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1 after successful actual Swift compilation. Acceptance requires production fix and green semantic regression, plus writer edge cases and native module validation."
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199f-in2tinct-23",
    "paths": [
      "Sources/GorAVPlaybackCore/LabCropEngine.swift",
      "Tests/Architecture/199f/W-gdb-199f-in2tinct-23.py",
      "Tests/Architecture/199f/W-gdb-199f-in2tinct-23.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199f/W-gdb-199f-in2tinct-23.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "full-source-inputs",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "compile_exit=0",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/LabCropEngine.swift",
        "block": "source1",
        "sha256": "3d55228042fe10505de07b52537a4ca4b7863393f31713ec228de222c95bba7e",
        "read_only_dependency": false
      },
      {
        "path": "Tests/Architecture/199f/W-gdb-199f-in2tinct-23.py",
        "block": "fixtures1",
        "sha256": "5974f0700f84501377eb62edde0514e10464fb91aa959205f0ddc5ab17d6a3f9"
      },
      {
        "path": "Tests/Architecture/199f/W-gdb-199f-in2tinct-23.json",
        "block": "fixtures2",
        "sha256": "114e4f92b7781285c3b04e687e124c3b92918b169993cb21bf8f1d2bfe92f840"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "d458b4d1733b057a9d47dd352e17d02a5ba6de2472d4597890ba6b55d3d153a8",
    "last_5_lines": [
      "0x000056383938f000\u20130x000056383939af90 <no build ID> test /tmp/tmpy1c97hla/test",
      "",
      "Backtrace took 0.00s",
      "",
      ""
    ]
  },
  "classification": "SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed."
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
  "source": "Sources/GorAVPlaybackCore/LabCropEngine.swift",
  "markers": [],
  "wrapper": "",
  "support": "",
  "deps": [],
  "test_source": "import Foundation\nvar failures=0\nfunc check(_ ok:Bool,_ label:String){ print((ok ? \"PASS \":\"FAIL \")+label); if !ok {failures+=1} }\ncheck(LabCropFrame(planes:[[0]],strides:[Int.max],width:1,height:2,format:.gray8,range:.full) == nil,\"overflow stride refused\")\ncheck(LabCropFrame(planes:[[0,0,0,0]],strides:[2],width:2,height:2,format:.gray8,range:.full) != nil,\"normal frame retained\")\nexit(failures==0 ? 0:1)\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=-4

*** Signal 4: Backtracing from 0x563839394fdf... done ***

*** Program crashed: Illegal instruction at 0x0000563839394fdf ***

Thread 0 "test" crashed:

0 [thunk] 0x0000563839394fdf LabCropFrame.init(planes:strides:width:height:format:range:) + 1647 in test
1 [ra]    0x0000563839398fee main + 221 in test


Registers:

rax 0x8000000000000001  9223372036854775809
rdx 0x0000000000000000  0
rcx 0x0000000000000001  1
rbx 0x0000000000000003  3
rsi 0x0000000000000000  0
rdi 0x000056383ca00fb0  68 38 fa a2 10 7f 00 00 03 00 00 00 00 00 00 00  h8ú¢············
rbp 0x00007ffca2eecd60  90 ce ee a2 fc 7f 00 00 ee 8f 39 39 38 56 00 00  ·Îî¢ü···î·998V··
rsp 0x00007ffca2eecbe0  01 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00  ················
 r8 0x00007f10a2e45fe0  55 48 89 e5 41 56 53 48 89 fb 4c 8b 36 4c 89 f7  UH·åAVSH·ûL·6L·÷
 r9 0x0000000000000027  39
r10 0x00007f10a31f85b0  ed c3 00 00 12 03 0c 00 e0 4e 03 00 00 00 00 00  íÃ······àN······
r11 0x00007f10a3227ee0  55 48 89 e5 5d e9 26 bb ff ff 66 0f 1f 44 00 00  UH·å]é&»ÿÿf··D··
r12 0x00007ffca2eecfa8  30 ec ee a2 fc 7f 00 00 00 00 00 00 00 00 00 00  0ìî¢ü···········
r13 0x00007ffca2eeccf8  60 0d a0 3c 38 56 00 00 01 cd ee a2 fc 7f 00 00  `· <8V···Íî¢ü···
r14 0x000056383939c808  fc 24 fe a2 10 7f 00 00 a8 f0 fd a2 10 7f 00 00  ü$þ¢····¨ðý¢····
r15 0x00007f10a3272040  e0 32 27 a3 10 7f 00 00 15 00 00 00 00 00 00 00  à2'£············
rip 0x0000563839394fdf  0f 0b 66 66 66 66 66 66 2e 0f 1f 84 00 00 00 00  ··ffffff.·······

rflags 0x0000000000010202  

cs 0x0033  fs 0x0000  gs 0x0000


Images (19 omitted):

0x000056383938f000–0x000056383939af90 <no build ID> test /tmp/tmpy1c97hla/test

Backtrace took 0.00s



```

Publication caveat: NONQUALIFIED. Own replay NOT_RUN; supplied starter is Linux source-only RED, not native/full caller execution. Historical comments confer no permission. SOURCE-ONLY/INERT FILLER: published but excluded from shipping pump stock pending route decision.
