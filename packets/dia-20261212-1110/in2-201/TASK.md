# in2-201 - OBS-F01, OBS-F02: the presented frame size is published, and its absence carries a reason

Block dia-20261212-1110. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `7e9446b5` (shipped main). The anchor file `HostTransform.swift` has blob `[product blob]` at that ref, the same blob it has in the `5d90e4a7` export the anchors were read from - measured at both refs, not assumed.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 8 of `BACKLOG-IN2TINCT.md`'s 15:33 refill, from the architect's missing-fields table `docs/OBS-MISSING-FIELDS-2026-12-11.tsv` (rows `OBS-F01`, `OBS-F02`). Measured at the base:

- `Sources/GorAVPlaybackCore/HostTransform.swift`, 4,427 B, 80 lines, blob `[product blob]`, sha256 `7d9e3f3f355689d6...`
- `EffectiveVideoGeometry` `:56-64` already carries `frameWidth`/`frameHeight` `:57` as two `Int`s, next to `drawableWidth`/`drawableHeight` `:58` and the on-screen `rect` `:59`
- the session publishes that geometry as one optional: `Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift` (152,393 B, 2,789 lines, blob `[product blob]`), `:174-175`, documented as "nil before the first presented frame"
- grep across the export: no `PresentedFrameSize`, no `presentedFrameSize`

So the size exists only as two non-optional `Int`s inside a geometry that exists, and the absence is one `nil` covering three different situations - not yet presented, never on this source, and values that are not usable - with only the first documented. A caller cannot tell them apart.

## The rule this card pins

**A size, or the reason there is none.** The report is either a validated size or a named absence: `.beforeFirstPresentedFrame`, `.audioOnlySource`, `.degenerateFrameSize(width:height:)`. An audio-only source never presents a frame, so it wins over every other input - a stale "presented" flag cannot turn it into a size, and the coded size is never substituted for the display size. A non-positive dimension is refused with the values it carried rather than published as a size of zero.

**The module's existing vocabulary is respected, not reused.** `LabMusicEngineMode.audioOnly` (`LabMusicMode.swift:19-21`) is a presentation mode derived from the track inventory, which is a different fact from "this source has no video track at all"; the absence below is its own case and that enum is neither reused nor edited.

`HostTransform.swift` is carried in the card as the reference the report is built against and is **not edited**.

## Required surface

New file `Sources/GorAVPlaybackCore/PresentedFrameSize.swift`:

1. `public struct PresentedFrameSize: Equatable, Sendable` with `width`, `height` (`Int`) and a **failable** public initialiser that returns nil unless both are positive.
2. `public enum PresentedFrameSizeAbsence: Error, Equatable, Sendable, CustomStringConvertible` with exactly three cases: `.beforeFirstPresentedFrame`, `.audioOnlySource`, `.degenerateFrameSize(width:height:)`; `description` names the reason and, for the degenerate case, the values.
3. `public enum PresentedFrameSizeReport: Equatable, Sendable` with `.present(PresentedFrameSize)` / `.absent(PresentedFrameSizeAbsence)`, plus `public var size: PresentedFrameSize?` (nil on an absence) and `public var absence: PresentedFrameSizeAbsence?` (nil on a size).
4. `public func presentedFrameSizeReport(hasVideoTrack:hasPresentedFrame:frameWidth:frameHeight:) -> PresentedFrameSizeReport`, deciding in this order: no video track -> `.audioOnlySource`; not yet presented -> `.beforeFirstPresentedFrame`; unusable dimensions -> `.degenerateFrameSize`; otherwise `.present`.
5. `public func presentedFrameSizeReport(from geometry: EffectiveVideoGeometry) -> PresentedFrameSizeReport`, reading the frame dimensions and **not** the drawable dimensions.

## Tests

`files/FRAMESIZE-tests.swift`, **twelve** checks, no loop, `ALL_CHECKS_PASS n=12`:
S1 no frame presented yet, S2 an audio-only source, S3 a stale presented flag cannot beat audio-only, S4 a zero width refused by name with its values, S5 a negative height refused by name, S6 a real frame reports its exact size, S7 `size` is nil on an absence, S8 `absence` is nil on a size, S9 each description names its reason and the degenerate one names its values, S10 a geometry maps to its size, S11 the published size is the frame's and not the drawable's, S12 the size type cannot be built with a non-positive dimension and can with 1x1.

**Note for the lab:** `VideoRect` has no public initialiser, so S10/S11 build their geometry through the module's own `effectiveVideoRect(...)` instead of a fabricated rect. That is the module's public path, not a shortcut.

**Desk check, measured (rule 64):** `PresentedFrameSize.swift` **and** `HostTransform.swift` compiled together on Linux Swift 6.0.3 - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`. The reference file is in the module, so the report is proven against the real `EffectiveVideoGeometry`. The lab still runs the full-module recipe; the desk's run proves these two files, not the module.

## Base

`5d90e4a7` with the new file absent. **Predicted base red:** every check naming `PresentedFrameSize`, `PresentedFrameSizeReport`, `PresentedFrameSizeAbsence` or `presentedFrameSizeReport` fails to compile, and **nothing that exists at the base** - `HostTransform`, `VideoRect`, `EffectiveVideoGeometry`, `effectiveVideoRect`, `effectiveVideoGeometry`, `LabMusicEngineMode` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       FRAMESIZE-tests.swift -o .build/201-tests
LD_LIBRARY_PATH=.build ./.build/201-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `OBS-F01` and `OBS-F02` naming both rows.

**No `NOT_RUN (macOS)` line on this card:** the whole surface is pure arithmetic on values, measured on Linux. The session exposure in `GorAVEmbeddedSession.swift` is cited as the base's own doc, not edited, and not required by the acceptance.
