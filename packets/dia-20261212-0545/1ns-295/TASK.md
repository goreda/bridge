# 1ns-295 - a picture rect that cannot be measured says which way it does not fit

Block dia-20261212-0545. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/PhotonSourceMeasurement.swift` sha256 `cc9c3cc0d796ce591d0b6d51655323387b3faf6cbe08cdc80d54914dadb16c22` (69 lines).

## Why this row

`PhotonPictureRect.valid(width:height:)` at `:16` answers one `Bool` for **seven** rules - a negative origin on either axis, a width or height below the 7-pixel minimum, and a rect that runs past the frame on either axis - and its only consumer, `PhotonSourceMeasurementReference.measure` at `:44`, throws `PhotonV4Error.invalid("decoded luma")` for the rect, the frame dimensions **and** the luma buffer in one guard. A measurement that refuses a rect therefore reads exactly like one that refuses a luma buffer of the wrong size, and the 7-pixel minimum appears nowhere in the message.

## The rule this card pins

**Each rect fault keeps its own name, in the order the predicate has always applied the rules** - the origin, then the minimum size, then the frame fit - so a rect that breaks three rules is reported by all three, once each. `valid(width:height:)` keeps its name and its meaning and becomes `faults(width:height:).isEmpty`, and the minimum is a named constant instead of a literal 7 in the middle of a boolean.

**One behaviour change, stated:** a rect that fails now throws `PhotonV4Error.invalid("picture rect: <fault>; <fault>")` instead of `invalid("decoded luma")`. The error type, the frame and luma checks and the measurement itself are unchanged; a bad luma buffer still says `decoded luma`.

## Required surface (product-file patch, no new file)

`files/PhotonSourceMeasurement.patched.swift` replaces `Sources/GorAVPlaybackCore/PhotonSourceMeasurement.swift` (base `files/PhotonSourceMeasurement.base.swift`, `cc9c3cc0`, 69 lines; patched `fc911af4dc1817c5d408c0f12c1f51d216aa8967dc32985e14aa644e690dc004`, 109 lines). It adds:

1. `public enum PhotonRectFault: Equatable, Sendable, CustomStringConvertible` with `.negativeOrigin(x:y:)`, `.tooSmall(width:height:minimum:)` and `.exceedsFrame(width:height:frameWidth:frameHeight:)`, each with its own readable text.
2. `public extension PhotonPictureRect { static let minimumMeasurementSide = 7; func faults(width:height:) -> [PhotonRectFault] }`.

`valid(width:height:)` delegates; `measure` checks the frame and luma first and the rect second, so the two refusals are distinguishable.

## The consumer (rule 50/52)

`call site: PhotonSourceMeasurement.swift:16 (producer: `valid`, which now asks the reading) and :44 (consumer: `PhotonSourceMeasurementReference.measure`, which is the only caller and now names the rect fault)`.

This is a **product-file patch**, not a new file.

## Tests

`files/RECT-tests.swift` (sha256 `c0cffb5621fcee2bde5a9d82e50f4be998cddbe07bea14f6de154ed10dc5025a`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: a fitting rect reports nothing and `valid` agrees; a negative origin is its own fault; a rect narrower than the minimum names the minimum; exactly the minimum is accepted; a rect past the right edge does not fit; one past the bottom edge does not fit either; an origin past the frame is a fit fault and not a negative one; three faults are listed once each in order; a bad rect and a bad luma buffer read differently; a good rect still measures; the fault's own text names its subject.

## Base

**Base red by construction: at least one diagnostic** (`PhotonRectFault` and `faults(width:height:)` do not exist at the base). Its text is whatever the run prints. `PhotonPictureRect`, `valid`, `PhotonSourceMeasurementReference.measure` and `PhotonV4Error` exist at the base and must not appear as missing.

## Run

The module has subdirectories (`Sources/GorAVPlaybackCore/CaptureStats/`), so the module build must reach them (desk rule 55).

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVNativeProbeKit -lGorAVCore $XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/*/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC RECT-tests.swift -o .build/295-tests
LD_LIBRARY_PATH=.build ./.build/295-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=11`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
