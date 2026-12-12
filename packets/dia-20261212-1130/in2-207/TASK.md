# in2-207 - OBS-F05: video-params is a typed dict of the five keys the product carries, and an absent key stays absent

Block dia-20261212-1130. Module: GorAVFFmpegAdapter. Size M1. Base pin: gorav main `7e9446b5`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Anchor files supplied by ops in `gorav-ffmpeg-export-206-207.tar.gz` (66,703 B, sha256 `e91c517b...`).

## Why this row

Rank 14 of `BACKLOG-IN2TINCT.md`'s 15:33 refill, from the architect's missing-fields table `docs/OBS-MISSING-FIELDS-2026-12-11.tsv` (row `OBS-F05`). Measured in the supplied export:

- `Sources/GorAVFFmpegAdapter/FFmpegSoftwareDecoder.swift`, 187,470 B, 3,115 lines, blob `e1294361`, sha256 `1810f77e6af30a1b...` (the video adapter; its header says "AUTHORED_R4 replacement, r5 source revision")
- the pixel format is named as a string at `:2025` (`pixelFormat: name`), the frame size at `:2026` (`width`/`height`)
- the colour facts are NAMED strings with `"unspecified"` when libavutil has none: `:2154-2167`
- `Sources/GorAVFFmpegAdapter/MediaInventory.swift` (12,090 B, 245 lines, blob `d5970f53`) carries the pixel aspect as `pixelAspect: Double?` `:232`
- grep across the export: **no** `video-params` anywhere

**Consumer, and what a user sees wrong:** the five keys are assembled by whoever needs them, from two different conventions for "not known" - a named `"unspecified"` string from the decoder and a nil from the inventory. A dict rendered from that ends up with `par=` empty or `colormatrix=` missing depending on the caller, so a properties surface either shows a blank where the product knows nothing (which reads as "the value is empty") or shows a value where nothing was measured. Neither is the truth, and the two are indistinguishable downstream.

## The rule this card pins

**Five keys, typed values, and absence is absence.** `pixfmt` and `colormatrix` are text, `w` and `h` are integers, `par` is a ratio. An absent key is **not stored and not rendered** - never an empty string - and `absentKeys` lists it, so "not carried" is distinguishable from "carried as nothing". An empty text, a non-positive size and a non-finite or non-positive ratio are refused at construction rather than stored. **The named value `"unspecified"` stays a value**: it is libavutil saying it has no name, and conflating it with an absent key would throw away the one thing the decoder did report.

Neither reference file is edited.

## Required surface

New file `Sources/GorAVFFmpegAdapter/VideoParams.swift`:

1. `public enum VideoParamsKey: String, Equatable, Sendable, CaseIterable` with exactly `pixfmt`, `w`, `h`, `par`, `colormatrix`.
2. `public enum VideoParamsValue: Equatable, Sendable` with `.text(String)`, `.integer(Int)`, `.ratio(Double)` and `public var rendered: String`.
3. `public struct VideoParams: Equatable, Sendable` with a **failable** initialiser taking five optionals (nil = not carried; empty text, non-positive size, bad ratio = nil), plus `presentKeys`, `absentKeys`, `value(for:)` and `rendered` (only carried keys).

## Tests

`files/VIDEOPARAMS-tests.swift`, **twelve** checks, `ALL_CHECKS_PASS n=12`:
S1 all five present in declaration order, S2 a missing key stays absent and does not render, S3 the rendering per value kind, S4 an empty text is refused, S5 a non-positive size is refused, S6 a bad ratio is refused, S7 `"unspecified"` is a carried value and not an absence, S8 present and absent keys are complements in order, S9 the five raw keys are the product's names, S10 no rendered value is ever empty, S11 `value(for:)` returns the typed value per key, S12 a frame carrying no facts is constructible and renders nothing.

**Desk check, measured, and its limit (rule 64 + 205's confession):** `VideoParams.swift` alone - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`, zero `^FAIL`. **Neither reference file is in the desk module** (`FFmpegSoftwareDecoder.swift` needs the C interop module the export does not carry), so **the compile evidence for the call site that fills this dict is NOT_MEASURED**; the card's acceptance for the wiring is the lab's full-target build.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `VideoParams`, `VideoParamsKey`, `VideoParamsValue` fails to compile, and **nothing that exists at the base** - `MediaInventory`, `NativeStereoEntryEvidence`, the decoder's `FrameObservation` naming at `:2024-2029` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVFFmpegAdapter \
       -o .build/libGorAVFFmpegAdapter.so Sources/GorAVFFmpegAdapter/*.swift
swiftc -I .build -L .build -lGorAVFFmpegAdapter \
       VIDEOPARAMS-tests.swift -o .build/207-tests
LD_LIBRARY_PATH=.build ./.build/207-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, the call site that fills the dict from the frame observation and the inventory evidence, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `OBS-F05`.

**No `NOT_RUN (macOS)` line on this card:** the surface is pure values. The call-site compile is the lab's full-target build, stated above.
