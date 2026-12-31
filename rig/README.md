# rig — the proof rig

Every gor diag package from the owner's Mac is turned into typed records (surface, input, observed value and unit, session, build, source line) kept in `corpus/records.jsonl`; `./rig feed <package>` grows the corpus one package at a time, `./rig run` replays scenario files (a surface plus the range we expect) against it and prints one line per scenario and the coverage table, and one rule holds everywhere: **the simulator speaks from recorded observations; it is not Apple's behaviour** — a surface with no record is reported as no coverage, never as green, and no value is ever guessed.

## One command, one verdict (2026-12-25)

Every gate that used to need a runner is one command now, and it is the same command on every instinct's own
machine:

    rig/verdict --tree DIR --sha SHA [--stub-set NAME] [--work DIR] [--out FILE] [--stages ...]
    rig/verdict --compare VERDICT-A VERDICT-B

Six stages, each named in the verdict file: `syntax` (`syntaxgate --check-manifest`, then the parse),
`typecheck` (the module pass, then `rig/gate`: prove-red, the witness, the baseline, per-file typecheck),
`testtarget`, `architecture` (the tree's own `tools/architecture.py --integrity-only`), `portable` (the tree's
own `Tests/portable/run-all.sh`, every sub-suite, one line each) and `replay` (`rig run`).
The file carries the tree, the stub set with its sha1, the declared-gap count, one line per stage, the
provenance line and the boundary. It is committed where `SYNTAX-GATE.txt` is committed, beside the tree it
measured.

Two instincts run it on the same sha and `--compare` says whether they agree. Agreement is the green; a stage
that differs is the finding and is named (`verdict compare: DISAGREE stage=typecheck a=PASS b=FAIL`). One
machine's verdict is an opinion; two agreeing verdicts are a result.

Three things the command will not do. A stage whose input is missing is `NOTRUN` with the input named, and
`NOTRUN` is never a pass - the verdict is red. A run that cannot be shown to go red is `INVALID`, and it is red
for the same reason. And a stub set with no `DECLARED-GAPS.txt` makes the typecheck stage red even when every
file typechecks, because a green resting on undeclared gaps accepts the next gap.

## The delivery criterion, separate from the verdict

A gate that can never pass is not a gate. The verdict is red whenever a stage is not PASS, and that must stay
true - a stage that did not measure is never a pass. But a tree whose only remaining reds are the stub set, the
Linux platform surface and a replay corpus that has no records yet would never ship under that reading, and a red
that mixes those with a real defect teaches a reader nothing. So every verdict file also carries a `delivery`
line, asked on the same measurements:

    delivery READY | NOT_READY
    delivery-criterion zero real product errors; architecture integrity clean; every other arm PASS or NOT_RUN
                       with a named reason; the NOT_RUN list written out so a reader knows what the rig did not check
    delivery-blocking <the line that blocks, with its numbers>     (only when NOT_READY)
    not-run <arm>: <what it did not measure and why>               (one line per arm)

What each clause is answered by:

- **zero real product errors** - `typecheck`'s own `owners[real]` count, the number that separates a stub,
  platform, objc or cascade error from a product one. `UNRESOLVED_AGAINST_STUBS=0` satisfies it; `real>0` blocks; a line with no
  `UNRESOLVED_AGAINST_STUBS=` count blocks too, because a count that is absent has not established zero.
- **architecture integrity clean** - the `architecture` stage must PASS. It is the tree's own record check and a
  gap cannot make it pass.
- **`NOT_MEASURABLE reason=appkit-surface-beyond-stubs`** is not `NOT_RUN`. `NOT_RUN` says this run did not
  measure the file; the next question is whether another run could. `NOT_MEASURABLE` answers it: every
  diagnostic in the file is a stub gap and the file imports AppKit, so the surface it needs is the Mac's and a
  wider scan of the same kind does not reach it. It is printed by `rig/perfile` (per file), `rig/verdict`
  (count of files declared against AppKit) and `rig/apptarget` (module and files lost to that surface), and
  `rig/gate` counts it separately and never lets it read as green. The name was added 2026-12-29: it existed in
  a plan and in no commit, which is why a 92-file scan was still being proposed as the fix for it.
- **every other arm PASS or NOT_RUN with a named reason** - `syntax` must PASS, because a file that does not
  parse is a product defect. A `testtarget` red counts as NOT_RUN only when its diagnostic is `no such module
  'X'` and no module `X` was built; any other red is a test defect and blocks. A `replay` with no coverage is
  NOT_RUN with the corpus named as the reason; a red scenario blocks.
- **the NOT_RUN list written out** - one `not-run` line per arm, with the stage's own measured line, so a reader
  of the verdict knows what the rig did not check rather than inferring it from a colour.
- **the update path's own test** - the tree's `Tests/Architecture/manifest_tree_test.py`, run the way the install
  runs it, is a fifth clause and the strictest: a tree that fails it is NOT_READY whatever the other arms say.
  2026-12-22 is the precedent (an install refused on the owner's Mac while every arm here was quiet) and
  2026-12-25 is the second (a tree with 19 stale manifest counts read as deliverable until this clause existed).
  It exits 0 even when a check fails, so the verdict reads its FAIL line, not only its exit code.

## The toolchain has to be on PATH, and the line belongs here

The tree's own `tools/architecture.py` resolves `swift` from PATH (`ARCH_SWIFT` overrides it) to read the target
graph. With no `swift` on PATH the graph is NOT_RUN, and the message it prints is `swift unavailable:
PermissionError` - which reads like a denied binary and is really an absent one. On 2026-12-25 that line held a
delivery for half an hour and turned the manifest into a stale record, on two seats at once. A gate that needs a
tool must say where the tool is:

    export PATH="$HOME/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin:$PATH"
    export ARCH_SWIFT="$HOME/swift-6.0.3-RELEASE-ubuntu22.04/usr/bin/swift"   # optional; PATH is enough

With that on PATH the same run prints `ARCHITECTURE assessment=PASS graph=PASS findings=0` and
`python3 tools/architecture.py --write` regenerates the manifest rows properly instead of failing closed.

The exit code stays the verdict's, never the delivery line's: no flag turns a red verdict into exit 0. A caller
that wants the delivery answer reads the `delivery` line, and two instincts comparing verdicts compare it too
(`verdict compare: DISAGREE delivery a=READY b=NOT_READY`).

Measured 2026-12-25 01:47 on the 2ddfc14e tree (the last full snapshot in `snapshots/LATEST`): syntax PASS
97 files; testtarget RED - the package declares one test target and the tree carries 46 directories under
`Tests/`, so the lane had been measuring 45 populations the package does not have; architecture FAIL - the
tree's own pinned-bytes assertion, which a snapshot archive cannot satisfy; replay FAIL - 19 scenarios, no
corpus record, and no coverage is not a pass.

## Overlay rectangle trace

Run `python3 rig/scenarios/overlay-trace.py TRACE.tsv` from the repository root.
A trace needs a header with `transition`, `box_x`, `box_y`, `box_w`, `box_h`,
`screen_x`, `screen_y`, `screen_w`, and `screen_h`. Extra columns are ignored.
Use the trace's top-left coordinates: x grows right, y grows down. Supply finite
fixed-point decimal coordinates (up to 32 characters each). Dimensions
must be nonnegative. Exact contact with an edge is inside. Each output row
names the transition and, if outside, each crossed edge with its distance in
trace units. `rig/tests/fixtures/overlay-trace/traces.tsv` is a synthetic example.
This reads TSV geometry only. It does not query displays or replay AppKit.

## Where the rig's coverage stops

The macOS-only shell target imports AppKit and Metal, so this rig cannot typecheck it, and a green rig
must never be read as covering it. A rig that says where its coverage stops is worth more than a rig that
is silent, because the silence gets read as coverage. The gap is named here rather than papered over: do
not claim the shell is covered, and the count of declared gaps travels with every verdict.

The test lane declares its own stop in the same spirit: a C target with no Swift sources is printed as
`testtarget: SKIP` and compiled not at all - CFFmpeg is the standing example - and a SKIP never counts as a pass.
A stubout module and a SKIP are opposite states that read alike in a summary: one exists and is empty, the other was
never measured.

## A green is green only for what it declares

A green that rests on undeclared stub gaps accepts the next one. So a target's green is only green for
the diagnostics that are declared: the accepted baseline and the declared stub holes are the full list
of what the run did not check, and the count of declared gaps travels with the result - a verdict
without that count is not a verdict, it is a number.

## Reproducing the gate on one file

A gate run is worth what its preconditions are worth, so here is the whole recipe rather than the command alone.

1. **Toolchain.** Swift 6.0.3 RELEASE for Ubuntu 22.04, unpacked in the Swift tarball layout. `perfile` resolves
   `swiftc` as `<swift-home>/usr/bin/swiftc`, defaulting to `$SWIFT_HOME` or
   `~/.swift-check/swift-6.0.3-RELEASE-ubuntu22.04`. It is not looked up on `PATH`, and looking for it there is how a
   run gets reported as "no toolchain" when the toolchain is present.
2. **Stub set.** `rig/swift-check/stubs-e`, built by its own builder: `rig/swift-check/stubs-e/build-all-stubs.sh
   <work>/stubmod` prints `swift modules: 33` and the two Clang modules' flags, and the printed flags are checked - a
   file importing both Clang modules typechecks with them as printed. This set is **not** the tree's default set, and
   it is **not** a superset of it: `rig/swift-check/stubs-e/SET-E-DELTA.txt` is the difference file by file, with the
   counts. A run's provenance line names which set it measured, so the two are never confused.
3. **App modules.** `rig/apptarget --tree <tree> --app <tree>/Sources/gor --stubs rig/swift-check/stubs-e --work <work>
   --stub-missing --ffmpeg <ffmpeg include dir>`. It prints module-failure lines for the Mac-only modules and still
   writes empty stubs for them into `<work>/stubout`; that is the designed path, not a failure to work around.
   **The set is a result of the run, not a constant:** the lane does not stub named modules, it stubs every module that
   did not build, writing one empty module per name with the note that its symbols are gaps and not defects. In the
   measured run behind the 189-target sweep `<work>/stubout` held four - GorAVEmbeddedShell, GorAVMetalHarness,
   GorAVMetalPresenter and `gor` - and the last is the app target module itself, so a target that imports `gor` sees an
   empty module. The two Clang modules in step 2 (IOKit and OpenGL) belong to the stub set and are not these.
   **Precondition, and how to meet it:** an ffmpeg 7.1 include tree (the `libav*` and `libsw*` directories). It is not
   vendored here - 4,771 files and about 69 MB of third-party headers, LGPL 2.1 or later, not this repository's to
   license - and it is not fetched here either: the machine this was written on has no route to the network, and a
   checksum nobody verified is the artifact this rig refuses elsewhere. Stage it from a tree you already have:
   `rig/swift-check/ffmpeg-include.sh <ffmpeg-7.1-source-or-dev-dir> <out-dir>`. The script reads `libavutil/version.h`
   and refuses anything whose major is not 59, so a wrong tree fails loudly instead of being measured; it writes
   `<out-dir>/MANIFEST.txt` with the file count, the byte size, the tree sha256 and the licence note, and prints the
   directory to pass to `--ffmpeg`. Measured: staged from a 7.1 source checkout, the module pass then runs with no
   `file not found` lines. A run without it fails at the module pass, which is the honest failure.
   The script was proved by running it, not by reading it: the first version staged only `libav*`, and the module pass
   then failed on `swscale.h` - which is why `libsw*` is staged too. A staging script that has never been run is a
   promise about a header tree, and this one is a measurement of one.
4. **Manifest.** One line: the tree-relative path of the file being measured.
5. **The gate.** `rig/gate --tree <tree> --perfile "rig/perfile --stubs rig/swift-check/stubs-e --stub-modules
   <work>/stubmod --modules <work>/appmod --work <work> --prepend-import Darwin --prepend-import FoundationNetworking
   --xcc-flag=-fmodule-map-file=rig/swift-check/stubs-e/OpenGL/module.modulemap --xcc-flag=-Irig/swift-check/stubs-e/OpenGL"
   --manifest <list> --stub-set gor-stubs-20261222e`
   The provenance line names the tree, the stub set and its sha1, the modules, the cache, the toolchain, the locale and
   the timezone. A run that does not print it is not comparable with one that does.
6. **Two properties of the environment, both measured.** The module cache is bound to its absolute path, and so are
   baseline keys: move or recreate the work directory and every file fails with a PCH-path error that reads like a
   whole-target regression. And a green that rests on accepted diagnostics accepts the next one, which is why the
   accepted count travels with the verdict.

A stub set that makes one file measure clean can make another file measure clean for the wrong reason. The defence is
that every run names its set and every set's delta from the default is written down, not that the sets are kept in step
by hand.

## The product parse gate lives here (2026-12-25 00:56)

`syntaxgate` was written for the rig cases, and the product parse ran on the owner's Mac instead. It runs here now,
driven by `docs/bridge/precut.sh`.

The population is not stored in this repository. The run is handed a product tree and the scope it is measured over,
and it generates the file list from that tree's ref at run time. A list kept here would be the product's own layout
copied into a public tree, and a list typed by hand silently stops covering a file nobody added to it. The list is read
from the ref while the parse walks the working tree, so an uncommitted file is `UNLISTED` and a line whose file is gone
is `STALE`, and either one is red. With no product source given, the gate says so and goes red; it does not fall back to
a path written down here, because that measures whatever tree happens to sit at that path.

Measured on the first run that had a source: 32 files, all of them parsed clean, in 1.3 s, and the run named 2119
.swift files outside the declared scope rather than leaving them unmentioned. A parse needs no SDK, so no file is
skipped for want of a framework; what it cannot catch is names and types, and it says so on every verdict.

What this rig cannot see, measured on the product tree it last typechecked (2026-12-25 00:17 +03) - the input to the
next rig job: the typecheck built 9 of the 17 modules it needed. Three modules never built, so their 37 files were
never typechecked; five more were replaced by stubs, 13 files behind them, and the app target itself is stubbed. That
is 50 product files outside the typecheck at that tree. The boundary is the stub set, not the tree: a module whose
build needs a framework header the stub set does not carry stops at the module build, and a file that imports the
macOS UI and GPU frameworks is never covered by a Linux typecheck at all. Everything that needs those surfaces needs
a Mac - AppKit and Metal types, the Objective-C interop, the macOS-only standard library - and every product error the
run did report on that tree was of that kind, in the app target's own menu code.

## The bridge privacy gate was red before this push, measured (2026-12-25 01:12 +03)

The push that added the product manifest turned the bridge privacy gate red, and the first reading of that red said
the new commit message had carried product file names. That reading was wrong, and it is written down here so it is
not repeated. Measured both ways, same tool, same box: at 567e8681 (with the manifest) and at dd611cb9 (before it)
the summary line is identical - `findings=7909 fail=2 ... commit_commit_RESTRICTED_FILING=1
commit_commit_RESTRICTED_LOCATOR=1` - and the file count moves by one, 35410 to 35411. A commit-surface restricted
finding is a WARN by this tool's own table ("history is not rewritten, so the commit surface can only be a record of
what happened"); the two FAILs are `RESTRICTED_ROW` rows that were already there: RETURNS-IN2TINCT.md:98 and
docs/DISPATCH.tsv:1006. So the red predates this work and the manifest did not cause it.

## The portable stage writes its own receipt

`portable` runs the tree's runner, not a copy of its suites: a suite added to the tree is measured without a
change here. The stage line carries `suites=N/M pass= fail= properties= mutants= elapsed=`, and the run also
writes one row per suite into the tree's `architecture/rig-suites.tsv`:

    suite                     runner  receipt                                       note
    portable/FilmMaskRect     rig     tree=05f37acd0589 PASS p=16 m=4 t=32s        compiles real product sources

The columns are suite, runner, receipt and note. The receipt is the tree's sha, the suite's own result, the
property and mutant counts the suite printed (`-` when it states none, which is a source-wiring check rather
than a runtime suite) and the runner's total time. The note names the cause: an absent input is a different
sentence from a failed assertion, and a suite that cannot find a product file was never able to run.

Nothing fills that file in by hand. It exists so the tree's own record can say "run by the rig" instead of "not
run by the install", and only a run can make that claim. A row for a suite is replaced by the next run; rows for
suites the run did not cover are left alone.

A suite that could not run because the tree does not carry one of its inputs is `NOT_RUN` with the reason, never
`FAIL`: a partial tree billed as a product defect is the wrong red this gate exists to avoid. Only a suite that
ran and went red is `FAIL`, and a red is moved to `MISMATCH` only when the gate proves which side is wrong - the
symbol or member is declared in the tree, and the suite's own shim or compile line does not carry it. Unprovable
stays `FAIL`. The stage line carries four counts and the tree's own size against its own manifest:

    portable NOTRUN suites=19 pass=3 fail=0 notrun=13 mismatch=3 properties=34 mutants=7 elapsed=32s tree-sources=76/76 unmeasured-sources=15 (dir-absent=13 dir-partial=2)

`tree-sources` is read from the PATH COLUMN of the tree's own `architecture/manifest.tsv`, counted against what is
on disk. A regex over the whole file counts paths inside candidate and delivery rows as well, which reports a
population the tree never had (measured 2026-12-25: 76 became 106 and a self-consistent tree read as 30 files
short). On the delivery package at `05f37acd05` the two agree at 76/76.

What the tree does not carry is written out instead, one row per product file its own suites require, in
`architecture/rig-unmeasured-sources.tsv` (path, wanted-by, classification, evidence). A path the tree does not
carry is not a file the tree lacks: the layout moves, and the same file usually exists under another path. So the
classification is `path-not-in-tree` with the measured half in the evidence - `layout moved, nearest real path: X`
or `no counterpart in this tree`. Measured 2026-12-25 on the delivery package: 15 rows, 5 moved (`Player/Input.swift`
is `Controller/Input.swift`, `UI/MenuActions.swift` is `App/MenuActions.swift`, and three more) and 10 with no
counterpart.

A rename is product knowledge, so the mapping lives in the tree, not in this rig:
`architecture/rig-suite-paths.tsv`, five columns - `suite-path`, `real-path`, `mark`, `state`, `reason`. An empty
or `-` mark means the whole file; a filled one means the MARK section of that name inside it, and the row carries
the MARK's NAME, never a line number, because a line moves and a name does not. `state` is `-` or `macos-only`, and
`reason` says why in the tree's own words. A declared MARK that is not in the file is `no-counterpart` with
`no such MARK: <name> does not appear as a MARK in <file>` - an error with its own name, not a silent empty read.
A three-column file still reads (the two missing columns are `-`); a longer one, or a `state` this rig does not
know, is a mapping it cannot judge: the stage is NOTRUN, the reason names the file, the line and the column count,
and the command exits 2. A format that changes quietly is two sides reading different files.

Every row is one of three classes, and the stage line counts them apart:

    unmeasured-sources=15 (resolved-by-path=5 resolved-by-mark=9 macos-only=1 no-counterpart=0)

`resolved-by-path` is the same file under another directory, `resolved-by-mark` is a logical name the tree keeps
as a MARK section, `macos-only` is an entry the tree declares unmeasurable on a Linux host, and `no-counterpart` is
a name this tree does not hold at all. Measured 2026-12-25 on the delivery package with the tree's own mapping: 9
names are MARK sections (`MPVCommand` and `PhotonLoadGeneration` in `Playback/MPV.swift`, `PhotonLookEnvelope`/
`Capture`/`Snapshot` in `Export/Colour.swift`, `StereoDetection` and `StereoGeometry` in `ThreeD/Source.swift`,
`VR180Controller` in `ThreeD/VR.swift`, `MagnetBrowser` in `Media/Torrent.swift`), 5 are files under another
directory, and 1 is macOS-only (`GorAVHostWindow`, declared against `NSWindowDelegate`).

`macos-only` is not a red: it is a coverage fact, and it is written down so the thing that has to run on a Mac one
day stays recorded. The suite that wanted it is marked in the receipt as
`macos-only: this suite's input is declared macOS-only, so it cannot be measured on this host`, not as a missing
file.

The rig does not extract a section itself. The extraction idiom belongs to the tree's own portable suites (the
same four lines `PhotonWire/run.sh` already uses), and when that idiom becomes one shared script the rig calls it:
two instruments measuring one idiom two ways is two numbers tomorrow.

Measured 2026-12-25: 13 suites name a product file the package does not carry (`grep: ./Sources/gor/Stereo/Source.swift: No such file or directory` and the like) and are NOT_RUN. Three reds
are proven suite coverage: `SelectionOwner` compiles `EmbeddedVolumeState.swift` without the file that declares
`ObservationStore` (declared in the tree at `Packages/gorav/Sources/GorAVPlaybackCore/ObservationSurface.swift`),
`ExportContainerPlanTS` carries a harness shim for `ExportSourceStream` without the `evidence` member the tree's
own declaration has, and `MagnetZeroMag` cannot use `MagnetNative.ZeroMagCandidate` because the tree declares it
fileprivate. Each row's note names the proof.

The stage and the command have three exit states and no fourth: 0 every suite passed, 1 a suite ran and failed,
2 nothing failed but something could not be judged (a suite without its input, or a proven mismatch) - printed
with its counts.

## The verdict says where its tree came from

`--source-root` (repeatable) names the delivery package the tree came from - a tarball, a directory, or a
`git:repo@sha` claim - and the verdict carries one line about it:

    source=packet:gor-05f37acd05-part1.tar-c59ec63e.gz+... sha256=c03d197baa2c+... swift-members=687 product-swift=76 in-tree=76 not-in-source=0

The line counts the product files the sources carry against the product files the tree holds. `in-tree` equal to
`product-swift` and `not-in-source=0` is the sentence that the measurement read its whole input from the package it
names; anything else says the run read part of its tree from somewhere it did not declare. A `git:` source this
host cannot materialise is recorded as a claim and says so, rather than implying a checkout nobody can see.

Without `--source-root` the line reads `source=unrecorded`, because a measurement that does not say where its input
came from is not a measurement.

## The ffmpeg headers are a recipe, not a favour

The C shim (`CFFmpeg`) compiles only against an ffmpeg include tree, and a tree someone staged by hand measures
that tree, not the product's pin. The recipe reads the pin from the tree it is measuring:

    sh rig/swift-check/ffmpeg-include.sh --pin <gor tree> <out-dir>     # download, verify sha256, configure, stage
    sh rig/swift-check/ffmpeg-include.sh <ffmpeg-source-or-dev-dir> <out-dir>   # stage a tree the caller has

The first form takes the tarball URL and its sha256 from `Packages/gorav-provider/ffmpeg-provider-source-lock*.json`
and refuses when the download's hash disagrees. It configures with `--disable-x86asm` (nasm is not on a bare host and
configure refuses without it) and generates `libavutil/avconfig.h`, which configure alone does not write and without
which the shim cannot compile. Nothing is hardcoded: no URL, no version, no path.

Measured 2026-12-25 on a host with no libavformat headers: the pin named ffmpeg 7.1, the download's sha256 matched
the lock (`40973d44...`), and staging produced 4612 files. The module pass went from `modules=9/17` to `14/17` with
`ffmpeg=yes`, and the three that still fail are stub gaps (`CoreAudioOutputWatch`, `MTLPixelFormat.bgra8Unorm_srgb`,
`NSApplication.TerminateReply`), not ffmpeg.

The verdict carries one line about it, read from the staged tree's own MANIFEST:

    ffmpeg=ffmpeg 7.1 (libavutil major 59, read from libavutil/version.h) tree-sha256=e45678838544 path=/tmp/ffinc2

Without `--ffmpeg` the line says `ffmpeg=unrecorded`, because `ffmpeg=yes` without a version is a claim nobody can
check.

## No fake tool on the PATH, ever

A stub named `swiftc`, `swift`, `node`, `python`, `gh` or `git` that answers `exit 0` turns every gate that asks
"did it compile" into a green that compiled nothing. Measured 2026-12-26: a 17-byte `#!/bin/sh` + `exit 0` file
named `swiftc` sat in a scratch bin directory on an ops host. It was not on `PATH` (`shutil.which('swift')` and
`shutil.which('swiftc')` both returned None) and nothing in this repo or in `rig/` referenced it, and it was
deleted the same day. On `PATH` it would have made every compile arm pass on a host with no Swift at all.

The rule is unconditional: no fake tool goes on the `PATH` anywhere, for any purpose, tests included. A gate that
can be fooled about whether a compiler exists is not a gate, and a green produced by one is worse than a red,
because it is the green a reader trusts.

## The language mode matches the tree, and the blind spot was one flag (2026-12-27)

Measured on the gor tree at `050c9ab6` (delivery tip `cba42e10`): neither the tree's own manifest nor the vendored
package's manifest declares `swiftLanguageVersions`; both say only `// swift-tools-version:5.9`, and SwiftPM's
default with no declaration is Swift 5 language mode. The tree's own generated package dump agrees: it records
`"swiftLanguageVersions" : null`. The build script passes no `-swift-version`; the only flag it adds to its single
`swift build` call is a module cache path. The upstream package at `98e35adf` is the same.

So a run that passes `-swift-version 5` matches the tree, and matching the tree is correct. Do not change it to v6 on
the theory that the owner's Mac is on v6: both manifests and the build script say v5, and the 2026-12-27 Mac log
settles it on its own - the diagnosis at the seam file's retroactive conformance appears there as `warning:`, three
times, with the note that the missing import will be added implicitly. The compiler adds the missing import itself,
and that line is a warning on that machine, not the cause of the module's failure.

The real blind spot was `-suppress-warnings`, not the language mode: with Swift 6.0.3 in v5 mode and warnings on,
the same warning is produced (rc=0, 101 warnings). Suppressing warnings is what hid it, and a suppressed warning is a
diagnosis the gate chose not to read.

That matters more than it looks, because the failure this was hiding is silent. In the same log the module's death is
one line, `error: emit-module command failed with exit code 1 (use -v to see invocation)`, with no reason on it. The
root cause of that build was not a wrong diagnosis; it was a compiler that said nothing. A rig that only counts
typechecked files would have said "green" about the same silence. What it owes is the sentence the compiler did not
print - which is why a warning nobody suppresses is worth more here than a rule nobody broke.

What this Linux host can and cannot say about that tree, measured with Swift 6.0.3 (`Swift version 6.0.3
(swift-6.0.3-RELEASE)`, x86_64-unknown-linux-gnu): a build of the app target never reaches it - without a provider it
stops at the provider guard's refusal, and with real FFmpeg 7.1 headers exported it builds the C provider module and
16 gorav modules and then stops at the embedded-shell module's AppKit import. Nineteen of twenty Apple modules probed
are absent from this toolchain; only `CoreFoundation` is present. Of the 89 `.swift` files under the app target's
sources, 59 import an Apple-only module (AppKit first in 50 of them), 4 import `Darwin`, and the remaining 26 reach
type checking only with the vendored package's atomics Clang module wired in, where their only errors are four
`cannot find 'PhotonFont' in scope` - a symbol defined in a file that a missing framework keeps out of the set.

A Linux stop at `AppKit` therefore says nothing about the tree. On the Mac `AppKit` exists, that line passes, and the
build reaches the seam. Use it as evidence that this host has no Apple SDK, never as evidence about the tree.

## `empty-by-declaration.tsv` lives in the TESTED tree, and only there

`rig/apptarget` reads the declaration from the tree it is measuring (`git show <ref>:rig/empty-by-declaration.tsv`),
because "this module compiles to nothing on this platform, and here is why" is a statement about that tree. A copy kept
here would be a second answer to the same question, and the day the two drifted the gate would speak the older one -
measured 2026-12-31: the bridge carried a 785-byte short-reason copy while the approved file was 1,753 bytes with its
risk and its states. The copy is deleted rather than generated: a generated copy is still a second file that can be
stale. When the declaration changes, it changes in the tree that carries the module.
