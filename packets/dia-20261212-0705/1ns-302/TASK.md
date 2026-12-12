# 1ns-302 - a directory that could not be listed says so, instead of reporting "no sidecars"

Block dia-20261212-0705. Module: GorAVSubtitles. Size M1. Base pin: gorav `1351be55`, `Sources/GorAVSubtitles/SubtitleAutoLoad.swift` sha256 `5a99db1d1d1ca5aeb75641f184c1389874b4b0d2ac558744ca63b1849de303e8` (78 lines).

## Why this row

`SubtitleAutoLoad.discover(forVideoPath:)` answers `[]` for three different conditions and `[]` is also the answer for a directory that simply has no sidecar: the video path has no usable basename, `contentsOfDirectory` threw (permission denied, an unmounted volume, an IO fault), and every entry whose attributes could not be read is dropped out of the candidate list as if it were a directory.

The consumer is real and in the closure: `SubtitleSidecarSession.replaceSource` (`SubtitleSidecarSession.swift:57`) sets `candidates = SubtitleAutoLoad.discover(...)`, so a folder it could not read becomes an empty candidate list, and `loadExactPrimary()` then answers `.refused(.notDiscovered)`. The refusal vocabulary already distinguishes `.notDiscovered` from `.unreadable`, but discovery cannot tell them apart, so the session reports the wrong one.

What the viewer sees: a video with a sidecar that never appears, and a status that says no sidecar was found. On a network volume or a folder with tightened permissions that is a fault reported as a fact, and nothing anywhere names the directory that could not be read.

## The rule this card pins

**Discovery names what it could not read, and the candidate list stays the same.** `discoverOutcome(forVideoPath:)` returns `SubtitleAutoLoad.Discovery`: `.listed(candidates:skipped:)` when the directory was read, `.refused(DiscoveryRefusal)` when it was not. Every sidecar-looking entry that was looked at and not returned rides in `skipped` with a `SkipReason`. `discover` keeps its signature and returns exactly `discoverOutcome(...).candidates`, so which files are returned, and their order, do not change.

## Required surface (product-file patch, no new file)

`files/SubtitleAutoLoad.patched.swift` replaces `Sources/GorAVSubtitles/SubtitleAutoLoad.swift` (base `files/SubtitleAutoLoad.base.swift`, `5a99db1d`, 78 lines; patched sha256 `84e25ce56f8904619bde0a2bbeff427b4cd48cf0245efd530759de0f915d5c46`, 173 lines). It adds:

1. `public enum SubtitleAutoLoad.SkipReason: Equatable, Sendable, CustomStringConvertible` with `.notARegularFile`, `.attributesUnreadable`, `.symlinkUnresolved`, `.symlinkLoop`, `.emptyTag`.
2. `public struct SubtitleAutoLoad.SkippedEntry` (discovered path plus reason).
3. `public enum SubtitleAutoLoad.DiscoveryRefusal` with `.noUsableBasename`, `.directoryUnreadable(String)`.
4. `public enum SubtitleAutoLoad.Discovery` with `.listed(candidates:skipped:)`, `.refused(...)` and the `candidates`, `skipped`, `refusal` accessors.
5. `public static func discoverOutcome(forVideoPath:)`, and `discover(forVideoPath:)` rewritten to return `.candidates`.

The discovery rules themselves are unchanged: the same extension set, the same exact-then-tagged ordering, the same eight-hop symbolic-link resolution with each target resolved against the link's own directory, the same "candidates are discovered paths, never resolved targets", and the same rejection of directories, broken links, loops and special files. The probe loop only records why it stopped.

## The consumer (rule 50/52)

`call site: SubtitleSidecarSession.swift:57` (`candidates = SubtitleAutoLoad.discover(forVideoPath: url.path)`, the only discovery caller in the closure), and behind it `loadExactPrimary()` at `:67`, whose `.refused(.notDiscovered)` is what the host shows today. This is a **product-file patch**, not a new file.

**Not in this card:** teaching `SubtitleSidecarSession` to answer `.unreadable` when discovery is refused. That changes what the session reports, so it is a row of its own; this card makes the fact available.

## Tests

`files/AUTOLOAD-tests.swift` (sha256 `d4ce436f4d8c0d3ec89d9dae03369863ae0693099e363b5bdf7186698dc79f31`), **twelve** checks executed, `ALL_CHECKS_PASS n=12`: an exact-basename sidecar is found with no tag; exact matches come first then tagged matches sorted by path; a directory with no sidecars is a listed, empty answer; an unlistable directory is refused and names the directory; a video path with no usable basename is refused by name; a directory named like a sidecar is skipped as not a regular file; a broken symbolic link is skipped as unresolved; a symbolic link to a real file is still a candidate at its discovered path; an empty tag is skipped with its own reason; an unknown extension is neither a candidate nor a skip; `discover` answers exactly the outcome's candidates for all ten inputs; and a skipped entry carries the discovered path, never a resolved target.

The test builds its own temporary directories, so it needs no fixtures.

## Base

**Base red by construction: at least one diagnostic** (`Discovery`, `DiscoveryRefusal`, `SkippedEntry` and `SkipReason` do not exist at the base). Its text is whatever the run prints. `SubtitleAutoLoad`, `Candidate` and `discover(forVideoPath:)` exist at the base and must not appear as missing.

## Run

```
# module build, subdirectories included
swiftc -emit-library -emit-module -module-name GorAVSubtitles -I .build -L .build -lGorAVCore \$XCC \
    Sources/GorAVSubtitles/*.swift -o .build/libGorAVSubtitles.so

# the card's test
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles -lGorAVCore \$XCC AUTOLOAD-tests.swift -o .build/302-tests
LD_LIBRARY_PATH=.build ./.build/302-tests
```

A/B required: **A** the base file in place compiles to at least one diagnostic and makes no binary; **B** the patched file in place builds and prints `ALL_CHECKS_PASS n=12`. Report the environment, both build exit codes, the run exit code and the verbatim count line.
