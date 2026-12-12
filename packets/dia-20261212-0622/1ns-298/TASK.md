# 1ns-298 - a frame the detector could not evaluate abstains, and uncertainty never becomes a full frame

Block dia-20261212-0622. Module: GorAVPlaybackCore. Size M1. **Chained**: base pin is gorav `1351be55` **with 1ns-297 applied**, `Sources/GorAVPlaybackCore/TapCropDetector.swift` sha256 `5cf5b3cd648c7058ab80a6e9b0feedc8e21f91d928c17834237d38318097ecce` (303 lines), because this card changes the pump that 297 taught to name its refusals.

## Why this row

`CropDetectionPump.poll` counts every refused frame as "no bars on this frame: one clear vote", and after `requiredAgreement` such votes it emits a `.full` suggestion. 1ns-297 made the reason available; this card acts on it, and it follows two rules of the owner's that the desk has been holding all night:

- **"Karanlik kareler hicbir yone oy vermez"** - a frame we could not evaluate is not evidence of bars and not evidence of no bars. It is **no evidence**, so it must not vote.
- **"Vazgecen crop kabul edilemez" / "guvenli varsayilan, oynatma ortasinda sicrama yok"** - so the answer to uncertainty is **not** a full frame either. If the valid votes fall below the pump's threshold, the pump **keeps the crop it already emitted**.

## The rule this card pins

**Uncertainty abstains, and abstention never jumps.** A frame refused for any reason other than `.noBars` increments a visible `abstained` counter and returns nothing: it is neither a detection nor a clear vote, and it does not disturb a pending run - exactly as a missing frame already behaves. The clear-vote path is unchanged for `.noBars` frames.

## Required surface (product-file patch, no new file)

`files/TapCropDetector.patched.swift` replaces `Sources/GorAVPlaybackCore/TapCropDetector.swift` (base `files/TapCropDetector.base.swift`, `5cf5b3cd`, 303 lines; patched `e7c4867638c27f3aaaefbc52f181aabe30258fe7850271950783a8792915c2d5`, 321 lines). It:

1. adds `public var abstained` to `CropDetectionPump.Counters`;
2. splits 297's suggestion tail into an internal `suggestion(_:_:config:)` so the pump can analyse a frame **once** and still get both the reason and the suggestion (`detect` keeps its signature and delegates);
3. makes `poll` abstain on any refusal other than `.noBars`.

## The consumer (rule 50/52)

`call site: TapCropDetector.swift:200 (consumer: `CropDetectionPump.poll`, whose nil branch was the defect) and the `abstained` counter it increments, which is the only way a caller can see that a frame was evaluated and refused`.

This is a **product-file patch** on top of 297, not a new file.

## Tests

`files/ABSTAIN-tests.swift` (sha256 `4661de0e102bb548dabee5aff1daaf675b3f4b7c585d71048b11c8ccc74ebe69`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`, and the two rules are proven separately: a no-bars frame still casts a clear vote; a frame refused for a broken config abstains instead; abstentions are counted apart from suppression; abstentions alone never emit; a dark frame abstains rather than clearing; **a stable crop survives an abstention run with no full-frame jump**; abstentions do not pre-pay a clear; an abstention does not disturb a pending detection run; an abstained frame is seen but not detected; an abstaining poll returns nothing; and the pump's abstain set is exactly the detector's refusal set.

## Base

**Base red by construction: at least one diagnostic** (`abstained` and `suggestion(_:_:config:)` do not exist at the base). Its text is whatever the run prints. `CropDetectionPump`, `poll`, `Counters`, `CropDetectionRefusal` and `refusal` exist at the base and must not appear as missing.

## Run

The module has subdirectories (`Sources/GorAVPlaybackCore/CaptureStats/`), so the module build must reach them (desk rule 55).

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVNativeProbeKit -lGorAVCore $XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/*/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC ABSTAIN-tests.swift -o .build/298-tests
LD_LIBRARY_PATH=.build ./.build/298-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=11`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
