# 1ns-233 CONF-global-sub-margin-x and CONF-global-sub-margin-y: the counting runner

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and dia-20261211-0125. This re-cuts the card's evidence, not its product work.

## What happened

The card's return came back with no counting marker: its runner reports failures only, so a green run prints a bare `ALL_CHECKS_PASS` and no number, and a green nobody can count closes nothing. The product file and the base are kept exactly as returned (`files/`, shas in `files/BASE-SHA256.txt`).

## What to build

1. Read the rule in `packets/dia-20261211-0105/COUNTING-RUNNER.md`; it is the same rule for every card on this list.
2. **Expected count for this card: 9, from nine bare `check(...)` calls at top level.**
3. The returned file is a **fragment**, not a runner: bare `check(...)` calls at top level. Turn it into a standalone `@main` runner that runs those same checks through a `check(_:_:)` helper which increments `passed`, and print `ALL_CHECKS_PASS n=<count>` on success. Do not change what any check asserts; the assertions come back byte-identical.
4. Do not touch the product file. A product change makes this a different card.

## Done means

- **Card run:** the rewritten test against the card's product file. Expect `ALL_CHECKS_PASS n=<count>`, exit 0, with the count matching your derivation.
- **Base run:** the **rewritten** test against the base export. Expected red: the base has zero occurrences of `MarginRefusal`, so the red names that type; note this card also fixed the product's `Error` conformance, so the base red is expected to be a compile failure on the type, not a behaviour mismatch. Do not run a base test file against the base product; it proves nothing.
- State the sha256 of every file in the module glob, in both runs, and paste both runs' full output and exit codes.
- One line in the README for the LEDGER row(s) `CONF-global-sub-margin-x and CONF-global-sub-margin-y`: the row id, the product sha the counted run used, and the run's count.

LIGHT: no macOS run. Secret scan per the standing line.

Return the whole rewritten test file, the product file you built against (unchanged), the base export, and a README with both runs.

## Run command

`packets/dia-20261211-0040/RUN-COMMAND.md`: step 0 `mkdir -p .build`, the module line with the card's returned file in the glob, and the runner shape that matches the file.

waiting on: nothing; cut-ready 2026-12-11 01:28 UTC.
