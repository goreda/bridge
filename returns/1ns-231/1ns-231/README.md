# 1ns-231 CUE-INTERVAL: counting runner (re-cut of 223 v2's evidence)

Evidence-only re-cut from bridge rounds 163-166 (667b872b), packets/dia-20261211-0125/1ns-231.
The product file is not edited: SubtitleCue.swift is 223 v2's returned file,
sha256-verified against the packet pin. The base export is unchanged. Only the
test file gains the counter, per packets/dia-20261211-0105/COUNTING-RUNNER.md:
every check counted, ALL_CHECKS_PASS n=<count> on success, FAILURES=n on
failure, zero-check green refused with FAILURES=0-but-no-checks. The helper edit
is in place and the counter is declared at the end of the struct, so no check
line moves. The 223 v2 per-check PASS printing is kept as-is. Runner shape A
(@main), compiled with -parse-as-library. The underlying 223 v2 content stays
pinned, including the n2 conflict note: the existing pin expects a zero-length
cue to throw whole-document (.endNotAfterStart at :85), and the drop-and-count
alternative remains desk-owned; this re-cut does not touch it.

## Files

- SubtitleCue.swift      493e44340914ec37676fb1a316f571d7ffc950586c6b10b5cf54cf70cbc8a085  (product, unchanged)
- SRTTests.swift         b98df45e01969dbf8b16dbf4a378ed37b5bf7c86ca5afbc373cbb0f2d6f2b1eb  (rewritten, counting)
- base-SubtitleCue.swift e17bdc5004041b291bb4dabe44631524af285c52904e270ccd46b681bd85ec8e  (base export, unchanged)

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so SubtitleCue.swift
# module glob: SubtitleCue.swift sha256 493e44340914ec37676fb1a316f571d7ffc950586c6b10b5cf54cf70cbc8a085
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       SRTTests.swift -o .build/231-tests
LD_LIBRARY_PATH=.build ./.build/231-tests
```

Expected: `ALL_CHECKS_PASS n=36`, exit 0.

Count derivation. The file carries 37 raw `expect(` occurrences: one is the
helper definition and three sit inside expectThrows, leaving 33 direct call
sites. Seven of those are failure-only catch legs (:39, :49, :59, :65, :80,
:108 and the second expect on :110) and never execute on a green run, so 26
direct checks execute: p1 4, p1d 3, p2 3, p3 1, p4 8, p5 1, p6 1, I1-I3 3,
I5a/I5b 2. The ten expectThrows calls (n1-n8, n9, n10) each execute exactly one
expect on the match path, adding 10. Total 26 + 10 = 36. No call site sits in
a loop.

## Base run (NOT_RUN here, same prerequisite)

Same rewritten test, module built from base-SubtitleCue.swift sha256
e17bdc5004041b291bb4dabe44631524af285c52904e270ccd46b681bd85ec8e.

Predicted red, stated before any run: `type 'SubtitleCue' has no member
'timingRefusal'` at the test's :119, :121 and :124 (the base carries the
interval wording in comments only, zero occurrences of timingRefusal,
grep-verified). The I5 record shape also fails there: `SkippedCue` is likewise
absent from the base (zero occurrences), first use at :128. Stated per the
base-run rule: base: does not compile, timingRefusal and SkippedCue absent from
base-SubtitleCue.swift sha256 e17bdc50. No base test file is run against the
base product; that green would prove nothing.

## LEDGER row line (row CUE-INTERVAL)

CUE-INTERVAL: counted run used product sha256
493e44340914ec37676fb1a316f571d7ffc950586c6b10b5cf54cf70cbc8a085, run count n=36
(predicted from the pass-path derivation above; NOT_RUN here, the ops run
confirms the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned code file; exit 1, no matches. This README stays outside
the scanned glob so documenting the scan does not trip it.

waiting on: 1ns-231 since 2026-12-10 22:32 UTC
