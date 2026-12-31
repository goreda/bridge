# Mutant run, 2026-12-31: 18 of 31 executed, 18 killed, 13 unmeasured

Base: the gorav base the lane cut for this run, named on the private record. It is not the current tip: three commits
landed after it, and this record describes the base it names, not them. The short id is not published here: the locator
gate refused it as an unresolved hex token in public text (`PUBLIC_LOCATORS_NEW class=hex`), which is the same rule
that keeps a product commit out of this tree's records.

Measured by the receiving side; the raw logs are held on the private record.

18 of 31 mutants executed and all 18 killed; 13 unmeasured because the `CaptureStats` baseline does not link on Linux -
`GorAVMetalPresenter` is macOS-conditional and its `MetalPresenterTelemetry` symbols are unresolved at
`Tests/CaptureStats/CaptureStatsTests.swift:113`, `:114` and `:133`, so all 13 were blocked before any mutant ran.

The symbol appears in the log in mangled form, so the type name here is the demangled one: the log carries
`$s19GorAVMetalPresenter05MetalC9TelemetryO15ticketedCommitsSivau`, and reading that beside `MetalPresenterTelemetry` is
not a contradiction, it is the same type.

`OpenIntentClassification`: 9 selected, 9 executed, 9 killed, no survivors.
`MenuCapabilityParity`: 9 selected, 9 executed, 9 killed, no survivors.

## The harness uses one word for two opposite results

`CaptureStats verdict=RED` means the suite fell: bad. `MenuCapabilityParity | RED pause-from-paused` means the mutant
was killed: good. Both are `RED` in the same log, and a summary that counts the word reports three red suites where the
measurement is 18 of 18 killed.

## Not observed is not fixed

The `OpenIntentClassification` error recorded yesterday (`AdmissionTable.swift:346 cannot find type 'AudioOpenRefusal'`)
was **not observed in this run**. That is all this run says about it.
