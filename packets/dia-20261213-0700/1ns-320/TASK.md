# 1ns-320 - the two configured subtitle margins become one inset of the safe rectangle, and a margin that eats the box is refused

**Acceptance, one sentence:** the configured `sub-margin-x` and `sub-margin-y` produce the safe rectangle the placement helper consumes - inset by the margin on both sides, origin carried, and inside the container it came from - and any margin pair that leaves no strictly positive area, or is negative or non-finite, is a typed refusal that carries the pair instead of a clamped box.

**This card is a delta, not a whole file.** `files/SubtitleMarginBox.delta.patch` adds one new file, `Sources/GorAVPlaybackCore/SubtitleMarginBox.swift`:

```
hunks=1 removed=0 added=72 outside_region=0
```

Base pinned by (ref, sha256, lines): `packets/dia-20261210-1405/1ns-222/files/base-SubtitleTypography.swift`, sha256 `1712349e805c0c78...`, **188 lines** - it carries `SafeRectangle` (the type this card produces) and `SubtitlePositionBounds.propose` (the consumer). Its own header states that it "introduces NO product default position or margin", which is exactly the seam this card fills.

## Why this row

`BACKLOG-1NS` rank 5: `CONF-global-sub-margin-x` (100) and `CONF-global-sub-margin-y` (5) are two LEDGER rows that land in one margin function, so they are one card. Both are `none`, and grep across the export finds no margin seam at all: the typography file refuses to invent one, and the placement helper takes a `SafeRectangle` from its caller as given. So today the configured margin has nowhere to enter, and a container smaller than twice the margin has no defined answer.

What the owner sees: where the subtitle block is allowed to sit on screen. A 100/5 margin that is configured but not applied, and a small window where the margins overlap, are both invisible today.

## Refusal -> condition

```
marginsConsumeBox(w,h)      the inset leaves no strictly positive area; never clamped
unusableMargin(x,y)         a negative or non-finite value, carried verbatim
degenerateContainer         the inset did not form a valid SafeRectangle inside the container
.success(inset)             minX/x + margin, width - 2x, and the container's own origin carried
```

## Wiring (rule 58)

`reachable but not wired by gor; consumer is the placement helper and the subtitle plan`. `SubtitleTypography.swift` and `SubtitlePositionBounds` are platform-free and Linux-tested; the AppKit side that measures the container and the block lives outside this module, so the app-side call site is **NOT_RUN on Linux** and named here rather than simulated.

## The run, measured in the desk's own box (rule 64)

```
toolchain: Swift 6.0.3 (swift-6.0.3-RELEASE), x86_64-unknown-linux-gnu, /tmp/swift/swift-6.0.3-RELEASE-ubuntu22.04
command:   swiftc base-SubtitleTypography.swift SubtitleMarginBox.swift main.swift -o t && ./t
result:    ALL_CHECKS_PASS n=14, rc 0
base run:  RED, and it is the red the card claims -
           main.swift:12:18: error: cannot find 'SubtitleMargins' in scope
```

The fourteen checks: the default margins inset the width by 2x100, the height by 2x5, start at the margin and end inside the container; zero margins leave the box unchanged; a container away from the origin keeps its offset; a margin that consumes the width and one that consumes the height are each refused as `marginsConsumeBox`; a negative and an infinite margin are not a `SubtitleMargins`, and the raw pair is refused as `unusableMargin` with both values carried; the defaults are mpv's 100 and 5; and the derived box composes with `SubtitlePositionBounds.propose` - a block at position 1 lands exactly on the margin box's bottom, and a block wider than the box is refused `blockTooWide`.

## Files

```
file: 71a55660e31bb17e... SubtitleMarginBox.swift        (the delta's result, byte-identical when the patch is applied)
file: 7914fe368506fb98... marginbox-tests-main.swift     (the card's own check, never copied into the tree)
basefile: 1712349e805c0c78... base-SubtitleTypography.swift (the pinned base above)
```

## LEDGER row

```
CONF-global-sub-margin-x / CONF-global-sub-margin-y	M1	the two configured margins as one inset of the safe rectangle, with named refusals	Sources/GorAVPlaybackCore/SubtitleMarginBox.swift	R2	code	1ns-320: `SubtitleMarginBox.safeRectangle` insets by the configured margin, carries the container's origin, refuses a box-eating or unusable margin by name, and composes with `SubtitlePositionBounds.propose`; app-side call site NOT_RUN on macOS; measured n=14 in the desk's box, base red
```
