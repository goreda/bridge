# in2-202 - OBS-F01, OBS-F02: a refused video-geometry input names the field that failed

Block dia-20261212-1110. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `7e9446b5` (shipped main). The anchor file `HostTransform.swift` has blob `[product blob]` at that ref, the same blob it has in the `5d90e4a7` export the anchors were read from - measured at both refs, not assumed.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 9 of `BACKLOG-IN2TINCT.md`'s 15:33 refill, from the architect's missing-fields table `docs/OBS-MISSING-FIELDS-2026-12-11.tsv` (rows `OBS-F01`, `OBS-F02`). Measured at the base:

- `Sources/GorAVPlaybackCore/HostTransform.swift`, 4,427 B, 80 lines, blob `[product blob]`, sha256 `7d9e3f3f355689d6...`
- `effectiveVideoRect` `:67-75` refuses four inputs with one guard, `:68`: `guard drawableW > 0, drawableH > 0, frameW > 0, frameH > 0 else { return nil }`
- `effectiveVideoGeometry` `:77-80` propagates the same `nil` at `:78`

So a caller holding the `nil` cannot tell which of the four values was unusable. That is the same one-nil-for-many-reasons shape the frame-size card (in2-201) fixed on the absence side; this card fixes it on the input side.

## The rule this card pins

**A refusal names its field.** The checked path judges the four inputs in declaration order - `drawableWidth`, `drawableHeight`, `frameWidth`, `frameHeight` - and refuses with `.nonPositive(field:value:)`, carrying the field and the value. With several bad fields the first in that order is named, so the answer is stable rather than depending on guard order inside someone else's expression. The boundary is `> 0`, not `> 1`: a 1x1 frame in a 1x1 drawable is usable.

**No re-implementation.** Once the four inputs are known good, the checked path calls the module's own `effectiveVideoRect` / `effectiveVideoGeometry`, so the rect a caller gets is bit-identical to the plain path - including under a pan/zoom transform. `HostTransform.swift` is carried as the reference and is **not edited**.

**One branch the tests cannot reach, stated.** After the four inputs are positive, `effectiveVideoRect` cannot return nil, so the checked path's final `else` is unreachable by construction. It exists so the signature has no nil hole, it returns a typed refusal rather than crashing, and **no check claims to cover it**.

## Required surface

New file `Sources/GorAVPlaybackCore/VideoGeometryRefusal.swift`:

1. `public enum VideoGeometryField: String, Equatable, Sendable, CaseIterable` with exactly `drawableWidth`, `drawableHeight`, `frameWidth`, `frameHeight`.
2. `public enum VideoGeometryRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly one case `.nonPositive(field: VideoGeometryField, value: Int)`; `description` names the field and the value.
3. `public func checkedVideoRect(drawableW:drawableH:frameW:frameH:_:) -> Result<VideoRect, VideoGeometryRefusal>`.
4. `public func checkedVideoGeometry(drawableW:drawableH:frameW:frameH:_:) -> Result<EffectiveVideoGeometry, VideoGeometryRefusal>`.

## Tests

`files/GEOMREF-tests.swift`, **twelve** checks, no loop, `ALL_CHECKS_PASS n=12`:
S1 a good input returns exactly the plain path's rect, S2 a zero drawable width names `drawableWidth`, S3 a negative drawable height names `drawableHeight` with its value, S4 a zero frame width names `frameWidth`, S5 a zero frame height names `frameHeight`, S6 with all four bad the first field is named, S7 the description names field and value, S8 the checked geometry carries all four dimensions, S9 the checked geometry refuses a bad frame size by field, S10 the boundary is `> 0` (1x1 succeeds), S11 a pan/zoom transform shows no drift against the plain path, S12 two different fields are two different refusals.

**Desk check, measured (rule 64):** `VideoGeometryRefusal.swift` **and** `HostTransform.swift` compiled together on Linux Swift 6.0.3 - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`. The lab still runs the full-module recipe; the desk's run proves these two files, not the module.

## Base

`5d90e4a7` with the new file absent. **Predicted base red:** every check naming `VideoGeometryField`, `VideoGeometryRefusal`, `checkedVideoRect` or `checkedVideoGeometry` fails to compile, and **nothing that exists at the base** - `HostTransform`, `VideoRect`, `EffectiveVideoGeometry`, `effectiveVideoRect`, `effectiveVideoGeometry` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       GEOMREF-tests.swift -o .build/202-tests
LD_LIBRARY_PATH=.build ./.build/202-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `OBS-F01` and `OBS-F02` naming both rows.

**No `NOT_RUN (macOS)` line on this card:** the surface is pure arithmetic on values, measured on Linux.
