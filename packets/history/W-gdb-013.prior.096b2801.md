# W-gdb-013 N9 format/rate conversion (rewrites W-0279)
state: candidate
solver lab: unclaimed
reviewer lab: unclaimed
id: W-gdb-013

```packet-json
{
  "packet_id": "W-gdb-013",
  "writer": "gdb",
  "code_owner": "gdb integrator (gorav lane)",
  "product_repo": "goreda/gorav",
  "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
  "touched_files": [
    {
      "path": "Sources/GorAVFFmpegAdapter/L3SampleConvert.swift",
      "excerpt_block": "source1"
    }
  ],
  "interface": {
    "signatures": "L3SampleConverter.convert(frame:maxFrameBytes:) -> (bytes, samples)?; drain(maxFrameBytes:) -> (bytes, samples)?; resetForSeek() -> Bool; currentInputDelay(inputRate:) -> Int64; matrix checker replay -> exit 0",
    "types": "matrix outcome converted | nil-return conversion failure (typed via conversionFailures counter); fixed output contract packed s16le stereo 44.1 kHz, no native passthrough at this pin; delay accounting, flush/reset, seek-generation reset rows",
    "ownership_lifetime": "sample buffers borrowed per call; explicit version + lifetime rules; not an ffmpeg subprocess wrapper",
    "caller": "FFmpegSoftwareAudioDecoder (the converter's caller)",
    "callee": "L3SampleConverter convert/drain/resetForSeek (pinned excerpt in packet) + golden matrix checker"
  },
  "test": {
    "command": "swift run l3-convert-matrix-tests",
    "expected": "exit 0; final line matches '^l3-convert-matrix-tests: [1-9][0-9]* PASS, 0 FAIL$'; matrix replays green against the pinned converter; one mutated expected row fails; swift run audio-interrupt-tests stays 23 PASS, 0 FAIL",
    "fixture_block": "fixtures1"
  },
  "target": {
    "branch": "main",
    "paths": [
      "Sources/GorAVFFmpegAdapter/L3SampleConvert.swift",
      "kits/l3-matrix/"
    ],
    "return_form": "patch"
  },
  "run_recipe": {
    "inline_files": [
      {
        "path": "Sources/l3-convert-matrix-tests/ProviderRunner.swift",
        "block": "rf0"
      },
      {
        "path": "Sources/l3-convert-matrix-tests/ReferenceConverter.swift",
        "block": "rf1"
      },
      {
        "path": "Sources/l3-convert-matrix-tests/main.swift",
        "block": "rf2"
      }
    ]
  },
  "run_proof": {
    "version": 1,
    "product_sha": "91a359f7b38cc0e6c4974661d85f389ef6041b1f",
    "command": "swift run l3-convert-matrix-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T23:02:57.734733+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": " PASS, 0 FAIL",
    "inline_files": [
      {
        "path": "Sources/l3-convert-matrix-tests/ProviderRunner.swift",
        "block": "rf0",
        "sha256": "32337c216d41b3170b4b81a970334657b83292f95eecfbd565ed3b1122742509"
      },
      {
        "path": "Sources/l3-convert-matrix-tests/ReferenceConverter.swift",
        "block": "rf1",
        "sha256": "80cceaaddd838217973ddfebe35a5abc00d28d00e0f81be4eb2c51f68c5088ba"
      },
      {
        "path": "Sources/l3-convert-matrix-tests/main.swift",
        "block": "rf2",
        "sha256": "ba33c47cf43c6f90f700bb1de1e1e6eb00dba67cdcef81118c23fd35260cede6"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "5717067a1932d59e4f52d676af80f4799711048698cfe941a72829b35dd82232",
    "last_5_lines": [
      "[88/91] Wrapping AST for l3-convert-matrix-tests for debugging",
      "[89/91] Write Objects.LinkFileList",
      "[90/91] Linking l3-convert-matrix-tests",
      "Build of product 'l3-convert-matrix-tests' complete! (13.13s)",
      "l3-convert-matrix-tests: 5212 PASS, 0 FAIL"
    ],
    "receipt_sha256": "42522d889c01c1bc49a25b540537310dc7baed51909c7fdac648c4057e50785c"
  }
}
```

## problem (what fails for the user)
audio format/rate conversion rides L3SampleConvert; layout/sample-format negotiation, delay accounting, flush/reset and seek-generation reset have no golden matrix, so a negotiation bug ships as channel-mapped-wrong or drifted audio.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; PR #3 head).
- real source: Sources/GorAVFFmpegAdapter/L3SampleConvert.swift (sha256 7910337a, 5713B) - the conversion seam; Sources/GorAVFFmpegAdapter/FFmpegSoftwareAudioDecoder.swift (sha256 49cbf0b3, 51723B) - its consumer.
- real test command: the returned matrix checker runs portable on Linux; existing audio suites (swift run audio-interrupt-tests, 23 PASS) stay green.

## expected behaviour
a reusable converter module boundary with a golden matrix: layouts x sample formats x rates -> expected outcome (converted, or nil-return typed failure counted in conversionFailures) under the fixed s16le stereo 44.1 kHz output contract, delay accounting, flush/reset, seek-generation reset with timestamps; synthetic rate/layout cases accompany the implementation.

## exact call site and interface
L3SampleConverter's convert/drain/resetForSeek entries (pinned file) and its caller in FFmpegSoftwareAudioDecoder; the matrix + checker are the deliverable.

## behaviour that must not change
existing audio checks stay green; explicit dependency version and lifetime rules; not an ffmpeg subprocess wrapper.

## acceptance test (from the product repo)
the matrix replays green against the pinned converter; one mutated expected row fails; a seek-generation reset produces zero pre-reset samples (witnessed).

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVFFmpegAdapter/L3SampleConvert.swift (sha256 7910337a, lines 1-116 of 116)
```swift id=source1
[product source removed 2026-12-25: 110 lines of product code; BLOCK 2536(a)]
```

## roles and state
solver lab: unclaimed. reviewer lab: unclaimed (writes failure cases first, blind to the fix). neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"layout":"stereo","inFormat":"f32le","inRate":48000,"outRate":44100,"expect":"converted"},{"layout":"5.1","inFormat":"s16le","inRate":48000,"outRate":44100,"expect":"converted (downmix to the stereo contract)"},{"op":"seek-generation-reset","expect":"zero pre-reset samples witnessed"}]
```

## repair note (arch-196x item 4)
vendored l3-convert-matrix-tests target + kits/l3-matrix from gorav main (c82dc6b moved the target into Sources/); Package.swift wiring added. FFmpeg-dependent: needs the pinned 7.1 provider headers on the runner.











```text id=rf0
[product source removed 2026-12-25: 119 lines of product code; BLOCK 2536(a)]
```

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

[product code block removed here - block 2537 item 3, 2026-12-25: this code is product source and travels
as a SOURCE PACKET <project>@<sha12> over i2i, not on this page (2536 item 4)]

```text id=actual_run_log
[product source removed 2026-12-25: 2241 lines of product code; BLOCK 2536(a)]
```
