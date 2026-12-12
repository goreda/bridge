# 1ns-291 - a refused submission sample says which end of the interval refused it

Block dia-20261212-0430. Module: GorAVPlaybackCore. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVPlaybackCore/CaptureStats/CaptureHeatReport.swift` sha256 `75aeeb18c0f61e9f62a11b57ab1437e95e3aa41d3b5783d982012a684700a806` (73 lines).

## Why this row

`CaptureHeatReport.init(presenter:submissionSamples:)` at `:36` answers `CaptureHeatReportError.invalidSubmissionTime` from **four** places: a begin time that is not finite, negative, or after the presenter's monotonic clock (`:48-51`), a commit end that is not finite, before the begin, or after the clock (`:56-59`), a duration that is not finite (`:60-61`), and a mean that is not finite (`:69-70`). A report that refuses a set of samples can only say "a submission time was invalid": it cannot say **which end of which sample**, so a capture run that stops on the first bad sample has to be bisected by hand.

The begin and end rules are also written out twice, once in each guard, so a later change to one of them can miss the other.

## The rule this card pins

**Each submission fault keeps its own name and names its field, in the order the report has always applied the rules** - the begin time first, then the commit end - so a sample that breaks two rules is reported by the rule that rejects it first. A sample with **no** commit end is **incomplete, not refused**: it carries no end faults, and the report keeps counting it. `CaptureHeatReportError` is **not changed**: a refused set still throws the same `invalidSubmissionTime`, so no consumer of that error changes behaviour, and the new reading is additive.

## Required surface (product-file patch, no new file)

`files/CaptureHeatReport.patched.swift` replaces `Sources/GorAVPlaybackCore/CaptureStats/CaptureHeatReport.swift` (base `files/CaptureHeatReport.base.swift`, `75aeeb18`, 73 lines; patched `37845718db3a5a8aa4cefeea648c036906f97045d90b1d66bb98204b1ed3f36b`, 122 lines). It adds:

1. `public enum CaptureSubmissionField: String, CaseIterable, Equatable, Sendable` - `.beginSeconds`, `.commitEndSeconds`.
2. `public enum CaptureSubmissionFault: Equatable, Sendable, CustomStringConvertible` with `.nonFinite(CaptureSubmissionField)`, `.negativeBegin(Double)`, `.beginBeyondClock(begin:clock:)`, `.endBeforeBegin(begin:end:)`, `.endBeyondClock(end:clock:)`, each with its own readable text and a `field` that says which end it is about.
3. `public extension CaptureSubmissionSample { func faults(clock: Double) -> [CaptureSubmissionFault] }`.

Both time guards in the initialiser now call `faults(clock:)` - the begin guard asks for `.beginSeconds` faults, the end guard for `.commitEndSeconds` faults - so the module keeps **one** definition of "a readable submission time" instead of two copies. The session and duplicate-frame guards, the duration and mean checks, the counting and the statistics are untouched.

## The consumer (rule 50/52)

`call site: CaptureHeatReport.swift:48 (consumer: the begin-time guard in `CaptureHeatReport.init`) and :56 (consumer: the commit-end guard), producer `CaptureSubmissionSample.faults(clock:)` which both now call`; the report itself is consumed by `HeatProducer.swift:128` (`public let report: CaptureHeatReport`).

This is a **product-file patch**, not a new file: the two guards that decide a refused report are in the shipping tree and they call the new reading.

## Tests

`files/SUBMIT-tests.swift` (sha256 `9d9106c77be529f157662c3e0cbd5a6b89543ac91d1eaf87ceab04542efce897`), **eleven** checks executed, `ALL_CHECKS_PASS n=11`: a good sample reports nothing; a non-finite begin is not a negative one; a negative begin keeps its own name; a begin past the clock carries both numbers; a non-finite end names the end field; an end before the begin is its own fault; an end past the clock names both numbers; an incomplete sample is not a refused one; a sample with two faults lists both in the report's order; a good set builds with the right counts and mean and a bad sample still throws `invalidSubmissionTime`; the fault's own text names its field.

## Base

**Base red by construction: at least one diagnostic** (`CaptureSubmissionField`, `CaptureSubmissionFault` and `faults(clock:)` do not exist at the base). Its text is whatever the run prints. `CaptureHeatReport`, `CaptureHUDFeed`, `CaptureStatsSnapshot`, `CaptureSubmissionSample` and `CaptureHeatReportError` exist at the base and must not appear as missing.

## Run

**The module build glob must reach subdirectories** (desk rule 55): this file lives at `Sources/GorAVPlaybackCore/CaptureStats/`, so a top-level-only glob misses it.

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVPlaybackCore -I .build -L .build -lGorAVNativeProbeKit -lGorAVCore $XCC \
    Sources/GorAVPlaybackCore/*.swift Sources/GorAVPlaybackCore/*/*.swift -o .build/libGorAVPlaybackCore.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore -lGorAVNativeProbeKit -lGorAVCore $XCC SUBMIT-tests.swift -o .build/291-tests
LD_LIBRARY_PATH=.build ./.build/291-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=11`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
