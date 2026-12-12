# 1ns-288 - a refused uniform payload says which fields are wrong

Block dia-20261212-0340. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/FrameUniformABI.swift` sha256 `4a179d6eea3fabe5608983eac586b38cb3e1fb3229b9fb34ed70028d7ee3abaf` (117 lines).

**This card is in a module the standing three-module recipe already builds**, so its compile check needs no new recipe line - unlike the subtitle cards.

## Why this row

`FrameUniformABI.valid(_:)` at `:54` answers a bare `Bool` after eighteen conditions in one expression. A presenter that refuses a frame knows only that *something* was wrong: "invalid payload" costs a bisect, and two readers comparing refusals cannot agree on what differed.

## The rule this card pins

**A refused payload names the fields that failed, in declaration order, once each.** `invalidFields(_:)` returns `[FrameUniformField]` - empty for a good payload - and a field that breaks two rules appears **once**, because a list meant for comparison must be stable. `valid(_:)` is **not changed**: it stays the fast boolean the hot path calls, so the new reading is additive.

## Required surface (product-file patch, no new file)

`files/FrameUniformABI.patched.swift` replaces `Sources/GorAVPlaybackCore/FrameUniformABI.swift` (base `files/FrameUniformABI.base.swift`, `4a179d6e`, 117 lines; patched `418bf28fbb1d8ee65565d85c3b786b50752d693b089b94f22dbe96d9a5eca19f`, 163 lines). It adds:

1. `public enum FrameUniformField: String, CaseIterable, Equatable, Sendable` - nineteen cases naming the payload's fields, plus `cropExtentX`, `cropExtentY` and `hostTransform` for the three rules that are about a pair of fields or the transform.
2. `public static func invalidFields(_ u: FrameUniforms) -> [FrameUniformField]` - every rule `valid` applies, appended in declaration order and de-duplicated by first appearance.

`valid` and every other declaration are untouched.

## The consumer (rule 50/52)

`call site: FrameUniformABI.swift:54 (consumer: `valid(_:)`, which the boundary uses) and StageGeometry.swift:59 (consumer: `StageColorAdmission.identity`, which refuses `.invalidPayload` on it)`.

## Tests

`files/UNIFORM-tests.swift` (sha256 `011e48f9af65028fafcd5123c9c67759afe319aff061c3fbbd161c8369730da6`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: a good payload reports nothing; a zero frame width; a negative frame height; an unknown fit token; a non-zero reserved word; an unknown flag bit; an out-of-table curve id; saturation outside the band; a crop past the edge; an out-of-range transform; a field failing twice reported once.

## Base

**Base red by construction: at least one diagnostic** (`FrameUniformField`, `invalidFields` do not exist at the base). Its text is whatever the run prints. `FrameUniformABI.valid`, `FrameUniforms`, `FitID` and `HostTransform` exist at the base and must not appear as missing.

## Run

```
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC UNIFORM-tests.swift -o .build/288-tests
LD_LIBRARY_PATH=.build ./.build/288-tests
```

## Definition of done

`PACKAGED: compiled, 11 checks pass`; `LANDED` only when the patched file is in gorav main. LEDGER: `patch: FrameUniformABI.swift:54`, `call site: FrameUniformABI.swift:54 and StageGeometry.swift:59`. No policy row (rule 53).
