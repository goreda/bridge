# swift-check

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
- `absent` — manifest files that belong to no target (and are not an excluded nested package).
- `excluded` — manifest files inside a package nested in another package's sources (lab fixtures).
  `--all-packages` typechecks those too.

Exit 0 clean, 1 errors or gaps, 2 setup problem.

`--names N` prints up to N diagnostics as `file:line:col: text`. `--gaps` prints the gap histogram,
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

Today: `XCTest` (the assertions and the test-case shape the tree uses, with XCTest's own autoclosure
signatures). Everything else is still a gap and is reported per module.
