# 1ns-229 CONF-global-sub-border-color: counting runner (re-cut of 1ns-215 v2's evidence)

Evidence-only re-cut from bridge round 161 (f99cf634). The product file is not
edited: ASSParser.swift is 215 v2's returned file, sha256-verified against the
packet pin. Only the test file changes, per packets/dia-20261211-0105/COUNTING-RUNNER.md:
every check counted, ALL_CHECKS_PASS n=<count> on success, FAILURES=n on failure,
zero-check green refused with FAILURES=0-but-no-checks. The counter is declared
at the end of the struct and the helper edit is in place, so no check line moves
and the observed base-red line numbers apply verbatim. Runner shape A (@main),
compiled with -parse-as-library.

## Files

- ASSParser.swift          82549e219ef01fb69472b42d3b760a8ba5dd5f9eafc435daeb84485ac16d7d23  (product, unchanged)
- ASSTests.swift           29ff217a76a545f35662b043de98bef1554f0a3831907ddc75eae175bc832396  (rewritten, counting)
- base-ASSParser.swift     094c5019c10d8ca10b439044ba6a9b12a5e8decf5e843bf1049c9f091307cd37  (base export = 214 v3's output, unchanged)
- card-228-ASSTests.swift  851c7d306f6c0246b638d4ed81f0f5115b417478484654ab0653abb83ac0a348  (1ns-228's rewritten counting test, for the chain run; replaces the packet's pre-rewrite copy e2583c83)

The packet's base-ASSTests.swift (0b2d8ca7) is not returned: it is the
pre-rewrite 215 v2 test and ships in the packet for reference only.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so ASSParser.swift
# module glob: ASSParser.swift sha256 82549e219ef01fb69472b42d3b760a8ba5dd5f9eafc435daeb84485ac16d7d23
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       ASSTests.swift -o .build/229-tests
LD_LIBRARY_PATH=.build ./.build/229-tests
```

Expected: `ALL_CHECKS_PASS n=49`, exit 0. Count derivation: 228's 42 (the shared
body is byte-preserved apart from block labels) plus 7 B215 checks on the
all-pass path (B215-1a, B215-1, B215-2, B215-3, B215-4, B215-5, B215-6). The
file's 75 static check-like call sites (the desk's count) include failure-only
sites; a skipped check is not counted, so the green count is 49, not 75.

## Base run (NOT_RUN here, same prerequisite)

Same test file, module built from base-ASSParser.swift sha256
094c5019c10d8ca10b439044ba6a9b12a5e8decf5e843bf1049c9f091307cd37.

Predicted red, stated before any run as the card requires: NOT SubtitleColour
(the base carries it) but the next members, already observed on the 01:00 run:
`value of type 'ASSParser.Style' has no member 'borderColour'` at :189 and
`type 'ASSParser' has no member 'resolveBorderColour'` at :194 (further uses
at :195, :199 and :200, :204; the rewrite shifts no check line, so the observed
line numbers apply verbatim). Stated per the base-run rule: base: does not
compile, borderColour and resolveBorderColour absent from base-ASSParser.swift
sha256 094c5019.

## Chain run (NOT_RUN here, same prerequisite)

1ns-228's rewritten test (card-228-ASSTests.swift sha256
851c7d306f6c0246b638d4ed81f0f5115b417478484654ab0653abb83ac0a348) against THIS
card's product (82549e21), because integration applies 213 -> 214 -> 215 in
order. Expected: `ALL_CHECKS_PASS n=42`, exit 0. Grounds: the 229 product is
additive-only over the 228 product (verified by diff): a defaulted borderColour
member on Style, the BorderColourResolution type, resolveBorderColour, and the
OutlineColour parse; no existing symbol, signature or behavior the 228 test
uses is changed. If the run fails, that is a chain fact for the desk before
integration, not a defect in this card.

## LEDGER row line (row CONF-global-sub-border-color)

CONF-global-sub-border-color: counted run used product sha256
82549e219ef01fb69472b42d3b760a8ba5dd5f9eafc435daeb84485ac16d7d23, run count n=49
(predicted from the pass-path derivation above; NOT_RUN here, the ops run
confirms the observed count).

## Call-site statement

No caller yet, NOT_RUN. The row has no product caller in the module yet, so
there is no call-site diff.


Credential scan: clean. The card's standard grep -rniE credential pattern ran over every returned code file (ASSParser.swift, ASSTests.swift, base-ASSParser.swift, card-228-ASSTests.swift); exit 1, no matches. This README stays outside the scanned glob so documenting the scan does not trip it.

waiting on: 1ns-229 since 2026-12-10 22:07 UTC
