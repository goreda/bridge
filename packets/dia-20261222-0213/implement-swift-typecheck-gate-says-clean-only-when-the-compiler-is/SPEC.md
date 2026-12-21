# implement-swift-typecheck-gate-says-clean-only-when-the-compiler-is

Project: gor. Kind: change (a gate the desk and the owner both run).

Base: gor 1fc31c611e

The ask, from the owner's build today: `PPController-Crop.swift` failed on his Mac in two ways that a desk card can carry -
two identifiers out of scope (`win`, `railClip`) and `error: the compiler is unable to type-check this expression in
reasonable time` on the long `String(format:)` at `:1570`. Neither was caught before the command went out, because the desk
had no way to type-check Swift without a Mac. The gate this card asks for is that way: input one file or a patch, output the
compiler's own `file:line:col: error: message` lines, or `TEMIZ` when the compiler said nothing.

Pre-check, as each cut carries one: the bridge carries no such gate. `rig/swift-check` runs a released checker over pinned
files; it does not type-check a source a card is about to ship, and nothing in `tools/` runs `swiftc`.

## What the gate must do

1. Report the compiler's diagnostics with file, line and column - the out-of-scope case names `:2:12` for `win` and `:2:30`
   for `railClip`.
2. Print `TEMIZ <file>` for a file the compiler accepts, and exit non-zero for the run when any file did not.
3. Classify a recorded build failure the same way: `--diagnostics FILE` reads a captured compiler output and reports its
   `file:line:col: error:` line, so the timeout diagnostic from the owner's build is an error and not a clean run.
4. Never say `TEMIZ` for a failure it did not classify: a compiler that exits non-zero without a `file:line:col: error:` line
   is a `GATE non-zero-exit-without-diagnostic` and a failure of the run.

## What it must not break

The gate reads the compiler's output; it does not decide from the source's shape, and it does not treat a diagnostic it did
not parse as clean.

## The package

`files/gate/swift-typecheck-gate.sh` is the desk's reference gate, run by `run.sh` against the fixtures.
`files/fixture/scope-error.swift` is the out-of-scope case (`win`, `railClip`), `files/fixture/clean.swift` is a file the
compiler accepts, `files/fixture/timeout-diagnostics.txt` is the recorded diagnostic line from the owner's build at
`PPController-Crop.swift:1570:20`, and `files/fixture/unclassified-diagnostics.txt` is a failure with no location.
`files/fixture/arm1` drops the location from what it reports, `arm2` drops the timeout diagnostic, `arm3` calls anything it
did not parse clean. `files/check.py` reads the gate for the two text properties.

## What the lab owes

A patch that adds the gate to the tree the lab keeps its checkers in - applicable to `1fc31c611e`, rebasing and saying so if
these lines have moved - a candidate of its own, the three negative arms in the shape this package uses, and one LEDGER row.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the gate reports the out-of-scope case at `:2:12`, prints `TEMIZ` only for the clean file, classifies the recorded timeout and the unclassified failure as errors, and each of the three arms shows its own diagnosis and nothing else; the lab's patch lands on `1fc31c611e` with its LEDGER row.
