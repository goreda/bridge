# in2-213 - AVSYNC-FIXTURE-ARG: the goldens get one home, and an unreadable fixture stops being a verdict

Block dia-20261212-1219. Module: GorAVPlaybackCore (the location), call site `avsync-golden-tests`. Size M1. Base pin: gorav `7e9446b5` (shipped main).

Provenance: full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold. Row `AVSYNC-FIXTURE-ARG`, rank 6 of `IN2-REFILL-r1-2026-12-12.tsv`.

## Why this row

Measured at the pin, `Sources/avsync-golden-tests/AVSyncGoldenChecker.swift` - **3,446 B, 60 lines, git blob sha1 `[product blob]`**:

- **`:51-54`** is the argument gate: `guard CommandLine.arguments.count == 2` and nothing else. The fixture path is `CommandLine.arguments[1]` (`:55`), taken as a bare string.
- **`:45-50`** is the only place the fixture is named, and it names the *argument*, not a path: `//   avsync-golden-tests <goldens.json>`.
- **`:25`** is what a wrong path does today: `runAVSyncGoldens` cannot load it, prints `FAIL cannot load \(path)`, returns `(0, 1)`, and the entry point exits **1**. A missing fixture is therefore scored as a **product FAIL row**, indistinguishable from a golden that disagrees with the decider.
- The documented home `kits/avsync-goldens/goldens.json` **does not exist at the pin** (read at `7e9446b5`: HTTP 404). The fixture is at `archive/kits/avsync-goldens/goldens.json` - **14,744 B, 667 lines, blob `[product blob]`**.

**Consumer, and what a user sees wrong:** the only check that runs the production `AVSyncDecider` against recorded goldens cannot find its own fixture from the tree it ships in, and when a caller guesses wrong the run reports a product failure instead of refusing to measure. The two readings - "the decider disagrees" and "the fixture was not there" - are the same exit code and the same row shape.

## The rule this card pins

**One home for the fixture, and a refusal that is not a verdict.** The documented string and the real string are named constants; the resolver tries the documented path first, then the archive, and refuses with the list it tried, in order, when neither answers. Only a path the probe accepted is ever returned. The entry point resolves through it when no argument is given, keeps the argument when one is, and **refuses before any check runs** (exit 2) when the fixture cannot be read - so a wrong path can no longer print a `FAIL` row.

The usage comment is **not rewritten as prose** and `runAVSyncGoldens` is **not touched**: only the entry-point block at `:51-55` changes.

## Conflict, named before cutting

The 1ns lane's `1ns-001a-hiza` edits the **same file on the same base blob `9c9805f0`**, at the summary-print region (its delta header is tip-numbered `@@ -72,7 +72,9 @@`; on main's 60 lines that is the `:59-60` region). This card's hunk is **above** it at `:51-55`, so this card's anchors stay valid if that one lands first, and its hunk shifts down if this one does. The two do not edit the same lines; they do edit the same file, so whoever lands second re-runs the build.

## Claims, and which of them this card can prove (the split, stated)

1. **The path rule** - documented first, archive second, refusal naming both in order, only probed paths returned. **Proven on Linux**: `ALL_CHECKS_PASS n=14`, zero `^FAIL`.
2. **The documented home is absent on the shipped tree** - the predicate answers `false` for a tree that carries only the archive path, and the tree fact was measured at the pin (404 on the documented path, the archive file present). **Proven on Linux**, as a predicate.
3. **The entry point actually resolves and refuses through it** - the `:51-55` change inside `AVSyncGoldenChecker.swift`. **NOT proven here**: that target imports `GorAVPlaybackCore`, whose `PlaybackCore.swift:11` imports `GorAVCore`, and neither module is on the desk box. That is the `NOT_RUN` row below, and it covers **claim 3 only** - claims 1 and 2 are measured.

## Required surface

New file `Sources/GorAVPlaybackCore/AVSyncGoldensLocation.swift`:

1. `public let avsyncGoldensFileName`, `public let avsyncGoldensDocumentedPath = "kits/avsync-goldens/goldens.json"`, `public let avsyncGoldensRepoPath = "archive/kits/avsync-goldens/goldens.json"`.
2. `public enum AVSyncGoldensOrigin: String, Equatable, Sendable` with `.documented` / `.archive`.
3. `public struct AVSyncGoldensResolution: Equatable, Sendable` with `path`, `origin`.
4. `public enum AVSyncGoldensRefusal: Error, Equatable, Sendable, CustomStringConvertible` with `.notFound(searched:)` / `.noRoot`.
5. `public func resolveAVSyncGoldens(repoRoot:isReadable:) -> Result<AVSyncGoldensResolution, AVSyncGoldensRefusal>` and `public func avsyncGoldensDocumentedHomeIsPresent(repoRoot:isReadable:) -> Bool`.

Call site: `files/AVSyncGoldenChecker.argv.patch`, against base `9c9805f0`.

## Tests

`files/AVSYNCARG-tests.swift`, **fourteen** checks, `ALL_CHECKS_PASS n=14`:
S1 the documented home wins when both exist, S2 the shipped state resolves to the archive, S3 neither readable refuses naming both in order, S4 no root is its own refusal, S4b an empty root too, S5 the archive constant is the tree's path, S6 the documented constant is the documented one, S7 the documented home reads absent on the shipped tree, S8 it reads present when it exists, S9 the refusal text names both paths in order, S10 only a probed path is returned, S11 a trailing slash does not double, S12 the predicate and the resolver agree both ways, S13 the refusal is a catchable `Error` with a non-empty `localizedDescription`.

**Desk check, measured:** `AVSyncGoldensLocation.swift` alone on Linux Swift **6.0.3** - module build exit 0, runner build exit 0 (no warnings), run exit 0, `ALL_CHECKS_PASS n=14`, zero `^FAIL`.

**`NOT_RUN (macOS)` - one row, one claim:** the entry point at `:51-55`, because `avsync-golden-tests` needs `GorAVPlaybackCore`, whose `PlaybackCore.swift:11` needs `GorAVCore`, and the desk box has neither. It covers **claim 3 only** (see the split above). It means **not accepted**: this card is accepted for claims 1 and 2, and claim 3 stays open until the lab's build of that target exists.

## Base

`7e9446b5` with the new file absent. **Predicted base red:** every check naming `resolveAVSyncGoldens`, `avsyncGoldensDocumentedHomeIsPresent`, `AVSyncGoldensResolution`, `AVSyncGoldensRefusal`, `AVSyncGoldensOrigin` or the three path constants fails to compile, and **nothing that exists at the base** - the argv guard at `:51-54`, `runAVSyncGoldens`, `AVSYNC_TOLERANCE_MS` - may appear missing.

## Run

```
mkdir -p .build
swiftc -emit-module -emit-library -parse-as-library -module-name GorAVPlaybackCore \
       -emit-module-path .build/GorAVPlaybackCore.swiftmodule \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/AVSyncGoldensLocation.swift
swiftc -I .build -L .build -lGorAVPlaybackCore \
       AVSYNCARG-tests.swift -o .build/213-tests
LD_LIBRARY_PATH=.build ./.build/213-tests
```

The runner is compiled **without** `-parse-as-library`: it carries top-level checks and the counting epilogue, and it `import GorAVPlaybackCore`.

## Definition of done

Return the new file whole, the test file whole, the entry point resolving and refusing through it, and the run log with `ALL_CHECKS_PASS n=14`, plus one LEDGER line for `AVSYNC-FIXTURE-ARG`.
