> **Renumbered 2026-12-19 05:45 +03: this card was cut as `1ns-326` at `packets/dia-20261219-0445/1ns-326/` and never reached the
> bridge; the automatic feed issued `1ns-326` for a different card (`docs/feed/specs/1ns-326/`), which landed
> first. The owner's ruling is that the desk keeps the 3xx block and the feed moves to 4xx, so this card is
> `1ns-331`. Nothing else changed: same base, same patched file, same checks.

card=331  base=d6b73622  lines=18  sites=1  files=1  hunks=1  revision=r1  gates=linux

# 1ns-326: render target admission names the cause it refuses

`RendererTargetSize.init?` answers `nil` for five different causes - a non-positive maximum, a non-positive width,
a non-positive height, a width past the maximum, a height past the maximum - and its only caller cannot tell them
apart. The caller is `MetalRenderer.swift:2116`, and what it does with the `nil` is the defect:

    guard let target = RendererTargetSize(width: drawable.texture.width,
                                          height: drawable.texture.height,
                                          maximumSide: SurfaceContract.maxTextureSide) else {
        ...
        countersAdd { $0.noDrawableEvents += 1 }
        return .noDrawable
    }

A drawable that **exists and was refused** - a window resized past `maxTextureSide` (16384), or a zero-sized
texture - is counted in `noDrawableEvents` and reported as `.noDrawable`, the same bucket as "there was no drawable
this frame". Two different faults with different causes and different fixes read as one number, and the counter is
the only thing a HUD or a run log can see.

## Why this is a card and not a style note

The refusal already has a defined home in this module: `AspectFit.fit` next to it returns
`Result<AspectFit, AspectFitRefusal>` with the field and the value carried, for exactly this reason. The target-size
admission is the same boundary and kept the `nil`.

## Consumer, measured

`RendererTargetSize` appears at one place in the 21-file module: its own file and `core/MetalRenderer.swift:2116`
(`grep -rn 'RendererTargetSize' Sources/GorAVMetalPresenter/`). `SurfaceContract.maxTextureSide` is `16384`
(`core/SurfaceContract.swift:321`), and it is the value the call site passes.

## Base, verified

`Sources/GorAVMetalPresenter/core/RendererTargetSize.swift`, 18 lines, 650 bytes,
sha256 `d6b73622f8c5487cbaf90c46a892ce653be833928abf0586b5522b265bd52a41`,
blob `5ecf2bcf28725fc5eabcc0a3ab48ba9d928fec01`, at gorav main `7a353238743367701e7d84fc97eee1791b5d6ffe`
(`snapshots/main-bytes/gorav-7a3532387-modules/FILES.tsv`, 21 files, every one hashed against its blob at that ref).

## The delta

```
hunks=1  added=49  removed=4  patched_sha256 849c8b49734d9309074e2eca9f72e912791fc0a087a6ff053075f5b159fee7ff
patched lines=55  patched bytes=2897
```

- `RendererTargetSize.Refusal: Error, Equatable, Sendable, CustomStringConvertible` with `Field` (`width`,
  `height`, `maximumSide`), `nonPositive(field:value:)` and `exceedsMaximum(field:value:maximum:)`.
- `static func admit(width:height:maximumSide:) -> Result<RendererTargetSize, Refusal>` names the cause. The
  order is fixed and stated: maximum side, then width, then height, so a target wrong on both axes answers the
  same way on every run instead of depending on the order inside a compound `guard`.
- `init?` keeps its signature and answers `nil` exactly when `admit` fails. A private `init(width:height:)` gives
  `admit` a construction path that cannot fail.
- The file stays pure Swift with no imports beyond the standard library, so the boundary is exercised off-Mac.

## What this card does not do

It does not touch the call site. Counting a refused target separately from a missing drawable changes a counter in
`MetalRenderer` and a return value in the present path, and that is a macOS-only change the desk cannot run. It is
the next card in this family, and it needs the refusal this one adds; the call site is named here so that card can
be cut without a new survey.

## The checks

`files/Sources/run/TARGETSIZE-tests.swift`, 106 lines, sha256
`e870cdd54fef3340cd7e15aec0db66469d005ea82c0cc47d878ba83728250ed7`, **n=11**:

| # | What it proves |
| --- | --- |
| S1 | the ordinary target is admitted with both dimensions carried |
| S2 | a zero width names the width |
| S3 | a negative height names the height |
| S4 | a non-positive maximum is its own cause |
| S5 | a width past the maximum carries the value and the maximum |
| S6 | a height past the maximum, same shape |
| S7 | a target wrong on both axes names the width, every run |
| S8 | a side exactly at the maximum is admitted |
| S9 | one past the boundary is refused, with the maximum carried |
| S10 | the preserved `init?` answers `nil` for all five refusals and a value for both successes |
| S11 | the refusal prints the field and the value, so a log line can carry it |

## Build and run, one command

    cd files && swift run run

Expected: eleven `PASS` lines, `TARGETSIZE CHECKS n=11 failures=0`, then `ALL_CHECKS_PASS n=11`, exit 0. On the base
file the run does not compile, because `admit` and `Refusal` do not exist there; that is the red proof and it is
stated as an expectation, not as a measurement.

## Evidence at the desk

**NOT_RUN.** No Swift toolchain on any seat this desk can reach. The base and patched files were produced by a
script that asserted the base sha256 before editing and then diffed the result: 49 added lines, 4 removed, and the
4 removed lines are the old compound guard and its two assignments. That is a reading of the bytes, not a run.

## Return

`returns/1ns-331/` on goreda/bridge. Claim time is the lab's to record on the card's first line.
