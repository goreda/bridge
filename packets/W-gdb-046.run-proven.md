# W-gdb-046 195b-B1 PGS bitmap subtitles: consuming pin
state: candidate
solver lab: in2tinct
reviewer lab: unclaimed
id: W-gdb-046

```packet-json
[product source removed 2026-12-25: 80 lines of product code; BLOCK 2536(a)]
```

## problem (what fails for the user)
PGS subtitles (195b-B1) are bitmap; the pinned SubtitleCue is text-only, so without an additive pinned shape a lab parser cannot deliver cues the controller can time.

## reproducer
- repo: ohal/gorav @ 2112af0d60df16c5473173b664903f76ce54173e (branch ohal/gorav; this pin is PR #3 head).
- real source: see pinned excerpts below
- this packet is the consuming-side pin for legacy 195b target W-0281/B1; the lab module implements against the pinned interface below.

## expected behaviour
an additive PGSBitmapCue type aligned with the pinned SubtitleCue timing contract: index: Int, startSeconds: Double, endSeconds: Double (contains(seconds:) semantics identical), plus width/height: Int, palette: [(r,g,b,a) UInt8 x4], pixels: [UInt8] palette indices fully RLE-decoded; ownership: each cue owns its pixel buffer; lifetime: cue values are immutable; the lab PGS parser produces [PGSBitmapCue] from a .sup stream; malformed segments degrade to typed refusal rows, never partial bitmaps.

## exact call site and interface
SubtitleCue.swift (pinned excerpt) is the timing/shape anchor; PGSBitmapCue is additive next to it in Sources/GorAVSubtitles/; the composition target stays the subtitle controller seam (SubtitleController, sha256 7695cee4, text-only at this pin - bitmap rendering is a later additive seam, not this packet).

## behaviour that must not change
SubtitleCue and the controller's text path are untouched; the additive type is new, no existing field changes.

## acceptance test (from the product repo)
python3 kits/b1-pgs-pin/check.py kits/b1-pgs-pin/fixtures.json exits 0; fixture cues match golden decoded bitmaps and timing; a truncated segment yields its typed refusal row.

## pinned excerpts (gorav-src @ 2112af0d60df16c5473173b664903f76ce54173e)
### Sources/GorAVSubtitles/SubtitleCue.swift (sha256 2311ed30, lines 1-32 of 32)
```swift id=source1
[product source removed 2026-12-25: 28 lines of product code; BLOCK 2536(a)]
```


## roles and state
solver lab: in2tinct. reviewer lab: unclaimed. neither approval is product acceptance; the owner's eyes close it.

secret scan: clean

```json id=fixtures1
[{"cue": "bitmap 720x576, 4-color palette", "expect": "additive PGSBitmapCue row with RLE-decoded indices; timing via contains(seconds:)"}, {"cue": "palette alpha 0 entry", "expect": "transparent pixels stay transparent; palette entries RGBA"}, {"cue": "truncated segment", "expect": "typed parse refusal row, never a partial bitmap"}]
```

```python id=kit1
[product source removed 2026-12-25: 112 lines of product code; BLOCK 2536(a)]
```

```json id=fixtures2
[
 {"cue": "bitmap_4color", "detail": "bitmap 720x576, 4-color palette",
  "expect": "additive PGSBitmapCue row with RLE-decoded indices; timing via contains(seconds:) half-open"},
 {"cue": "palette_alpha0",
  "expect": "transparent pixels stay transparent; palette entries RGBA"},
 {"cue": "truncated_segment",
  "expect": "typed parse refusal row, never a partial bitmap"}
]

```

```text id=actual_run_log
PASS bitmap_4color decoded, half-open timing
PASS palette_alpha0 transparent stays transparent
PASS truncated_segment typed refusal, no partial bitmap
PASS negative control: truncated input never yields a cue
b1-pgs-pin: 3/3 cues PASS
```
