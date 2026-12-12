# 1ns-297 - a frame that yields no crop suggestion says which rule refused it

Block dia-20261212-0620. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/TapCropDetector.swift` sha256 `648d03d4fd0cdfff34cabd7f52e97e6c8282963b8ba2e6cab018ab6892423f53` (235 lines).

## Why this row

`TapCropDetector.detect` at `:86` answers `nil` from **eight** places - an invalid border-scan config (`:88`), no bar row or column (`:110`), the top-and-bottom bar share (`:113`), the left-and-right bar share (`:114`), a degenerate inner region (`:116`), the inner width and inner height remain shares (`:117`, `:118`), a dark frame (`:128`) - and its only consumer, `CropDetectionPump.poll` at `:200`, treats **every** one of them as "no bars on this frame: one clear vote". After `requiredAgreement` such votes the pump emits a `.full` suggestion, so a frame refused for a **broken config** is counted exactly like a frame with no bars and can drive the crop back to full frame without anything saying so.

## The rule this card pins

**Every refusal keeps its own name, in the order the detector has always applied the rules**, and `detect` returns `nil` exactly when the named refusal is non-nil - one analysis, one answer, so the suggestion and the reason cannot disagree. `detect`'s signature, its confidence formula and every threshold are unchanged.

**The pump is not touched.** Making the pump act on the distinction is a separate decision with its own evidence; what this card does is make the distinction *available*, and its test pins the pump's current behaviour (a refused frame still counts as a clear vote) so the next card starts from a measured baseline instead of an assumption.

**Two boundaries, stated rather than claimed:** `.degenerateInner` is kept because the detector checks it, but with the default thresholds the bar-share guard fires first, so the case is **not reachable** through the public configuration and the test does not claim it. `.unrepresentableRect` covers `NormalizedRect`'s own refusal, which the detector had folded into the same `nil`.

## Required surface (product-file patch, no new file)

`files/TapCropDetector.patched.swift` replaces `Sources/GorAVPlaybackCore/TapCropDetector.swift` (base `files/TapCropDetector.base.swift`, `648d03d4`, 235 lines; patched `5cf5b3cd648c7058ab80a6e9b0feedc8e21f91d928c17834237d38318097ecce`, 303 lines). It adds:

1. `public enum TapCropDetector.CropDetectionRefusal: Equatable, Sendable, CustomStringConvertible` with `.invalidConfig`, `.noBars`, `.barShareTooLarge(topBottom:)`, `.degenerateInner(width:height:)`, `.innerTooSmall(width:height:)`, `.darkFrame(meanLuma:)` and `.unrepresentableRect`.
2. `public static func TapCropDetector.refusal(_:config:) -> CropDetectionRefusal?`.
3. An internal `analyze(_:config:)` that runs the bar scan and every guard once; `detect` and `refusal` both read it.

**The config guard stays first**, exactly where the detector had it: an invalid config may carry a stride below 1, so the scan must not run before `isValid`. The card's test proves it by polling with `sampleStride: 0`.

## The consumer (rule 50/52)

`call site: TapCropDetector.swift:86 (consumer: `detect`, which now asks `analyze`) and :200 (consumer: `CropDetectionPump.poll`, whose nil branch is what the refusal explains)`.

This is a **product-file patch**, not a new file.

## Tests

`files/CROPDET-tests.swift` (sha256 `494174d52e560d9b8b0360ce5acd8a4e66796f51c80ab6f2b543786b88f4faf1`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: a frame with no bars refuses with `.noBars`; an invalid config refuses as such and a stride of zero never reaches the scan; a letterboxed frame yields a suggestion and no refusal; a tall bar share is named; a wide bar share is named; an inner region below the remain share is named with its numbers; a dark frame is its own refusal; the refusal is nil exactly when a suggestion exists; the accepted suggestion keeps its rect and confidence; the refusal's own text names its subject; the pump still counts a refused frame as a clear vote.

## Base

**Base red by construction: at least one diagnostic** (`CropDetectionRefusal` and `refusal(_:config:)` do not exist at the base). Its text is whatever the run prints. `TapCropDetector`, `detect`, `LumaPlane`, `BorderScanConfig` and `CropDetectionPump` exist at the base and must not appear as missing.

## Run

The module has subdirectories (`Sources/GorAVPlaybackCore/CaptureStats/`), so the module build must reach them (desk rule 55).

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVNativeProbeKit -lGorAVCore $XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/*/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC CROPDET-tests.swift -o .build/297-tests
LD_LIBRARY_PATH=.build ./.build/297-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=11`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
