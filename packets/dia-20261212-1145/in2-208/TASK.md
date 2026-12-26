# in2-208 - SEEK-FIXTURE: the seek fixture search is typed, and a clean checkout gets a named refusal instead of a bare exit 2

Block dia-20261212-1145. Module: real-seek-tests. Size M1. Base pin: gorav `7e9446b5` (shipped main).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Row `SEEK-FIXTURE`, rank 1 of `IN2-REFILL-r1-2026-12-12.tsv` (5,931 B, sha256 `90995c88...`, 12 rows, 12 columns, every cell filled).

## Why this row

Measured at `7e9446b5` (`Sources/real-seek-tests/RealSeekTests.swift`, 7,801 B, 126 lines, git blob sha1 `[product blob]`):

- `:21` the kit root is `ProcessInfo.processInfo.environment["GORAV_KIT"] ?? FileManager.default.currentDirectoryPath`
- `:22` the required fixture is `"\(KIT)/fixtures/seekcheck-src.mp4"`
- `:23-26` when it is absent the suite prints `NOT_RUN missing_fixture=\(requiredFixture) qualification=unproven` and `exit(2)`

**Consumer, and what a user sees wrong:** the five seek suites are the product's only check on seek landing, preroll and drop behaviour. In a clean checkout none of them runs, and what a reader gets is an exit code and a string: not a verdict, and nothing that records where the suite looked. The refill's absence proof (its own measurement, quoted not re-derived) is that `kits/` holds five directories - `cue-batch-fixtures`, `e1-corpus`, `sidecar-fixtures`, `timepos-vectors`, `vtt-fixtures` - and no `fixtures` directory, and that `seekcheck-src` appears in five test sources and in docs, never as a file. So the fixture itself is still missing, and **this card does not create it**: it types the search, so the absence is reproducible and names every path it tried.

## The rule this card pins

**A resolution, or a refusal that lists what was tried.** An environment path wins when it is non-empty and readable; otherwise `<kitRoot>/fixtures/seekcheck-src.mp4` when a root is given and that path is readable; otherwise the refusal, carrying every path tried in the order tried. An empty environment path is **absent**, never a path; no root is its own refusal (`.noRepoRoot`) and still carries what was tried. The resolver only ever returns a path it probed as readable, so it cannot invent one, and it does no I/O of its own - the caller injects the readability test, which is what makes the rule measurable on Linux.

`RealSeekTests.swift` is carried as the reference and is **not edited**; no suite's behaviour changes.

## Required surface

New file `Sources/real-seek-tests/SeekFixtureResolution.swift`:

1. `public let seekFixtureFileName = "seekcheck-src.mp4"` and `public let seekFixtureRepoPath = "fixtures/seekcheck-src.mp4"` (relative to the kit root, as `:22` builds it).
2. `public enum SeekFixtureOrigin: String, Equatable, Sendable` with `.environment` / `.repoKits`.
3. `public struct SeekFixtureResolution: Equatable, Sendable` with `path` and `origin`.
4. `public enum SeekFixtureRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.notFound(searched:)` / `.noRepoRoot(searched:)`; descriptions name the paths.
5. `public func resolveSeekFixture(environmentPath:repoRoot:isReadable:) -> Result<SeekFixtureResolution, SeekFixtureRefusal>`.

## Tests

`files/SEEKFIXTURE-tests.swift`, **twelve** checks, `ALL_CHECKS_PASS n=12`:
S1 a readable environment path wins, S2 an unreadable one falls through to the kit candidate, S3 the candidate path is exactly `fixtures/seekcheck-src.mp4`, S4 neither readable names both paths in order, S5 no environment path tries only the kit candidate, S6 an empty environment path is absent not a path, S7 no root is `.noRepoRoot` with nothing tried, S8 a root-less call with an environment path carries that path, S9 a trailing slash does not double, S10 the resolver only returns a path it probed, S11 the origin raw values, S12 both descriptions name their paths.

**Desk check, measured, and its limit (rule 64 + the refill's compilable column):** `SeekFixtureResolution.swift` alone on Linux Swift 6.0.3 - module build exit 0, runner build exit 0, run exit 0, `ALL_CHECKS_PASS n=12`, zero `^FAIL`. The refill marks this row **`desk_compilable NO` (imports `GorAVFFmpegAdapter`)**, and the reference file is not in the desk module, so **the acceptance for the call site inside `RealSeekTests` is the lab's full-target build, not a desk number**.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `resolveSeekFixture`, `SeekFixtureResolution`, `SeekFixtureRefusal`, `SeekFixtureOrigin` or `seekFixtureRepoPath` fails to compile, and **nothing that exists at the base** - `RealSeekTests`, its `KIT` and `requiredFixture` locals - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name real-seek-tests \
       -o .build/libreal-seek-tests.so Sources/real-seek-tests/*.swift
swiftc -I .build -L .build -lreal-seek-tests \
       SEEKFIXTURE-tests.swift -o .build/208-tests
LD_LIBRARY_PATH=.build ./.build/208-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue.

## Definition of done

Return the new file whole, the test file whole, the call site in `RealSeekTests` that resolves through it (and keeps `exit(2)` with the refusal's own text), and the run log with `ALL_CHECKS_PASS n=12`, plus one LEDGER line for `SEEK-FIXTURE`.

**No `NOT_RUN (macOS)` line on this card:** the resolver is pure values, measured on Linux. The call-site compile is the lab's full-target build, stated above.
