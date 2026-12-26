# in2-211 - OVERLAY-UNREACHED: the overlay seam's refusal order is typed, and so is the fact that no product path reaches it

Block dia-20261212-1210. Module: GorAVPlaybackCore (the decision), call site `GorAVMetalPresenter`. Size M1. Base pin: gorav `7e9446b5` (shipped main).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Row `OVERLAY-UNREACHED`, rank 4 of `IN2-REFILL-r1-2026-12-12.tsv`.

## Why this row

Measured at the pin, `Sources/GorAVMetalPresenter/core/MetalPresenter.swift` - **87,602 B, 1,522 lines, git blob sha1 `[product blob]`**:

- `showOverlay(_ overlay: PresenterOverlay) -> PresentOutcome` at **`:1314`**, `@MainActor @discardableResult`
- its body is three statements: `guard !closed` -> `.sealed` at **`:1315`**, `guard let ml = view.metalLayer` -> `.noDrawable` at **`:1316`**, then the render call at `:1317`
- the doc at `:1310-1312` says an invalid or stale overlay is `.overlayRefused` and **the base frame is NOT silently presented bare**
- the only caller is the CLI check (`Sources/GorAVMetalPresenter/cli/MetalCheck.swift`); the refill's absence proof is that `showOverlay` has exactly two occurrences in the tree, the definition and that file

**Consumer, and what a user sees wrong:** two facts are true at once and neither is visible from the signature. The seam refuses in a fixed order, and **no product path reaches it** - so an overlay cannot appear in the app at all, and nothing in the API says so. A viewer who asks for an overlay gets the plain frame with no reason given, and the presenter's own telemetry cannot distinguish "unreachable" from "refused".

## The rule this card pins

**One decision, in the presenter's order, and a reachability answer that can be false.** The decision is `.present` or `.refused(sealed | noDrawable | staleOverlay)`, judged closed-then-drawable-then-identity, so a caller with several broken conditions gets the same first answer the presenter gives, and a stale overlay is refused rather than presenting the base frame bare. The call site does not change the decision: the CLI sees exactly what a product path would.

Reachability is computed from the call sites that exist: **one `.product` caller makes the seam reachable, and an empty set does not** - a seam nobody calls cannot show anything. On the shipped set, `[.cliCheck]`, the answer is `false`, which is this row's defect stated as a value instead of a paragraph.

The presenter is carried as reference and is **not edited**; no product call site is added here (that is app work, macOS-only).

## Required surface

New file `Sources/GorAVPlaybackCore/OverlaySeam.swift`:

1. `public enum OverlayCallSite: String, Equatable, Sendable, CaseIterable` with `product`, `cliCheck`.
2. `public struct OverlaySeamRequest: Equatable, Sendable` with `callSite`, `isClosed`, `hasDrawable`, `overlayIdentityIsCurrent`.
3. `public enum OverlaySeamRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.sealed`, `.noDrawable`, `.staleOverlay`; descriptions name each.
4. `public enum OverlaySeamDecision: Equatable, Sendable` with `.present` / `.refused(...)` and a `refusal` accessor.
5. `public func overlaySeamDecision(_:) -> OverlaySeamDecision` and `public func overlaySeamIsReachable(callSites:) -> Bool`.

## Tests

`files/OVERLAYSEAM-tests.swift`, **twelve** checks, `ALL_CHECKS_PASS n=12`:
S1 a healthy request presents, S2 closed refuses sealed, S3 no drawable refuses, S4 a stale identity refuses, S5 with several broken the first in the order is named, S6 drawable outranks identity, S7 the shipped CLI-only set is unreachable, S8 one product call site makes it reachable, S9 an empty set is unreachable, S10 the call site does not change the decision, S11 every refusal names itself, S12 the refusal accessor agrees with the case.

**Desk check, measured:** `OverlaySeam.swift` alone on Linux Swift **6.0.3** - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`, zero `^FAIL`.

**And the limit:** the row is `desk_compilable NO (Metal and AppKit)`, so the **call-site acceptance is the lab's macOS build, not a desk number**. That row is `NOT_RUN (macOS)` and it means **not accepted**: this card is accepted for its Linux part only.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `overlaySeamDecision`, `overlaySeamIsReachable`, `OverlaySeamRequest`, `OverlaySeamDecision`, `OverlaySeamRefusal` or `OverlayCallSite` fails to compile, and **nothing that exists at the base** - `MetalPresenter.showOverlay` and its two guards - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       OVERLAYSEAM-tests.swift -o .build/211-tests
LD_LIBRARY_PATH=.build ./.build/211-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, the product call site that reaches the seam (and the reachability line that goes from false to true), and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `OVERLAY-UNREACHED`.

**One row on this card is `NOT_RUN (macOS)`** (the call site), as stated above.
