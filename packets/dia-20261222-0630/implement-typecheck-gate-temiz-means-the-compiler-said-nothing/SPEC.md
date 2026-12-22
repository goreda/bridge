# implement-typecheck-gate-temiz-means-the-compiler-said-nothing

Project: gor. Kind: change (one behaviour in the type-check gate the desk and the owner both run).

Base: gor 1fc31c611e

The ask, from the gate this desk carries (`files/gate/typecheck-gate.sh`, the reference gate cut for the owner's build
failure): the gate prints `TEMIZ <file>` whenever it finds no `file:line:col: error:` line, so a compiler run that emitted
warnings is reported as clean. `TEMIZ` then means "no error I could parse", not "the compiler said nothing" - the same
substitution this card family exists to remove, one level up. The gate's own header already promises the stricter meaning:
"say CLEAN only when the compiler said nothing".

Pre-check, as each cut carries one: the carried gate has one `TEMIZ` site and no `warning:` handling at all, and `run.sh`
here shows a warning-only capture reaching `TEMIZ`. The desk's copy is stated with its byte count and sha256 in
`files/pins.tsv`; croupier should confirm the file at the tip before the lab starts, and report a duplicate if the tip
already separates warnings.

## What the change must do

1. A run whose compiler output carries `file:line:col: warning:` lines reports them, prints `WARNS <n> <tag>` with the count
   it saw, and does not print `TEMIZ` for that run.
2. Warnings alone do not fail the run: the exit status stays 0 for a warning-only capture, so the gate reports the warning
   without turning a build into a failure.
3. An error keeps its behaviour: the `file:line:col: error:` lines are reported and the run exits non-zero; an error with no
   location still prints `GATE unclassified-error <tag>` and still fails.
4. A run the compiler said nothing about still prints `TEMIZ <tag>` and exits 0.

## What it must not break

The gate still reads the compiler's own output; it does not decide from the source's shape, and it does not treat a
diagnostic it could not parse as clean. `--diagnostics FILE` keeps its meaning, and the per-file loop keeps reporting each
file it measured.

## The package

`files/gate/typecheck-gate.sh` is the candidate gate. `files/fixture/warn-only.txt`, `error.txt`, `clean.txt` and
`unclassified-error.txt` are four captured compiler outputs: a warning only, an error with a location, a silent run, and the
recorded "unable to type-check this expression in reasonable time" line with no location. `files/fixture/arm1..arm3` are the
three negative arms, and `run.sh` runs the gate over the four captures and then each arm, printing one `PASS`/`FAIL` line per
check, one `REVERSE` line per arm, then `RECEIPT ... fail=0`.

## What the lab owes

A patch that lands this behaviour in the gate the tree carries - applicable to `1fc31c611e`, rebasing and saying so if these
lines have moved - plus the three negative arms in the shape this package uses and one LEDGER row. The gate is bash; the lab
runs it on its own toolchain and says which parts it could not run.

Executable acceptance: the desk runs `bash run.sh` here and its output stands alone - a warning-only capture prints `WARN`/`WARNS` and never `TEMIZ`, warnings keep exit 0, an error still fails, an unclassified error still names itself, a silent run is `TEMIZ`, and each of the three arms is red on its own check only; the patch lands on `1fc31c611e` with its LEDGER row.
