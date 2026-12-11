# 1ns-232 (CONF-global-sub-spacing): the counting runner

Card: packets/dia-20261211-0125/1ns-232/TASK.md under
packets/dia-20261211-0105/COUNTING-RUNNER.md. This re-cuts the card's
evidence, not its product work. The product file is not edited.

## What changed, exactly

The packet's files/B04-tests.swift was a fragment: no import, no
@main, no check helper, 4 bare check(...) statements plus a header
saying the block is to be appended to another target's test file. The
returned B04-tests.swift is a runnable file: import Foundation +
import GorAVSubtitles, a @main runner (shape A, compiled with
-parse-as-library), a check(_:_:) helper that increments passed and logs
failures, and the 4 assertions from the fragment, byte for byte at
their original indentation (verified: every fragment body line appears
verbatim in the runner). The fragment's "to append to / check(_:_:)
assumed" header is replaced by the runner header. Success prints
ALL_CHECKS_PASS n=<count>; failure prints FAILURES=n and exits 1; a run
with zero checks prints FAILURES=0-but-no-checks and exits 1
(COUNTING-RUNNER rule 3).

Count: n=4, matching the card's settled derivation: 4 top-level
check(...) statements, no loop around any of them, each runs exactly once.
Counted here the same way: 4 check( occurrences in the fragment
body, the header's `check(_:_:) assumed.` mention excluded (a comment is
not a check).

- Returned test file B04-tests.swift sha256 17e49fea8e1c3931b99b0344c03c7c2c5ca6ddeab401e62a9a98eddd4586fa4d
- Product file built against (unchanged): files/SubtitleTypography.swift sha256 7b727015fca1f0fe0b807f2cf99d8f9cca8eba968ebf4e4edfe6bdad3a149d94
- Base export: files/base-SubtitleTypography.swift sha256 45f276f7931fc8c9026aba0670175f94d22a2c1a5616c6fb61af8ae3d52afc99
- All three match the packet's files/BASE-SHA256.txt.

Chained on 1ns-B03's file per the fragment header; the card's product file is the chain tip.

## Runs — NOT_RUN in this lab

No Swift toolchain here (`swift: command not found`; same gap as the desk,
DESK-RULES 9). Nothing below is claimed as run. Prerequisite: Linux Swift
6.0.3. Both invocations per packets/dia-20261211-0040/RUN-COMMAND.md
(step 0 mkdir -p .build), shape A (@main, -parse-as-library):

    mkdir -p .build
    swiftc -emit-module -emit-library -module-name GorAVSubtitles \
           -o .build/libGorAVSubtitles.so Sources/GorAVSubtitles/*.swift
    swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
           B04-tests.swift -o .build/232-tests
    LD_LIBRARY_PATH=.build ./.build/232-tests

Card run: module glob = Sources/GorAVSubtitles/*.swift at gorav main
5d90e4a7 with SubtitleTypography.swift replaced by the card's product file sha256
7b727015fca1f0fe0b807f2cf99d8f9cca8eba968ebf4e4edfe6bdad3a149d94; test file this return's B04-tests.swift sha256 17e49fea8e1c3931b99b0344c03c7c2c5ca6ddeab401e62a9a98eddd4586fa4d.
Expected output: `ALL_CHECKS_PASS n=4`, exit 0.

Base run: the same test file against a module whose SubtitleTypography.swift is the
base export sha256 45f276f7931fc8c9026aba0670175f94d22a2c1a5616c6fb61af8ae3d52afc99. Expected red, stated exactly: cannot find 'SubtitlePositionBounds' in scope: the base typography file has zero occurrences of letterSpacing (verified here, grep exit 1), so SubtitlePositionBounds.letterSpacing is absent there.
No base test file is run against the base product; none ships with this
card and it would prove nothing.

## LEDGER line

CONF-global-sub-spacing: product sha256 7b727015fca1f0fe0b807f2cf99d8f9cca8eba968ebf4e4edfe6bdad3a149d94, counted run n=4 (expected;
run itself NOT_RUN here, owed per RUN-COMMAND.md).

## Scan

The standing credential-pattern grep over every returned file (test file,
product, base export, this README): exit 1, no matches, clean.
No credentials, no user data, no licensed fonts, no private source, no
private tree paths. The two held Grain export files were not used.

waiting on: a Linux Swift 6.0.3 runner for the two invocations above
(lab has no toolchain; same gap as the desk's run-service gap, G1188).
