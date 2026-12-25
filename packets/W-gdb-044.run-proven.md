# W-gdb-044 195b-N9 resampling: consuming pin
state: candidate
solver lab: in2tinct
reviewer lab: unclaimed
id: W-gdb-044

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
resampling (195b-N9) rides L3SampleConvert; without pinned delay/lifetime/reset semantics a replacement converter drifts A/V sync silently.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0279/N9; the lab module implements against the pinned interface below.

## expected behaviour
a swresample-backed converter implementing the pinned L3SampleConverter surface exactly: convert(frame:maxFrameBytes:) -> (bytes, samples)?, drain(maxFrameBytes:) -> (bytes, samples)?, resetForSeek() -> Bool, currentInputDelay(inputRate:) -> Int64, counters (convertedFrames, conversionFailures, inputSamples, outputSamples, inputSamplesByRate, reinitCount, seekCount); fixed output contract packed s16le stereo 44.1 kHz (outputRate 44100, outputChannels 2); conversion failure is a nil return counted in conversionFailures, never a trap; a fresh converter reports exactly zero delay (pinned semantics).

## exact call site and interface
L3SampleConvert.swift (pinned excerpt): the module replaces the gorav_l3_swr_* shim behind the same Swift surface; FFmpegSoftwareAudioDecoder stays the caller; delivery as Sources/GorAVFFmpegAdapter/ code + kits/n9-resample-pin/ golden matrix.

## behaviour that must not change
the fixed 44.1 kHz stereo s16le output contract, the counter semantics and the zero-initial-delay rule are untouched; existing audio suites stay green.

## acceptance test (from the product repo)
python3 kits/n9-resample-pin/check.py kits/n9-resample-pin/fixtures.json exits 0; matrix rows match golden converted/typed-failure outcomes; delay accounting matches sum_r(input_r * 44100 / r) within one output frame.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVFFmpegAdapter/L3SampleConvert.swift (sha256 7910337a, lines 11-116 of 116)
```swift id=source1
[product source removed 2026-12-25: 101 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: in2tinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"in": "f32le stereo 48000", "expect": "converted to s16le stereo 44100; inputSamplesByRate[48000] grows"}, {"op": "drain after convert", "expect": "drain returns tail samples then empty; samples==0 rows are valid empties"}, {"op": "resetForSeek", "expect": "returns true; delay counters restart; zero pre-reset samples after"}]
```

```python id=kit1
[product source removed 2026-12-25: 127 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"op": "convert_48k", "in": "f32le stereo 48000", "in_samples": 4800,
  "expect": "converted to s16le stereo 44100; inputSamplesByRate[48000] grows"},
 {"op": "drain_after_convert",
  "expect": "drain returns tail samples then empty; samples==0 rows are valid empties"},
 {"op": "reset_for_seek",
  "expect": "returns true; delay counters restart; zero pre-reset samples after"}
]

```

```text id=actual_run_log
PASS convert_48k samples=4346 delay=70
PASS drain_after_convert tail=64 then empty
PASS reset_for_seek clean restart, delay back to 0 then relatched
PASS negative control: mutated expected row fails
n9-resample-pin: 3/3 rows PASS
```
