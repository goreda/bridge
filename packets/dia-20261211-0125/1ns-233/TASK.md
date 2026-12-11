# 1ns-233 CONF-global-sub-margin-x and CONF-global-sub-margin-y: the counting runner

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and dia-20261211-0125. This re-cuts the card's evidence, not its product work.

## What happened

The card's return came back with no counting marker: its runner reports failures only, so a green run prints a bare `ALL_CHECKS_PASS` and no number, and a green nobody can count closes nothing. The product file and the base are kept exactly as returned (`files/`, shas in `files/BASE-SHA256.txt`).

## What to build

1. Read the rule in `packets/dia-20261211-0105/COUNTING-RUNNER.md`; it is the same rule for every card on this list.
2. **Expected count for this card: n=8.** Derivation, settled 2026-12-11 01:30 and not to be adjusted after the fact: the file has 8 top-level `check(...)` statements and no loop around any of them, so the runner must print exactly n=8. The desk's earlier figure of 9 was wrong because it counted the header comment's mention of `check(_:_:)` as a check; a comment is not a check, and the fragment count of 8 stands.
3. The file shipped in `files/` is a **fragment** and does not compile on its own: no `import GorAVSubtitles`, no `@main`, no `check` helper, only 8 bare `check(...)` statements plus a header saying the block is to be appended to the typography target's test file. The returned file must be a **runnable file**: `import GorAVSubtitles`, a `@main` runner, a `check(_:_:)` helper that increments `passed` and logs failures, the 8 assertions unchanged byte for byte, `ALL_CHECKS_PASS n=8` and exit 0 on success, `FAILURES=n` and exit 1 on failure, and exit 1 when the count is zero. Block C asks for a card end to end, so a fragment that needs another tree to compile is not a return.
4. Do not touch the product file. A product change makes this a different card.
5. **Product correction, round 215, desk side and before any run.** `files/SubtitleTypography.swift` gains one initializer inside `SubtitleMargins`: `public init(x: Double, y: Double)`. Without it the memberwise initializer stays internal, so nothing outside the module can construct the pair, and the runner did not build: ops's out-of-band batch (`returns/1ns-batch-20261211-runs.md`, commit `708c32f`) reports `'SubtitleTypography.SubtitleMargins' initializer is inaccessible due to 'internal' protection level` at `B05-tests.swift:24` and `:37`, and names `SubtitleTypography.swift:148`. The corrected product file's sha256 is `55269280a882d58f83080640c56c7cd958042c567c77898f2a055c7c85bdeb4a` (the earlier pin `afe3a604…` is withdrawn). `n=8` and every assertion are unchanged, the base export is untouched, and the lab still does not edit the product file.


### Where n=8 comes from, line by line

Read off `files/B05-tests.swift` on 2026-12-11 01:34; every one of these lines is a top-level `check(...)` and none sits in a loop, so each runs exactly once and the run must print n=8:

   - line 10: M1 the row's pair carries against an ordinary extent
   - line 13: M2 2x == width is the reported boundary
   - line 14: M2b beyond the boundary also refuses
   - line 16: M3 2y == height refuses on its own axis
   - line 18: M4a non-finite x refused
   - line 19: M4b non-finite extent refused
   - line 21: M5 zero width refused as nonPositiveExtent
   - line 23: M6 negatives carry

The only other occurrence of the word in the file is the header comment's `check(_:_:) assumed.`, which is a comment and not a check. If your run prints a different number, the difference is in the file you built, not in this count, and the return must say which line was added or dropped.

## Done means

- **Card run:** the rewritten test against the card's product file. Expect `ALL_CHECKS_PASS n=<count>`, exit 0, with the count matching your derivation.
- **Base run:** the **rewritten** test against the base export. Expected red: the base has zero occurrences of `MarginRefusal`, so the red names that type; note this card also fixed the product's `Error` conformance, so the base red is expected to be a compile failure on the type, not a behaviour mismatch. Do not run a base test file against the base product; it proves nothing.
- State the sha256 of every file in the module glob, in both runs, and paste both runs' full output and exit codes.
- One line in the README for the LEDGER row(s) `CONF-global-sub-margin-x and CONF-global-sub-margin-y`: the row id, the product sha the counted run used, and the run's count.

LIGHT: no macOS run. Secret scan per the standing line.

Return the whole rewritten test file, the product file you built against (unchanged), the base export, and a README with both runs.

## Run command

`packets/dia-20261211-0040/RUN-COMMAND.md`: step 0 `mkdir -p .build`. The module is built from gorav's `Sources/GorAVSubtitles/*.swift` at the card's base tree with your returned file placed inside it, replacing the same-named file, **not** from your returned file alone: the module's siblings (`SubtitleCue.swift`, `ASSParser.swift` and the rest of the directory) are what make a single file compile, and a glob of one file fails with the siblings' types out of scope. That failure is a recipe defect, not a finding about the card. Then the runner shape that matches the file, and state the sha256 of every file you put in the glob.

waiting on: nothing; cut-ready 2026-12-11 01:28 UTC.
