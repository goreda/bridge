# 1ns-230 SUB-CODEPAGE: the counting runner

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and dia-20261211-0125. This re-cuts the card's evidence, not its product work.

## What happened

The card's return came back with no counting marker: its runner reports failures only, so a green run prints a bare `ALL_CHECKS_PASS` and no number, and a green nobody can count closes nothing. The product file and the base are kept exactly as returned (`files/`, shas in `files/BASE-SHA256.txt`).

## What to build

1. Read the rule in `packets/dia-20261211-0105/COUNTING-RUNNER.md`; it is the same rule for every card on this list.
2. **Expected count for this card: 67 helper-call sites in the file; state the exact count your run prints and show the derivation, and if any site sits in a loop say how many times it runs.**
3. The returned file is already a runner with `@main` and an `expect` helper that logs only on failure. Give it the counter: every check increments `passed`, success prints `ALL_CHECKS_PASS n=<count>`, and a zero count exits 1. Do not change what any check asserts.
4. Do not touch the product file. A product change makes this a different card.

## Done means

- **Card run:** the rewritten test against the card's product file. Expect `ALL_CHECKS_PASS n=<count>`, exit 0, with the count matching your derivation.
- **Base run:** the **rewritten** test against the base export. Expected red: the card's test does not compile against the base because the codepage seam is absent there (`SubtitleTrack.swift` at base has no `decode` and no `codepage`, zero occurrences of each). Do not run a base test file against the base product; it proves nothing.
- State the sha256 of every file in the module glob, in both runs, and paste both runs' full output and exit codes.
- One line in the README for the LEDGER row(s) `SUB-CODEPAGE`: the row id, the product sha the counted run used, and the run's count.

LIGHT: no macOS run. Secret scan per the standing line.

Return the whole rewritten test file, the product file you built against (unchanged), the base export, and a README with both runs.

## Run command

`packets/dia-20261211-0040/RUN-COMMAND.md`: step 0 `mkdir -p .build`. The module is built from gorav's `Sources/GorAVSubtitles/*.swift` at the card's base tree with your returned file placed inside it, replacing the same-named file, **not** from your returned file alone: the module's siblings (`SubtitleCue.swift`, `ASSParser.swift` and the rest of the directory) are what make a single file compile, and a glob of one file fails with the siblings' types out of scope. That failure is a recipe defect, not a finding about the card. Then the runner shape that matches the file, and state the sha256 of every file you put in the glob.

waiting on: nothing; cut-ready 2026-12-11 01:28 UTC.
