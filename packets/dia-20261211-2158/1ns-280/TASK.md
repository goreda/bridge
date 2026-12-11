# 1ns-280 - `idle-active` names the state it reports: `false` is loaded, not absent and not playing

Block dia-20261211-2158. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Row B27 of `BACKLOG-1NS.md` (`PROP-idle-active`), from the round-290 refill of the surface's unread cases: `ObservationProperty.idleActive` (`ObservationSurface.swift:29`, sha256 `0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc`) is declared and no typed reader turns it into a state a caller can act on.

The flag says whether the player is **idle** - nothing loaded. So its `false` side means "something is loaded", which is a fact about the player, not an absence. And it is **not** the claim "playing": a paused file is loaded and not playing, and a case named `playing` would assert something the flag never said.

## The rule this card pins

**The case is named for the state the flag reports.** `true` is `.idle`, `false` is `.loaded`, an unpublished flag is `.unavailable` - three different answers, and the middle one is a value that must not be folded into either neighbour. A string, an int or a double in that slot is refused as the wrong shape rather than read as truthy: `1` is not `true`, and a reader that treats it as one has invented a coercion.

## Required surface

`files/IdleReading.swift`, carried whole, sha256 `1e8ee7879ca8e4e9f8ad3a53201784b8c415099aa493590425f4ded510647e3a`, placed at `Sources/GorAVPlaybackCore/IdleReading.swift`:

1. `public enum IdleState: Equatable, Sendable, CustomStringConvertible` - exactly `.idle` and `.loaded`, whose descriptions say "idle: nothing is loaded" and "loaded: a file is open, which is not the same as idle".
2. `public enum IdleRefusal: Error, Equatable, Sendable, CustomStringConvertible` - exactly `.unavailable(property:)` and `.wrongShape(property:)`; the unavailable description says it is not the same as a loaded file.
3. `public func readIdle(from store: ObservationStore, property: ObservationProperty) -> Result<IdleState, IdleRefusal>` - `.bool(true)` is `.idle`, `.bool(false)` is `.loaded`, `.none` is `.unavailable`, anything else is `.wrongShape`.

`files/ObservationSurface.swift` (`0c7a3bec`) is reference only and is not edited.

## Tests

`files/IDLE-tests.swift`, **eleven** top-level `check(...)` statements, no loop: `true` is idle; `false` is loaded; an unpublished flag is unavailable; idle differs from loaded; a string, an int, a double and a dictionary are each refused as the wrong shape (the int case states it is refused rather than treated as true); the loaded description does not claim playing; the unavailable description says it differs from a loaded file; a repeated `false` stays loaded. Run must print `ALL_CHECKS_PASS n=11`.

**Entry form and signature check (rules 46, 47):** `files/RECIPE-CONFORMANCE.txt` - exactly one `@main`, nothing after the last closing brace, 8 `readIdle` and 8 `publish` call sites matching their declarations, no zero-argument construction of a failable-init type: `RECIPE_CONFORMANCE_OK`. `files/RECIPE-CONFORMANCE-NEGATIVES.txt` shows the same check going red on the entry form 316 shipped and on `HostTransform()`.

## Base

`1351be55` with `IdleReading.swift` absent and nothing else changed. **Predicted base red, per rule 39, with the diagnostic named:** `readIdle`, `IdleState` and `IdleRefusal` as `cannot find ... in scope`. **`ObservationStore`, `ObservationProperty`, `ObservationValue`, `publish` and `read` exist at the base and must not appear as missing.**

## Run

The standing recipe (rule 42), unchanged and confirmed by execution on 1ns-274 and 1ns-276:

```
mkdir -p .build
XCC="-Xcc -fmodule-map-file=Sources/GorAVCAtomics/module.modulemap -Xcc -ISources/GorAVCAtomics"
swiftc -emit-module -emit-library -module-name GorAVCore -o .build/libGorAVCore.so \
       $XCC Sources/GorAVCore/*.swift
swiftc -emit-module -emit-library -module-name GorAVNativeProbeKit -o .build/libGorAVNativeProbeKit.so \
       -I .build -L .build -lGorAVCore $XCC Sources/GorAVNativeProbeKit/*.swift
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore -o .build/libGorAVPlaybackCore.so \
       -I .build -L .build -lGorAVCore -lGorAVNativeProbeKit $XCC Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC \
       IDLE-tests.swift -o .build/280-tests
LD_LIBRARY_PATH=.build ./.build/280-tests
```

## Definition of done

Return the run log with `ALL_CHECKS_PASS n=11`, the base compiler result separately, and a LEDGER line for `PROP-idle-active`. The implementation is carried: a return that changes it must say so and show the diff. The app-side call site is NOT_RUN on macOS and is marked so.
