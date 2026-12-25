# swift-check

## A stub set may never shadow a module the toolchain already provides

If a module is present in the toolchain, the set does not carry it. The rule is not stylistic: on
2026-12-25 a CoreFoundation stub was added to a set to fix a build failure, and it did the opposite. The
toolchain already ships CoreFoundation as a Clang module, so the stub shadowed it and replaced real
declarations with thin fakes: the same tree, the same instrument and the same per-file run went from 1432
diagnostics to 1533 (real 322 -> 389, platform 90 -> 41). Two probes on one file showed the mechanism: with
the stub absent, `CFRelease` answers "unavailable: Core Foundation objects are automatically memory
managed" (the real module, which knows the symbol); with the stub ahead of it on the import path, the same
line answers "cannot find 'CFRelease' in scope" (the stub, which does not).

The set named `gor-stubs-20261226b` was withdrawn for this reason. Before adding a module to a set, ask the
compiler whether the module is already there:

    swiftc -typecheck <(echo 'import <Module>')      # resolves from the toolchain alone

A module missing from a build of the set is usually an ORDER problem, not a missing module: a framework stub
that imports another one fails if it is compiled first, and the fix belongs in the builder's order
(`rig/apptarget` reads the order out of the declared imports), not in a new stub file.

Run a Swift tree's logic on Linux, so a Mac is needed only for what a Mac alone can prove.

    ./run.sh --manifest LIST [--mode parse|typecheck] [--root DIR] [--asm] [--swift-home DIR]
             [--names N] [--gaps] [--jobs N] [--clean] [--all-packages] [--continue]

`LIST` is one repo-relative path per line; blank lines and `#` comments are ignored.

- `parse` (default): `swiftc -parse` on every file. Catches syntax the compiler rejects. Needs no
  framework stubs, so it works on any tree today.
- `typecheck`: the tree's own SwiftPM manifests decide what a module is. Every target is built with
  `swiftc -emit-module` against `stubs/` and against the modules already built, in dependency order,
  so a file is typechecked with the same neighbours it has on the Mac. Catches a wrong signature, a
  missing import, a wrong type and a wrong argument order.
- `--asm`: builds x265 (assembly on) and x264 (assembly on) with the same flags the export provider
  recipe uses and prints their version lines, so "assembly is on" is measured off a Mac.

Output is one summary line, then the largest gap classes and error classes:

    swift-check: typecheck files=377 missing=208 errors=0 targets=124 absent=0 excluded=5
    swift-check:   gap-1 class: module:AppKit (diagnostics=1 files=1)
    swift-check: blocked-by-module: AppKit=88 gor=10 GorAVDRPU=2

- `files` — manifest files that belong to a target of the tree.
- `missing` — files in a target that did not build and whose only diagnostics were a missing
  declaration: not typechecked, for a reason that is a gap in this directory or in stubs/, never a
  product defect by itself.
- `errors` — diagnostics that are not a missing declaration. This is the number that means something
  is wrong in the tree.
- `platform-blocked` — files with a diagnostic that is a macOS-versus-Linux difference in the
  standard libraries (a type that moved to FoundationNetworking/FoundationXML, CFString/String
  bridging, ProcessInfo.thermalState). Not a stub gap and not a product error.
- `objc-blocked` — files that need Objective-C interop (`@objc`, `#selector`). The Swift frontend
  refuses that on Linux, so no stub can typecheck them here.
- `absent` — manifest files that belong to no target (and are not an excluded nested package).
- `excluded` — manifest files inside a package nested in another package's sources (lab fixtures).
  `--all-packages` typechecks those too.

Exit 0 clean, 1 errors or gaps, 2 setup problem.

Every run also prints three standing lines: the `selfcheck` result, the `boundary` line (stub
inventory and how many files keep Mac-only code behind `#if os(macOS)`), and, when the tree is clean,
the sentence that says it is a Linux approximation rather than a Mac build. A clean run never says
"green", "PASS" or "compiled".

`--names N` prints up to N diagnostics as `file:line:col: text`. `--per-file` prints one line per
manifest file with its own error, stub-gap, platform and objc counts, which is the form a lane needs
when it only cares about the files it is about to ship. Each of those lines ends in
`module=built` or `module=NOT-BUILT (attribution only)`, and the summary says how many modules built:
a file inside a module that did not build has no diagnostic attributed to it, which is weaker than
being built, and the output never lets the two read the same. Check the merged result of a branch,
not the branches one at a time; a file can be clean alone and broken beside its neighbours. `--gaps` prints the gap histogram,
which stub class is missing and the top symbols in it, plus `blocked-by-module`, the number of files
each missing module is holding back. `--jobs N` sets parallelism (default 2; one CPU runs best at 1).
`--continue` keeps going after an error inside a target: better diagnostics, several times slower.

## What the typecheck actually reads

- SwiftPM targets only, discovered by loading each `Package.swift` (`swift package dump-package`).
  Files no target claims are grouped by directory and typechecked as scripts, because that is what
  they are.
- C targets (a `module.modulemap`, no Swift sources) are imported through their own module map. A
  header kept in `include/` gets the same map with an absolute path; nothing else about the map is
  changed.
- A vendored ffmpeg provider is used as it ships: the tree's own `ffmpeg-*.tar.xz` is extracted and
  the C shim compiles against those real headers. Two headers are produced by configure rather than
  shipped (`avconfig.h`, `ffversion.h`); the rig writes the little-endian x86_64 values.
- Results are cached per target under `.build-check/`, keyed by the content of the target's sources,
  the modules it imports and the stub modules. An unchanged tree re-runs in seconds. `--clean` throws
  the cache away.
- The compiler's module cache lives inside `.build-check/`, not in the home directory: a compiler
  killed mid-run leaves a lock that blocks the next one, and one stale lock can cost minutes.

## Privacy rule

This repository is public and the pipeline is general. **No product file list and no product source
lives here.** The manifest is supplied at run time by the caller, and the default output carries
counts, gap classes and error classes only, never a file name, a path or a line of product code. A
caller that needs the names passes `--names`.

## Boundary, written once

A green run here means the logic typechecks: every declaration the tree uses is declared somewhere
the compiler can see, with the types the call sites demand. It does not mean the app builds, links
against Apple's frameworks, or behaves correctly on a Mac. Reports must say "typecheck clean", never
"compiled".

Two boundaries are measured, not glossed:

- `#if os(macOS)` blocks are not compiled on Linux, ever. A tree that keeps Mac-only code behind that
  guard has that code unproven here, and no stub can change it.
- `#if canImport(X)` blocks are false until a stub module for X exists. Each stub turns skipped code
  into checked code, which is the reason to widen `stubs/`; a green run over an unstubbed framework
  is green over code the compiler never read.

## stubs/

One module per framework, declaring only the signatures the product uses. **This proves signatures
and types, not Apple behaviour.** A missing declaration here is a gap in this directory, not a
product defect, until the signature is checked against Apple's documentation. Where a symbol cannot
be declared honestly, it stays missing and is counted; it is not faked into existence.

Today: `XCTest`; `AppKit`; `CoreGraphics`, `QuartzCore`, `ObjectiveC`, `Darwin`, `IOKit` (as a Clang
module with the `ps` submodule); `CoreVideo`, `AudioUnit`, `AudioToolbox`, `CoreAudio`; and empty
placeholder modules for the frameworks the tree imports but whose symbols are not yet declared
(AVFoundation, Metal, CoreML, VideoToolbox, CoreMedia, CoreText, ImageIO, UniformTypeIdentifiers,
Vision, Accelerate, CoreImage, ScreenCaptureKit, WebKit, ApplicationServices, Security, Compression,
CryptoKit, CommonCrypto, CoreLocation, CoreMIDI). An empty module is honest: the import resolves and
every symbol stays a counted gap. A guessed signature is not.

One recorded limitation: `AURenderCallback` on macOS is a `@convention(c)` function pointer. A C
calling convention cannot be declared over structs that exist only in a stub, so the attribute is
dropped and the parameter list kept exact. A capturing closure passed where macOS demands a C
function pointer would be accepted here; that is the one place these stubs are more permissive than
the Mac.

## The self-check

A gate that cannot go red is not a gate, so every typecheck invocation writes a scratch package with
one deliberate type error and runs the same pipeline on it. If the result is not red with the line
named, the run prints `SELFCHECK FAILED` and exits 2.

## The app-target lane (rig/perfile)

    rig/perfile --tree <gor tree> --app <tree>/Sources/gor \
      --stubs rig/swift-check/stubs --stub-modules <work>/stubmod --modules <work>/appmod \
      --prepend-import Darwin --prepend-import FoundationNetworking --manifest <list> --names

Typechecks the gor app target one file at a time: primary-file attribution with the other files as
context, against a pinned stub set. Its standing role is a pre-flight for any tip about to be
installed - run it, report bucket 3 only. An empty bucket 3 does not mean the tip builds; it means it
will not fail for a reason Linux could see. It cannot see what the Mac sees.

Pinned input: the stub set is a dated zip (gor-stubs-20261222c, zip sha256 0f8d2def78c8e494...).
Version by that sha and the source hashes in its MANIFEST.md, never by .swiftmodule hashes - Swift
embeds paths and timestamps, so two identical builds differ by hash while behaving identically.

On 2026-12-22 this lane went red on a real source error that had blocked three installs that day, and green on the same tree once it was fixed: bucket 3 went 1 -> 0 with the same stub set, the same flags and the same 75 files. That is the sentence the lane is worth: it catches real source errors, and it caught that one.

Bucket 3 is the only bucket that matters for the product. Bridging (CFString/CFDictionary, 65) and
missing framework members (746) are Linux's own limits. The 43 "is a get-only property" diagnostics are
one stub gap - a stub declaring a property without a setter where macOS has one - not source defects.

### Three buckets, and they add up to the file count

The summary line's file counts are `clean`, `red` and `diagnostics-not-real`. `clean` is a file whose
frontend said nothing at all; `red` is a file carrying at least one product diagnostic; `diagnostics-not-real`
is a file that produced diagnostics and none of them a product defect - stub gaps, the Linux platform surface,
objc sites, cascades, unresolved names. Each such file gets one `NOT-REAL` line naming the classes that took
its diagnostics, and a run where the three buckets do not add up to the file count is refused (`BUCKET-MISMATCH`,
exit 2) instead of printing a sentence that describes fewer files than were measured. `perfile` has three exit
states and no fourth: 0 judged and clean, 1 judged and red, 2 could not judge and says why (this bucket mismatch,
a class bill that does not add up, a missing toolchain or stub set, a witness that compiled clean). Measured 2026-12-25 on the
five-file delivery manifest at `05f37acd05`: `clean=1 red=2 diagnostics-not-real=2`, Torrent.swift's 85
diagnostics and Files.swift's 24 both inside the third bucket, real=0 in each. `--progress` prints the same three
words per file, so a run cut short cannot report a not-real file as clean.

A member gap is a stub gap only when the run has evidence that the member is out of its sight. A receiver that
is the tree's own type still says nothing about the member when the class it inherits from is one this set never
declares, so the stub-gap line names that case instead of the diagnostic falling to `product`:
`stub-gap ... symbol=GorAVPlayerHost.window stub=absent-superclass(NSWindowController)`. A tree class with no
superclass inherits nothing, so the same diagnostic there stays a product error. Both cases are fixtures in
`rig/probes/20261225-member-gap-superclass/`, and the rule's chain stops at any superclass the set does declare,
because MEMBER_GAP's existing evidence owns that case.
