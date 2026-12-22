# implement-typecheck-gate-temiz-means-the-compiler-said-nothing

Project: gor. Kind: change (one behaviour in the type-check gate the tree carries).

Base: desk edb5472be95c

The base this card is cut from is the desk's own model of the gate's contract, carried at `files/base/typecheck-gate.sh`,
38 lines, 1228 bytes, sha256 `edb5472be95c0d0544f83d6191c9538b0d0ffdd30a6c3cb50e7ec198aaf892f9`. No byte of it is copied from the product file: it carries the same contract - a
per-file mode and a `--diagnostics` mode, the compiler's own `file:line:col` lines, `TEMIZ` for a run the gate found nothing
to report in - and nothing else. The product base travels by private channel and is out of scope for this card; no claim
here is made about the product file's bytes.

This packet carries no diff. No file here is a patch against any base: the desk's own patch, the three negative arms and the
synthetic base's post-image travel in one separate bundle on the private channel. What is here is the ask, the five captures
the rules are stated over, the arms in words, and a verdict transcript the acceptance measures.

**What "clean" means here, in one sentence:** `TEMIZ` is printed only for a run in which the compiler said nothing at all - a
zero exit status and an empty output - and never for a run that printed anything, whether that is a warning, a build progress
line or an error.

Pre-check, as each cut carries one: on the carried base a warning-only capture reaches `TEMIZ` and so does a capture that
holds only `Compiling Widget.swift`, because the base has no warning branch and prints `TEMIZ` for anything it did not
classify as an error.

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

## The captures the acceptance measures

`files/fixtures/` holds the five compiler captures the rules are stated over: `clean.txt` (zero bytes), `warn-only.txt` (one
warning, no error), `error.txt` (one located error), `unclassified-error.txt` (a failure with no location, the signal-9
line) and `progress-only.txt` (one build-progress line, no error and no warning). `files/fixtures/verdict-correct.txt` is the
transcript a correct gate prints over those five captures, and `verdict-arm1.txt`, `verdict-arm2.txt` and
`verdict-arm3.txt` are the three negative arms as transcripts. Each `RUN` line is one capture: its name, the verdict the
gate printed and the exit status. `files/check.py` reads the five rules from a transcript, and `files/arms.tsv` says which
check each arm transcript must break and no other.

## What the lab owes

The delivery on this channel is a patch against the synthetic base in this packet - the same five rules over the same five
captures, rebasing and naming the new sha256 if that base has moved - plus the three negative arms in the shape this package
uses and the lab's own witness, built and run against the synthetic model. The measurement is on the synthetic model:
`bash run.sh` over the four transcripts. There is no product landing here and no product measurement here - product landing
and product acceptance are ours, not the lab's, and the product gate's bytes are out of scope for this packet.

Executable acceptance: the desk runs `bash run.sh`, which reads the four transcripts, finds the correct one green on every check and each arm transcript red on its own check alone, and prints a receipt with zero failures; the lab's patch applies to the synthetic base named here with its own witness green on the synthetic model and one LEDGER row, and product landing and product acceptance are ours, not the lab's.
