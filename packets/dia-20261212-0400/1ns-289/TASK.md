# 1ns-289 - the host transform's six-fault `nil` becomes three named refusals

Block dia-20261212-0400. Module: GorAVPlaybackCore (in the standing three-module recipe, so no new recipe line). Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/HostTransform.swift` sha256 `7d9e3f3f355689d6f1e558f1a14c5d096c931ba02ca3d5dbfa712f19bddd2d49` (80 lines).

## Why this row

`HostTransform.init?(panX:panY:log2Zoom:)` at `:20` answers `nil` for **six** different faults: any of the three values non-finite, a pan beyond `maxAbsPan` (16), a zoom exponent beyond `maxAbsLog2Zoom` (8). A host that refuses to apply a gesture can only say "the transform was refused", and two hosts comparing notes cannot tell a broken gesture from an over-pan.

## The rule this card pins

**Each fault keeps its own name**, and the order is the initialiser's own order: finiteness first, then the pan bounds, then the zoom bound - so a value that breaks two rules is reported by the rule that rejects it first, which is what S8 pins. The accepted path **delegates to the failable initialiser**, so the reading and the initialiser can never disagree (S10 checks both directions, three accepts and three rejects).

## Required surface (product-file patch, no new file)

`files/HostTransform.patched.swift` replaces `Sources/GorAVPlaybackCore/HostTransform.swift` (base `files/HostTransform.base.swift`, `7d9e3f3f`, 80 lines; patched `8a82f9173bb6323f7d2a48fea852ced7ee324b7af4bc15e4483ce754a1fce3c1`, 128 lines). It adds:

1. `public enum HostTransformRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.nonFinite(panX:panY:log2Zoom:)`, `.panOutOfRange(panX:panY:)`, `.zoomOutOfRange(log2Zoom:)`.
2. `public extension HostTransform { static func reading(panX:panY:log2Zoom:) -> Result<HostTransform, HostTransformRefusal> }`.

The initialiser, `identity`, `zoom` and every other declaration are untouched.

## The consumer (rule 50/52)

`call site: HostTransform.swift:37 (consumer: `hostTransformQuad`, which turns an accepted transform into the presenter's quad) and :20 (producer: the failable initialiser whose nil this replaces)`.

S11 proves the accepted transform is one the quad accepts and that its zoom is what the exponent says.

## Tests

`files/TRANSFORM-tests.swift` (sha256 `99ed07b48d2f017eca7156eae0db258ac8db111f581b0fffc12183226ef814c3`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: identity accepted; the pan bound inside; past the pan bound refused; the zoom bound inside; past it refused; a non-finite pan; a NaN zoom; finiteness reported before the bounds; the refusal names the field; the reading agrees with the initialiser both ways; the accepted transform feeds the quad.

## Base

**Base red by construction: at least one diagnostic** (`HostTransformRefusal`, `reading` do not exist at the base). Its text is whatever the run prints. `HostTransform`, `identity`, `zoom`, `maxAbsPan`, `maxAbsLog2Zoom` and `hostTransformQuad` exist at the base and must not appear as missing.

## Run

```
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC TRANSFORM-tests.swift -o .build/289-tests
LD_LIBRARY_PATH=.build ./.build/289-tests
```

## Definition of done

`PACKAGED: compiled, 11 checks pass`; `LANDED` only when the patched file is in gorav main. LEDGER: `patch: HostTransform.swift:20`, `call site: HostTransform.swift:37`. No policy row (rule 53).
