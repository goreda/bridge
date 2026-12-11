# 1ns-268 - audio-ring-drops: the ring's refused frames as a typed reading, and the receipt gets the public initialiser its readers need

Block dia-20261211-1448. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55` (**pristine - this card does not chain on another card's return**).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 11 of the backlog (`1ns-B21`), the architect table's `OBS-P02`, product-native. The audio ring already counts what it refuses, and nothing reads those counts into a typed answer: 0 hits for `audioRingDrops`/`AudioRingDrops` over 119 files.

**The vocabulary is the module's own and the card adds no counter:** `PCMRingReceipt` at `SPSC.swift:142` with thirteen public stored properties, produced by `snapshotReceipt(generation:)` at `:306`, with `bytesPerFrame = 4` at `:163`. Its own field comments are the rules: `droppedBytes` counts frame drops **and** refused partial tails byte-exactly (`:146`), `partialTailDrops` is a count of refused 1-3 byte tails and **not** frames (`:147`), `droppedFrames` at `:149`, `underrunFrames` at `:151`.

**Absence is a real state here:** `Lane0Contract.swift:97` carries `var stoppedReceipt: PCMRingReceipt?` - nil while the first session runs, or after a terminal failure that retained evidence in place.

## Required surface

1. **`Sources/GorAVPlaybackCore/SPSC.swift`: one additive change.** `PCMRingReceipt` has thirteen public stored properties and **no public initialiser** - its memberwise init is internal, so a reader's test in a separate module cannot build a fixture, and a caller outside the module cannot either. Add a `public init` taking the thirteen fields in declaration order. **No behaviour changes, no field changes, no defaults invented.**

2. **New file `Sources/GorAVPlaybackCore/AudioRingDropsReading.swift`:**

   - `public enum AudioRingDropsReading: Equatable, Sendable` with exactly two cases: `.unavailable` and `.counts(droppedFrames: UInt64, droppedBytes: UInt64, partialTailDrops: UInt64, underrunFrames: UInt64)`.
   - `public enum AudioRingDropsRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly one case: `.inconsistentReceipt(droppedFrames: UInt64, droppedBytes: UInt64)`. `description` names the field and both numbers.
   - `public func audioRingDrops(_ receipt: PCMRingReceipt?) -> Result<AudioRingDropsReading, AudioRingDropsRefusal>`:
     - `nil` -> `.success(.unavailable)` - no receipt for the current generation
     - **a receipt claiming more dropped frames than dropped bytes is impossible** - `droppedFrames * 4 > droppedBytes` means the receipt contradicts its own definition, since every dropped frame contributes four bytes - and returns `.failure(.inconsistentReceipt(droppedFrames:droppedBytes:))` carrying both numbers
     - otherwise `.success(.counts(...))` with the four counts carried **exactly as the receipt has them**: partial tails stay tails and are never added to frames, underruns stay beside the drops and are never summed into them, and the sticky `droppedAnything` latch is **not** a count

**The rule this card pins, the same one 1ns-267 pinned from the other side:** zero is a value. A receipt of four zeros is `.counts(0, 0, 0, 0)` - a clean ring - and is **never** `.unavailable`, which means only "there is no receipt". A reading that confused a clean ring with a missing one would report every healthy session as unmeasured.

## Tests

`files/AUDIORING-tests.swift`, **twelve** top-level `check(...)` statements (S1-S12), no loop. S1 the nil receipt; S2 the clean receipt as four zeros; S3-S5 the counts carried exactly with tails and underruns kept apart; S6 an impossible receipt refused; S7 the exact boundary accepted; S8 frames plus tails accepted; S9 the sticky latch is not a count; S10 a second impossible receipt carries its own numbers; S11 other receipt fields do not change the reading; S12 a busy but clean ring is still four zeros.

The run must print `ALL_CHECKS_PASS n=12`; a zero-check green is refused by the runner's own `n=0` exit 1. The count is derived from the file before any run and is not adjusted after it.

## Base

Base is `1351be55` **pristine**: `SPSC.swift` as `files/SPSC.swift` (sha256 `fcba3646`, 333 lines) with no public init on the receipt, and no `AudioRingDropsReading.swift`.

**Predicted base red, per rule 39:** the red names the card's own new symbols - `audioRingDrops` on the checks that call it, and `AudioRingDropsReading`/`AudioRingDropsRefusal` where the tests construct them in `.success(...)`/`.failure(...)` comparisons - and the fixture helper's `PCMRingReceipt(...)` call will also fail, because the public init does not exist at the base; that failure is the card's second change proving itself. **Nothing that already exists at the base may appear as missing**: `PCMRingReceipt` itself, `snapshotReceipt` and `bytesPerFrame` all exist at `1351be55` and must not be reported missing - if they are, the base was built wrong.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       AUDIORING-tests.swift -o .build/268-tests
LD_LIBRARY_PATH=.build ./.build/268-tests
```

## Definition of done

Return `SPSC.swift` whole with the public init, the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=12`, and a LEDGER line for `OBS-P02`. The gor call-site diff is NOT_RUN on macOS and is marked so; wiring the reading to a session publication point is out of scope and is not claimed.

## Return

Whole changed files, whole test file, the base file you started from, and a README naming the run commands and their output. Secret scan as in every card of this block.
