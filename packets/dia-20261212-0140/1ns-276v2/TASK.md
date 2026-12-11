# 1ns-276 v2 - a degenerate frame dimension is refused, not clamped to 1

Block dia-20261212-0140. Module: GorAVMetalPresenter (call sites) + GorAVPlaybackCore (the rule and its test). Size M1. Base pin: gorav `5d90e4a7` for the presenter, `1351be55` for the core.

**Re-cut of 1ns-276.** The original added a new file (`PresentedRectReading.swift`) beside the tree and was never landed (rule 52). The owner's measurement then found the real defect, and it is a clamp in the product: `MetalPresenter.swift:513` and `:1482` both wrap the frame size in `max(1, ...)`, so a zero frame dimension never reaches `effectiveVideoRect`'s guard (`HostTransform.swift:68`: `guard drawableW > 0, drawableH > 0, frameW > 0, frameH > 0`). A degenerate frame is silently turned into a 1x1 rect - a size nobody measured - instead of being refused.

## The rule this card pins

**A clamp is the silent form of a refusal.** The function the presenter calls already refuses a non-positive frame dimension; the two call sites make sure it never sees one. Removing the clamp is the whole change: a zero frame dimension now returns `nil` from the same guard that has always refused a zero drawable, and the presenter's geometry callback returns `nil` instead of a fabricated rect.

S3 and S4 exist to keep the old behaviour visible: `max(1, 0)` produces a rect, and that rect has a size nobody measured. The test asserts both, so the defect is pinned rather than described.

## Required surface (product-file patch, two lines)

`files/MetalPresenter.patched.swift` replaces `Sources/GorAVMetalPresenter/core/MetalPresenter.swift` (base sha256 `a2adba08d6a6be7604cda329e3f9853c7403158e712386a7ccfceb64902b9edc`, 1522 lines; patched `9f84fe8cf0f8663d879e0ccca43d12e1b5c2969c68fa43e51dd72d48688616c5`). Two expressions change, nothing else:

- `:513` `frameW:max(1,Int((Double(f.width)*crop.width).rounded())),frameH:max(1,...)` → the same expressions **without** `max(1, ...)`.
- `:1482` the same two arguments in `effectiveVideo()`, same change.

## The consumer (rule 50/52)

`call site: MetalPresenter.swift:513 (consumer: `effectiveVideoRect`'s guard) and MetalPresenter.swift:1482 (`effectiveVideoGeometry`'s guard)`; the rule itself is `HostTransform.swift:68`.

## Tests

`files/RECT-tests.swift` compiles against **GorAVPlaybackCore** (Linux), because the guard and the rect are there: **eleven** checks executed, no loop, `ALL_CHECKS_PASS n=11`. Zero frame width refused; zero frame height refused; the old clamp produced a rect; that rect has an unmeasured size; zero drawable refused; a valid frame still gets its rect; the unclamped expression equals the direct call; a zero frame size reaches the guard unclamped; a negative frame width refused; the geometry reading refuses the same input; geometry and rect agree on a valid frame.

## Base

Base for the test is `1351be55`'s `HostTransform.swift`; **at least one diagnostic is expected and its text is whatever the run prints** (no packet in this chain predicts diagnostic text any more). `effectiveVideoRect`, `effectiveVideoGeometry`, `HostTransform` and `VideoRect` exist at the base and must not appear as missing.

The presenter file cannot be compiled on Linux: it is Darwin-only (`AppKit`/Metal). **The presenter patch is type-checked by the Darwin recipe** (`GorAVMetalPresenter` is in it as of `c347d79d`), and the test proves the rule it now relies on.

## Run

Core test (Linux or Darwin), standing recipe:

```
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC RECT-tests.swift -o .build/276-tests
LD_LIBRARY_PATH=.build ./.build/276-tests
```

Presenter type check (Darwin): build `GorAVMetalPresenter` with the recipe line added at `c347d79d`.

## Definition of done

`PACKAGED: compiled, 11 checks pass` for the core test **and** a Darwin compile of `GorAVMetalPresenter` with the patched file, before the word packaged is used. `LANDED` only when both files are in gorav main. LEDGER: `patch: MetalPresenter.swift:513` and `:1482`, `call site: MetalPresenter.swift:513 (consumer) and HostTransform.swift:68 (the guard)`.

No policy row: both files are already in the policy (rule 53).
