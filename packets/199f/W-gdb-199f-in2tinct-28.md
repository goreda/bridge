# W-gdb-199f-in2tinct-28 - HLS media sequence exhaustion is typed
state: OPEN / unclaimed

CLASSIFICATION: SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed.
lab: in2tinct

parseMedia must check media and discontinuity sequence increment arithmetic and throw LabHLSError.playlist on unrepresentable next sequence, never trap or wrap. Keep ordinary HLS parsing and duration policy. Source-only lab playlist model, no avformat live transport binding claimed.

All listed production files compile in full; dependencies are read-only, not edit leases.

PATH-CONTRACT: top-level fixtures -> Tests/Fixtures; kits -> archive/kits. No directory moves, root-path cleanup, old packet source overlap or product/delivery-ref changes. One production source plus own tests. Test-only changes count0. English only. Missing compiler is77 NOT_RUN. Base for A is isolated S2 b603, not delivery; preserve later BuildID/launch-identity rebase changes. Native/UI/runtime and full provider build NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199f-in2tinct-28",
  "lab": "in2tinct",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "scope": "product",
  "touched_files": [
    {
      "path": "Sources/GorAVPlaybackCore/LabHLSPlaylist.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "parseMedia must check media and discontinuity sequence increment arithmetic and throw LabHLSError.playlist on unrepresentable next sequence, never trap or wrap. Keep ordinary HLS parsing and duration policy. Source-only lab playlist model, no avformat live transport binding claimed.",
    "ownership_lifetime": "Only listed production source and own tests. Coordinator resolves lease claim; no host/shared/ref expansion.",
    "caller": "SOURCE-ONLY MODEL. No live adapter/transport/shader wiring or parity acceptance claimed.",
    "callee": "Sources/GorAVPlaybackCore/LabHLSPlaylist.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199f/W-gdb-199f-in2tinct-28.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1 after successful actual Swift compilation. Acceptance requires production fix and green semantic regression, plus writer edge cases and native module validation."
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199f-in2tinct-28",
    "paths": [
      "Sources/GorAVPlaybackCore/LabHLSPlaylist.swift",
      "Tests/Architecture/199f/W-gdb-199f-in2tinct-28.py",
      "Tests/Architecture/199f/W-gdb-199f-in2tinct-28.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199f/W-gdb-199f-in2tinct-28.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "full-source-inputs",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "compile_exit=0",
    "inline_files": [
      {
        "path": "Sources/GorAVPlaybackCore/LabHLSPlaylist.swift",
        "block": "source1",
        "sha256": "69d3253200aa3a241193fffec4134abfa1c7b80c41d24aa245f3789b41a090a0",
        "read_only_dependency": false
      },
      {
        "path": "Tests/Architecture/199f/W-gdb-199f-in2tinct-28.py",
        "block": "fixtures1",
        "sha256": "5974f0700f84501377eb62edde0514e10464fb91aa959205f0ddc5ab17d6a3f9"
      },
      {
        "path": "Tests/Architecture/199f/W-gdb-199f-in2tinct-28.json",
        "block": "fixtures2",
        "sha256": "87a3f33dd4700aabb952c01f427ae0a4044202f5ecb9f2e7da4eaddb1efe58d4"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "f98cf3659a960cec9eb55a14cfed42316d07263675fe3a07819449ac5eeba3ef",
    "last_5_lines": [
      "0x0000561d23784000\u20130x0000561d2379b510 <no build ID> test /tmp/tmpy_6qaoyi/test",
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
  "source": "Sources/GorAVPlaybackCore/LabHLSPlaylist.swift",
  "markers": [],
  "wrapper": "",
  "support": "",
  "deps": [],
  "test_source": "import Foundation\nvar failures=0\nfunc check(_ ok:Bool,_ label:String){ print((ok ? \"PASS \":\"FAIL \")+label); if !ok {failures+=1} }\nlet text=\"#EXTM3U\\n#EXT-X-TARGETDURATION:10\\n#EXT-X-MEDIA-SEQUENCE:\\(Int.max)\\n#EXTINF:1,\\na.ts\\n\"\ndo {_ = try LabHLSPlaylist.parseMedia(text);check(false,\"exhausted sequence refused\")} catch {check(true,\"typed sequence failure\")}\nlet valid=try LabHLSPlaylist.parseMedia(\"#EXTM3U\\n#EXT-X-TARGETDURATION:10\\n#EXTINF:1,\\na.ts\\n\")\ncheck(valid.segments.count == 1,\"normal parse retained\")\nexit(failures==0 ? 0:1)\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=-4

*** Signal 4: Backtracing from 0x561d23792fd6... done ***

*** Program crashed: Illegal instruction at 0x0000561d23792fd6 ***

Thread 0 "test" crashed:

0      0x0000561d23792fd6 static LabHLSPlaylist.parseMedia(_:) + 9334 in test
1 [ra] 0x0000561d23797de5 main + 356 in test


Registers:

rax 0x8000000000000001  9223372036854775809
rdx 0x0000000000000000  0
rcx 0x0000561d2379c9f8  b0 b5 78 23 1d 56 00 00 e0 b5 78 23 1d 56 00 00  °µx#·V··àµx#·V··
rbx 0x0000000000000030  48
rsi 0x0000561d427a8d70  61 2e 74 73 00 00 00 00 00 00 00 00 00 00 00 e4  a.ts···········ä
rdi 0x00007ffc45307108  61 2e 74 73 00 00 00 00 00 00 00 00 00 00 00 e4  a.ts···········ä
rbp 0x00007ffc45307430  d0 75 30 45 fc 7f 00 00 e5 7d 79 23 1d 56 00 00  Ðu0Eü···å}y#·V··
rsp 0x00007ffc453067d0  3b 4d a3 9a 00 00 00 00 50 f2 8e 89 4c 7f 00 00  ;M£·····Pò··L···
 r8 0x0000561d2379ca60  00 02 00 00 00 00 00 00 04 89 79 23 1d 56 00 00  ··········y#·V··
 r9 0x0000000000000020  32
r10 0x0000000000000027  39
r11 0x877a594aeb4698cf  9762213320588695759
r12 0x0000000000000000  0
r13 0x00007ffc453072f0  50 8d 7a 42 1d 56 00 00 00 00 00 00 00 00 00 00  P·zB·V··········
r14 0x0000561d2379c858  68 03 de 89 4c 7f 00 00 f0 11 de 89 4c 7f 00 00  h·Þ·L···ð·Þ·L···
r15 0x00007f4c89f68040  e0 92 f6 89 4c 7f 00 00 15 00 00 00 00 00 00 00  à·ö·L···········
rip 0x0000561d23792fd6  0f 0b 0f 0b 66 0f 1f 44 00 00 55 48 89 e5 41 55  ····f··D··UH·åAU

rflags 0x0000000000010202  

cs 0x0033  fs 0x0000  gs 0x0000


Images (19 omitted):

0x0000561d23784000–0x0000561d2379b510 <no build ID> test /tmp/tmpy_6qaoyi/test

Backtrace took 0.00s



```

Publication caveat: NONQUALIFIED. Own replay NOT_RUN; supplied starter is Linux source-only RED, not native/full caller execution. Historical comments confer no permission. SOURCE-ONLY/INERT FILLER: published but excluded from shipping pump stock pending route decision.
