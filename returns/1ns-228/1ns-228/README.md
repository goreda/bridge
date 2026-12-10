# 1ns-228 CONF-global-sub-color: counting runner (re-cut of 1ns-214 v3's evidence)

Evidence-only re-cut from bridge round 161 (f99cf634). The product file is not
edited: ASSParser.swift is 214 v3's returned file, sha256-verified against the
packet pin. Only the test file changes, per packets/dia-20261211-0105/COUNTING-RUNNER.md:
every check counted, ALL_CHECKS_PASS n=<count> on success, FAILURES=n on failure,
zero-check green refused with FAILURES=0-but-no-checks. The counter is declared
at the end of the struct and the helper edit is in place, so no check line moves
and the observed base-red line numbers apply verbatim. Runner shape A (@main),
compiled with -parse-as-library.

## Files

- ASSParser.swift        094c5019c10d8ca10b439044ba6a9b12a5e8decf5e843bf1049c9f091307cd37  (product, unchanged)
- ASSTests.swift         851c7d306f6c0246b638d4ed81f0f5115b417478484654ab0653abb83ac0a348  (rewritten, counting)
- base-ASSParser.swift   855f95744e780ed3ea3a2c46001bb5223c8d41afb60aa636fef5ec0155e7d7cf  (base export, unchanged)

The packet's base-ASSTests.swift (e2583c83) is not returned: it is the pre-rewrite
214 v3 test and ships in the packet for reference only. Running it against the
base product compiles and passes and proves nothing.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so ASSParser.swift
# module glob: ASSParser.swift sha256 094c5019c10d8ca10b439044ba6a9b12a5e8decf5e843bf1049c9f091307cd37
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       ASSTests.swift -o .build/228-tests
LD_LIBRARY_PATH=.build ./.build/228-tests
```

Expected: `ALL_CHECKS_PASS n=42`, exit 0. Count derivation: 31 direct expect
calls on the all-pass path (p1 11, p1b 1, p1c 2, p1d 1, p2 2, p3 1, n13 control
1, F213 5, C214 7) plus 11 expectThrows calls (n1-n7, n9-n12), each executing
exactly one expect on the match path. The file's 64 static check-like call sites
(the desk's count) include the failure-only sites inside guard-else and catch
branches; a skipped check is not counted, so the green count is 42, not 64.

## Base run (NOT_RUN here, same prerequisite)

Same test file, module built from base-ASSParser.swift sha256
855f95744e780ed3ea3a2c46001bb5223c8d41afb60aa636fef5ec0155e7d7cf.

Predicted red, already observed on the 01:00 run and unchanged by this rewrite:
`cannot find 'SubtitleColour' in scope` at the card's test :148, :149, :150
(first use at :147; the rewrite shifts no check line, so the observed line
numbers apply verbatim). Stated per the base-run rule: base: does not compile,
SubtitleColour absent from base-ASSParser.swift sha256 855f9574.

## LEDGER row line (row CONF-global-sub-color)

CONF-global-sub-color: counted run used product sha256
094c5019c10d8ca10b439044ba6a9b12a5e8decf5e843bf1049c9f091307cd37, run count n=42
(predicted from the pass-path derivation above; NOT_RUN here, the ops run
confirms the observed count).

## Call-site statement

No caller yet, NOT_RUN. The row has no product caller in the module yet, so
there is no call-site diff.


Credential scan: clean. The card's standard grep -rniE credential pattern ran over every returned code file (ASSParser.swift, ASSTests.swift, base-ASSParser.swift); exit 1, no matches. This README stays outside the scanned glob so documenting the scan does not trip it.

waiting on: 1ns-228 since 2026-12-10 22:07 UTC
