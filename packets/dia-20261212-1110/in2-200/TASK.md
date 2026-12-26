# in2-200 - PROP-video-params-aspect, PROP-keepaspect, PROP-keepaspect-window: one typed window-aspect plan, and an impossible fit is refused

Block dia-20261212-1110. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `7e9446b5` (shipped main). The anchor file `WindowModePlan.swift` has blob `[product blob]` at that ref, the same blob it has in the `5d90e4a7` export the anchors were read from - measured at both refs, not assumed.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 10 of `BACKLOG-IN2TINCT.md`. The module owns the window geometry and has no aspect in it, so the app carries a literal. Measured at the base:

- `Sources/GorAVPlaybackCore/WindowModePlan.swift`, 8,349 B, 173 lines, blob `[product blob]`, sha256 `34ae95ec28c8e6d8...`
- that file carries `WindowFrame`, `WindowMode`, `WindowModeRefusal`, `WindowModeDecision`, `PipSize` and `WindowModeState`, and `PipSize.fit` already refuses a fit whose dimension rounds to zero at `1e-3`
- grep across the export: **no aspect anywhere** - no `keepaspect`, no `video-params/aspect`, no ratio type

So the three rows have nowhere to land, and the rule they share is one function.

## The rule this card pins

**One plan, three rows, and an impossible fit is named.** `keepaspect=no` fills the box and ignores the ratio - that is what the row means, and the plan says so rather than pretending to fit. `keepaspect=yes` fits the ratio inside the box; `keepaspect-window=yes` then shrinks the window to the content so nothing letterboxes, and `keepaspect-window=no` keeps the box and letterboxes the content inside it. A ratio whose fit rounds a dimension to zero is **refused** at the module's own `1e-3` rounding, exactly as `PipSize.fit` already refuses it - a sub-pixel sliver is not a window, and flooring it would invent a size.

## Required surface

New file `Sources/GorAVPlaybackCore/WindowAspectPlan.swift`:

1. `public struct AspectRatio: Equatable, Sendable` with `numerator`, `denominator` (`Int`), a public memberwise initialiser and `public var value: Double`.
2. `public enum AspectPlanRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly five cases: `.empty(field:)`, `.notARatio(field:reported:)`, `.zeroDenominator(reported:)`, `.degenerateWindow`, `.impossibleFit`. `description` names the field and the value where there is one.
3. `public func parseAspect(_ raw: String?) -> Result<AspectRatio, AspectPlanRefusal>`: absent or blank -> `.empty`; `16:9` -> that ratio; a bare decimal (`1.7778`) -> an equivalent ratio; a zero denominator -> `.zeroDenominator`; anything else -> `.notARatio` carrying what arrived.
4. `public struct AspectPlan: Equatable, Sendable` with `contentWidth`, `contentHeight`, `windowWidth`, `windowHeight`, `letterboxed: Bool` and a public memberwise initialiser.
5. `public func planAspect(aspect:keepAspect:keepAspectWindow:boxWidth:boxHeight:) -> Result<AspectPlan, AspectPlanRefusal>`: a non-finite or non-positive box -> `.degenerateWindow`; `keepAspect == false` -> the content fills the box, `letterboxed == false`; otherwise fit the ratio inside the box, round both dimensions to `1e-3`, refuse `.impossibleFit` if either rounds to zero, then `keepAspectWindow == true` -> the window is the content and nothing letterboxes, `false` -> the window is the box and `letterboxed` says whether the content fills it.

`WindowModePlan.swift` is reference only and is not edited.

## Tests

`files/ASPECT-tests.swift`, **twelve** checks, no loop, `ALL_CHECKS_PASS n=12`:
S1 absent ratio, S2 the `16:9` form, S3 the decimal form, S4 a zero denominator, S5 a non-ratio, S6 a degenerate box, S7 `keepaspect=no` fills the box, S8 `keepaspect=yes` letterboxes in the box, S9 `keepaspect-window=yes` makes the window follow the content, S10 an impossible fit refused, S11 a portrait ratio is height-bound and letterboxed, S12 the planned content ratio equals the reported ratio.

**Desk check, measured (rule 64):** the new file and the runner were compiled and run on Linux Swift 6.0.3 against a one-file module - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`. The lab still runs the full-module recipe; the desk's run proves the card's own files, not the module.

## Base

`5d90e4a7` with the new file absent. **Predicted base red:** every check naming `parseAspect`, `planAspect`, `AspectRatio`, `AspectPlan` or `AspectPlanRefusal` fails to compile, and **nothing that exists at the base** - `WindowFrame`, `WindowMode`, `WindowModeRefusal`, `WindowModeDecision`, `PipSize`, `WindowModeState` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       ASPECT-tests.swift -o .build/200-tests
LD_LIBRARY_PATH=.build ./.build/200-tests
```

## Definition of done

Return the new file whole, the test file whole, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `PROP-video-params-aspect`, `PROP-keepaspect` and `PROP-keepaspect-window` naming all three rows.

**One row on this card is `NOT_RUN (macOS)`:** applying the plan to the host window is AppKit work in `GorAVMacShell.WindowModeController`, and the desk's box cannot run it. The app-side **literal aspect** is grep-verifiable on Linux and is part of the Linux acceptance; the **application** of the plan is not. `NOT_RUN (macOS)` means **not accepted**: this card is accepted for its Linux part only, and the macOS row stays open until a Mac run exists.
