# W-gdb-056 M2 source-admission matrix (R3/B5/B6/B7 baseline, P4 fixtures)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-056

```packet-json
{
  "packet_id": "W-gdb-056",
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
    "types": "OpenURLRoute { directRemote(id:seekable:) / needsMegaResolver / needsWebTorrentBridge(subject:) / refused(Reason) }; Reason is a typed token, never URL content",
    "ownership_lifetime": "pure classification over the URL string; no networking",
    "caller": "open(url:) admission on the live open path (M2-sources lane)",
    "callee": "GorAVCore.OpenURLRouter + AdmissionTable (pinned, excerpted)"
  },
  "test": {
    "command": "swift run open-url-m2-tests",
    "expected": "exit 0; final line matches '^open-url-m2-tests: [1-9][0-9]* PASS, 0 FAIL$'; one fixture per M2 source kind (R3/B5/B6/B7) asserted against the real router; a drifted route or refusal fails with its row id",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/open-url-m2-tests/"
    ],
    "return_form": "full-files"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Package.swift",
        "block": "rf0"
      },
      {
        "path": "Sources/open-url-m2-tests/main.swift",
        "block": "rf1"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run open-url-m2-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:42:26.133022+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "open-url-m2-tests: 15 PASS, 0 FAIL",
    "inline_files": [
      {
        "path": "Package.swift",
        "block": "rf0",
        "sha256": "0a2ee4801b79cec4cb29acc5e27967f478b6c267db4f2fa8b73ddcc315e95f2f"
      },
      {
        "path": "Sources/open-url-m2-tests/main.swift",
        "block": "rf1",
        "sha256": "fde4805f069fd9bc7a1317ba38e222292ef0715cf89bdac7dbe72091e128417b"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "71782a7917f232794adde15cdd04e83e1aad64d6d77690a71ab19d67122e87ea",
    "last_5_lines": [
      "[13/16] Wrapping AST for open-url-m2-tests for debugging",
      "[14/16] Write Objects.LinkFileList",
      "[15/16] Linking open-url-m2-tests",
      "Build complete! (2.40s)",
      "open-url-m2-tests: 15 PASS, 0 FAIL"
    ],
    "receipt_sha256": "0129d52bb51aaa90c77ceef88c5a64cae172fe2c8f08dd3bc5aec9e7472be971"
  }
}
```

## problem (what fails for the user)
gor's daily path opens eight remote source kinds through mpv today; gorav must
admit and route each one on the live open path before the P18 switch. Without a
pinned matrix, a routing regression in any kind (a mega link opened raw, a
magnet leaked to avformat) fails silently for the owner.

## reproducer
- repo: goreda/gorav @ 91a359f7b38cc0e6c4974661d85f389ef6041b1f (branch main).
- real source: Sources/GorAVCore/OpenURLRouter.swift + AdmissionTable.swift (excerpt below).
- real test command: swift run open-url-m2-tests (pure GorAVCore, Linux).

## expected behaviour
the matrix records the product's TRUE route per M2 source kind at the pin:
http/wt_server, transfer.it, HLS/IPTV, ytdl-resolved and archive.org URLs are
directRemote(seekable); mega links require the external resolver; magnet and
.torrent require the wt_server bridge; non-admitted schemes and malformed
inputs are typed refusals carrying no URL content. [P4-open] rows mark where
the P4 source-admission rungs add behavior; the matrix then fails loudly until
the packet is re-pinned to the new truth.

```text id=rf0
[product source removed 2026-12-25: 208 lines of product code; BLOCK 2536(a)]
```

```text id=rf1
[product source removed 2026-12-25: 46 lines of product code; BLOCK 2536(a)]
```

```swift id=source1
[product source removed 2026-12-25: 94 lines of product code; BLOCK 2536(a)]
```

```text id=fixtures1
one fixture per M2 source kind (P4), asserted against the real router:
http direct            http://cdn.example.com/film.mkv
wt_server bridge url   http://127.0.0.1:8080/webtorrent/<btih>/0/film.mkv
transfer.it share      https://transfer.it/s/X9kq2Pdb
mega file link         https://mega.nz/file/AbC123#KeyMaterial (+ bad-shape refusal)
magnet btih hex/base32 magnet:?xt=urn:btih:<hash>
.torrent file url      https://tracker.example/get/film.torrent
hls master / iptv      https://cdn.example.com/live/master.m3u8 ; http://iptv.example.net:8080/live/channel1/index.m3u8 [P4-open]
ytdl resolved url      https://rr1---sn-...googlevideo.com/videoplayback?id=abc&itag=22 [P4-open; gor resolves + 1080p cap before open]
archive.org download   https://archive.org/download/film_collection/film_1080p.mkv
typed refusals         sftp scheme / magnet without xt / unparseable

```

```text id=actual_run_log
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-lw_ivmrz/tree/Sources/timing-ledger-tests/ClockScenarioReplay.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/ASSTests.swift
warning: 'tree': found 4 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitlePlanTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitleTrackTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SRTTests.swift
    /tmp/packet-proof-lw_ivmrz/tree/Sources/subtitle-tests/SubtitleControllerTests.swift
warning: 'tree': found 1 file(s) which are unhandled; explicitly declare them as resources or exclude from the target
    /tmp/packet-proof-lw_ivmrz/tree/Sources/seek-composition-tests/README-SEEKVECTORS.md
Building for debugging...
[0/8] Write sources
[2/8] Compiling GorAVCAtomics gorav_atomics.c
[3/8] Write swift-version--9C6B84B6E025C5B.txt
[5/11] Emitting module GorAVCore
[6/11] Compiling GorAVCore AdmissionTable.swift
[7/11] Compiling GorAVCore Boundary.swift
[8/12] Compiling GorAVCore OpenURLRouter.swift
[9/13] Wrapping AST for GorAVCore for debugging
[11/15] Emitting module open_url_m2_tests
[12/15] Compiling open_url_m2_tests main.swift
[13/16] Wrapping AST for open-url-m2-tests for debugging
[14/16] Write Objects.LinkFileList
[15/16] Linking open-url-m2-tests
Build complete! (2.40s)
open-url-m2-tests: 15 PASS, 0 FAIL
```
