# 1ns-227 ScaledBorderAndShadow parse: the counting runner (re-cut of 1ns-221's evidence)

Full run requested by architect block dia-20261207-1415, forwarded by the owner 2026-12-07 14:11; no pilot hold.
Issued under blocks dia-20261210-2355 C and dia-20261211-0105. This re-cuts 1ns-221's evidence, not its product work.

## What happened to 221, stated exactly

221's product file is kept as returned: `files/ASSParser.swift`, sha256 `0b8f15e9e4f84bf856b0b519362525714cddfc933dfed571a5f604284057d3e2`. Its test file does assert S1 to S6, so this is not an empty file. But its `expect` helper writes a line only when a check FAILS, and success prints one `ALL_CHECKS_PASS` line with no count. The run therefore came back rc=0, pass=0, fail=0: a green nobody can count, which is the same verdict as a hollow green and cannot be accepted as evidence. The card is re-cut so the return carries a runner that counts what it ran.

## What to build

The counting rule itself is written once for all three of these cards in `packets/dia-20261211-0105/COUNTING-RUNNER.md`: 227, 228 (214 v3) and 229 (215 v2) are the same revision applied to three returns.

1. `ASSTests.swift` rewritten so every check increments a `passed` counter, and the success line is `ALL_CHECKS_PASS n=<count>` with the real count. `FAILURES=n` stays for the failing case, exit 1. Keep S1 to S6 exactly as they are, with their messages and their assertions; this card changes the reporting, not the contract.
2. Keep the `@main` struct shape and the `check`/`expect` names the tree already uses. If you rename the helper to `check(_:_:)` to match the convention in `packets/dia-20261211-0040/RUN-COMMAND.md`, say so in the README.
3. The product file is not edited. If you believe it needs an edit, say which line and why before touching it; an unrequested product change makes this a different card.

## Done means

- A card run that prints `ALL_CHECKS_PASS n=N` with N at least 6 (S1 to S6, counting each assertion you make), exit 0, with the command, the full output and the exit code pasted.
- Two runs, and each names its files by sha. **Card run:** the card's rewritten `ASSTests.swift` against the product `files/ASSParser.swift` (`0b8f15e9`); expect a green with a count. **Base run:** the same card's rewritten `ASSTests.swift` against the base product `files/base-ASSParser.swift` (`753c2779`), where `scaledBorderAndShadow` does not exist; expect it not to compile, and state the red as exactly that: the card's test does not compile against the base product because the field is absent there.
- `files/base-ASSTests.swift` (`c2d82f92`) ships **for reference only**. Do not run it: the base test against the base product compiles and passes, and a green there proves nothing about this card.
- The count must be honest: a check that is skipped is not counted, and a loop that asserts three times counts three.

LIGHT: no macOS run. LEDGER: no new row; 221's row stays where it is until this evidence lands.

Secret scan: `grep -rniE '(api[_-]?key|secret|password|token|private key)' <returned files>` with its exit code pasted. No credentials, no user data, no licensed fonts, no private source, no private tree paths.

Return the whole rewritten `ASSTests.swift`, the product file you built against (unchanged, `0b8f15e9`), the base export, and a README with both runs (base and card), their full output and exit codes.

## Run command

See `packets/dia-20261211-0040/RUN-COMMAND.md`, now with both runner shapes: a file with `@main` compiles with `-parse-as-library`, a file with top-level code compiles without it. Name which shape you used.

waiting on: nothing; cut-ready 2026-12-11 01:05 UTC.
