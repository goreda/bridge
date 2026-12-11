# 1ns-230 SUB-CODEPAGE: counting runner (re-cut of 219 v2's evidence)

Evidence-only re-cut from bridge rounds 163-166 (667b872b), packets/dia-20261211-0125/1ns-230.
The product file is not edited: SubtitleTrack.swift is 219 v2's returned file,
sha256-verified against the packet pin. The base export is unchanged. Only the
test file gains the counter, per packets/dia-20261211-0105/COUNTING-RUNNER.md:
every check counted, ALL_CHECKS_PASS n=<count> on success, FAILURES=n on
failure, zero-check green refused with FAILURES=0-but-no-checks. The helper edit
is in place and the counter is declared at the end of the struct, so no check
line moves. The file already prints every check line (PASS:/FAIL:), unchanged.
Runner shape A (@main), compiled with -parse-as-library. The underlying 219 v2
fixes (D5, D6b, D8) stay pinned: same checks, same messages, same values.

## Files

- SubtitleTrack.swift      247f5b598a3ef561472ea3179ff921f0e978aa1da095add357e00d3fe0dbb8c8  (product, unchanged)
- SubtitleTrackTests.swift f18ee1c45c34bc49b73f8d536c81182dbcc6f15a2198273ad341581c34b3c481  (rewritten, counting)
- base-SubtitleTrack.swift 85a87a25baa705963b664a6ccba24b0a90cadb8f452ed0bfa29c72247b944d4c  (base export, unchanged)

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so SubtitleTrack.swift
# module glob: SubtitleTrack.swift sha256 247f5b598a3ef561472ea3179ff921f0e978aa1da095add357e00d3fe0dbb8c8
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       SubtitleTrackTests.swift -o .build/230-tests
LD_LIBRARY_PATH=.build ./.build/230-tests
```

Expected: `ALL_CHECKS_PASS n=39`, exit 0.

Count derivation. The file carries 67 raw `check(` occurrences; one is the
helper definition, so 66 call sites. 27 of those sit in failure-only branches
(the else legs of the loader checks at :51/:60/:69, the do-leg refusal checks
at :72/:79/:85, the trailing generic catches at :80/:86, the loader else leg
at :133, the else legs of D1-D5 at :147/:151/:156/:160/:167, the default legs
of D5b/D6/D6b at :172/:178/:185, the do-leg and trailing catch of D7 at
:190/:192, and the D8 else leg at :198) and never execute on a green run. The
39 that execute: loader 10 (:48-:50, :55-:58, :66-:68), bad-vtt typed refusal
1 (:73), autoload 1 (:74), unknown-ext 1 (:80), missing-file 1 (:86), schedule
7 (:92-:98), messy-schedule flags 2 (:105-:106), overlap-wins 1 (:111),
unordered 1 (:116), non-adjacent overlap 2 (:123-:124), skippedStyles 2
(:130, :132), D1-D5 5 (:146, :150, :155, :159, :166), D5b 1 (:171), D6 1
(:177), D6b 1 (:184), D7 1 (:191), D8 1 (:196). No call site sits in a loop.

## Base run (NOT_RUN here, same prerequisite)

Same rewritten test, module built from base-SubtitleTrack.swift sha256
85a87a25baa705963b664a6ccba24b0a90cadb8f452ed0bfa29c72247b944d4c.

Predicted red: the test does not compile against the base because the codepage
seam is absent there: the base carries zero occurrences of `decode` and zero of
`codepage` (grep-verified). First use in the test is `SubtitleTrack.decode` at
:145, then :149, :154, and the rest of the D block. Stated per the base-run
rule: base: does not compile, decode/codepage seam absent from
base-SubtitleTrack.swift sha256 85a87a25. No base test file is run against the
base product; that green would prove nothing.

## LEDGER row line (row SUB-CODEPAGE)

SUB-CODEPAGE: counted run used product sha256
247f5b598a3ef561472ea3179ff921f0e978aa1da095add357e00d3fe0dbb8c8, run count n=39
(predicted from the pass-path derivation above; NOT_RUN here, the ops run
confirms the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned code file; exit 1, no matches. This README stays outside
the scanned glob so documenting the scan does not trip it.

waiting on: 1ns-230 since 2026-12-10 22:32 UTC
