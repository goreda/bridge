# in2-214 - MUSICMODE-NO-CONSUMER: the classifier reads the surface the shell already publishes

Block dia-20261212-1226. Module: GorAVPlaybackCore (the binding), call site `GorAVEmbeddedShell`. Size M1. Base pin: gorav `7e9446b5` (shipped main).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Row `MUSICMODE-NO-CONSUMER`, rank 7 of `IN2-REFILL-r1-2026-12-12.tsv`.

## Why this row, measured

At the pin, `Sources/GorAVPlaybackCore/LabMusicMode.swift` is **4,299 B, 93 lines, git blob `[product blob]`** - a complete classifier (`LabMusicModeSession`, `reset`, `setExplicitAudioOnly`, `setTrackInventory`, `evaluate`) whose header (`:1-5`) calls itself an "additive consumer seam".

**It has no consumer in the product, and that is a measurement, not an impression:** a code search of the shipped tree finds `LabMusicModeSession` in **exactly two files** - the file itself and the **archived** parity harness `archive/kits/b10-musicmode/parity/main.swift` - and `LabMusicPresentation` in **one**, the file itself. The type is shipped and correct and unreachable.

**But the thing it needs already exists.** `GorAVEmbeddedSession.swift` (`Sources/GorAVEmbeddedShell`, **152,506 B / 2,790 lines / blob `[product blob]`**) already walks the media inventory, builds `TrackSurfaceContainerTrack(index:kind:codec:language:title:isDefault:isAttachedPicture:)` at `:525-528`, and publishes `.trackSurfaceChanged(TrackSurfaceSnapshot?)` at `:138`. `TrackSurfaceSnapshot` (`Sources/GorAVPlaybackCore/TrackSurface.swift`, **30,240 B / 580 lines / blob `[product blob]`**) carries `trackList: [TrackListEntry]`, and a `TrackListEntry` carries `type` and `isAlbumArt`. Both numbers the classifier wants are already on the surface.

So this card does not invent a consumer: it connects an event that is already published to a classifier that already exists.

## The rule this card pins

**The pinned product rule lives in code, once.** The classifier's header (`:14-17`) tells callers to derive `nonAttachedVideoTracks` from `MediaInventory` by filtering attached pictures - a rule in prose, with no caller to obey it. `labMusicModeInventory(for:)` is that rule as one place: audio entries counted, video entries counted only when `!isAlbumArt`, subtitle entries counted for neither. `labMusicPresentation(for:)` classifies a snapshot with a fresh session, and `labMusicPresentation(for:session:)` classifies into a session the caller keeps, so the explicit toggle and the session generation survive across snapshots exactly as the C carrier keeps them.

**The call site publishes; it does not decide.** `GorAVEmbeddedSession` gains `musicModePresentation`, set where the surface is published and cleared where the surface is unavailable.

## Does this change product behaviour? Measured, and stated

**No existing behaviour changes.** The call site adds one published value and one assignment; **nothing in the shipped tree reads `musicModePresentation`** (the name is new in this card, so the reference count before it is zero by construction - verified by a code search before cutting). No screen, event stream, or decision reads it. If a later card wires it into a background choice, **that** is a behaviour change and needs its own decision - it is not this card.

## Claims, and which of them this card can prove (the split, stated)

1. **The inventory rule** - audio counted, attached pictures excluded from the video count, subtitles counted for neither. **Proven on Linux**: `ALL_CHECKS_PASS n=14`, zero `^FAIL`.
2. **The classifier's precedence through the binding** - explicit toggle wins, reset keeps the toggle and clears the inventory, the generation bumps, background follows the mode, the snapshot is not mutated. **Proven on Linux**, same run.
3. **The call site in `GorAVEmbeddedSession`** - the delta in `files/GorAVEmbeddedSession.music-mode.patch`. **NOT proven here**: the shell target needs AppKit/Metal and the FFmpeg adapter, neither of which is on the desk box. That is the `NOT_RUN` row below, and it covers **claim 3 only** - claims 1 and 2 are measured.

## Required surface

New file `Sources/GorAVPlaybackCore/LabMusicModeBinding.swift`:

1. `public struct LabMusicModeInventory: Equatable, Sendable` with `audioTracks`, `nonAttachedVideoTracks`, clamped at zero.
2. `public func labMusicModeInventory(for snapshot: TrackSurfaceSnapshot) -> LabMusicModeInventory`.
3. `public func labMusicPresentation(for snapshot: TrackSurfaceSnapshot) -> LabMusicPresentation`.
4. `public func labMusicPresentation(for snapshot: TrackSurfaceSnapshot, session: inout LabMusicModeSession) -> LabMusicPresentation`.

Call site: `files/GorAVEmbeddedSession.music-mode.patch`, against base `33de451f` - the property at `:496`, the assignment at `:553`, the clear at `:558`.

## Tests

`files/MUSICMODE-tests.swift`, **fourteen** checks, `ALL_CHECKS_PASS n=14`:
S1 audio with no video is audio-only, S2 audio plus a real video is video, S3 audio plus only an attached picture is audio-only, S4 video without audio is video, S5 album art next to a real video stays video, S6 subtitles count for neither, S7 an empty surface is video, S8 the explicit toggle wins, S9 reset keeps the toggle and clears the inventory, S10 the generation bumps and is visible, S11 the background follows the mode, S12 the binding does not mutate the snapshot, S13 the counted inventory matches the surface, S14 artwork availability stays false from this seam.

**Desk check, measured:** `LabMusicModeBinding.swift` + `LabMusicMode.swift` + `TrackSurface.swift` on Linux Swift **6.0.3** - module build exit 0, runner build exit 0 (no warnings), run exit 0, `ALL_CHECKS_PASS n=14`, zero `^FAIL`.

**`NOT_RUN (macOS)` - one row, one claim:** the call site, because `GorAVEmbeddedShell` needs AppKit/Metal and the FFmpeg adapter. It covers **claim 3 only**. It means **not accepted**: this card is accepted for claims 1 and 2.

## Seam or dead weight? The three measurements the row needs

1. **In the shipped tree:** yes - `Sources/GorAVPlaybackCore/LabMusicMode.swift`, blob `[product blob]`.
2. **Does it compile:** yes - it built in this card's module run (exit 0).
3. **Named in a delivery manifest:** no individual manifest names it; it ships as part of the `GorAVPlaybackCore` target directory, which is why it reaches a product without a caller.

So it is **shipped API with no reader**, not dead weight that never shipped. After this card it has one reader path (the shell publishes it) and still no decision that consumes it.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `labMusicModeInventory`, `labMusicPresentation` or `LabMusicModeInventory` fails to compile, and **nothing that exists at the base** - `LabMusicModeSession`, `evaluate`, `TrackSurfaceSnapshot`, `TrackListEntry` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -parse-as-library -module-name GorAVPlaybackCore \
       -emit-module-path .build/GorAVPlaybackCore.swiftmodule \
       -o .build/libGorAVPlaybackCore.so \
       Sources/GorAVPlaybackCore/LabMusicModeBinding.swift \
       Sources/GorAVPlaybackCore/LabMusicMode.swift \
       Sources/GorAVPlaybackCore/TrackSurface.swift
swiftc -I .build -L .build -lGorAVPlaybackCore MUSICMODE-tests.swift -o .build/214-tests
LD_LIBRARY_PATH=.build ./.build/214-tests
```

## Definition of done

Return the new file whole, the test file whole, the shell publishing the presentation, and the run log with `ALL_CHECKS_PASS n=14`, plus one LEDGER line for `MUSICMODE-NO-CONSUMER`.
