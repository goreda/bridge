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
  "product_sha": "8786bfe3e5482a891dda15248b107e50fab52463",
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
    "expected": "exit 0; final line 'l3-convert-matrix-tests: N PASS, 0 FAIL' with N = per-row passes across the lanes (reference and provider lanes reported separately via 'l3-convert-matrix-tests lane <name>: X PASS, Y FAIL' lines after the roster line). The mutation leg runs one gold row with a flipped expectation inside an isolated scratch tally: it must print 'MUTATION <id> caught as required' and leave the main counters untouched (a clean replay of the flipped row would record a real failure). matrix.json (1306 rows) loads from the pinned checkout; sha256 attested in fixtures2; golden derivation per the matrix 'basis' fields. The audio-interrupt clause from v1 is dropped - no such leg exists. rf0/rf1 byte-exact on-main; rf2 packet-authored runner revision.",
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
    "product_sha": "8786bfe3e5482a891dda15248b107e50fab52463",
    "command": "swift run l3-convert-matrix-tests",
    "system": "Linux",
    "clean_checkout": true,
    "ran_at": "2026-11-15T23:36:00.525306+00:00",
    "kind": "module",
    "expected_exit": 0,
    "exit_code": 0,
    "expected_log_contains": "0 FAIL",
    "inline_files": [
      {
        "path": "Sources/l3-convert-matrix-tests/ProviderRunner.swift",
        "block": "rf0",
        "sha256": "c6b15e54d7b9c681a9c4c7fd2cb567cc3dad575040083ac8b7a1849443952d29"
      },
      {
        "path": "Sources/l3-convert-matrix-tests/ReferenceConverter.swift",
        "block": "rf1",
        "sha256": "f0db4d4ce779399793dd11aca47c29d1754c8928fe0b2482c92e88f22af5b1e3"
      },
      {
        "path": "Sources/l3-convert-matrix-tests/main.swift",
        "block": "rf2",
        "sha256": "8970557cfbf74c7ad08ebbad06bbd6906b0c1216c897dfd476bb589866587e1a"
      }
    ],
    "log_block": "actual_run_log",
    "log_sha256": "ee6ef034982247f19ea829d5a27b8e3a0457c0997a18297ddbbda50a2cd113d0",
    "last_5_lines": [
      "l3-convert-matrix-tests lane roster: reference, provider",
      "l3-convert-matrix-tests lane reference: 2606 PASS, 0 FAIL",
      "l3-convert-matrix-tests lane provider: 2606 PASS, 0 FAIL",
      "MUTATION C-0003 caught as required: flipped expectation failed replay (2 suppressed failure line(s))",
      "l3-convert-matrix-tests: 5212 PASS, 0 FAIL"
    ],
    "receipt_sha256": "37768969bd849e02b3be738ee495255dc7bcf7ce46c63ef8058063a9f9c494d3"
  }
}
```

## problem (what fails for the user)
audio format/rate conversion rides L3SampleConvert; layout/sample-format negotiation, delay accounting, flush/reset and seek-generation reset have no golden matrix, so a negotiation bug ships as channel-mapped-wrong or drifted audio.

## reproducer
- repo: goreda/gorav @ 8786bfe3e5482a891dda15248b107e50fab52463 (branch main).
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

```text id=fixtures2
matrix fixture at 8786bfe3 (loaded by the runner from the pinned checkout; sha256 attested):
kits/l3-matrix/matrix.json  266615 bytes  sha256 de5ce4d14cd52c4dde422f9b5cf3505f8c2128397b75b46acda4f3eb8c6bfefa  1306 rows
```

```text id=actual_run_log
[product source removed 2026-12-25: 2245 lines of product code; BLOCK 2536(a)]
```
