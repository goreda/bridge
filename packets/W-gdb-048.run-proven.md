# W-gdb-048 195b-B4 stereo/projection metadata: consuming pin (e2 contract recovered)
state: candidate
solver lab: in2tinct
reviewer lab: unclaimed
id: W-gdb-048

```packet-json
[product source removed 2026-12-25: 85 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
stereo/projection metadata (195b-B4) was blocked on the unrecovered e2 contract; the contract is now recovered and matches the pin byte-for-byte (Types.swift sha256 15d90863), so the lab module needs its exact target fields.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0283/B4; the lab module implements against the pinned interface below.

## expected behaviour
a metadata module mapping container (MP4/Matroska) and codec (H264 SEI) stereo/projection signalling onto the pinned e2 fields: DecodedFrame/PresentationFrame optional stereoView: String? and projection: String? with the pinned rule: nil means not signaled, never an invented value; vocabulary "mono"/"left"/"right" and "flat"/"vr180"/"equirect" per the pinned comments; precedence (integrator decision): the FULL chain is codec-level SEI > container side data > track metadata > absent(nil). This packet is the precedence UPDATE in this packet index: published W-gdb-014 pins "container side data > track metadata > absent(nil)" and that sub-ordering is unchanged; W-gdb-048 only adds the codec-SEI tier ABOVE 014's chain, so the two packets do not conflict - where codec signalling exists, 048's full chain applies; where it does not, 014's chain applies verbatim. A conflict is a typed row, eye order never guessed; MediaInventory.Track is the inventory surface the values also surface through.

## exact call site and interface
BridgeVTDecode/Types.swift (pinned excerpt, e2 foundation contract, recovered via the gor lane and verified identical at this pin) + MediaInventory.swift (pinned excerpt); the module parses bytes -> optional fields; delivery as parser code + kits/b4-stereo-pin/ fixtures. Closes the H-0572 e2-contract gap.

## behaviour that must not change
the pinned nil-semantics and digest rules of DecodedFrame are untouched; no config-record claims from framing-level guesses.

## acceptance test (from the product repo)
python3 kits/b4-stereo-pin/check.py kits/b4-stereo-pin/fixtures.json exits 0; each golden input maps to its exact optional-field outcome; a guessed non-nil value fails.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/BridgeVTDecode/Types.swift (sha256 15d90863, lines 19-48 of 128)
```swift id=source1
[product source removed 2026-12-25: 29 lines of product code; BLOCK 2536(a)]
```
### Sources/GorAVFFmpegAdapter/MediaInventory.swift (sha256 bbc46476, lines 11-40 of 210)
```swift id=source2
[product source removed 2026-12-25: 26 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: in2tinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"input": "mkv StereoMode=left", "expect": "stereoView \"left\"; projection nil (not signaled)"}, {"input": "mp4 without stereo metadata", "expect": "stereoView nil, projection nil - nil is honest absence, never \"mono\" by default"}, {"input": "conflicting container vs codec stereo", "expect": "typed conflict row; full precedence chain codec SEI > container side data > track metadata > nil (W-gdb-014's container>track sub-rule unchanged, codec tier added above it); eye order never guessed"}]
```

```python id=kit1
[product source removed 2026-12-25: 64 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"input": "mkv_stereomode_left", "detail": "mkv StereoMode=left",
  "expect": "stereoView left; projection nil (not signaled)"},
 {"input": "mp4_no_stereo",
  "expect": "stereoView nil, projection nil - nil is honest absence, never mono by default"},
 {"input": "conflicting_container_vs_codec",
  "expect": "typed conflict row; precedence codec SEI > container side data > track metadata > nil; eye order never guessed"}
]

```

```text id=actual_run_log
PASS mkv_stereomode_left stereoView=left projection=nil
PASS mp4_no_stereo stereoView=nil projection=nil
PASS conflicting_container_vs_codec precedence + typed conflict
PASS negative control: unsignalled never guessed mono
b4-stereo-pin: 3/3 rows PASS
```
