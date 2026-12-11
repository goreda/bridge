# 1ns-276 v3 - a degenerate geometry input is a named refusal, and the clamp that hid it goes

Block dia-20261212-0140. Modules: GorAVPlaybackCore (the reading) + GorAVMetalPresenter (the call sites). Size M1. Base pin: gorav `1adfb549` (the tree ops compiles); the desk's copy of `HostTransform.swift` is `7d9e3f3f` (1351be55, 80 lines) and the addition is **append-only**, so it applies whatever the current file's length.

## Why v3 exists

**v2 was not packaged, and the owner's reason is the right one:** its core test passed on the base tree too (base `1351be55` green at `n=11`, current `1adfb549` green at `n=11`). A test that does not go red on the base proves nothing about the card - it is a decoy. The card's change lived only in the presenter, which Linux cannot compile, so nothing in the packet discriminated the change.

v3 fixes the shape, not the wording: the rule moves **into the core** as a product-file addition (`HostTransform.swift`), the presenter calls it, and the test reads that addition - so the base is red by construction.

## The rule this card pins

**A degenerate geometry input is a named refusal, and the refusal lists every bad input in declaration order** - `drawableWidth`, `drawableHeight`, `frameWidth`, `frameHeight`. `effectiveVideoRect` answers `nil`, which says "no rect" and nothing else; a caller debugging a black frame needs to know which input was zero. **The rect is not recomputed**: a valid geometry delegates to `effectiveVideoRect`, so the reading cannot drift from the function the presenter has always used.

And the defect this card removes: `MetalPresenter.swift:513` and `:1482` wrap the frame size in `max(1, ...)`, so a zero frame dimension never reaches the guard at all. **A clamp is the silent form of a refusal.**

## Required surface (two product-file patches, no new file)

1. `files/HostTransform.patched.swift` replaces `Sources/GorAVPlaybackCore/HostTransform.swift` (base `files/HostTransform.base.swift`, sha256 `7d9e3f3f355689d6f1e558f1a14c5d096c931ba02ca3d5dbfa712f19bddd2d49`, 80 lines; patched `84e3d60a282d0007b52e5cd2ab4a87b9727c109c66896aa7b05466c2b983e47b`, 123 lines). It **appends** three declarations:
   - `public enum GeometryInput: String, Equatable, Sendable, CaseIterable` - exactly the four inputs, in declaration order;
   - `public enum PresentedRectRefusal: Error, Equatable, Sendable, CustomStringConvertible` - `.degenerate(inputs: [GeometryInput])`, described by name;
   - `public func readPresentedRect(drawableW:drawableH:frameW:frameH:_:) -> Result<VideoRect, PresentedRectRefusal>` - collects every non-positive input in declaration order, refuses with the list, otherwise delegates to `effectiveVideoRect`.
2. `files/MetalPresenter.patched.swift` replaces `Sources/GorAVMetalPresenter/core/MetalPresenter.swift` (base `a2adba08`, 1522 lines; patched `a294f7f0`). Two call sites: `:513` and `:1482` drop `max(1, ...)` and call `readPresentedRect`; on refusal they return `nil`, and the refusal now exists for whoever reports it.

## The consumer (rule 50/52)

`call site: MetalPresenter.swift:513 and :1482 (consumers: the presenter's geometry callback and effectiveVideo())`, `patch: HostTransform.swift:68 (the guard the reading delegates to)`.

## Tests

`files/RECT-tests.swift`, **eleven** checks executed, no loop, `ALL_CHECKS_PASS n=11`. It reads `readPresentedRect`, `GeometryInput` and `PresentedRectRefusal`, so **the base tree cannot compile it** - that is the point of v3.

## Base

**Base red, by construction: at least one diagnostic** (`readPresentedRect` does not exist at the base). Its text is whatever the run prints; no packet in this chain predicts diagnostic text. `effectiveVideoRect`, `effectiveVideoGeometry`, `HostTransform`, `VideoRect` and `HostTransform.identity` exist at the base and must not appear as missing.

## Run

```
# core test (Linux or Darwin)
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC RECT-tests.swift -o .build/276-tests
LD_LIBRARY_PATH=.build ./.build/276-tests
# presenter type check (Darwin only, recipe line c347d79d)
```

## Definition of done

Both runs before the word packaged: core test **red on base, `ALL_CHECKS_PASS n=11` patched**, and `GorAVMetalPresenter` **rc 0 on Darwin** with the patched file. `LANDED` only when both files are in gorav main. LEDGER: `patch: HostTransform.swift:68`, `call site: MetalPresenter.swift:513 (consumer) and :1482`.

No policy row: both files are already in the policy (rule 53).
