# W-gdb-043 195b-N8 streaming WSOLA: consuming pin (reopens W-gdb-010 withdrawal)
state: candidate
solver lab: in2tinct
reviewer lab: unclaimed
id: W-gdb-043

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
tempo (WSOLA) audio (195b-N8) was withdrawn for want of a pinned consuming seam; unpinned, a tempo module breaks A/V sync or the sink contract.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0278/N8; the lab module implements against the pinned interface below.

## expected behaviour
a STREAMING WSOLA module on the audio path behind the additive stateful WSOLAProcessor (init/setRate/process/reset/latencyFrames per the pinned signatures): AudioMasterClock (maxLate 0.040, tolerance 1e-9, generation counter, reset/seek/updateAudio/mediaTime/decide per the pinned excerpt) stays the ONLY clock authority; all overlap/add state lives inside the processor value, never in globals; setRate accepts only the named supported rate set (false outside, state unchanged); process carries state across calls (streaming, not stateless per-buffer math); reset() clears ALL overlap history so zero pre-reset samples are emitted after it; latencyFrames is reported honestly and the output timeline is compensated by exactly latencyFrames so rate changes preserve the mediaTime/hostTime mapping (tolerance 1e-9); the sink contract stays packed s16le stereo 44.1 kHz (L3SampleConvert output contract).

## exact call site and interface
AudioMasterScheduler.swift (pinned excerpt) defines the clock the module must not reinterpret; the module slots between L3SampleConvert output and sink enqueue; delivery as additive Sources/GorAVPlaybackCore/ or adapter code + kits/n8-wsola-pin/ checker. This packet names the consuming pin: the W-gdb-010 withdrawal condition is closed and W-0278 reopens under it.

## behaviour that must not change
AudioMasterClock thresholds (maxLate 0.040, tolerance 1e-9) and the s16le stereo 44.1 kHz sink contract are untouched; no second clock source. Scope boundary (integrator ruling): this packet is an ADDITIVE MODULE pin only; hardware/sink/clock integration acceptance is NOT claimed by or closed under this packet.

## acceptance test (from the product repo)
python3 kits/n8-wsola-pin/check.py kits/n8-wsola-pin/fixtures.json exits 0; rate rows match their golden output counts within 1 frame; the reset row witnesses zero pre-reset samples.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/AudioMasterScheduler/AudioMasterScheduler.swift (sha256 1fa0f2e7, lines 1-60 of 71)
```swift id=source1
[product source removed 2026-12-25: 56 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: in2tinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"op": "rate 1.0", "expect": "bit-exact passthrough shape after latencyFrames compensation; latencyFrames reported within the module's named bound"}, {"op": "rate 1.25 steady stream (multiple process calls)", "expect": "output frame count = input/1.25 within 1 frame; state carried across calls; AudioMasterClock mediaTime mapping preserved (tolerance 1e-9)"}, {"op": "reset() mid-stream", "expect": "zero pre-reset samples emitted after reset(); overlap history cleared; clock mapping preserved (tolerance 1e-9)"}]
```

```python id=kit1
[product source removed 2026-12-25: 91 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"row": "rate_125_output_count", "chunks": [4413, 4413, 4413, 4413],
  "expect": "output count = input/1.25 within 1 frame, state carried across calls"},
 {"row": "reset_zero_prereset",
  "expect": "reset witnesses zero pre-reset samples"},
 {"row": "unsupported_rate_and_latency",
  "expect": "rate outside the named set refused, state unchanged; output timeline compensated by exactly latencyFrames"}
]

```

```text id=actual_run_log
PASS rate_125_output_count in=17652 out=14121 (exp 14121.6)
PASS reset_zero_prereset clean restart
PASS unsupported_rate refused, latency compensated within 1e-9
PASS negative control: stateless per-buffer math fails the streaming row
n8-wsola-pin: 3/3 rows PASS
```
