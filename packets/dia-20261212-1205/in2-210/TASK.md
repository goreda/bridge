# in2-210 - SINK-VACUOUS-LINUX: a sink check can only be green when the body compiled, and an excluded body is a not-run that names the guard

Block dia-20261212-1205. Module: GorAVPlaybackCore (the verdict), call site `GorAVMacShell` / the sweep. Size M1. Base pin: gorav `7e9446b5` (shipped main).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Row `SINK-VACUOUS-LINUX`, rank 3 of `IN2-REFILL-r1-2026-12-12.tsv`.

## Why this row

Measured at the pin, `Sources/GorAVMacShell/AudioUnitSink.swift` - **94,024 B, 1,588 lines, git blob sha1 `[product blob]`**:

- line **1** is `#if canImport(AppKit) && canImport(CoreAudio)`
- line **1587** is its `#endif`
- line 1 carries **two** `canImport` conditions (`AppKit` and `CoreAudio`) inside that one guard. An earlier version of this card said `canImport` appears "exactly once": that was a **line** count read as an occurrence count, and it is withdrawn here rather than left standing. The conclusion does not change - the whole body is inside the single guard, and on Linux the file compiles nothing

So the entire body sits inside one platform guard, and on Linux the file compiles to nothing. The 2026-12-11 sweep row 132 for `gorav-sink-check` is **PASS with that body excluded** (the refill's absence proof, quoted as its measurement).

**Consumer, and what a user sees wrong:** a reviewer reads "sink check PASS" and trusts the audio sink on a platform where not one line of it ran. The green is not weak evidence, it is no evidence - and the sink is exactly the file whose whole purpose is device ownership and teardown, which is where the last card's leak lives.

## The rule this card pins

**A pass requires a body, and an excluded body is a not-run.** The verdict has three answers - `.pass`, `.fail(failures:)`, `.notRun(reason:)` - and `.pass` is produced only when the body was compiled **and** nothing failed. An excluded body produces `.notRun(.bodyExcluded(platform:guardText:))` naming the platform and quoting the guard, whatever the failure count says: failures measured against code that never compiled are not measurements, so they are not reported as failures either. Over the whole matrix (three platforms x compiled/excluded x three failure counts) exactly the three compiled-and-clean cases are green.

`AudioUnitSink.swift` is carried as the reference and is **not edited**; no check target's behaviour changes here.

## Required surface

New file `Sources/GorAVPlaybackCore/SinkCheckVerdict.swift`:

1. `public enum BuildPlatform: String, Equatable, Sendable, CaseIterable` with `linux`, `macOS`, `windows`.
2. `public enum SinkCheckSkipReason: Error, Equatable, Sendable, CustomStringConvertible` with `.bodyExcluded(platform:guardText:)`; its description names the platform, the guard, and says nothing was compiled.
3. `public enum SinkCheckOutcome: Equatable, Sendable` with `.pass` / `.fail(failures:)` / `.notRun(reason:)`, plus `isGreen` and `skipReason` accessors.
4. `public let audioSinkPlatformGuard = "#if canImport(AppKit) && canImport(CoreAudio)"`, quoted from line 1.
5. `public func sinkCheckOutcome(platform:bodyCompiled:failures:) -> SinkCheckOutcome`.

## Tests

`files/SINKCHECK-tests.swift`, **twelve** checks, `ALL_CHECKS_PASS n=12`:
S1 Linux with an excluded body is a not-run naming both, S2 a compiled body with no failures is the only green, S3 a compiled body with failures carries the count, S4 over the whole matrix no excluded body is green (and exactly three cases are), S5 the quoted guard is the sink's line 1, S6 the refusal names platform, guard and "nothing was compiled", S7 failures against an uncompiled body are ignored rather than reported, S8 `isGreen` agrees with the case, S9 `skipReason` is nil exactly when the check ran, S10 a pass and a not-run are different answers at zero failures, S11 every platform names itself in its own not-run, S12 the verdict is deterministic.

**Desk check, measured:** `SinkCheckVerdict.swift` alone on Linux Swift **6.0.3** - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`, zero `^FAIL`.

**And the limit:** the row is `desk_compilable NO (macOS only)` and the sink is in no Linux target, so the **call-site acceptance is the macOS runner, not a desk number**. That row is `NOT_RUN (macOS)` and it means **not accepted**: this card is accepted for its Linux part only.

**A Linux pass must never be reported for the sink file** - that is the row's own instruction, and this card is what makes it enforceable instead of a note in a sweep table.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `sinkCheckOutcome`, `SinkCheckOutcome`, `SinkCheckSkipReason`, `BuildPlatform` or `audioSinkPlatformGuard` fails to compile, and **nothing that exists at the base** - `AudioUnitSink` and its guard line - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       SINKCHECK-tests.swift -o .build/210-tests
LD_LIBRARY_PATH=.build ./.build/210-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, the sweep/call-site change that reports `notRun` for an excluded body instead of PASS, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `SINK-VACUOUS-LINUX`.

**One row on this card is `NOT_RUN (macOS)`** (the call site), as stated above.
