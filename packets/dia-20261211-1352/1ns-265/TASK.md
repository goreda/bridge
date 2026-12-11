# 1ns-265 - PROP-chapter: the current chapter as a typed reading over the module's own table

Block dia-20261211-1352. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 6 of the ten in `BACKLOG-1NS.md` (`1ns-B16`), cut while 1ns-264 runs. The module owns the chapter vocabulary already - `ChapterNavigationEntry` `ChapterNavigation.swift:4` with its initialiser `:8`, `ChapterNavigationRefusal` `:12` with exactly four cases, and `target(entries:position:direction:)` `:16` - and **nothing in the export reports which chapter a position is in**: `target` answers only where a move goes, and the keymap's `add chapter ±1` (`MPVDefaultKeymap.swift:32-33`) has no reader. A surface that observes `chapter` today has nothing to observe: 0 hits for `currentChapter`, `ChapterReading` and `positionOutsideTable` over 119 files.

## Required surface

1. **`Sources/GorAVPlaybackCore/ChapterNavigation.swift`: one case added, nothing else.** Add `case positionOutsideTable(position: Double)` to `ChapterNavigationRefusal` `:12`, after `boundary`. The enum already carries `.unknownPosition` (a position that is nil, non-finite or negative) and `.invalidInventory` (a table that is not a monotonic inventory); the one genuinely new failure this card introduces is *inside the inventory's file but outside the range the table covers*, and it belongs in that enum rather than in a second refusal type, so a caller handles one error type across the whole chapter surface.

2. **New file `Sources/GorAVPlaybackCore/ChapterReading.swift`:**

   - `public enum ChapterReading: Equatable, Sendable` with exactly two cases: `.unavailable` and `.current(ChapterNavigationEntry)`. **The reading carries the module's own entry** - do not add a second chapter type.
   - `public func currentChapter(entries: [ChapterNavigationEntry], position: Double?) -> Result<ChapterReading, ChapterNavigationRefusal>`:
     - an empty `entries` returns `.success(.unavailable)` - the file has no chapter table, which is a fact and not a failure, and it is **not** chapter 0
     - `nil`, non-finite or negative `position` returns `.failure(.unknownPosition)`, exactly the rule `target` already applies
     - the table is validated with the same inventory rules `target` uses - non-negative indices, no duplicates, finite starts and ends, `endSeconds >= startSeconds`, strictly increasing starts, and a millisecond conversion that `Int64(exactly:)` accepts - and a table that fails any of them returns `.failure(.invalidInventory)`
     - a position **before the first entry's start** or **past the last entry's end** returns `.failure(.positionOutsideTable(position:))` carrying the position as passed - **refused, never clamped to chapter 0 or to the last chapter**, because a clamped index reports a chapter the position is not in
     - otherwise the last entry whose `startSeconds <= position` returns `.success(.current(entry))`, with a boundary position belonging to the chapter that starts there

**Nothing else in `ChapterNavigation.swift` moves** - `target` keeps its behaviour and its cases - and no second navigation path is added.

## Tests

`files/CHAPTER-tests.swift`, **twelve** top-level `check(...)` statements (S1-S12), no loops. S1 the empty table, S2-S4 the three unknown-position shapes, S5 the inside read, S6 the inclusive boundary, S7 the last chapter, S8 and S9 the two out-of-table refusals, S10 non-monotonic, S11 duplicate index, S12 zero inside a table that starts at zero with the entry carried unchanged.

The run must print `ALL_CHECKS_PASS n=12`; a zero-check green is refused by the runner's own `n=0` exit 1. The count is derived from the file before any run and is not adjusted after it.

## Base

The base run is against the dependency closure of `GorAVPlaybackCore` at `1351be55` with this card's two changes absent: `ChapterNavigation.swift` exactly as `files/ChapterNavigation.swift` (sha256 `cca7eafb`, 46 lines), no `ChapterReading.swift`.

**Predicted base red, stated precisely:** `currentChapter` is the missing name on all twelve checks, and S8 and S9 add one member-access error naming `ChapterNavigationRefusal` (`has no member 'positionOutsideTable'`). No other type name should appear; if the compiler also names `ChapterReading`, this prediction is wrong and the desk corrects it next round.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       CHAPTER-tests.swift -o .build/265-tests
LD_LIBRARY_PATH=.build ./.build/265-tests
```

Paste both build results and the run's own line.

## Definition of done

Return the two changed files whole, the test file whole, the run log with `ALL_CHECKS_PASS n=12`, and a LEDGER line for `PROP-chapter`. The gor call-site diff is NOT_RUN on macOS and is marked so; publishing the reading at the session's position point is out of scope and is not claimed.

## Return

Whole changed files, whole test file, the base export you started from, and a README naming the run commands and their output. Secret scan as in every card of this block.
