# 1ns-269 - registry-retained: the lifetime registry's five counts as a typed reading, with no absence case at all

Block dia-20261211-1450. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55` (**pristine - no chain on another card's return**).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 12 of the backlog (`1ns-B22`), the architect table's `OBS-P03`, product-native. The registry already exposes its counts and nothing turns them into a typed reading with a refusal: 0 hits for `registryRetainedCounts`/`RegistryRetainedCounts`/`RegistryRetainedRefusal` over 119 files.

`PlaybackRegistry` (file `LifetimeRegistry.swift`) carries `state` at **`:344-350`** returning the five counts - `active`, `pending`, `faults`, `tombstones` read off a packed word, `retainedObjects` from the retained set - and `debugCounts()` at **`:333`** returning four of them (`active`, `faults`, `tombstones`, `pendingTerminal`). **The architect table names `:325` for `debugCounts()`; the export has `:333`** and the desk pins the line it read, as recorded in `BACKLOG-1NS.md` since round 277.

**This card needs no visibility change**, unlike 1ns-268: `PlaybackRegistry` has a public `init(testSeedNextID:)` at `:144`, so a test in a separate module can build a live registry.

## The rule this card pins: there is no absence case

Every other reading on this surface has an `.unavailable`, because every other one reads a property that may not have been published. **This one does not.** The registry is process-wide and always exists, so the architect table's own returns column says the reading is never `.none`. A card that added `.unavailable` here would invent an absence that cannot occur and would let a caller write a branch that can never be taken - and, worse, would leave the reading unable to say "the registry exists and everything is zero", which is exactly what a fresh process looks like.

So the type has **no `.unavailable`**: a fresh registry is `.success` with five zeros.

## Required surface

New file `Sources/GorAVPlaybackCore/RegistryRetainedCounts.swift`:

1. `public struct RegistryRetainedCounts: Equatable, Sendable` with exactly five members - `active`, `pending`, `faults`, `tombstones`, `retainedObjects`, all `Int` - and a public memberwise initialiser.
2. `public enum RegistryRetainedRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly one case: `.negativeCount(field: String, count: Int)`. `description` names the field and the count.
3. `public func registryRetainedCounts(_ state: (active: Int, pending: Int, faults: Int, tombstones: Int, retainedObjects: Int)) -> Result<RegistryRetainedCounts, RegistryRetainedRefusal>`:
   - a count below zero is impossible for a registry and returns `.failure(.negativeCount(field:count:))` **naming the first offending field in declaration order** (`active`, `pending`, `faults`, `tombstones`, `retainedObjects`), so the refusal is deterministic
   - otherwise `.success` carrying all five counts **exactly**, with `faults` and `tombstones` never summed and `retainedObjects` never folded into `active`
4. `public func registryRetainedCounts(of registry: PlaybackRegistry) -> Result<RegistryRetainedCounts, RegistryRetainedRefusal>` - the registry's own `state` passed through the same function. **One path, so the two entry points cannot disagree.**

**Do not change `LifetimeRegistry.swift`.** It is reference only in this packet.

## Tests

`files/REGISTRY-tests.swift`, **twelve** top-level `check(...)` statements (S1-S12), no loop. S1 a live `PlaybackRegistry(testSeedNextID: 1)` reads five zeros **as a success**; S2 the five counts carried exactly; S3 `retainedObjects`, the field `debugCounts()` lacks; S4 and S5 the two negative refusals; S6 declaration order decides when several are negative; **S7 the two entry points agree**; S8 `Int.max` carried without clamping; S9 faults and tombstones apart; S10 a clean registry holding objects is normal; S11 equal states give equal readings; S12 the refusal's description names field and count.

The run must print `ALL_CHECKS_PASS n=12`; a zero-check green is refused by the runner's own `n=0` exit 1. The count is derived from the file before any run and is not adjusted after it.

## Base

Base is `1351be55` **pristine**: `LifetimeRegistry.swift` as `files/LifetimeRegistry.swift` (sha256 `e1845d11`, 350 lines), no `RegistryRetainedCounts.swift`.

**Predicted base red, per rule 39:** `registryRetainedCounts` on the checks that call it, and `RegistryRetainedCounts`/`RegistryRetainedRefusal` where the tests construct them. **`PlaybackRegistry` and `state` exist at the base and must not appear as missing** - if they do, the base was built wrong.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       REGISTRY-tests.swift -o .build/269-tests
LD_LIBRARY_PATH=.build ./.build/269-tests
```

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=12`, and a LEDGER line for `OBS-P03`. The gor call-site diff is NOT_RUN on macOS and is marked so; publishing the reading is out of scope and is not claimed.

## Return

Whole changed files, whole test file, the base file you started from, and a README naming the run commands and their output. Secret scan as in every card of this block.
