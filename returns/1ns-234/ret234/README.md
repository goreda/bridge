# 1ns-234 (PROP-sub-pos): the counting runner

Card: packets/dia-20261211-0125/1ns-234/TASK.md under
packets/dia-20261211-0105/COUNTING-RUNNER.md. This re-cuts the card's
evidence, not its product work. The product file is not edited.

## What changed, exactly

The packet's files/B06-tests.swift was a fragment: no import, no
@main, no check helper, 7 bare check(...) statements plus a header
saying the block is to be appended to another target's test file. The
returned B06-tests.swift is a runnable file: import Foundation +
import GorAVSubtitles, a @main runner (shape A, compiled with
-parse-as-library), a check(_:_:) helper that increments passed and logs
failures, and the 7 assertions from the fragment, byte for byte at
their original indentation (verified: every fragment body line appears
verbatim in the runner). The fragment's "to append to / check(_:_:)
assumed" header is replaced by the runner header. Success prints
ALL_CHECKS_PASS n=<count>; failure prints FAILURES=n and exits 1; a run
with zero checks prints FAILURES=0-but-no-checks and exits 1
(COUNTING-RUNNER rule 3).

Count: n=7, matching the card's settled derivation: 7 top-level
check(...) statements, no loop around any of them, each runs exactly once.
Counted here the same way: 7 check( occurrences in the fragment
body, the header's `check(_:_:) assumed.` mention excluded (a comment is
not a check).

- Returned test file B06-tests.swift sha256 5d0a73f81991e3bb327f8139a5f1b169677ead142792450f125534f2c6d9c72d
- Product file built against (unchanged): files/SubtitleCue.swift sha256 3d94003807a1216ebf97c2378b22fc180268f8cf4f5de5639108e4bfe600fafe
- Base export: files/base-SubtitleCue.swift sha256 493e44340914ec37676fb1a316f571d7ffc950586c6b10b5cf54cf70cbc8a085
- All three match the packet's files/BASE-SHA256.txt.

Chained on 1ns-223's SubtitleCue.swift per the fragment header.

## Runs — NOT_RUN in this lab

No Swift toolchain here (`swift: command not found`; same gap as the desk,
DESK-RULES 9). Nothing below is claimed as run. Prerequisite: Linux Swift
6.0.3. Both invocations per packets/dia-20261211-0040/RUN-COMMAND.md
(step 0 mkdir -p .build), shape A (@main, -parse-as-library):

    mkdir -p .build
    swiftc -emit-module -emit-library -module-name GorAVSubtitles \
           -o .build/libGorAVSubtitles.so Sources/GorAVSubtitles/*.swift
    swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
           B06-tests.swift -o .build/234-tests
    LD_LIBRARY_PATH=.build ./.build/234-tests

Card run: module glob = Sources/GorAVSubtitles/*.swift at gorav main
5d90e4a7 with SubtitleCue.swift replaced by the card's product file sha256
3d94003807a1216ebf97c2378b22fc180268f8cf4f5de5639108e4bfe600fafe; test file this return's B06-tests.swift sha256 5d0a73f81991e3bb327f8139a5f1b169677ead142792450f125534f2c6d9c72d.
Expected output: `ALL_CHECKS_PASS n=7`, exit 0.

Base run: the same test file against a module whose SubtitleCue.swift is the
base export sha256 493e44340914ec37676fb1a316f571d7ffc950586c6b10b5cf54cf70cbc8a085. Expected red, stated exactly: names SubPosition: the base cue file has zero occurrences of SubPosition (verified here, grep exit 1).
No base test file is run against the base product; none ships with this
card and it would prove nothing.

## LEDGER line

PROP-sub-pos: product sha256 3d94003807a1216ebf97c2378b22fc180268f8cf4f5de5639108e4bfe600fafe, counted run n=7 (expected;
run itself NOT_RUN here, owed per RUN-COMMAND.md).

## Scan

The standing credential-pattern grep over every returned file (test file,
product, base export, this README): exit 1, no matches, clean.
No credentials, no user data, no licensed fonts, no private source, no
private tree paths. The two held Grain export files were not used.

waiting on: a Linux Swift 6.0.3 runner for the two invocations above
(lab has no toolchain; same gap as the desk's run-service gap, G1188).
