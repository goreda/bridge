# 1ns-293 - a format field that is not usable says which way it is not usable

Block dia-20261212-0500. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/LabYtdlpAdapter.swift` sha256 `dc04b472b9feb7e36d8b3596e3d60f81b6f719a91221eab96c290a9af66c3217` (243 lines).

## Why this row

`LabYtdlp.has(_:_:)` at `:145` answers `false` for **four** different reasons - the key is not in the format, the value is `NSNull`, the value is the empty string, or the value is the literal string `"none"` - and `true` for everything else. Its consumers are the format selection itself: `video(_:)` at `:189`, `auds` at `:192`, `muxed` at `:195` and `vonly` at `:196`. A selection that drops a format can only say it was not usable, so a resolved stream that came out wrong cannot be told apart from a resolved stream where yt-dlp wrote `"none"` on purpose.

## The rule this card pins

**Each reason keeps its own name** - `.missing`, `.null`, `.emptyString`, `.noneToken`, `.present` - and **only `.present` is usable**. The boolean the selection has always used stays exactly as it was: `has(_:_:)` is unchanged in signature and now asks the reading, so no call site changes and the selection behaves identically.

## Required surface (product-file patch, no new file)

`files/LabYtdlpAdapter.patched.swift` replaces `Sources/GorAVPlaybackCore/LabYtdlpAdapter.swift` (base `files/LabYtdlpAdapter.base.swift`, `dc04b472`, 243 lines; patched `cc2699dd745a9cfa318e6e68b81ee3cc197fea9c6cf4296668e96ec8df01391a`, 264 lines). It adds:

1. `public enum LabYtdlp.LabYtdlpPresence: String, Equatable, Sendable, CustomStringConvertible` with `.missing`, `.null`, `.emptyString`, `.noneToken`, `.present`, an `isUsable` that is true only for `.present`, and a description that states the reason.
2. `public static func LabYtdlp.presence(_ f: Format, _ k: String) -> LabYtdlpPresence`.

`has(_:_:)` becomes `presence(f, k).isUsable`. Nothing else in the file changes: `height`, `num`, `scoped`, `resolveFormats`, the redaction and the cap are untouched.

## The consumer (rule 50/52)

`call site: LabYtdlpAdapter.swift:145 (producer: `has`, which now asks the reading) and :189, :192, :195, :196 (consumers: `video(_:)`, `auds`, `muxed`, `vonly` - the four filters that decide which format is chosen)`.

This is a **product-file patch**, not a new file, and every consumer is in the shipping tree.

## Tests

`files/PRESENCE-tests.swift` (sha256 `9c517a07fd765c5977e7f5ae4e472bfb20f8fdf25abbb227c06b3761919576ca`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: an absent key is missing; a null is its own answer; an empty string is its own answer; the literal `none` is its own answer and is not an empty string; a codec name is present; a number is present; every not-usable spelling (null, empty, `none`) makes a format video-only so audio is chosen separately, while a real codec keeps it muxed and winning on height; the five answers read differently and `none` says so; a `none` acodec is not a muxed format; a null acodec is not one either; a real acodec still wins on height.

## Base

**Base red by construction: at least one diagnostic** (`LabYtdlpPresence` and `presence` do not exist at the base). Its text is whatever the run prints. `LabYtdlp`, `has`, `resolveFormats`, `Resolved` and `Format` exist at the base and must not appear as missing.

## Run

The module has subdirectories (`Sources/GorAVPlaybackCore/CaptureStats/`), so the module build must reach them even though this card's own file is at the module root (desk rule 55).

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVNativeProbeKit -lGorAVCore $XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/*/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC PRESENCE-tests.swift -o .build/293-tests
LD_LIBRARY_PATH=.build ./.build/293-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=11`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
