# in2-206 - OBS-F03, OBS-F04: the display size is coded size times pixel aspect, and an unknown aspect is an absence, never the coded size

Block dia-20261212-1130. Module: GorAVFFmpegAdapter. Size M1. Base pin: gorav main `7e9446b5`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Anchor files supplied by ops in `gorav-ffmpeg-export-206-207.tar.gz` (66,703 B, sha256 `e91c517b...`), taken at gorav main `7e9446b5`.

## Why this row

Rank 13 of `BACKLOG-IN2TINCT.md`'s 15:33 refill, from the architect's missing-fields table `docs/OBS-MISSING-FIELDS-2026-12-11.tsv` (rows `OBS-F03`, `OBS-F04`). Measured in the supplied export:

- `Sources/GorAVFFmpegAdapter/MediaInventory.swift`, 12,090 B, 245 lines, blob `[product blob]`, sha256 `1440e01590e1d472...`
- `NativeStereoEntryEvidence` `:223-245` carries the opened decoder's coded size as `uncroppedWidth` `:230` / `uncroppedHeight` `:231`, and the pixel aspect as `pixelAspect: Double?` `:232` with its origin `:233`
- there is no display size anywhere: nothing multiplies the coded size by the aspect

**Consumer, and what a user sees wrong:** every caller that wants the size the picture is *shown* at does its own multiplication, and when `pixelAspect` is nil the cheap shortcut is to use the coded size - which publishes a number the container never gave. On an anamorphic source the viewer gets a frame shown square (720x576 DVD content stretched to 4:3 looks squeezed at 720x576), and nothing distinguishes "no aspect carried" from "aspect is 1.0".

## The rule this card pins

**A size, or the reason there is none.** The display width is the coded width times the pixel aspect, rounded to the nearest pixel; the height is the coded height unchanged. A nil aspect is `.pixelAspectUnknown` and produces **no size at all** - the coded size is never substituted. A non-finite or non-positive aspect is `.unusablePixelAspect(value)`, a non-positive coded dimension is `.unusableCodedSize(width:height:)`. The report carries the aspect it used, so a reader can recheck the arithmetic.

`MediaInventory.swift` is carried as the reference and is **not edited**.

## Required surface

New file `Sources/GorAVFFmpegAdapter/DisplaySize.swift`:

1. `public enum DisplaySizeAbsence: Error, Equatable, Sendable, CustomStringConvertible` with exactly `.pixelAspectUnknown`, `.unusablePixelAspect(Double)`, `.unusableCodedSize(width:height:)`.
2. `public struct DisplaySize: Equatable, Sendable` with `width`, `height`, `pixelAspect` and a public initialiser.
3. `public enum DisplaySizeReport: Equatable, Sendable` with `.size(DisplaySize)` / `.absent(DisplaySizeAbsence)` plus `size` and `absence` accessors. **No case carries the coded size.**
4. `public func displaySizeReport(codedWidth:codedHeight:pixelAspect:) -> DisplaySizeReport`.

## Tests

`files/DISPLAYSIZE-tests.swift`, **twelve** checks, `ALL_CHECKS_PASS n=12`:
S1 square pixels keep the coded size, S2 a 2:1 aspect doubles the width only, S3 a nil aspect is the absence and publishes no size, S4 a zero aspect is unusable (not silently 1.0), S5 a NaN aspect is unusable (matched by case and `isNaN`, because NaN never equals itself), S6 an unusable coded size is named with its values, S7 a 0.5 aspect halves the width, S8 the width is rounded to the nearest pixel, S9 each absence names its reason, S10 a nil aspect never yields a size at any coded size, S11 the report carries the aspect it used, S12 the accessors agree with the case.

**Desk check, measured, and its limit (rule 64 + 205's confession):** `DisplaySize.swift` alone - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`, zero `^FAIL`. **`MediaInventory.swift` is NOT in the desk module** (it is carried as reference; the adapter target's other dependencies are not in the export), so **the compile evidence for the call site inside `GorAVFFmpegAdapter` is NOT_MEASURED**. The card's acceptance for the wiring is the lab's full-target build, not a desk number. Mapping at the call site: `displaySizeReport(codedWidth: evidence.uncroppedWidth, codedHeight: evidence.uncroppedHeight, pixelAspect: evidence.pixelAspect)`.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `DisplaySize`, `DisplaySizeReport`, `DisplaySizeAbsence` or `displaySizeReport` fails to compile, and **nothing that exists at the base** - `NativeStereoEntryEvidence` and its `uncroppedWidth`/`uncroppedHeight`/`pixelAspect` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVFFmpegAdapter \
       -o .build/libGorAVFFmpegAdapter.so Sources/GorAVFFmpegAdapter/*.swift
swiftc -I .build -L .build -lGorAVFFmpegAdapter \
       DISPLAYSIZE-tests.swift -o .build/206-tests
LD_LIBRARY_PATH=.build ./.build/206-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, the call site that reads the evidence and publishes the report, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `OBS-F03` and `OBS-F04`.

**No `NOT_RUN (macOS)` line on this card:** the surface is pure arithmetic on values. The call-site compile is the lab's full-target build, stated above.
