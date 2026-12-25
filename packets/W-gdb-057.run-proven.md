# W-gdb-057 R3 open-url routing witness (product suite, M2-sources lane)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-057

```packet-json
{
  "packet_id": "W-gdb-057",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
  "touched_files": [
    {
      "path": "Sources/GorAVCore/OpenURLRouter.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "OpenURLRouter.route(_ url: String) -> OpenURLRoute",
    "types": "OpenURLRoute { directRemote(id:seekable:) / needsMegaResolver / needsWebTorrentBridge(subject:) / refused(Reason) }",
    "ownership_lifetime": "pure classification over the URL string; no networking; refusal reasons are typed tokens only",
    "caller": "open(url:) admission on the live open path",
    "callee": "GorAVCore.OpenURLRouter (pinned, excerpted)"
  },
  "test": {
    "command": "swift run open-url-tests",
    "expected": "exit 0; final line matches '^open-url-tests: [1-9][0-9]* PASS, 0 FAIL$' with N >= 19; the product's own R3 witness suite",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/open-url-tests/"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/open-url-tests/main.swift",
        "block": "rf1"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run open-url-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:58:06.161132+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "open-url-tests: 19 PASS, 0 FAIL",
    "inline_files": [
      {
        "path": "Sources/open-url-tests/main.swift",
        "block": "rf1",
        "sha256": "4c31fb42ce1308f20bfa8db4f0e59755ae075a592f8fd7d62b0fa9d5c4f6ee91"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "94f3ed02b215d7e2f6fbf760a2bd03a520c96d8f8403914c022b82834d2e9622",
    "last_5_lines": [
      "[13/16] Wrapping AST for open-url-tests for debugging",
      "[14/16] Write Objects.LinkFileList",
      "[15/16] Linking open-url-tests",
      "Build complete! (2.56s)",
      "open-url-tests: 19 PASS, 0 FAIL"
    ],
    "receipt_sha256": "0cb8501d213bcd0d72b4f568f4e6b263de716ac1e27e423b7b838df6d87dc3b5"
  }
}
```

## problem (what fails for the user)
gor's daily path opens transfer.it / mega / torrent sources today; if gorav's
open(url:) routing misclassifies one (a mega link opened raw, a magnet handed
to avformat), the owner hits a dead open with no typed reason.

## reproducer
- repo: goreda/gorav @ 91a359f7b38cc0e6c4974661d85f389ef6041b1f (branch main).
- real source: Sources/GorAVCore/OpenURLRouter.swift (excerpt below).
- real test command: swift run open-url-tests (the product's own R3 witness target, Linux).

## expected behaviour
the product suite's 19 rows stay green at the pin: transfer.it direct; mega to
its resolver; magnet/.torrent to the wt_server bridge; typed refusals with no
URL content. Companion matrix W-gdb-056 covers the remaining M2 kinds.

```text id=rf1
[product source removed 2026-12-25: 41 lines of product code; BLOCK 2536(a)]
```

```swift id=source1
[product source removed 2026-12-25: 94 lines of product code; BLOCK 2536(a)]
```

```text id=fixtures1
fixtures embedded in the product suite (Sources/open-url-tests/main.swift):
transfer.it share + subdomain; mega file/folder/legacy-co.nz + bare-host refusal;
magnet btih 40-hex (both cases) / 32-base32 / missing xt / bad hash; .torrent URL
(both cases); generic https; ftp refusal; unparseable; empty host; userinfo+port
mega; uppercase scheme+host.
```

```text id=actual_run_log
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-j915x9d1/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/ASSTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-j915x9d1/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-j915x9d1/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
Building for debugging...
[0/8] Write sources
[2/8] Compiling GorAVCAtomics gorav_atomics.c
[3/8] Write swift-version--9C6B84B6E025C5B.txt
[5/11] Emitting module GorAVCore
[6/11] Compiling GorAVCore AdmissionTable.swift
[7/11] Compiling GorAVCore Boundary.swift
[8/12] Compiling GorAVCore OpenURLRouter.swift
[9/13] Wrapping AST for GorAVCore for debugging
[11/15] Emitting module open_url_tests
[12/15] Compiling open_url_tests main.swift
[13/16] Wrapping AST for open-url-tests for debugging
[14/16] Write Objects.LinkFileList
[15/16] Linking open-url-tests
Build complete! (2.56s)
open-url-tests: 19 PASS, 0 FAIL
```
