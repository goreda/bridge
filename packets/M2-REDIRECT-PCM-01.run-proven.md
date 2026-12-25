# M2-REDIRECT-PCM-01: controlled HTTP redirect into actual product PCM
state: candidate

```packet-json
{
  "packet_id": "M2-REDIRECT-PCM-01",
  "writer": "gdb",
  "code_owner": "M2-source product lane",
  "product_repo": "goreda/gorav",
  "product_sha": "a34e2cd96b6825932a196424a17cc62962e910a7",
  "touched_files": [
    {
      "path": "Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "FFmpegSoftwareAudioDecoder.open(source:session:) async throws; nextEvent(session:) async -> AudioDecodeEvent?; close(session:) async",
    "types": "AudioDecodeEvent.opened/pcm/endOfStream/failed; AudioPCMFrame packed s16le bytes; SourceOpenOptions headers/cookies",
    "ownership_lifetime": "Fresh decoder/session per leg; server lifetime scoped to runner; no borrowed PCM storage",
    "caller": "Packet overlay of remote-source-tests harness",
    "callee": "Real product FFmpegSoftwareAudioDecoder using current linked FFmpeg provider"
  },
  "test": {
    "command": "bash kits/m2-source-packets/redirect-canonical.sh",
    "expected": "exit0; remote and local product decode each EOFtrue,176400bytes,13chunks,FNV94de25bf8548e55d on recorded provider; assertion compares actual complete outputs and requires nonzero bytes. m2-redirect-pcm: all pass. Does not prove live transfer.it resolution, TLS, seeking or cross-origin behavior.",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "kits/m2-source-packets/redirect-canonical.sh",
      "kits/m2-source-packets/redirect-main.swift"
    ],
    "return_form": "module"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "kits/m2-source-packets/redirect-canonical.sh",
        "block": "runner"
      },
      {
        "path": "kits/m2-source-packets/redirect-main.swift",
        "block": "harness"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "a34e2cd96b6825932a196424a17cc62962e910a7",
    "command": "bash kits/m2-source-packets/redirect-canonical.sh",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-16T11:31:21.804300+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "m2-redirect-pcm: all pass",
    "inline_files": [
      {
        "path": "kits/m2-source-packets/redirect-canonical.sh",
        "block": "runner",
        "sha256": "69b6f47cc8b0a4212d221e2ff4952518f4c74154439dd51a22382d24c1b27aef"
      },
      {
        "path": "kits/m2-source-packets/redirect-main.swift",
        "block": "harness",
        "sha256": "0de38c6b9b2d422caf60e8ff973b63f4730f963d0c29adbeea77fa560bf4b2bb"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "00162f87a2316e239afca72494b00965ff57616810639ec77b05b2afe0636036",
    "last_5_lines": [
      "PASS redirect chain actual decoded PCM equals local product decode",
      "PASS S2b header newline injection refused",
      "PASS S3 error redacts userinfo and query",
      "PASS S4 non-admitted scheme refused",
      "m2-redirect-pcm: all pass"
    ],
    "receipt_sha256": "0905755f4996f4d1072fa27cf402d7484d72554578358bbbad6f25ce4a87330f"
  }
}
```

## Boundary
Temporary test-target overlay only. Controlled local redirect witness, NOT live transfer.it service acceptance. Set M2_FF_PREFIX to the exact measured provider prefix before gate execution. The gate archives a clean product checkout, so inline writes and the test overlay affect only its disposable copy.

```swift id=source1
[product source removed 2026-12-25: 27 lines of product code; BLOCK 2536(a)]
```

```text id=fixtures1
Product-tracked fixtures/tone-48k.wav; server sends /share -> /hop -> /tone-48k.wav, then requires test header and cookies. Compare actual decoded PCM over redirect path with fresh local decode to EOF. Missing credentials is the refusal leg. All synthetic credentials are test constants.
```

```sh id=runner
#!/usr/bin/env bash
set -u -o pipefail
: "${M2_FF_PREFIX:?exact provider prefix required}"
ff=$(realpath "$M2_FF_PREFIX")
export PKG_CONFIG_PATH="$ff/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
export LD_LIBRARY_PATH="$ff/lib${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
cp kits/m2-source-packets/redirect-main.swift Sources/remote-source-tests/main.swift
swiftc --version || exit 2
mapfile -t flags < <(pkg-config --static --libs libavformat libavcodec libavutil libswscale libswresample | python3 -c 'import shlex,sys; print("\n".join(shlex.split(sys.stdin.read())))')
args=(-Xcc "-I$ff/include")
for flag in "${flags[@]}"; do args+=(-Xlinker "$flag"); done
timeout 300 swift run "${args[@]}" remote-source-tests
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=actual_run_log
[product source removed 2026-12-25: 2817 lines of product code; BLOCK 2536(a)]
```
