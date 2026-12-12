# 1ns-292 - a refused interval names the rule that refused it

Block dia-20261212-0445. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/CaptureStats/CaptureStats.swift` sha256 `5c3137980915d12e301e46b6897ea21a965e015187a282582354e53e65364ecc` (74 lines).

## Why this row

`CaptureStatsInterval.init(from:to:)` at `:54` refuses a pair of snapshots with `nonIncreasingTime` for **two** different rules - an elapsed time that is not finite and one that is not positive (`:58`) - and refuses a counter whose rate does not divide into a finite number with `invalidTimestamp` (`:66`), a name about a timestamp on a rule about a division. A capture run that loses an interval can only be told "the time did not increase" when the real fault may be one counter overflowing the rate. The interval's rules are also applied in two places: the guards, and nothing else that could report them.

## The rule this card pins

**Each interval fault keeps its own name, in the interval's own order** - source, session, elapsed, then each counter in declaration order - so a pair that breaks three rules is reported by the rule that rejects it first. **A counter present at only one endpoint is not a fault**: it is simply not rated, exactly as before. `CaptureStatsError` is **not changed**: the initialiser maps the first fault to the error it has always thrown for that rule, so no consumer of that error changes behaviour.

## Required surface (product-file patch, no new file)

`files/CaptureStats.patched.swift` replaces `Sources/GorAVPlaybackCore/CaptureStats/CaptureStats.swift` (base `files/CaptureStats.base.swift`, `5c313798`, 74 lines; patched `1cedea94e605c91fd6b512bf28b313d5860cebeef526b23ab806a8f2fd437051`, 124 lines). It adds:

1. `public enum CaptureIntervalFault: Equatable, Sendable, CustomStringConvertible` with `.differentSource(earlier:later:)`, `.differentSession`, `.nonFiniteElapsed(Double)`, `.nonIncreasingElapsed(Double)`, `.counterRegressed(CaptureCounter)`, `.rateNotFinite(CaptureCounter)`, each with its own readable text.
2. `public extension CaptureStatsInterval { static func faults(from:to:) -> [CaptureIntervalFault] }`.

The initialiser's three endpoint guards and its two in-loop guards become one `switch` over `faults(from:to:).first`, so the module keeps **one** definition of the interval's rules instead of five scattered guards. The delta and rate computation, the `sealResidualPending` exclusion and every stored property are untouched.

**Boundary stated, because the card cannot check it:** `.nonFiniteElapsed` is kept because the base predicate checks it, but it is **not reachable through the public snapshot initialiser** - `CaptureStatsSnapshot.init` already refuses a non-finite `monotonicSeconds`, so no pair the type admits can produce a non-finite difference. The test does not claim that case; the case exists so the reading states the same predicate the code applies.

## The consumer (rule 50/52)

`call site: CaptureStats.swift:54 (consumer: `CaptureStatsInterval.init`, which decides a refused interval) and :58/:66 (the guards it replaces)`; the interval itself is consumed by `CaptureHUDFeed.init` at `CaptureHUDFeed.swift:24`, which stores the refusal as `IntervalState.refused`.

This is a **product-file patch**, not a new file: the initialiser that decides a refused interval is in the shipping tree and now calls the new reading.

## Tests

`files/INTERVAL-tests.swift` (sha256 `92c295b11b9fd0ee83bdd06b8b40de94356d46f82450c57c6cf0f5841a85c681`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: a good pair reports nothing and its rates are the deltas over the elapsed time; the same source on both sides is not a fault; a different session is its own fault; a zero elapsed is non-increasing with the value carried; a negative elapsed carries the negative value; a regressed counter names itself; an infinite rate names its counter; a counter at only one endpoint is not a fault; three faults are listed once each in the interval's order; the initialiser still throws the same error for each fault and still builds a good pair; the fault's own text names what it is about.

## The first run failed, and the failure was in this card's own check

Ops ran v1 of this packet: **A** module rc 0, test compile rc 1, no binary, diagnostic `INTERVAL-tests.swift:30:41 type 'CaptureStatsInterval' has no member 'faults'` - the expected base red. **B** module rc 0, test compile rc 0, run rc 1: `FAIL S7 an infinite rate names its counter`, `FAILURES=1`.

**The cause is measured, and it is the check, not the mapping:** v1's S7 built the pair with `monotonicSeconds` `10` and `10 + 1e-320`. In double precision `10 + 1e-320` **is** `10.0` - 1e-320 sits fifteen orders of magnitude below 10's ulp of `1.78e-15` - so the elapsed was exactly `0`, the reading returned `[.nonIncreasingElapsed(0)]`, and it was right to: the base predicate refuses that pair with `nonIncreasingTime` too. S7 now uses a **representable** elapsed, `0` to `1e-300`, with `uploads` `0` to `UInt64.max`, whose rate is `1.8e19 / 1e-300 = inf`. The mapping in the product file is unchanged from v1.

This is the same class of mistake the night has been about, one level down: a value that looks like it tests the rule and does not, because the arithmetic below it cannot represent the difference. Recorded here rather than fixed silently.

## Base

**Base red by construction: at least one diagnostic** (`CaptureIntervalFault` and `faults(from:to:)` do not exist at the base). Its text is whatever the run prints. `CaptureStatsInterval`, `CaptureStatsSnapshot`, `CaptureCounter`, `CaptureStatsSource` and `CaptureStatsError` exist at the base and must not appear as missing.

## Run

**The module build glob must reach subdirectories** (desk rule 55): this file lives at `Sources/GorAVPlaybackCore/CaptureStats/`.

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVNativeProbeKit -lGorAVCore $XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/*/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC INTERVAL-tests.swift -o .build/292-tests
LD_LIBRARY_PATH=.build ./.build/292-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=11`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
