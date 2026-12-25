# W-gdb-199e-in2tinct-21 - Torrent fragments cannot bypass resolver routing
state: OPEN / unclaimed
lab: in2tinct

Classify .torrent using parsed URL path, excluding fragment and query components. A .torrent path with #fragment must still require WebTorrent bridge and retain original URL as subject. A non-torrent path whose fragment merely ends in .torrent must remain directRemote. Preserve scheme/provider admission and all existing transfer rules.

OpenURLRouter and AdmissionTable compile in full with the verbatim SourceDescriptor DTO extracted from pinned Boundary.swift, embedded as read-only compile support in the test config. This DTO contains no routing/admission logic. Boundary/CAtomics whole-module integration NOT_RUN; no source behavior is mocked.

PATH-CONTRACT: top-level fixtures -> Tests/Fixtures; kits -> archive/kits. No directory moves, root-path cleanup, old packet source overlap or product/delivery-ref changes. One production source plus own tests. Test-only changes count0. English only. Missing compiler is77 NOT_RUN. Base for A is isolated S2 b603, not delivery; preserve later BuildID/launch-identity rebase changes. Native/UI/runtime and full provider build NOT_RUN.

```packet-json
{
  "packet_id": "W-gdb-199e-in2tinct-21",
  "lab": "in2tinct",
  "product_repo": "goreda/gorav",
  "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
  "scope": "product",
  "touched_files": [
    {
      "path": "Sources/GorAVCore/OpenURLRouter.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "Classify .torrent using parsed URL path, excluding fragment and query components. A .torrent path with #fragment must still require WebTorrent bridge and retain original URL as subject. A non-torrent path whose fragment merely ends in .torrent must remain directRemote. Preserve scheme/provider admission and all existing transfer rules.",
    "ownership_lifetime": "Only listed production source and own tests. Coordinator resolves lease claim; no host/shared/ref expansion.",
    "caller": "Existing shipping helper callers; no new feature/parity claim.",
    "callee": "Sources/GorAVCore/OpenURLRouter.swift"
  },
  "test": {
    "command": "python3 Tests/Architecture/199e/W-gdb-199e-in2tinct-21.py",
    "fixture_block": "fixtures1",
    "config_block": "fixtures2",
    "expected": "Imported baseline RED exit1 after successful actual Swift compilation. Acceptance requires production fix and green semantic regression, plus writer edge cases and native module validation."
  },
  "target": {
    "branch": "lane/lab-in2tinct-W-gdb-199e-in2tinct-21",
    "paths": [
      "Sources/GorAVCore/OpenURLRouter.swift",
      "Tests/Architecture/199e/W-gdb-199e-in2tinct-21.py",
      "Tests/Architecture/199e/W-gdb-199e-in2tinct-21.json"
    ],
    "return_form": "patch"
  },
  "run_proof": {
    "version": 1,
    "product_sha": "cf3e3f1772033dbc8465b19689e93f53c60006ce",
    "command": "python3 Tests/Architecture/199e/W-gdb-199e-in2tinct-21.py",
    "system": "Swift6.0.3 Linux",
    "clean_checkout": false,
    "kind": "full-router-and-admission-with-verbatim-SourceDescriptor-DTO",
    "expected_exit": 1,
    "exit_code": 1,
    "expected_log_contains": "compile_exit=0",
    "inline_files": [
      {
        "path": "Sources/GorAVCore/OpenURLRouter.swift",
        "block": "source1",
        "sha256": "0f3fa4238a8d7d9e3cff41bf625b20b1f9da28027667720f81f8424bf8c6ead6",
        "read_only_dependency": false
      },
      {
        "path": "Sources/GorAVCore/AdmissionTable.swift",
        "block": "source2",
        "sha256": "ed59ce0f6b3a89fc2290fb5a11ae71f30ded122d99caea68f5962d7c19ab049a",
        "read_only_dependency": true
      },
      {
        "path": "Tests/Architecture/199e/W-gdb-199e-in2tinct-21.py",
        "block": "fixtures1",
        "sha256": "730c373aa4798b02ab0eb98bf6629f9a0d5bcf336784e31bc3fb39c669adc5f6"
      },
      {
        "path": "Tests/Architecture/199e/W-gdb-199e-in2tinct-21.json",
        "block": "fixtures2",
        "sha256": "3ef6edc02f0fd54c173b72f3381d98cff201d0edd8184d0acc7d102dc13b660c"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "d0b0918c686da25eec7682045f6e710dcdb6492de52bfc28eeb4843564a61738",
    "last_5_lines": [
      "",
      "semantic_exit=1",
      "FAIL torrent fragment still routes bridge",
      "FAIL fragment not path",
      ""
    ],
    "receipt_sha256": "314921ccce6cd32fef4e9e90060880857eb9d2dc0302c85c7499d8ed1778f04b"
  }
}
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```swift id=source2
[product source removed 2026-12-25: 92 lines of product code; BLOCK 2536(a)]
```

```python id=fixtures1
[product source removed 2026-12-25: 29 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
{
  "source": "Sources/GorAVCore/OpenURLRouter.swift",
  "markers": [],
  "wrapper": "",
  "support": "public struct SourceDescriptor: Equatable, Sendable {\n    public enum Kind: Equatable, Sendable { case local, remote, webTorrent, iptv, ytdl, archiveOrg }\n    public let id: String\n    public let kind: Kind\n    public let seekable: Bool\n    public init(id: String, kind: Kind, seekable: Bool) {\n        self.id = id; self.kind = kind; self.seekable = seekable\n    }\n}\n",
  "deps": [
    "Sources/GorAVCore/AdmissionTable.swift"
  ],
  "test_source": "import Foundation\nvar failures=0\nfunc check(_ ok:Bool,_ label:String){ print((ok ? \"PASS \":\"FAIL \")+label); if !ok {failures+=1} }\nlet a=\"https://example.invalid/movie.torrent#view\"\nif case .needsWebTorrentBridge(let subject)=OpenURLRouter.route(a) {check(subject == a,\"original subject retained\")} else {check(false,\"torrent fragment still routes bridge\")}\nif case .directRemote = OpenURLRouter.route(\"https://example.invalid/movie.mp4#fake.torrent\") {check(true,\"fragment does not change path kind\")} else {check(false,\"fragment not path\")}\n\nexit(failures==0 ? 0:1)\n"
}

```

```text id=actual_run_log
compile_exit=0

semantic_exit=1
FAIL torrent fragment still routes bridge
FAIL fragment not path


```

Publication caveat: NONQUALIFIED: isolated source semantics, not full package/native acceptance. B21 uses a SourceDescriptor compile-support declaration; actual Core integration remains NOT_RUN.
Claim lease:2hwithout verified progress, existing owner earliest-claim workflow. Single production source and own tests only.
