# 1ns-270 - seek-preroll-skipped: a product-native reading on its own surface, outside ObservationProperty

Block dia-20261211-1452. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55` (pristine - no chain).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## The ruling this card implements

`1ns-B20`, the architect table's `OBS-P01`, product-native - and the desk held the row rather than cutting it, because it raised a question the row could not answer for itself. **The architect's ruling, through main:** `ObservationProperty` **stays mpv-only**. Its contract at `ObservationSurface.swift:21-23` tells every reader that the raw values are mpv property names, so a product-native name in that enum would silently change what the enum promises to all of its readers. **A product-native reading gets its own typed surface outside the enum.** This card is that surface's first member, and it is deliberately the smallest one: one namespace, one property, one reading.

## Where the anchor file is, and the one-minute race behind it

At 14:51 the desk looked for the session file in the `0040` export and **it was not there** - that export carried only `Sources/GorAVPlaybackCore` and `Sources/GorAVMetalPresenter`. The architect's message naming that path arrived while the commit that puts the file there was still in flight; **it landed at `1d2a6579`** ("export 5d90e4a7: the embedded-session file the export was missing") and is on main now. Read from that commit:

```
packets/dia-20261211-0040/gorav-5d90e4a7-playback-render/Sources/GorAVEmbeddedShell/GorAVEmbeddedSession.swift
2,789 lines, sha256 813693cca26906dea2bfd782fef1c3a1493e696c62a312d3f1f2dd9837e80e82
:221  public var seekPrerollSkipped: Int?
:2440     s.seekPrerollSkipped = decoder?.seekPrerollSkipped
:217-220  "nil while no decoder exists - honest absence"
```

**The desk had already read the same bytes** in the three `dia-20261210-1150` copies (`in2-174`, `1ns-202`, `in2-168`), all sha256 `813693cc...`, so the architect's figure and the desk's read agree and the card does not depend on a path that appeared a minute later. The architect table names `:222`; both copies the desk read have `:221`, and the card pins the line it read.

**The session file is not part of this card's build** - it is `GorAVEmbeddedShell`, outside the `GorAVPlaybackCore` closure - so it is referenced by path and sha rather than carried, and nothing in this card touches it.

## Required surface

New file `Sources/GorAVPlaybackCore/ProductSurfaceReading.swift`:

1. `public enum ProductSurfaceProperty: String, CaseIterable, Sendable` with **exactly one case**, `seekPrerollSkipped = "seek-preroll-skipped"`, documented as **the product-native namespace**: names the product reports that mpv does not have. It is not, and must never become, a member of `ObservationProperty`.
2. `public enum SeekPrerollSkippedReading: Equatable, Sendable` with exactly two cases: `.noDecoder` and `.skipped(Int)`.
3. `public enum SeekPrerollSkippedRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly one case: `.negative(reported: Int)`, whose `description` names the count.
4. `public func seekPrerollSkippedReading(_ value: Int?) -> Result<SeekPrerollSkippedReading, SeekPrerollSkippedRefusal>`:
   - `nil` -> `.success(.noDecoder)` - **no decoder exists, which is absence, and the session's own comment says so**
   - `n >= 0` -> `.success(.skipped(n))` - **zero is a value here**: a decoder that skipped nothing is a measurement, not an absence
   - `n < 0` -> `.failure(.negative(reported: n))` - a skip count cannot be below zero

**Do not touch `ObservationSurface.swift`.** It is reference only in this packet, and its twenty-case surface must stay exactly twenty cases; the test asserts that.

## Tests

`files/PREROLL-tests.swift`, **twelve** top-level `check(...)` statements (S1-S12), no loop. S1 absence, S2 the measured zero, S3 a real count, S4 the negative refusal, S5 `Int.max`, S6 the product property's name, S7 the namespace holds one case so far, **S8 the two namespaces are disjoint** - no product-native raw value may ever equal an mpv one - **S9 the mpv surface is unchanged at twenty cases**, S10 equal inputs, S11 **absence differs from a measured zero**, S12 the refusal names the count.

S8 and S9 are the card's real content: they are what stops a later card from quietly putting a product name into the mpv enum, which is the failure the ruling exists to prevent.

The run must print `ALL_CHECKS_PASS n=12`; a zero-check green is refused by the runner's own `n=0` exit 1. The count is derived from the file before any run and is not adjusted after it.

## Base

Base is `1351be55` **pristine**: `ObservationSurface.swift` as `files/ObservationSurface.swift` (sha256 `0c7a3bec`, 163 lines, twenty cases), no `ProductSurfaceReading.swift`.

**Predicted base red, per rule 39:** `seekPrerollSkippedReading` on the checks that call it, `ProductSurfaceProperty` on S6-S8, and `SeekPrerollSkippedReading`/`SeekPrerollSkippedRefusal` where the tests construct them. **`ObservationProperty` exists at the base and must not appear as missing** - if it does, the base was built wrong.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       PREROLL-tests.swift -o .build/270-tests
LD_LIBRARY_PATH=.build ./.build/270-tests
```

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=12`, and a LEDGER line for `OBS-P01`. The gor call-site diff is NOT_RUN on macOS and is marked so; publishing the reading at the session's own point is out of scope and is not claimed.

## Return

Whole changed files, whole test file, the base export you started from, and a README naming the run commands and their output. Secret scan as in every card of this block.
