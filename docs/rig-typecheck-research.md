# Typechecking Darwin-only Swift on Linux

Literature, references and a design for the rig.

Scope: how to take Swift source that belongs to a macOS app target (files that `import AppKit`,
`Metal`, `AVFoundation`) and get a *type check* of it on Linux, with no Apple SDK, and make the
result trustworthy enough to gate a delivery. Everything below is about the compiler, the module
system and the gate. Nothing here is about Apple's runtime behaviour: a green type check is not a
Mac build and not a run.

Conventions: **Measured** means the command was run on the pinned toolchain in this repository and
its output is quoted. **Hypothesis** marks a claim that follows from the sources or from a fixture
but was not verified on the real tree.

Toolchain used for every measurement: Swift 6.0.3 (`swift-6.0.3-RELEASE`), Ubuntu 22.04, x86_64,
installed by `rig/swift-check/bootstrap.sh`.

---

## 1. The compiler surface

### 1.1 Three modes, three different proofs

| Invocation | What the compiler does | What it catches |
| --- | --- | --- |
| `swiftc -parse` | Lexes and parses each file on its own | Syntax only. No imports resolved, no names resolved. |
| `swiftc -typecheck` | Parses, resolves imports, builds a module from the given files, type checks declarations and bodies, emits nothing | Missing modules, unknown names and types, wrong argument labels/arity/types, wrong member access, non-conforming protocols, unbound generics |
| `swiftc -emit-module` | Same frontend work as `-typecheck`, plus serializes a `.swiftmodule` | Same as `-typecheck`; the module file is what lets the next target see this target's declarations |

Driver help on the pinned toolchain (**Measured**):

```
  -typecheck              Parse and type-check input file(s)
  -emit-module            Emit an importable module
  -parse-as-library       Parse the input file(s) as libraries, not scripts
```

`-parse` is the mode that catches nothing useful for a gate. The difference is not academic: the
rig's own case set records a real Mac build where the defect was a use-before-declaration and an
out-of-scope binding, both of which parse cleanly and only exist as type-check diagnostics
(`rig/cases/scenarios.txt`).

Source: Swift compiler docs, `docs/TypeChecker.md`
<https://github.com/swiftlang/swift/blob/main/docs/TypeChecker.md> — describes the constraint
solver, the expression type-checking pass and the fact that a body is type checked once the type
checking of its context has computed a type. Debugging switches for that solver are documented in
`docs/DebuggingTheCompiler.md`
<https://github.com/swiftlang/swift/blob/main/docs/DebuggingTheCompiler.md>.

### 1.2 Frontend options that matter for a gate

All definitions below are from the compiler's option tables, so they are the compiler's own
contract, not a blog's description:

- `-typecheck` — driver flag, "Parse and type-check input file(s)" (`swiftc --help`, **Measured**).
- `-emit-module` / `-emit-module-path` — "Emit an importable module" / "Emit an importable module
  to `<path>`" (`include/swift/Option/Options.td`
  <https://github.com/swiftlang/swift/blob/main/include/swift/Option/Options.td>).
- `-primary-file` — `Separate<["-"], "primary-file">`, `Flags<[FrontendOption, NoDriverOption,
  ArgumentIsPath]>`, `HelpText<"Produce output for this file, not the whole module">`
  (`include/swift/Option/FrontendOptions.td`
  <https://github.com/swiftlang/swift/blob/main/include/swift/Option/FrontendOptions.td>, lines
  107-109). It is a *frontend* option: it must be passed to `swiftc -frontend`, not to the driver.
  This is the only mechanism in the compiler that says "diagnose this file, in the context of these
  other files".
- `-continue-building-after-errors` — `Flags<[FrontendOption, DoesNotAffectIncrementalBuild]>`,
  `HelpText<"Continue building, even after errors are encountered">`
  (`Options.td`, lines 1030-1032).
- `-module-cache-path` — `Separate<["-"], "module-cache-path">` (`Options.td`, line 587). Needed
  when several compiler invocations run in parallel: a shared cache left by a killed compiler
  blocks the next one on its lock.
- `-parse-as-library` — required for a module that has no `main.swift`; without it the frontend
  treats the first file as top-level code and rejects `@main` and library-only declarations.
- `-enable-objc-interop` — see §3.1; without it every `@objc` member is an error on Linux.
- `-driver-batch-count`, `-driver-batch-size-limit`, `-driver-batch-seed` — driver options that
  control how the driver partitions files into batch-mode frontend invocations (`Options.td`, lines
  151-157). `-enable-batch-mode` / `-disable-batch-mode` choose whether that partitioning happens
  at all.

### 1.3 The diagnostic budget, and why one file can hide another

The frontend is not a per-file reporter. In a single invocation over N files, the compiler
type-checks the files in order and stops when it has produced enough errors; the files after the
stop point are never diagnosed. `-continue-building-after-errors` pushes it further, but the
distribution is still the compiler's choice, not a contract: it is a "keep going" hint, not a
guarantee that every file is diagnosed.

**Measured**, two-file module, stub surface present, `noisy.swift` declaring functions that return
AppKit types the stub set does not declare, `real.swift` containing a call with a missing argument.
Two noise sizes, 30 gaps and 300 gaps:

```
30-gap fixture
# swiftc -emit-module -module-name M -I <stub-modules> noisy.swift real.swift
28 errors, all in noisy.swift
real.swift diagnostics: 0

# swiftc -emit-module -module-name M -I <stub-modules> -continue-building-after-errors noisy.swift real.swift
57 errors
real.swift diagnostics: 1

300-gap fixture
# swiftc -emit-module -module-name M -I <stub-modules> noisy300.swift real.swift
280 errors
real.swift diagnostics: 0

# swiftc -emit-module -module-name M -I <stub-modules> -continue-building-after-errors noisy300.swift real.swift
561 errors
real.swift diagnostics: 1
```

So in this fixture
`-continue-building-after-errors` does reach the second file; the masking is a *budget and order*
effect, not a fixed rule. On the real `gor` app target the same effect was observed the other way:
a file carrying 234 stub-gap diagnostics stopped the distribution before a sibling file's real
error was ever reported, and `-continue-building-after-errors` spread 49 diagnostics without
reaching that file (measurement reported by the rig seat on 2026-12-22; not reproduced in this
document). **Hypothesis**: the difference is the per-file diagnostic state — a file that fails
early in name resolution consumes the budget in a phase that the "keep going" flag does not
re-enter for later files.

The consequence for a gate is the important part: *any* design where several files share one
compiler invocation can report green for a file that was never diagnosed. §6 and §7 turn that into
a hard rule.

---

## 2. Module resolution without an SDK

### 2.1 What "no such module 'AppKit'" actually means

`import AppKit` asks the frontend for a module named `AppKit` through the import search path. On
macOS that module comes from the SDK: `AppKit.framework/Modules/AppKit.swiftmodule` (a serialized
Swift module or a `.swiftinterface`) plus the framework's headers. On Linux there is no SDK, no
`AppKit.framework`, and no framework search path, so the import fails at the earliest stage of
name lookup. The error is not about the framework being unavailable at run time; it is about the
compiler having no declaration source to read.

**Measured** (`Input.swift` is `Sources/gor/Player/Input.swift` from the recorded `gor` tree,
`snapshots/2ddfc14e`):

```
$ swiftc -typecheck Sources/gor/Player/Input.swift
Sources/gor/Player/Input.swift:1:8: error: no such module 'AppKit'
```

The fix has to supply *declarations*, in one of the four shapes below.

### 2.2 Swift stub modules

A directory of Swift source, compiled once with `-emit-module`, is a module the frontend will find
with `-I <dir>`. This is the shape the rig uses (`rig/swift-check/stubs/<Framework>/<Framework>.swift`):

```
$ swiftc -emit-module -parse-as-library -suppress-warnings \
    -module-name AppKit -emit-module-path .build-check/stub-modules/AppKit.swiftmodule \
    -swift-version 5 -I .build-check/stub-modules stubs/AppKit/AppKit.swift
```

Stub modules can import each other (`AppKit` re-exports `Foundation`, `CoreGraphics`,
`QuartzCore`, `ObjectiveC`), which mirrors the real framework's re-export graph and is why a file
that only imports `AppKit` can still use `CGRect` and `NSObject`.

Rule the stub set must follow, and the reason a stub is not a mock: a declaration is written only
where the API is one the framework documents *and* every call site in the tree compiles against it.
A stub that invents a signature produces a false red at the call site; a stub that omits a member
produces a false red at the call site too. Both are visible in **Measured** experiment 3 below.

### 2.3 Clang module maps for C-shaped frameworks

Frameworks with a C surface (IOKit, CommonCrypto, Accelerate, AudioToolbox, Security, Darwin's
libc) are not Swift modules on macOS; they are Clang modules built from headers through a module
map. The same works on Linux: write a `module.modulemap` next to a header, and pass it to the Swift
frontend through `-Xcc`:

```
module IOKit {
  header "IOKit.h"
  export *
  module * { export * }
  explicit module ps { header "ps.h" export * }
}
```

```
$ swiftc -emit-module -module-name IOKit -emit-module-path <out>/IOKit.swiftmodule \
    -Xcc -fmodule-map-file=stubs/IOKit/module.modulemap -Xcc -Istubs/IOKit \
    -Xcc -Istubs/IOKit/include -swift-version 5 stubs/IOKit/IOKit.swift
```

A Clang module map is the only way to answer a *submodule* import such as `import IOKit.ps` or
`import OpenGL.GL3`; a Swift stub module cannot have submodules. Clang's module semantics — one
module built from a set of headers, with `explicit` submodules and `export *` re-export — are
documented in <https://clang.llvm.org/docs/Modules.html>.

### 2.4 `.swiftinterface` and binary interfaces

A `.swiftinterface` is a textual, compiler-version-independent form of a module's public
declarations. It is what Apple ships in frameworks built with library evolution, and it is a legal
input to `-I`: a `.swiftmodule` directory or a `.swiftinterface` file both answer an `import`.
The interface text is ordinary Swift source with `@_exported` imports and availability attributes,
so it is readable and diffable. Source: `docs/LibraryEvolution.rst`
<https://github.com/swiftlang/swift/blob/main/docs/LibraryEvolution.rst> and the Swift blog post on
evolving Swift on Apple platforms after ABI stability <https://www.swift.org/blog/library-evolution/>.

Two limits matter for a Linux gate:

- A `.swiftinterface` is a *declaration* artifact. It carries no bodies, so it proves nothing about
  behaviour, exactly like a stub.
- Apple's interfaces are written for an Apple target; the module they belong to re-exports other
  Apple modules, so consuming one without the rest of the SDK usually fails on the next import.
  **Hypothesis**: a single extracted `.swiftinterface` is not a practical SDK substitute; the
  practical unit is a hand-written stub set whose surface is driven by the tree's call sites.

`swiftc -emit-module-interface` produces this format from a module you build yourself, which is a
useful way to publish a stub set as a binary interface instead of source.

### 2.5 SwiftPM `systemLibrary` targets

SwiftPM models a system library as a target type that carries no Swift source: a `module.modulemap`
plus optional `pkgConfig` and `providers`. That is the sanctioned way for a package to say "this
module comes from the system, here is its map". For the rig this matters for two reasons: a tree
that already declares such a target gives the compiler its map for free, and a stub set can be
delivered to a package as a system-library-style module rather than as a source directory.
Documented in the package manifest API reference
<https://docs.swift.org/swiftpm/documentation/packagedescription/target/systemlibrary(_:)>.

### 2.6 Search paths

The three flags a Linux type check needs, and nothing more:

- `-I <dir>` — Swift module search path (stub modules, dependency modules built earlier).
- `-Xcc -I<dir>` — Clang header search path, for a Clang module's headers.
- `-Xcc -fmodule-map-file=<path>` — the map itself, per Clang module.
- `-F <dir>` — framework search path. On Linux there are no `.framework` bundles to find, so `-F`
  is not a substitute for `-I`; it only helps if the stub set is packaged as a framework-shaped
  directory.

---

## 3. What a stub cannot do

### 3.1 `@objc` needs the interoperability flag

**Measured**: the same file, same stubs, without the flag:

```
input_like.swift:13:6: error: Objective-C interoperability is disabled
```

With `-enable-objc-interop` the same file is clean (0 errors). This is the single most common
false red in a Darwin-file gate: app-target code is full of `@objc` selectors, `@objcMembers`,
`#selector`, and `NSObjectProtocol` conformances. The flag lets the frontend accept the attribute;
it does not provide an Objective-C runtime, and it does not make `#selector` resolve to a real
selector. **Measured**: with the flag, a `@objc` method and an `NSEvent` closure type check clean.

What still breaks under the flag, and cannot be fixed by stubs:

- `#selector(...)` against a method that the stub declares with a different signature.
- `@objc` protocol requirements from the Objective-C runtime (`NSObjectProtocol` methods that are
  implemented by the runtime rather than by Swift code).
- Class-name-based lookup (`NSClassFromString`), KVC (`value(forKey:)`) and `responds(to:)` — all
  compile against any stub, all unverifiable here.
- `dynamic` dispatch and method swizzling.

### 3.2 Availability

`@available(macOS 11.0, *)` on Linux is accepted and ignored: there is no Apple platform to check
it against, and the runtime check compiles away. So a file that guards a symbol behind
`if #available(macOS 11, *)` type checks the *unguarded* path on Linux too. The gate must not treat
"it type checks" as "the availability annotation is right"; a missing `@available` is invisible.

### 3.3 Toll-free bridging

Conversions between CoreFoundation types and their Swift counterparts (`CFString` <-> `String`,
`CFData` <-> `Data`) are implemented by the Apple SDK's bridging, not by the Swift compiler. A
hand-written stub cannot express them. The rig already classifies these separately rather than
counting them as product errors (`STUB_BRIDGE` in `rig/swift-check/swiftcheck.py`).

### 3.4 `#if os(macOS)`

On Linux the `os(macOS)` branch is not compiled. A file whose whole body sits inside that branch
type checks as an empty file. This is the largest blind spot of the approach and it must be
reported, not hidden: the rig counts the files it skipped for this reason and prints the count in
its boundary line.

`#if canImport(AppKit)` is different: with the stub set on the search path `canImport` is true, so
the Darwin branch is the one that gets compiled — which is what a gate wants, and which is also
why the stub set must be complete for that branch.

---

## 4. Prior art

- **swift-corelibs-foundation** <https://github.com/swiftlang/swift-corelibs-foundation> — the
  reference example of reimplementing an Apple framework's *declarations and behaviour* for Linux.
  It is the reason `Foundation`, `NSObject` and `NSNotification` already exist on Linux, and the
  reason a stub set does not have to cover Foundation.
- **Tokamak** <https://github.com/TokamakUI/Tokamak> — a SwiftUI-shaped API implemented for
  non-Apple platforms. Prior art for "declare the Apple surface, own the implementation" and for
  keeping the declared surface close enough that app code compiles unchanged.
- **OpenCombine** <https://github.com/OpenCombine/OpenCombine> — Combine's surface for platforms
  without Combine. Same pattern, different framework, and a demonstration that a surface-only
  reimplementation is a viable maintenance object.
- **SwiftPM `systemLibrary` targets** (§2.5) — the packaging mechanism for a module that is a map
  plus headers rather than Swift source.
- **`#if canImport`** — the language-level tool for separating Darwin code from portable code.
  Proposal SE-0212 introduced `canImport` alongside `compiler(>=)`
  <https://github.com/swiftlang/swift-evolution/blob/main/proposals/0212-compiler-version-directive.md>.

Common shape across all of them: the Darwin-specific code is *kept*, and a declaration surface is
supplied for the platform that lacks the framework. None of them proves Apple's behaviour on
Linux, and none claims to.

---

## 5. Measured experiments

Toolchain: Swift 6.0.3, Ubuntu 22.04 x86_64. Stub modules built by the rig into
`rig/swift-check/.build-check/stub-modules` (29 modules).

### Experiment 1 — an app-target-shaped file against the stub set

File (`input_like.swift`): imports `AppKit`, `CoreGraphics`, `CoreImage`, `Darwin`, `QuartzCore`;
an `NSView` subclass with an `@objc` method, an `NSEvent` closure, `NSScreen.main`,
`NSColor.controlAccentColor` under `@available(macOS 11.0, *)`.

```
$ swiftc -typecheck -I .build-check/stub-modules input_like.swift
input_like.swift:13:6: error: Objective-C interoperability is disabled

$ swiftc -typecheck -enable-objc-interop -I .build-check/stub-modules input_like.swift
(no output; 0 errors)
```

Result: **green with the flag, red without it**. The stub surface covers the file; the flag, not the
stub, was the missing piece.

### Experiment 2 — the same file with no stub path

```
$ swiftc -typecheck input_like.swift
input_like.swift:1:8: error: no such module 'AppKit'
```

Result: **red at the first import**, as expected. This is the baseline that proves experiment 1's
green came from the stub set and not from something already on the toolchain.

### Experiment 3 — a symbol the stub set does not declare

File: `func declared() -> NSToolbar { NSToolbar(identifier: "x") }` and
`func undeclared() -> NSTouchBar? { nil }`.

```
$ swiftc -typecheck -I .build-check/stub-modules absent_symbol.swift
absent_symbol.swift:5:22: error: cannot find type 'NSTouchBar' in scope
absent_symbol.swift:4:54: error: argument passed to call that takes no arguments
```

Result: **red, and for two different reasons that must be told apart**. `NSTouchBar` is absent from
the stub set, so its use is an error — that is the gate doing its job. The `NSToolbar` line is a
*stub fidelity* error: the stub declares `NSToolbar` with an initializer that takes no arguments,
while the real API is `init(identifier:)`. A wrong stub signature turns correct app code red. A
gate that cannot separate "the product uses an undeclared symbol" from "the stub is wrong" will
report stub bugs as product bugs, and the fix belongs in the stub, not in the product.

### Experiment 4 — one file's diagnostics masking another file's error

Module of two files: `noisy.swift` (30 functions returning AppKit types the stub set does not
declare) and `real.swift` (a call with a missing argument).

```
$ swiftc -emit-module -module-name M -I <stub-modules> noisy.swift real.swift
28 errors, all in noisy.swift
real.swift diagnostics: 0

$ swiftc -emit-module -module-name M -I <stub-modules> -continue-building-after-errors noisy.swift real.swift
57 errors
real.swift diagnostics: 1

$ swiftc -frontend -typecheck -I <stub-modules> -primary-file real.swift noisy.swift
real.swift:7:19: error: missing argument for parameter #2 in call
```

Result: the default module build **loses** the real error; `-continue-building-after-errors`
recovers it in this fixture but not by contract; `-primary-file` always attributes it, and reports
exactly one file's diagnostics. That is the mechanism the gate must use.

---

## 6. Diagnostic attribution: the concrete problem to solve

Problem statement (measured on the `gor` app target): a single file carrying 234 stub-gap
diagnostics stops the frontend's diagnostic distribution, so a real error in another file of the
same module never appears. Deleting an argument in `Input.swift` therefore does not turn the type
check red: the mutation is invisible, and a gate that reports green on that tree is reporting a
file it never diagnosed.

Three mechanisms, in increasing strength:

1. **`-continue-building-after-errors`** (weakest). Keeps the frontend going past errors. Measured
   above to recover the sibling error in a small fixture; measured on the real tree *not* to reach
   the mutated file. It changes no contract, so it cannot be the gate's only defence.
2. **Batch partitioning** (`-enable-batch-mode` with `-driver-batch-count`). The driver splits the
   module into several frontend invocations, so one partition's errors cannot consume another's
   budget. Better, still compiler-chosen: the partition boundaries are the driver's, and a single
   large partition can still swallow a file.
3. **One primary file per invocation** (`swiftc -frontend -typecheck -primary-file F <rest>`).
   Every file gets its own invocation, its own error budget, its own exit status, and its own
   diagnostics. The module context is preserved because the other files are still passed. This is
   the only mechanism that gives a per-file verdict the gate can trust.

The gate's rule that follows: **a file is green only when a compiler invocation whose primary file
is that file produced no error for it.** A file that was not the primary file of any invocation is
`BLOCKED`/unattributed, never green. This is already the shape of the rig's per-file report
(`--per-file` prints `errors=… stub-gaps=… platform=… objc=… module=built|NOT-BUILT (attribution
only)`); the change is to make the attribution pass mandatory for the gate verdict instead of a
reporting extra.

Two supporting rules:

- **Budget per file.** A file with more than a fixed number of diagnostics is reported `BLOCKED`
  (it is a stub gap, not a product verdict). One file's noise then cannot make the run's result
  unreadable, and it cannot be mistaken for a clean file.
- **Module splitting.** Where a target is too large to attribute file by file within the time
  budget, split the type check into sub-modules along existing directory boundaries and type check
  each with the same per-file rule. Splitting the *check*, not the product: no source moves.

---

## 7. Implementation

### 7.1 Files

| Path | Role |
| --- | --- |
| `rig/swift-check/run.sh` | entry point; `--mode parse|typecheck`, manifest, root, jobs |
| `rig/swift-check/swiftcheck.py` | target discovery from `Package.swift`, stub build, module build in dependency order, gap classification, per-file report, self-check |
| `rig/swift-check/stubs/<Framework>/<Framework>.swift` | Swift stub modules (AppKit, AVFoundation, Metal, QuartzCore, Darwin, …) |
| `rig/swift-check/stubs/<Framework>/module.modulemap` | Clang module maps for C-shaped frameworks (IOKit, CommonCrypto, …) |
| `rig/swift-check/cases/` | fixture files and `scenarios.txt` (file, line, required diagnostic text) |
| `rig/swift-check/cases/mutation/` | the mutation suite of §7.5 |

### 7.2 Stub build (once per run)

```
swiftc -emit-module -parse-as-library -suppress-warnings \
  -module-name AppKit -emit-module-path .build-check/stub-modules/AppKit.swiftmodule \
  -swift-version 5 -I .build-check/stub-modules stubs/AppKit/AppKit.swift
```

A stub that fails to build is a setup failure (`exit 2`), never a green run: the rig already
refuses to report a result without a compiler, and the same rule applies to a missing stub module.

### 7.3 Target build (per SwiftPM target, dependency order)

```
swiftc -emit-module -suppress-warnings -swift-version 5 -enable-testing -enable-objc-interop \
  -module-name gor -emit-module-path .build-check/modules/gor/gor.swiftmodule \
  -module-cache-path .build-check/module-cache \
  -I .build-check/stub-modules -I .build-check/modules/<pkg> \
  -package-name gor \
  Sources/gor/App/AppDelegate.swift Sources/gor/Player/Input.swift …
```

`-enable-objc-interop` is mandatory for an app target; without it every `@objc` member is an error
(§3.1). `-parse-as-library` is added only for non-executable targets (an executable target may hold
top-level code in `main.swift`).

### 7.4 Attribution pass (the gate's verdict)

For each file in the target, one invocation with that file primary:

```
swiftc -frontend -typecheck -enable-objc-interop -swift-version 5 -suppress-warnings \
  -module-cache-path .build-check/module-cache \
  -I .build-check/stub-modules -I .build-check/modules/<pkg> \
  -primary-file Sources/gor/Player/Input.swift Sources/gor/App/AppDelegate.swift …
```

Per-file verdict: `clean` (exit 0), `product-error` (a diagnostic that is not a stub gap, not a
platform difference, not an ObjC-runtime limitation), `stub-gap` (undeclared symbol in a stub
module), `blocked` (over the diagnostic budget). The target's verdict is `clean` only when every
file is `clean`.

### 7.5 Acceptance criteria

The gate is accepted only when all of these hold:

1. **Clean tree, clean verdict.** The recorded tree type checks with 0 product errors, and the
   boundary line reports the stub module count and the number of `#if os(macOS)` files not compiled.
2. **Stub absence is red.** Experiment 3's file (a symbol the stub set does not declare) is red,
   and the stub-fidelity error (wrong initializer signature) is classified `stub-gap`, not
   `product-error`.
3. **Mutation is red — the owner's criterion.** Delete one argument from a call in
   `Input.swift`; the gate must exit non-zero and name that file and line. Concretely, a case in
   `cases/mutation/` lists the mutated file, the expected line and the required diagnostic text
   (`missing argument for parameter #2 in call`), and the gate runs the mutated copy in a scratch
   tree and fails the run if the diagnostic is absent. A gate that passes the mutated tree is
   rejected regardless of how green the unmutated run was.
4. **Masking is impossible by construction.** No file is reported `clean` unless a `-primary-file`
   invocation with that file as primary produced no error. A run in which any file is `blocked` may
   not print `PASS`.
5. **Self-check stays red-ok.** The driver's own deliberate error still turns the gate red in the
   same run (the rig's existing recursion guard).

### 7.6 What the gate still does not prove

Stated in the gate's own output, every run: Apple's runtime behaviour, linking, `#if os(macOS)`
branches, `#selector` targets, KVC, availability annotations, and any symbol whose stub signature
was guessed. A green run is a proof about declarations and call sites on Linux; it is not a Mac
build.

---

## 8. Open items (hypotheses)

- **H1.** On the real `gor` target, `-continue-building-after-errors` fails to reach the mutated
  file because the budget is consumed during name resolution, before the flag's "keep going" point.
  Not verified at compiler-source level; the fixture recovers the sibling error, the real tree does
  not.
- **H2.** The per-file attribution pass costs one frontend invocation per file; on a tree of ~88
  app-target files at ~1-3 s each this is within a run budget on 8 jobs, but it has not been timed
  end to end here (the full module build exceeded the measurement window on this box).
- **H3.** Splitting the type check into sub-modules along directory boundaries reduces the number
  of stub gaps per invocation enough that `stub-gap` classification stays readable; not measured.
- **H4.** A stub set generated from `.swiftinterface` files instead of hand-written source would
  drift less, but needs an SDK-bearing machine to produce the interfaces; untested here.
