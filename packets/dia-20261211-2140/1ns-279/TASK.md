# 1ns-279 - `hwdec-current` is a fact, not an absence: `no` means off, not "no answer"

Block dia-20261211-2140. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Row B32 of `BACKLOG-1NS.md`, from the round-290 refill of the surface's unread cases: `ObservationProperty.hwdecCurrent` (`ObservationSurface.swift:41`, sha256 `0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc`) is declared and **nothing reads it**.

mpv reports the active hardware decoder in `hwdec-current`, and the token `no` there means hardware decoding is **off** - a decision the player made, not a missing answer. Reading `no` as `.unavailable` tells a caller "ask again later" about a question already answered; reading it as a decoder named `no` invents a decoder.

## The rule this card pins

**`no` is off, and off is a fact.** It is a successful reading, never a refusal and never an absence. "No value yet" (no video stream open) is `.unavailable`, which is a different answer to a different question. The off token is **exactly `no`, lower case** - mpv's own token - so any other non-empty string is a decoder name, including `No`. An **empty string is neither**: it is a named refusal, because a caller must not be told "off" by an empty field.

## Required surface

`files/HardwareDecodeReading.swift`, carried whole, sha256 `77233afd4ea7d4c56c7952305aac111f28d57921b7d5a60a62a6a7886040ed26`, placed at `Sources/GorAVPlaybackCore/HardwareDecodeReading.swift`:

1. `public enum HardwareDecodeState: Equatable, Sendable` - exactly `.off` and `.decoder(String)`.
2. `public enum HardwareDecodeRefusal: Error, Equatable, Sendable, CustomStringConvertible` - exactly `.unavailable(property:)`, `.wrongShape(property:)`, `.emptyName(property:)`; descriptions name the property, and the unavailable one says it is not the same as hardware decoding being off.
3. `public func readHardwareDecode(from store: ObservationStore, property: ObservationProperty) -> Result<HardwareDecodeState, HardwareDecodeRefusal>` - `.none` is unavailable, `.string("no")` is `.off`, any other non-empty string is `.decoder`, `""` is `.emptyName`, and every non-string shape is `.wrongShape`.

**This reading does not carry a shape vocabulary of its own.** It needs one thing from a value - whether it is a string - so its refusal says that and nothing more: a second vocabulary beside the surface's would be a place for the two to disagree.

`files/ObservationSurface.swift` (`0c7a3bec`) is reference only and is not edited.

## Tests

`files/HDEC-tests.swift`, **eleven** top-level `check(...)` statements, no loop: `no` reads as off; a decoder name is carried; an empty string is refused; an absent property is unavailable and not off; off differs from a decoder named `no`; a bool, an int and a dictionary are each refused as the wrong shape; `No` is a decoder name because the off token is exact; the unavailable description says it differs from off; off is a successful reading. Run must print `ALL_CHECKS_PASS n=11`.

**Entry form and signature check (rules 46, 47):** `files/RECIPE-CONFORMANCE.txt` - exactly one `@main`, nothing after the last closing brace, 9 `readHardwareDecode` and 8 `publish` call sites matching their declarations, no zero-argument construction of a failable-init type: `RECIPE_CONFORMANCE_OK`. `files/RECIPE-CONFORMANCE-NEGATIVES.txt` shows the same check going red on the entry form 316 shipped and on `HostTransform()`.

## Base

`1351be55` with `HardwareDecodeReading.swift` absent and nothing else changed. **Predicted base red, per rule 39, with the diagnostic named:** `readHardwareDecode`, `HardwareDecodeState` and `HardwareDecodeRefusal` as `cannot find ... in scope`. **`ObservationStore`, `ObservationProperty`, `ObservationValue`, `publish` and `read` exist at the base and must not appear as missing.**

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
       HDEC-tests.swift -o .build/279-tests
LD_LIBRARY_PATH=.build ./.build/279-tests
```

## Definition of done

Return the run log with `ALL_CHECKS_PASS n=11`, the base compiler result separately, and a LEDGER line for `PROP-hwdec-current`. The implementation is carried: a return that changes it must say so and show the diff. The app-side call site is NOT_RUN on macOS and is marked so.
