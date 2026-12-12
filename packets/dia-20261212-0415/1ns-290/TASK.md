# 1ns-290 - a refused comparison says which workload fault refused it

Block dia-20261212-0415. Module: GorAVPlaybackCore (in the standing three-module recipe, so no new recipe line). Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/CaptureStats/HeatComparison.swift` sha256 `2bafabeaec770520c8c8e5e416a976d3866cbab19681214cccd9279b6305755b` (84 lines).

## Why this row

`HeatComparison.init(gorav:mpv:)` at `:45` answers `HeatComparisonError.invalidWorkload` for **ten** different faults, through one private nested `valid(_:)` at `:51`: a film hash that is not 64 lowercase hex characters, a settings hash that is not, a non-finite start, a negative start, a non-finite end, an end that does not advance the range, a zero width, a zero height, a non-finite rate, a non-positive rate. A host comparing gorav against mpv gets one word, and two hosts comparing notes cannot tell a malformed capture key from an inverted range.

**The module already knows how to answer this**: `ProcessCPUProducer.sample` in the same directory returns a `ProcessCPUState` that names `unavailable`, `invalidReading`, `counterRegressed` and `nonIncreasingTime` separately. The comparison path is the one place that still collapses its answer.

## The rule this card pins

**Each workload fault keeps its own name, in the order the predicate has always applied the rules** - hashes, then the start, then the end, then the frame, then the rate - so a value that breaks two rules is reported by the rule that rejects it first, and a rule a value breaks once appears once. `HeatComparisonError.invalidWorkload` is **not changed**: the comparison still refuses a bad pair with the same error it threw before, so no consumer of that error changes behaviour, and the new reading is additive.

## Required surface (product-file patch, no new file)

`files/HeatComparison.patched.swift` replaces `Sources/GorAVPlaybackCore/CaptureStats/HeatComparison.swift` (base `files/HeatComparison.base.swift`, `2bafabea`, 84 lines; patched `1f96a332ad6ecc9217557204d3946528632063ce5e7c7ae49d192af04591bf51`, 124 lines). It adds:

1. `public enum HeatWorkloadField: String, CaseIterable, Equatable, Sendable` - the seven fields a fault can name.
2. `public enum HeatWorkloadFault: Equatable, Sendable, CustomStringConvertible` with `.malformedHash(HeatWorkloadField)`, `.nonFinite(HeatWorkloadField)`, `.negativeStart(Double)`, `.emptyRange(startPTS:endPTS:)`, `.emptyFrame(width:height:)`, `.nonPositiveRate(Double)`, each with its own readable text.
3. `public extension HeatWorkload { static func faults(in: HeatWorkload) -> [HeatWorkloadFault] }`.

The private nested `valid(_:)` and its `hash(_:)` helper are **removed**, and the guard at `:63` becomes `guard HeatWorkload.faults(in: gorav.workload).isEmpty, HeatWorkload.faults(in: mpv.workload).isEmpty else { throw HeatComparisonError.invalidWorkload }`. That is the whole product change: the module keeps **one** definition of "a comparable workload" instead of a private copy, and the definition is now readable from outside. The initialiser, the engine pair, the run and process identity guards, the CPU readings and the ratio are untouched.

## The consumer (rule 50/52)

`call site: HeatComparison.swift:63 (consumer: the `invalidWorkload` guard in `HeatComparison.init`, which is where a refused pair is decided) and HeatWorkload.swift:1 (producer: `HeatWorkload.faults(in:)`, which that guard now calls)`.

This is a **product-file patch**, not a new file: the guard that decides a refused comparison is in the shipping tree and it calls the new reading.

## Tests

`files/HEAT-tests.swift` (sha256 `bd74a383bde04d899646a470d92e601ca86b01153d47c0d17fecb563676fdf29`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: a good workload reports nothing; a 63-character film hash names the film field and nothing else; an uppercase settings hash names the settings field; a NaN start is non-finite rather than negative; a negative start keeps its own name; an end equal to the start is an empty range carrying both numbers; a zero width names both dimensions; a zero rate is not a non-finite one; a workload with three faults lists all three once each in declaration order; a good pair still builds and a faulty workload still throws `invalidWorkload`; the fault's own text names its field.

## Base

**Measured on the ops run (2026-12-12 04:13, inherited):** the base red printed `type 'HeatWorkload' has no member 'faults'`, and the patched side printed `ALL_CHECKS_PASS n=11`. The prediction above is unchanged and this line is the run's own text, recorded after the fact.

**Base red by construction: at least one diagnostic** (`HeatWorkloadField`, `HeatWorkloadFault` and `faults(in:)` do not exist at the base). Its text is whatever the run prints. `HeatComparison`, `HeatWorkload`, `HeatTrial`, `ProcessCPUReading`, `HeatComparisonEngine` and `ProcessCPUProducer` exist at the base and must not appear as missing.

## Run

**The module build glob must reach subdirectories.** This file lives at `Sources/GorAVPlaybackCore/CaptureStats/`, so building the module from `Sources/GorAVPlaybackCore/*.swift` alone misses it and `ProcessCPUReading` comes back "not found"; copying the file to the module's top level is not the fix, because the packet is the file at its real path. Ops hit exactly this on the first pass and it is recorded here so the next card in a subdirectory does not repeat it:

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVNativeProbeKit -lGorAVCore $XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/*/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC HEAT-tests.swift -o .build/290-tests
LD_LIBRARY_PATH=.build ./.build/290-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=11`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
