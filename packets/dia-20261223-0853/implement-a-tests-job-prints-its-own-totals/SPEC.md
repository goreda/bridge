# implement-a-tests-job-prints-its-own-totals

Kind: change. This card asks for one line of output from the tests workflow; it carries no product source. The coordinates - the
workflow, its jobs and steps, the base and the pins - are held privately by the desk and travel to the lab through the private
channel. Return: one patch to that workflow and one LEDGER row.

Base: gorav unreproducible (no slice: this card changes the tests workflow, not a product file)

Integrator: the 1ns seat. Target tree: goreda/gorav main.

**This is new behaviour, not a name for something that exists.** Today the workflow prints a totals line at the end of the tests
step, and that line is reached only when the build and the provider steps pass. Every path that leaves earlier prints its own
token and exits non-zero, and prints nothing about the run: the stand-down job prints its own marker with a busy value and two
sentences, and the provider and build paths print their own tokens. So a run that never reached the tests step says nothing
about what the suite did, and its silence reads exactly like a totals line that was never written. That is how a suite cut came
to be misread as a compile failure.

The change: **the workflow prints exactly one totals line per run before its exit status is decided, on each path** - the stand-down path,
the provider-missing path, the build-failure path, and the tests path. Where nothing ran, the counters are zero.

## The question this card answers

does each run of the workflow print one totals line before its exit status is decided, on each path, with the counters
agreeing with the per-suite lines when suites ran and reading zero when they did not?

## Acceptance, written one by one

1. the workflow prints exactly one totals line per run, before the run's exit status is decided - including a run that stands down, a run
   that exits for a missing provider, and a run that stops at the build step;
2. the line carries `executed`, `passed` and `failed`, each named, not as a bare number;
3. it prints on a red run as well as a green one, because the run that fails is the run whose totals are read;
4. when per-suite lines exist in the same log, the three counters agree with them;
5. when no per-suite lines exist, the counters read zero and the log carries the path's own marker, so a run that silently did
   nothing cannot pass as a path that legitimately ran nothing. The markers are the ones the workflow prints today: `STAND_DOWN`
   with its `busy=` value on the stand-down path, `PROVIDER_MISSING` on the provider path, `BUILD_FAIL` on the build path.

`discovered` is not part of acceptance: its source reports a different number from the test count the workflow's own comment
states, so a green measured on it could drift.

## What the capture carries

A log capture from one run: its path marker if it left early, the totals line, and the per-suite lines if any suites ran.
`files/check.py` measures three things: exactly one totals line is printed, the three counters are named once each, and the
numbers either agree with the per-suite lines or read zero alongside a path marker.

## What this card does not test, and says so

What the suite runs, the shape of any per-suite reporter, the workflow's other jobs, the exit codes of the early paths, and the
`discovered` counter are not exercised.

## Secret scan

Each file in this packet was scanned for credential-shaped material: no key, token, password, private key, connection string or
user datum is present. No product source is carried here. The line and its result are in `files/SECRET-SCAN.txt`.

## The patch this card wants delivered

A patch to the workflow named in the private record, in the lab's own clone: the totals line is printed on every path before the
run's exit status is decided, with zero counters where nothing ran, and the workflow's existing early-exit behaviour, tokens and
exit codes are unchanged.

## Out of scope

Changing what the workflow runs, changing the exit codes or the tokens of the early paths, the shape of any per-suite reporter,
and the `discovered` counter.

## What the packet carries

`TASK.md`, `run.sh`, `files/check.py`, `files/mutate.py`, `files/fixtures/`, `files/arms.tsv`, `files/claim-fields.txt`,
`files/dependencies.txt`, `files/receipt.txt`, `files/SECRET-SCAN.txt`.

Landing target: private, held by the desk in `desk:card/implement-a-tests-job-prints-its-own-totals`; reason: the workflow and
the base are in a private tree whose publication is undecided.

Executable acceptance: `bash run.sh` measures each of the four path fixtures green and each arm red on its own check alone, and the patch this card asks for is the one named above.
