# 1ns-235 PROP-sub-scale: the counting runner

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and dia-20261211-0125. This re-cuts the card's evidence, not its product work.

## What happened

The card's return came back with no counting marker: its runner reports failures only, so a green run prints a bare `ALL_CHECKS_PASS` and no number, and a green nobody can count closes nothing. The product file and the base are kept exactly as returned (`files/`, shas in `files/BASE-SHA256.txt`).

## What to build

1. Read the rule in `packets/dia-20261211-0105/COUNTING-RUNNER.md`; it is the same rule for every card on this list.
2. **Expected count for this card: n=6.** Derivation, settled 2026-12-11 01:30 and not to be adjusted after the fact: the file has 6 top-level `check(...)` statements and no loop around any of them, so the runner must print exactly n=6. The desk's earlier figure of 7 was wrong because it counted the header comment's mention of `check(_:_:)` as a check; a comment is not a check, and the fragment count of 6 stands.
3. The file shipped in `files/` is a **fragment** and does not compile on its own: no `import GorAVSubtitles`, no `@main`, no `check` helper, only 6 bare `check(...)` statements plus a header saying the block is to be appended to the typography target's test file. The returned file must be a **runnable file**: `import GorAVSubtitles`, a `@main` runner, a `check(_:_:)` helper that increments `passed` and logs failures, the 6 assertions unchanged byte for byte, `ALL_CHECKS_PASS n=6` and exit 0 on success, `FAILURES=n` and exit 1 on failure, and exit 1 when the count is zero. Block C asks for a card end to end, so a fragment that needs another tree to compile is not a return.
4. Do not touch the product file. A product change makes this a different card.


### Where n=6 comes from, line by line

Read off `files/B07-tests.swift` on 2026-12-11 01:34; every one of these lines is a top-level `check(...)` and none sits in a loop, so each runs exactly once and the run must print n=6:

   - line 6: Q1 reported value, source property
   - line 8: Q2 unset falls back to launch default 1, source named
   - line 10: Q2b restored preference carries as fallback
   - line 12: Q3 NaN report refuses, no silent fallback
   - line 14: Q4 non-finite fallback refused
   - line 16: Q5 zero carries with source property

The only other occurrence of the word in the file is the header comment's `check(_:_:) assumed.`, which is a comment and not a check. If your run prints a different number, the difference is in the file you built, not in this count, and the return must say which line was added or dropped.

## Done means

- **Card run:** the rewritten test against the card's product file. Expect `ALL_CHECKS_PASS n=<count>`, exit 0, with the count matching your derivation.
- **Base run:** the **rewritten** test against the base export. Expected red: the base cue file has zero occurrences of `SubScale`, so the red names it. Do not run a base test file against the base product; it proves nothing.
- State the sha256 of every file in the module glob, in both runs, and paste both runs' full output and exit codes.
- One line in the README for the LEDGER row(s) `PROP-sub-scale`: the row id, the product sha the counted run used, and the run's count.

LIGHT: no macOS run. Secret scan per the standing line.

Return the whole rewritten test file, the product file you built against (unchanged), the base export, and a README with both runs.

## Run command

`packets/dia-20261211-0040/RUN-COMMAND.md`: step 0 `mkdir -p .build`. The module is built from gorav's `Sources/GorAVSubtitles/*.swift` at the card's base tree with your returned file placed inside it, replacing the same-named file, **not** from your returned file alone: the module's siblings (`SubtitleCue.swift`, `ASSParser.swift` and the rest of the directory) are what make a single file compile, and a glob of one file fails with the siblings' types out of scope. That failure is a recipe defect, not a finding about the card. Then the runner shape that matches the file, and state the sha256 of every file you put in the glob.

waiting on: nothing; cut-ready 2026-12-11 01:28 UTC.
