# in2-212 - CLOCK-PATH-STALE: the clock-scenario path gets one home, and the stale header becomes a measurable predicate

Block dia-20261212-1213. Module: GorAVPlaybackCore (the location), call site `seek-pacing-tests`. Size M1. Base pin: gorav `7e9446b5` (shipped main).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Row `CLOCK-PATH-STALE`, rank 5 of `IN2-REFILL-r1-2026-12-12.tsv`.

## Why this row

Measured at the pin, `Sources/seek-pacing-tests/ClockScenarioReplay.swift` - **2,930 B, 56 lines, git blob sha1 `[product blob]`**:

- line **4** is the header's claim: `// Replays kits/clock-scenarios/scenarios.json against the production AVSyncDecider.`
- that path is not in the tree: `kits/` carries `cue-batch-fixtures`, `e1-corpus`, `sidecar-fixtures`, `timepos-vectors` and `vtt-fixtures`, and no `clock-scenarios` directory
- the fixture lives at `archive/kits/clock-scenarios/scenarios.json` (the refill's absence proof, quoted as its measurement)

**Consumer, and what a user sees wrong:** the replay is the only check that exercises the production `AVSyncDecider` against recorded clock scenarios, and the one path a reader - or a future caller that builds the path from the header - would follow leads nowhere. The scenario suite is then "run it yourself and find the file", which in practice means it is not run.

## The rule this card pins

**One home for the path, and the header's claim answered.** The documented string and the real string are named constants; the resolver tries the documented path first, then the archive path, and refuses with the list it tried when neither answers, so the staleness cannot silently become a wrong read. `clockScenarioHeaderIsStale(repoRoot:isReadable:)` answers the header's own question as a **predicate** - on the shipped tree it is `true` - so a reader does not have to remember a sentence to know the header lies.

The header is **not edited** (a comment-only change is not a card) and the replay is **not wired** here. Only a path that was probed readable is ever returned.

## Claims, and which of them this card can prove (the split, stated)

Three claims ride on this card, and they are not the same:

1. **The path rule** - documented first, archive second, refusal naming both, only probed paths returned. **Proven on Linux**: `ALL_CHECKS_PASS n=12`, zero `^FAIL`.
2. **The header is stale on the shipped tree** - `clockScenarioHeaderIsStale` is `true` for a tree that carries only the archive path. **Proven on Linux** (S7), as a predicate, not as a sentence.
3. **The replay actually reads its fixture through this resolver** - the call-site change inside `ClockScenarioReplay.swift`. **NOT proven here**: the row is `desk_compilable NO (needs GorAVAtomics)`, so that target does not build on the desk box. That is the `NOT_RUN` row below, and it covers **claim 3 only** - claims 1 and 2 are measured.

## Required surface

New file `Sources/GorAVPlaybackCore/ClockScenarioLocation.swift`:

1. `public let clockScenarioFileName`, `public let clockScenarioDocumentedPath = "kits/clock-scenarios/scenarios.json"`, `public let clockScenarioRepoPath = "archive/kits/clock-scenarios/scenarios.json"`.
2. `public enum ClockScenarioOrigin: String, Equatable, Sendable` with `.documented` / `.archive`.
3. `public struct ClockScenarioResolution: Equatable, Sendable` with `path`, `origin`.
4. `public enum ClockScenarioRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.notFound(searched:)` / `.noRoot`.
5. `public func resolveClockScenario(repoRoot:isReadable:) -> Result<ClockScenarioResolution, ClockScenarioRefusal>` and `public func clockScenarioHeaderIsStale(repoRoot:isReadable:) -> Bool`.

## Tests

`files/CLOCKPATH-tests.swift`, **twelve** checks, `ALL_CHECKS_PASS n=12`:
S1 the documented path wins when it exists, S2 the shipped state resolves to the archive, S3 neither readable refuses naming both in order, S4 no root is its own refusal, S5 the archive path is the tree's, S6 the documented path is the header's own string, S7 the shipped header reads as stale, S8 a real documented path reads as fresh, S9 the refusal names both paths, S10 only probed paths are returned, S11 a trailing slash does not double, S12 the predicate and the resolver agree.

**Desk check, measured:** `ClockScenarioLocation.swift` alone on Linux Swift **6.0.3** - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`, zero `^FAIL`.

**`NOT_RUN (macOS)` - one row, one claim:** the call site inside `ClockScenarioReplay.swift`, because that target needs `GorAVAtomics` and does not build on the desk box. It covers claim 3 only (see the split above). It means **not accepted**: this card is accepted for claims 1 and 2, and claim 3 stays open until the lab's build of that target exists.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `resolveClockScenario`, `clockScenarioHeaderIsStale`, `ClockScenarioResolution`, `ClockScenarioRefusal`, `ClockScenarioOrigin` or the three path constants fails to compile, and **nothing that exists at the base** - `replayClockScenarios` and its `path` parameter - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       CLOCKPATH-tests.swift -o .build/212-tests
LD_LIBRARY_PATH=.build ./.build/212-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, the replay's call site resolving through it, and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `CLOCK-PATH-STALE`.
