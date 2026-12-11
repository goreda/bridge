# in2-196 - PROP-demuxer-cache-state: the observed cache state comes back typed, next to the policy that is all the module carries today

Block dia-20261211-1533. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `5d90e4a7`.

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.

## Why this row

Rank 6 of `BACKLOG-IN2TINCT.md`. The module has the **outbound** half of the cache story and none of the inbound half: `CacheConsumption` at `CachePolicyConsumption.swift:59-65` carries `kind`, `capacityBytes`, `cacheSecs`, `readaheadSecs` and `pauseInitial` - policy fields only. Grep across the 119-file export returns **zero** hits for `demuxer-cache-state`, `paused-for-cache`, `demuxerCacheState` and `pausedForCache`: nothing reads back what the demuxer is actually holding, so the policy can be checked against nothing.

## The rule this card pins

**One report, two observed values, and its own generation.** A demuxer cache state and a paused-for-cache flag are two properties of one moment; read separately they can describe two different moments. So they are read into one `CacheStateReport` that carries the generation it was read at, and the reader **never mints a generation** - it takes the caller's and hands it back unchanged, so two reports with equal numbers but different generations are different states.

An absent property and a malformed one are **named cases, not zeros**: a missing `fw-bytes` must not read as `0`, because `0` is a value the demuxer really produces. Keys the report does not read are **ignored rather than refused**, so a future mpv field cannot break the reader; the two flags accept exactly `yes` and `no`, and an alias such as `1` is malformed, not accepted.

## Required surface

New file `Sources/GorAVPlaybackCore/CacheStateReport.swift`:

1. `public struct CacheStateReport: Equatable, Sendable` with exactly four members - `public let generation: UInt64`, `public let cacheBytes: Int64`, `public let forwardBytes: Int64`, `public let pausedForCache: Bool` - and a public memberwise initialiser.
2. `public enum CacheStateRefusal: Error, Equatable, Sendable, CustomStringConvertible` with exactly two cases: `.absent` and `.malformed(field: String, reported: String)`. `description` names the field and the value.
3. `public func readCacheState(cacheState: String?, pausedForCache: String?, generation: UInt64) -> Result<CacheStateReport, CacheStateRefusal>`:
   - `cacheState` nil or blank -> `.failure(.absent)`
   - split the string on whitespace and newlines into `key=value` tokens; **any key other than the two read here is ignored**
   - `cache-bytes` missing -> `.failure(.malformed(field: "cache-bytes", reported: <the whole string as passed>))`; present but not an integer, or negative -> `.failure(.malformed(field: "cache-bytes", reported: <the value token>))`
   - `fw-bytes` is read the same way, with the same two refusals
   - `pausedForCache` nil or blank -> `.failure(.absent)`; trim, then `yes` -> `true`, `no` -> `false`; anything else -> `.failure(.malformed(field: "paused-for-cache", reported: <as passed>))`
   - a successful report carries `generation` **unchanged**

`CachePolicyConsumption.swift` and `CacheTuningPolicy.swift` are reference only and are not edited. The new file imports Foundation and nothing else: it does not reach for `CacheConsumption`, which is the outbound half.

## Tests

`files/CACHE-tests.swift`, **eleven** top-level `check(...)` statements, no loop. S1 nil, S2 blank, S3 a full well-formed state, S4 unknown keys ignored, S5 `paused-for-cache=yes`, S6 `no`, S7 a missing `fw-bytes` named as such, S8 a non-numeric `cache-bytes`, S9 a negative `cache-bytes`, S10 the alias `1` malformed, S11 the generation carried unchanged and part of equality. Run must print `ALL_CHECKS_PASS n=11`.

## Base

`5d90e4a7` with the new file absent. **Predicted base red, per rule 39:** `readCacheState` on every check, `CacheStateReport`/`CacheStateRefusal` where the tests construct them, and **nothing that exists at the base** - `CacheConsumption` and its policy fields must not appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       CACHE-tests.swift -o .build/196-tests
LD_LIBRARY_PATH=.build ./.build/196-tests
```

## Definition of done

Return the new file whole, the test file whole, the run log with `ALL_CHECKS_PASS n=11`, and a LEDGER line naming both rows, `PROP-demuxer-cache-state` and `PROP-paused-for-cache`, since one report answers both. The app-side call site is NOT_RUN on macOS and is marked so.
