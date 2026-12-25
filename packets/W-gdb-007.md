# W-gdb-007 B7 HTTP range/reconnect provider on synthetic server (rewrites W-0286)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-007

```packet-json
[product source removed 2026-12-25: 37 lines of product code; BLOCK 2536(a)]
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
