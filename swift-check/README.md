# swift-check

Run a Swift tree's logic on Linux, so a Mac is needed only for what a Mac alone can prove.

    ./run.sh --manifest LIST [--mode parse|typecheck] [--asm] [--root DIR] [--swift-home DIR]

`LIST` is one repo-relative path per line; blank lines and `#` comments are ignored.

- `parse` (default): `swiftc -parse` on every file. Catches syntax the compiler rejects. Needs no
  framework stubs, so it works on any tree today.
- `typecheck`: `swiftc -typecheck` with `stubs/` on the include path. Catches a wrong signature, a
  missing import, a wrong type and a wrong argument order. Requires the stub coverage described in
  `stubs/README.md`; a file whose framework is not stubbed fails on the import, not on the product.
- `--asm`: builds x265 (assembly on) and x264 (assembly on) with the same flags the export provider
  recipe uses and prints their version lines, so "assembly is on" is measured off a Mac.

Output is one summary line, then at most five error classes:

    swift-check: mode=parse files=311 missing=0 errors=13
    swift-check:   first-error-1 class: expected 'var' keyword in property declaration

Exit 0 clean, 1 errors, 2 setup problem.

## Privacy rule

This repository is public and the pipeline is general. **No product file list and no product source
lives here.** The manifest is supplied at run time by the caller, and the output carries counts and
error classes only, never a file name, a path or a line of product code. A caller that needs the
names keeps them on its own side.

## From another Instinct, in one command

    git clone <bridge> && cd swift-check && ./run.sh --manifest /path/to/your-list.txt --root /path/to/your/tree

The pinned toolchain downloads on first use into `~/.swift-check/`; set `SWIFT_HOME` to reuse one.

## Boundary, written once

A green run here means the logic compiles and the pure-logic tests pass. It does not mean the app
builds, links against Apple's frameworks, or behaves correctly on a Mac. Reports must say
"typecheck clean", never "compiled".

## `swift-typecheck-gate.sh`: what it calls clean

    ./swift-typecheck-gate.sh FILE.swift ...        # type-check each file
    ./swift-typecheck-gate.sh --diagnostics CAPTURE  # classify a captured compiler output

One line per file, and the line is the whole verdict:

    TEMIZ FILE                    exit 0, and the compiler said nothing at all
    WARNS n FILE                  the compiler exited 0 and printed n warnings; green
    GATE compiler-said-something  exit 0 but the compiler printed something that is not a diagnostic
    GATE non-zero-exit-without-diagnostic rc=N  non-zero exit with nothing to explain it
    GATE unclassified-error FILE  an error the compiler did not locate
    <file:line:col: error: ...>   a located error, printed as the compiler wrote it; red

`TEMIZ` means zero output, not "no errors found in the output". A gate that reads only the error rows
calls a progress line, a note or a warning clean, and then it will call anything clean.
Warnings are named and counted and stay green: they are not errors.

`--diagnostics` classifies a supplied capture and claims nothing about a run: an empty capture prints
`GATE diagnostics-empty`, never `TEMIZ` and never `unclassified-error`.

`./test-typecheck-gate.sh` covers all five classes in both modes, with stub compilers. `GATE=path`
runs the suite against another copy, which is how the mutation checks (relax the `TEMIZ` condition,
drop the warning class) are shown to go red.
