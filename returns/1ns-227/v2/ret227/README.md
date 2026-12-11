# 1ns-227 v2 — ScaledBorderAndShadow parse: the counting runner (re-cut of 1ns-221's evidence)

Card: packets/dia-20261211-0105/1ns-227/TASK.md as amended at round 161,
with the shared rule in packets/dia-20261211-0105/COUNTING-RUNNER.md. This
re-cuts 221's evidence, not its product work. Product file untouched.
v2 adds the round-161 zero-check refusal, which the first cut (sent before
the round-161 packet update was visible) did not carry.

## What changed, exactly

ASSTests.swift only:

- every expect(...) call increments checks (passed on success, failures on
  failure);
- success prints exactly ALL_CHECKS_PASS n=<count> with the real count;
- zero-check refusal (COUNTING-RUNNER rule 3): if failures == 0 && passed
  == 0 at the end, print FAILURES=0-but-no-checks and exit 1, so the
  runner can never exit 0 on zero checks;
- FAILURES=n on failure, exit 1, unchanged.

S1 to S6 are byte-for-byte as returned in 221: same assertions, same
messages, same libass 0.17.5 quote citations. The helper keeps the tree's
expect name (no rename, so nothing else to say per the card). The header
comment records the counting change. Runner shape unchanged: @main struct,
shape A, compiled with -parse-as-library.

- Returned ASSTests.swift sha256 (v2): SEE SHA256SUMS
- Product file built against (unchanged, 221's return): files/ASSParser.swift
  sha256 0b8f15e9e4f84bf856b0b519362525714cddfc933dfed571a5f604284057d3e2
  (verified byte-identical to the 221 return's product file)
- Base product: files/base-ASSParser.swift sha256
  753c27796d4a70606b9f7ab6af9e958f2f2450f1d0ba04fb11b104f21b71f549
  (grep: zero occurrences of scaledBorderAndShadow / borderAndShadowScale)
- All three match the packet's files/BASE-SHA256.txt.

## Count honesty

n counts every expect that runs, one per assertion; expectThrows makes
exactly one expect call per invocation. A skipped check is not counted
(catch-clause and .failure-branch expects run only on failure). Green-path
count, derived by counting the assertions in the file: 18 contract checks
(p1, p1b, p1c, p1d, p2, p3) + 1 Events-Format control + 11 typed-refusal
vectors (n1..n7, n6, n9..n12) + 13 S1..S6 assertions (S1 2, S2 3, S3 2,
S4 2, S5 2, S6 2) = 43. A loop that asserts three times counts three (no
multi-assert loops here; the n-loop in F-country does not exist in this
file).

## Runs — NOT_RUN in this lab

No Swift toolchain here (`swift: command not found`; same gap as the desk,
DESK-RULES 9). Nothing below is claimed as run. Prerequisite: Linux Swift
6.0.3. Both invocations per packets/dia-20261211-0040/RUN-COMMAND.md
(step 0 mkdir -p .build), shape A (@main, -parse-as-library):

    mkdir -p .build
    swiftc -emit-module -emit-library -module-name GorAVSubtitles \
           -o .build/libGorAVSubtitles.so Sources/GorAVSubtitles/*.swift
    swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
           ASSTests.swift -o .build/227-tests
    LD_LIBRARY_PATH=.build ./.build/227-tests

Card run: module glob carries product ASSParser.swift
0b8f15e9e4f84bf856b0b519362525714cddfc933dfed571a5f604284057d3e2; test
file is this return's ASSTests.swift (sha in SHA256SUMS). Expected output:
`ALL_CHECKS_PASS n=43`, exit 0 (output on stderr, as in 221's runner).

Base run: the same card test file against a module built with
base-ASSParser.swift 753c27796d4a70606b9f7ab6af9e958f2f2450f1d0ba04fb11b104f21b71f549.
Expected red, stated exactly per COUNTING-RUNNER.md: the card's test does
not compile because scaledBorderAndShadow is absent from the base product
(borderAndShadowScale is absent there too; grep exit 1 on both).

files/base-ASSTests.swift (c2d82f92a064094724664fc2078a1a85f25485d061cb9feec2300cac39438179)
ships for reference only and was not run. For the record: that file is
byte-identical to 221's returned test file - it carries S1..S6 and
references scaledBorderAndShadow - so against base product 753c2779 it
would NOT compile, rather than compile and pass. Either way it is not
evidence for this card and was not run.

## LEDGER

No new row, per the card: 221's row stays where it is until this evidence
lands.

## Scan

The card's credential-pattern grep over every returned file (test file,
product, base exports, this README): exit 1, no matches, clean.
No credentials, no user data, no licensed fonts, no private source, no
private tree paths. The two held Grain export files were not used.

waiting on: a Linux Swift 6.0.3 runner for the two invocations above
(lab has no toolchain; same gap as the desk's run-service gap, G1188).
