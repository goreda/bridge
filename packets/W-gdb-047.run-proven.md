# W-gdb-047 195b-B2 VobSub subtitles: consuming pin
state: candidate
solver lab: in2tinct
reviewer lab: unclaimed
id: W-gdb-047

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
VobSub subtitles (195b-B2) share the PGS bitmap problem plus an .idx palette/placement sidecar; without the pinned shape a decoder invents palette or placement.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0282/B2; the lab module implements against the pinned interface below.

## expected behaviour
a VobSub decoder producing the same additive bitmap-cue shape as the PGS pin (W-gdb-046): timing per the pinned SubtitleCue contract; palette comes from the .idx sidecar (16 RGBA entries) and is never defaulted; placement/stride/alignment fields are explicit on the cue; the forced-display flag is carried typed; malformed control sequences degrade to typed refusal rows.

## exact call site and interface
SubtitleCue.swift (pinned excerpt) is the timing anchor; the additive bitmap cue type is shared with W-gdb-046 (one type, both parsers); delivery under Sources/GorAVSubtitles/ + kits/b2-vobsub-pin/.

## behaviour that must not change
SubtitleCue untouched; no palette invention: missing .idx palette is a typed refusal, not a default.

## acceptance test (from the product repo)
python3 kits/b2-vobsub-pin/check.py kits/b2-vobsub-pin/fixtures.json exits 0; golden .idx/.sub pairs match their decoded cue rows; truncated control sequences refuse typed.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVSubtitles/SubtitleCue.swift (sha256 2311ed30, lines 1-32 of 32)
```swift id=source1
[product source removed 2026-12-25: 28 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: in2tinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"stream": "idx palette 16 entries + one sub", "expect": "bitmap cue rows; palette from .idx, never invented"}, {"stream": "forced display flag set", "expect": "forced flag carried on the cue row"}, {"stream": "control sequence truncated", "expect": "typed refusal row, no partial cue"}]
```

```python id=kit1
[product source removed 2026-12-25: 83 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"stream": "idx16_one_sub", "detail": "idx palette 16 entries + one sub",
  "expect": "bitmap cue rows; palette from .idx, never invented"},
 {"stream": "forced_flag",
  "expect": "forced display flag carried on the cue row"},
 {"stream": "truncated_control",
  "expect": "typed refusal row, no partial cue"}
]

```

```text id=actual_run_log
PASS idx16_one_sub palette from idx, never invented
PASS forced_flag carried on the cue row
PASS truncated_control typed refusal, no partial cue
PASS negative control: missing idx palette refuses typed
b2-vobsub-pin: 3/3 rows PASS
```
