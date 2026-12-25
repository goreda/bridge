# W-gdb-007 B7 HTTP range/reconnect provider on synthetic server (rewrites W-0286)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-007

```packet-json
{
  "packet_id": "W-gdb-007",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
  "touched_files": [
    {
      "path": "Sources/GorAVFFmpegAdapter/SnapshotAVIOOwner.swift",
      "excerpt_block": "source1"
    },
    {
      "path": "Sources/GorAVFFmpegAdapter/SourceOpenOptions.swift",
      "excerpt_block": "source2"
    }
  ],
  "interface": {
    "signatures": "read: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<UInt8>?, Int32) -> Int32; seek: @convention(c) (UnsafeMutableRawPointer?, Int64, Int32) -> Int64",
    "types": "SnapshotAVIOBridge trampolines -> SnapshotAVIOBox.readPacket/seek; distinct AVERROR_EOF vs AVERROR(EINVAL) signals, never bare 0",
    "ownership_lifetime": "opaque = retained SnapshotAVIOBox via Unmanaged; AVIO buffer ownership per the pinned public FFmpeg 8.0 source note in SnapshotInput.swift",
    "caller": "avformat AVIO layer (the pinned FFmpeg 8.0 kit)",
    "callee": "SnapshotAVIOBridge.read/seek @convention(c) trampolines -> SnapshotAVIOBox.readPacket/seek"
  },
  "test": {
    "command": "swift run remote-source-tests && swift run audio-interrupt-tests",
    "expected": "exit 0 for both; final lines 'remote-source-tests: 13 PASS, 0 FAIL' and 'audio-interrupt-tests: 23 PASS, 0 FAIL'; new scripted range/reconnect legs add PASS rows; a range-ignoring server yields the typed fallback row, never a counted-success full re-download",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/GorAVFFmpegAdapter/",
      "kits/loopback-server/"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/remote-source-tests/main.swift",
        "block": "rf0"
      },
      {
        "path": "Sources/audio-interrupt-tests/main.swift",
        "block": "rf1"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run remote-source-tests && swift run audio-interrupt-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T22:39:46.301231+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "audio-interrupt-tests: all pass",
    "inline_files": [
      {
        "path": "Sources/remote-source-tests/main.swift",
        "block": "rf0",
        "sha256": "b7bfea6247706c227449110ab72eee88b3ddba2fa72370187517dfbc73718128"
      },
      {
        "path": "Sources/audio-interrupt-tests/main.swift",
        "block": "rf1",
        "sha256": "9738d9fbffaf9f0a0ce062a29a4bff19d80658128a8853f2113cefe86887c2fb"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "7c4ff21d7134a8cdfba0cac8038a5cebaec997ae3229a960a1d55ff59b74787d",
    "last_5_lines": [
      "PASS D5 interrupted named plainly",
      "PASS D5 no credential or URL leak",
      "PASS D6 invalid options refused",
      "PASS D7 plain remote open decodes wav",
      "audio-interrupt-tests: all pass"
    ],
    "receipt_sha256": "278766d3d6ab9a758ad76bd78fc364614cb078ea85b8732f52d5bc826712f577"
  }
}
```

## problem (what fails for the user)
remote sources over HTTP need range/reconnect/cancel/seek/backpressure handling provider-side; without it a seek on a remote file re-downloads from byte zero or stalls, and a dropped connection kills playback instead of resuming. the existing suites cover interrupt/deadline and redaction, not range semantics.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav).
- real source: Sources/GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift (sha256 1ad7c017, 139532B) - provider incl. pinLocalRoots and open admission; Sources/GorAVFFmpegAdapter/SnapshotAVIOOwner.swift (sha256 f18d8732, 1505B) - AVIO snapshot owner; Sources/GorAVFFmpegAdapter/SourceOpenOptions.swift (sha256 abd87be3, 5916B) - open options; Sources/GorAVFFmpegAdapter/SnapshotInput.swift (sha256 60e41cf9) - the AVIO read/seek callback bodies (excerpt below).
- real test command: swift run remote-source-tests + swift run audio-interrupt-tests (13 + 23 PASS on Linux with the http/tcp-enabled pinned kit).

## expected behaviour
provider-side range request/reconnect/cancel/seek/backpressure behavior on avformat with capability signaling, driven against a synthetic scripted server (dribble, range honored/ignored, drop mid-body); redaction and credential-free diagnostics stay exact.

## exact call site and interface
the AVIO read/seek callbacks owned by SnapshotAVIOOwner + SourceOpenOptions (pinned files); the synthetic server interface follows the existing python loopback suites.

## pinned ABI decisions (integrator, 2026-11-15)
the AVIO callback ABI is SnapshotAVIOBridge (Sources/GorAVFFmpegAdapter/SnapshotInput.swift, sha256 60e41cf9; excerpt appended below):
- read: @convention(c) (UnsafeMutableRawPointer?, UnsafeMutablePointer<UInt8>?, Int32) -> Int32 - >0 = bytes copied, clamped to the pinned length; pinned-data end = AVERROR_EOF via gorav_av_err_eof(); nil/invalid callback state = AVERROR(EINVAL) via gorav_av_err_einval(); distinct signals, never bare 0.
- seek: @convention(c) (UnsafeMutableRawPointer?, Int64, Int32) -> Int64 - SEEK_SET/CUR/END bounds-checked (negative/past-end rejected); AVSEEK_SIZE returns the total length WITHOUT moving; any other whence explicitly rejected; failures EINVAL.
SnapshotAVIOOwner.swift (excerpt above) installs (read, nil, seek) into the AVIO context; capability signaling rides SourceOpenOptions (excerpt above). the synthetic-server legs drive range/reconnect THROUGH this callback pair.

## behaviour that must not change
local file behavior; the 13+23 existing checks; credential redaction; no live external endpoint, ever.

## acceptance test (from the product repo)
new scripted-server legs pass on Linux; a server that ignores range produces the typed fallback (not a silent full re-download counted as success); existing suites stay green.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVFFmpegAdapter/SnapshotAVIOOwner.swift (sha256 f18d8732, lines 1-37 of 37)
```swift id=source1
[product source removed 2026-12-25: 34 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVFFmpegAdapter/SourceOpenOptions.swift (sha256 abd87be3, lines 1-113 of 113)
```swift id=source2
[product source removed 2026-12-25: 107 lines of product code; BLOCK 2536(a)]
```

### Sources/GorAVFFmpegAdapter/SnapshotInput.swift (sha256 60e41cf9, lines 110-165 of 218)
```swift id=source99
[product source removed 2026-12-25: 54 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```python id=fixtures1
scenarios = {"range-honored": {"206": True, "dribble": None}, "range-ignored-full-200": {"206": False, "fallback": "typed-full-reload-flagged"}, "drop-mid-body": {"cut_at": 0.5, "expect": "reconnect-range-resume"}}
# each scenario behind one typed switch with a request log; loopback only, no external endpoints
```





[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=actual_run_log
[product source removed 2026-12-25: 2317 lines of product code; BLOCK 2536(a)]
```
