# 1ns-294 - a held live-control actuator names the config fault that held it

Block dia-20261212-0515. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/LiveControlActuator.swift` sha256 `aeb444e8423792f5372e3c850f400588271f5f9816c4ee23affbfc91aab5c9bc` (264 lines).

## Why this row

`LiveControlActuator.qualified()` at `:120` answers one `Bool` for **eleven** rules - the caller's `qualified` flag, then `rate`, `staleAge`, `callbackGap`, `referenceInterval` and `retention` each finite and in domain, then the `maxSettlementSamples` floor - and both of its call sites record the same word: `hold("unqualified")` at `:169` and `:229`. An actuator that stops driving live control records "unqualified" and nothing else, so a config with a retention of 1.0 reads exactly like one marked unqualified by the caller.

## The rule this card pins

**Each config fault keeps its own name, in the fence's own order** - the caller's flag, then each constant's finiteness before its domain, then the sample floor - so a config that breaks three rules is reported by all three, once each. `qualified()` keeps its name and its meaning and becomes `configFaults(config).isEmpty`.

**One behaviour change, stated:** the reason string a hold records becomes `"unqualified: <fault>; <fault>"`. The state, the returned `LiveControlDecision` values, the cut and settlement logic and every other reason string are unchanged, and a qualified config still records the plain word `"unqualified"` on the path that reaches it.

## Required surface (product-file patch, no new file)

`files/LiveControlActuator.patched.swift` replaces `Sources/GorAVPlaybackCore/LiveControlActuator.swift` (base `files/LiveControlActuator.base.swift`, `aeb444e8`, 264 lines; patched `dc46b01a3962bd00e383c023533941ec15a2def18806dee59c3960616e2c0a65`, 309 lines). It adds:

1. `public enum LiveControlConfigField: String, CaseIterable, Equatable, Sendable` - the five numeric fields.
2. `public enum LiveControlConfigFault: Equatable, Sendable, CustomStringConvertible` with `.notQualified`, `.nonFinite(field)`, `.notPositive(field, value)`, `.retentionOutOfBand(Double)`, `.tooFewSettlementSamples(Int)`, each with its own readable text.
3. `public extension LiveControlActuator { static func configFaults(_ c: LiveControlConfig) -> [LiveControlConfigFault] }`.
4. A private `unqualifiedReason()` that joins the faults, and the two `hold("unqualified")` sites now pass it.

## The consumer (rule 50/52)

`call site: LiveControlActuator.swift:120 (producer: `qualified()`, which now asks the reading) and :169, :229 (consumers: `observe(_:)` and `tick(_:)`, which hold the actuator and record the reason)`.

This is a **product-file patch**, not a new file: the two hold sites are in the shipping tree and they record the named fault.

## Tests

`files/FENCE-tests.swift` (sha256 `f53bdbe5bc117708347fabb4ee1df8fd84737870a7a634a02a1d7ba9e3950d67`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: a good config reports nothing; the caller's flag is its own fault; a non-finite rate is not a non-positive one; a zero stale age is not positive; a negative callback gap is not positive; a NaN reference interval is non-finite; a retention of one is out of band; a zero retention is not positive; a sample floor below one is its own fault; four faults are listed once each in the fence's order; a held actuator records the fault it refused on, and two different faults read differently.

## Base

**Base red by construction: at least one diagnostic** (`LiveControlConfigFault`, `LiveControlConfigField` and `configFaults` do not exist at the base). Its text is whatever the run prints. `LiveControlActuator`, `LiveControlConfig`, `LiveControlDecision` and `qualified` exist at the base and must not appear as missing.

## Run

The module has subdirectories (`Sources/GorAVPlaybackCore/CaptureStats/`), so the module build must reach them (desk rule 55).

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVNativeProbeKit -lGorAVCore $XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/*/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC FENCE-tests.swift -o .build/294-tests
LD_LIBRARY_PATH=.build ./.build/294-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=11`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
