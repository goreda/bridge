# implement-typecheck-gate-temiz-means-the-compiler-said-nothing

Project: gor. Kind: change (one behaviour in the type-check gate the tree carries).

Base: gor 1fc31c611e

The base gate: `swift-check/swift-typecheck-gate.sh` on goreda/bridge at `d69a0b53`, 63 lines, 1,915 bytes, sha256
`88a15228e17419468f3a36c7610d1bcc0c8c839c6b8432755c478ca13883719b`, one `TEMIZ` site at its line 60.

Cut against main `7da0b656e`, pinned at `21f4bb9fd`. The base bytes travel by
the private channel and are not in this packet; `bash run.sh` checks the file the lab holds against that sha256,
runs `git apply --check` on it, and then runs the post-image gate over the five captures.

**What "clean" means here, in one sentence:** `TEMIZ` is printed only for a run in which the compiler said nothing at all - a
zero exit status and an empty output - and never for a run that printed anything, whether that is a warning, a build progress
line or an error. The base gate prints `TEMIZ` whenever it finds no `file:line:col: error:` line, so a warning-only run and a
run whose output is only `Compiling Widget.swift` both come back clean today; `run.sh --base` measures both on the base bytes
before it measures the patch.

Pre-check, as each cut carries one: on the base bytes the gate has one `TEMIZ` site and no `warning:` handling at all, and a
warning-only capture reaches `TEMIZ`. The three statements the earlier cut of this card carried were wrong - that the carried
gate already handled warnings, that the clean fixture was a silent run while the file held a build-progress line, and that
the unclassified fixture was a type-check timeout while the file is a signal-9 failure - and this cut says only what the
fixtures and the base bytes say.

## What the change must do

1. A run whose output carries `file:line:col: warning:` lines prints those lines and `WARNS <n> <tag>` with the count it
   saw, and does not print `TEMIZ` for that run.
2. Warnings alone do not fail the run: the exit status stays 0 for a warning-only capture.
3. An error keeps its behaviour: `file:line:col: error:` lines are printed and the run exits non-zero; an error with no
   location still prints `GATE unclassified-error <tag>` and still fails.
4. Output that is neither an error nor a warning - a build-progress line, anything else the compiler chose to print - is
   printed with `GATE compiler-said-something <tag>` and the run fails: it is not proof of silence.
5. Only an empty output with a zero exit status prints `TEMIZ <tag>` and exits 0.

## What it must not break

The gate still reads the compiler's own output; it does not decide from the source's shape, and it does not treat a
diagnostic it could not parse as clean. `--diagnostics FILE` keeps its meaning, and the per-file loop keeps reporting each
file it measured.

## The package

`files/card.patch` is the change, and `git apply --check` accepts it on the base bytes named above. `files/arm1.patch`,
`files/arm2.patch` and `files/arm3.patch` are the three negative arms as patches against the post-image - the warning branch
dropped, the benign case treated as clean, the unclassified branch dropped. `files/fixture/` holds the five captures the
rules are stated over: `clean.txt` (zero bytes), `warn-only.txt` (one warning, no error), `error.txt` (one located error),
`unclassified-error.txt` (a failure with no location, the signal-9 line) and `progress-only.txt` (one build-progress line, no
error and no warning). `files/check.py` reads the patch for the five properties, and `files/arms.tsv` says which check each
arm must break.

## What the lab owes

A patch against those bytes - rebasing and saying so if the bytes have moved, and naming the new sha256 if they have - plus
the three negative arms in the shape this package uses and one LEDGER row. The gate is bash; the lab runs it on its own
toolchain and says which parts it could not run.

Executable acceptance: the desk runs `bash run.sh` and its output stands alone - the base's sha256 is the one the card names, `git apply --check` accepts the patch on those bytes, the post-image gate reports `WARNS 1` with exit 0 for the warning, refuses `TEMIZ` for the progress-only capture, keeps the located error and the unclassified failure failing, says `TEMIZ` only for the empty capture, each of the three arms applies and shows its own wrong answer only, and the five text checks are green; the patch lands on those bytes with one LEDGER row.
