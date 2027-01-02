# add-a-push-gate-to-kni

## What is measured today

`goreda/kni` has **no push-time gate at all**: `.git/hooks/pre-push` does not exist, and `tools/` carries
run and content gates (`check-multi-style-gate.sh`, `harness/engine_quality_gate.py`,
`mac_readiness_gate.py`) but nothing that runs when a commit is pushed. Measured 2027-01-02 at `goreda/kni` main `a6b86a4b9`.

The consequence is measured too: `kni.tests.test_suite_accounting_pins` was red from `goreda/kni` `714cb5157` and
nobody saw it for two days, because the only thing that runs it is an explicit `unittest` or the reader
suite runner. On 2027-01-02 a commit (`goreda/kni` `8ca3a44ec`) was pushed with that test failing - the check was run
by hand, printed `FAILED`, and the push chain did not care, because the chain never called it.

## What the gate must be

A `pre-push` hook, fail-closed: a red result stops the push, and the hook's own exit code is the only
thing that decides. Three requirements:

1. **Its own exit code decides.** A gate whose output says `FAILED` while the push continues is not a
   gate; that is exactly what happened by hand on 2027-01-02.
2. **It names what it ran.** One line, `prepush: tests=N names=<test>,<test>,...`, so "there is a
   gate" is a claim with a population behind it rather than a sentence.
3. **It stays fast.** Every push pays for it; a slow gate teaches people `--no-verify`, and a bypassed
   gate is worse than none. The fast subset is `kni.tests.test_suite_accounting_pins` plus the reader
   suite runner's fast test files - the runner itself, not a copy of its list.

## Arms

1. `arms=2` - the gate is seen red on the tree before the fix and green on the tree after it: run it
   against `goreda/kni` `714cb5157`'s accounting pins (red, `TEST_MODULES 434 != 435`) and against
   `goreda/kni` `a6b86a4b9` (green).
2. `arms=2` - the gate prints `prepush: tests=<n> names=<...>` on every run, including a green one.

## Acceptance

A push with a red accounting pin does not leave the machine, and a push with a green tree does; the
hook's line names every test file it ran, and the whole run stays inside a few seconds.

This card is `packets/dia-20270102-0347/add-a-push-gate-to-kni`; its acceptance is measured against that directory and its `run.sh`.

## The pin, and why it is not a pin row

This card pins `goreda/kni` main `a6b86a4b9a8780ca448923491d69b74cd652295a`, carried in `SPEC.json` as `pin` with
`pin_tree` `goreda/kni`. It has no row in `files/pins.tsv` because a row there names a file the packet ships and an
anchor on one of that file's lines; this packet ships no product file (`kind: report`, `entries: 0`). The tree the pin
names is measured in `files/measured-at.txt`, whose row `r1` is already in `files/pins.tsv`.
