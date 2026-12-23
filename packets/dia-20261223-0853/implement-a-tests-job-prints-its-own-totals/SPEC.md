# implement-a-tests-job-prints-its-own-totals

Kind: change. This card asks for one line of output from the tests job; it carries no product source. The coordinates - the
workflow, the step that decides the job's exit status, the base and the pins - are held privately by the desk and travel to the
lab through the private channel. Return: one patch to that workflow and one LEDGER row.

Base: gorav unreproducible (no slice: this card changes the tests job, not a product file)

Integrator: the 1ns seat. Target tree: goreda/gorav main.

**What is being changed.** A suite goes green and prints no totals of its own. A reader of that run cannot tell whether it
executed what it discovered, or whether something failed quietly inside a suite whose per-test lines never rendered. The change
is one totals line.

## The question this card answers

does every run of the tests job print its own totals, named and agreeing with the per-suite lines in the same log, before the
step's exit status is decided?

## Acceptance, written one by one

1. the tests job prints one totals line on every run, unconditionally, before the step's own exit status is decided;
2. the line carries four counters - `discovered`, `executed`, `passed`, `failed` - each named, never a bare number;
3. it prints on a red run as well as a green one, because the run that fails is the run whose totals are read;
4. acceptance for this card is a run whose log carries that line with the four numbers agreeing with the per-suite lines in the
   same log. A green run whose log carries no such line is not acceptance for this card.

## What the capture carries

A log capture: one `TOTALS discovered=.. executed=.. passed=.. failed=..` line and the `SUITE name=.. total=.. passed=..
failed=..` lines from the same run. The checker in `files/check.py` reads a capture and measures three things: the line is
printed, the four counters are named once each, and the numbers agree with the per-suite lines.

## What this card does not test, and says so

What the suite runs, the shape of any per-suite reporter, and the workflow's other jobs are not exercised.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection string or
user datum is present. No product source is carried here. The line and its result are in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the workflow named in the private record, in the lab's own clone: the tests job gains one step that prints the
totals line from the run's own results before the step's exit status is decided, and nothing else about the job changes.

## Out of scope

Changing the suite's own reporting, and whether the counts should be enforced by a gate rather than printed.

## What the packet carries

`TASK.md`, `run.sh`, `files/check.py`, `files/mutate.py`, `files/fixtures/log-shape.txt`, `files/arms.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/receipt.txt`, `files/SECRET-SCAN.txt`.

Landing target: private, held by the desk in `desk:card/implement-a-tests-job-prints-its-own-totals`; reason: the workflow and
the base are in a private tree whose publication is undecided.

Executable acceptance: `bash run.sh` measures the shape log green and each of the four arms red on its own check alone, and the patch this card asks for is the one named above.
