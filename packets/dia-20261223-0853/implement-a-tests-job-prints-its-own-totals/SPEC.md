# implement-a-tests-job-prints-its-own-totals

Kind: change. This card asks for one line of output from the tests job; it carries no product source. The coordinates - the
workflow, the step that decides the job's exit status, the base and the pins - are held privately by the desk and travel to the
lab through the private channel. Return: one patch to that workflow and one LEDGER row.

Base: gorav unreproducible (no slice: this card changes the tests job, not a product file)

Integrator: the 1ns seat. Target tree: goreda/gorav main.

**What is being changed.** The workflow already prints a totals line inside the tests step, and its own header promises it. The
defect is that the line is not unconditional: the stand-down job, the missing-provider exits and the build step all end the run
before the tests step is reached, so on those paths no totals line is printed at all. A run that ends early therefore reads
exactly like a run whose totals were never written, which is how a green suite came to be recorded with a discovery count and no
totals of its own.

The change makes the line unconditional: every run, on every path, prints it - including the paths that never reach the tests
step.

## The question this card answers

does every run of this workflow print a totals line before its exit status is decided, on every path, including the paths that
end before the tests step?

## Acceptance, written one by one

1. every run of the workflow prints one totals line, unconditionally, before the run's exit status is decided - including a run
   that stands down, a run that exits for a missing provider, and a run that stops after the build step;
2. the line carries the counters `executed`, `passed` and `failed`, each named, never a bare number;
3. it prints on a red run as well as a green one, because the run that fails is the run whose totals are read;
4. acceptance is a log that carries the line with those three counters agreeing with the per-suite lines in the same log. A run
   whose log carries no line is not acceptance for this card, and neither is a log where a counter cannot be checked against a
   per-suite line in the same run.

**The third path, spelled out.** A run that stands down executes nothing, so its log has no per-suite lines by construction and
there is nothing for the counters to agree with. Such a log is acceptance when the totals line is present with `executed=0` and
the log carries the run's own stand-down line, `STANDDOWN <reason>`. That is the marker and it is required: without it, a run
that silently did nothing would pass as a stand-down, which is the defect this card exists to close. So the agreement check
applies only when per-suite lines exist, and the stand-down path is accepted only by name.

`discovered` is not part of acceptance. The counter's source is a name pattern that reports a different number from the test
count the workflow's own comment states, so a green measured on it could drift; the card asks for a line whose numbers agree with
the run's own per-suite lines instead.

## What the capture carries

A log capture: one `TOTALS executed=.. passed=.. failed=..` line and the `SUITE name=.. total=.. passed=.. failed=..` lines from
the same run. `files/check.py` reads a capture and measures three things: the line is printed, the three counters are named once
each, and the numbers agree with the per-suite lines.

## What this card does not test, and says so

What the suite runs, the shape of any per-suite reporter, the workflow's other jobs, and the `discovered` counter are not
exercised.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection string or
user datum is present. No product source is carried here. The line and its result are in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the workflow named in the private record, in the lab's own clone: the totals line moves to a point every path reaches
before the exit status is decided, so a stand-down, a missing-provider exit and a build-only stop all print it, and nothing else
about the workflow changes.

## Out of scope

Changing the suite's own reporting, changing what the workflow runs, and whether the counts should be enforced by a gate rather
than printed.

## What the packet carries

`TASK.md`, `run.sh`, `files/check.py`, `files/mutate.py`, `files/fixtures/log-shape.txt`, `files/arms.tsv`,
`files/claim-fields.txt`, `files/dependencies.txt`, `files/receipt.txt`, `files/SECRET-SCAN.txt`.

Landing target: private, held by the desk in `desk:card/implement-a-tests-job-prints-its-own-totals`; reason: the workflow and
the base are in a private tree whose publication is undecided.

Executable acceptance: `bash run.sh` measures the shape log green and each of the four arms red on its own check alone, and the patch this card asks for is the one named above.
