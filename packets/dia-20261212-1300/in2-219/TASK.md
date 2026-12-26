# in2-219 - the presenter can see the pixel aspect, and today's framing does not move

Block dia-20261212-1300. Module: GorAVPlaybackCore (the facts), call site `GorAVMetalPresenter`. Size M1. Base pin: gorav `7e9446b5`.

Provenance: owner decision 2026-12-12 12:58, option (2) - carry the inventory's aspect to where the presenter can read it, **without** changing framing. Full run requested by architect block dia-20261207-1415; no pilot hold.

## Base, by reference (no whole-file copies in this packet)

| path | lines | git blob | measured |
|---|---|---|---|
| `Sources/GorAVMetalPresenter/core/MetalPresenter.swift` | 1,522 | `[product blob]` | 87,602 B at `7e9446b5` |
| `Sources/GorAVFFmpegAdapter/MediaInventory.swift` | 245 | `[product blob]` | 12,090 B at `7e9446b5` |

`DisplaySize.swift` (the display-size rule this card builds on) is on the bridge at `ca0ab33d` and is **not** re-carried here.

## Why this row, measured

`MetalPresenter.swift:513` and `:1482` build the geometry as `frameW: max(1,Int((Double(f.width)*crop.width).rounded()))` - the frame's own size, with **no aspect term in either call**. The pixel aspect lives in the FFmpeg adapter's inventory (`MediaInventory.swift:232`, `pixelAspect: Double?`, with its origin at `:233`), and the presenter never sees it. `GorAVEmbeddedSession.swift` does not build the geometry either; it only carries the result (`:175`).

So the presenter cannot read the one fact that decides whether the frame it reports is the size it shows. That is the defect this card removes - **and only that**: the framing itself does not move here.

## What this card does, and what it refuses to do

**It carries the facts.** `PresenterSourceFacts` holds the coded size, the nullable aspect and the aspect's origin - the three things the inventory has and the presenter needs.

**It does not change framing.** `presenterFrameSize` returns exactly what the presenter passes today (the coded size), for every aspect, and the tests assert that over five aspects including `nil`. `presenterDisplaySize` returns what a flip would pass instead. `presenterFlipWouldChangeFraming` names the exact set of sources whose framing would change - the decision, as a value, without taking it.

**The flip is one call.** After this card the change is `presenterFrameSize(facts)` -> `presenterDisplaySize(facts)` and nothing else, so option (1) stops being "which module carries the aspect" and becomes a switch. If it were still a data-flow question after this card, this card would have been cut wrong.

## Call site (fenced, applied by the lab)

`Sources/GorAVMetalPresenter/core/MetalPresenter.swift`, at the two geometry calls (`:513`, `:1482`) - additive:

```swift
// The facts the framing decision needs, built once where the presenter has them. `inventory` is the
// adapter's ActiveVideoInventory; `pixelAspect` is nullable and its origin says where it came from.
let presenterFacts = PresenterSourceFacts(codedWidth: f.width, codedHeight: f.height,
                                          pixelAspect: inventory?.pixelAspect,
                                          pixelAspectOrigin: inventory?.pixelAspectOrigin?.rawValue)
let frameSize = presenterFrameSize(presenterFacts)   // unchanged: the coded size
```

The two call sites then pass `frameSize.width` / `frameSize.height` where they pass the frame size today. Nothing else changes, and the value is identical to today's expression while the aspect is unused.

## Claims, and which of them this card can prove (the split, stated)

1. **The facts carry the aspect and its origin, and an absent aspect stays absent** (not filled with 1). **Proven on Linux**: `ALL_CHECKS_PASS n=14`, zero `^FAIL`.
2. **Today's framing does not move** - `presenterFrameSize` is the coded size for `nil`, `0.5`, `1.0`, `2.0` and `4.0`, and equals what the presenter passes today. **Proven on Linux**, same run (S3, S4, S14).
3. **The flip is a single call and its effect is named** - `presenterDisplaySize` gives 1440x576 for a 720x576 source at aspect 2, refuses when the aspect is absent, and `presenterFlipWouldChangeFraming` is true only for sources whose framing would actually change. **Proven on Linux**, same run (S5-S11).
4. **The call site inside `MetalPresenter.swift`** - the fenced block above. **NOT_RUN (desk)**, and the reason is measured: `GorAVMetalPresenter` is a macOS target (AppKit/Metal), so it does not build on the desk box. This row covers **claim 4 only**.

## Required surface

New file `Sources/GorAVPlaybackCore/PresenterSourceFacts.swift`:

1. `public struct PresenterSourceFacts: Equatable, Sendable` with `codedWidth`, `codedHeight`, `pixelAspect: Double?`, `pixelAspectOrigin: String?`.
2. `public func presenterFrameSize(_:) -> (width: Int, height: Int)` - today's size, the coded size.
3. `public func presenterDisplaySize(_:) -> Result<DisplaySize, DisplaySizeRefusal>`.
4. `public func presenterFlipWouldChangeFraming(_:) -> Bool`.

## Tests

`files/PRESENTERFACTS-tests.swift`, **fourteen** checks, `ALL_CHECKS_PASS n=14`: S1 facts carry aspect and origin, S2 an absent aspect stays absent, S3 today's size is the coded size for an anamorphic source, S4 and for a square-pixel one, S5 the display size is 1440x576 at aspect 2, S6 an absent aspect refuses rather than substituting, S7 square pixels agree exactly, S8 the flip changes framing for an anamorphic source, S9 not for a square-pixel one, S10 not when the aspect is unknown, S11 a zero aspect refuses and the flip predicate stays false, S12 value semantics, S13 the origin survives, S14 today's size is the coded size across five aspects.

**Desk check, measured:** `PresenterSourceFacts.swift` + `DisplaySize.swift` on Linux Swift **6.0.3** - module build exit 0, runner build exit 0 (no warnings), run exit 0, `ALL_CHECKS_PASS n=14`, zero `^FAIL`.

## Name check, run before the cut

`sh docs/bridge/precut-file-check.sh PresenterSourceFacts.swift PRESENTERFACTS-tests.swift` -> `free`, `free`, exit 0. Rule 71.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `PresenterSourceFacts`, `presenterFrameSize`, `presenterDisplaySize` or `presenterFlipWouldChangeFraming` fails to compile, and **nothing that exists at the base** - `EffectiveVideoGeometry`, `effectiveVideoGeometry`, `DisplaySize` - may appear missing.

## Definition of done

Return the new file whole, the test file whole, the presenter building the facts at both geometry calls, and the run log with `ALL_CHECKS_PASS n=14`, plus one LEDGER line for the presenter-aspect row.
