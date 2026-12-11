# 1ns-259 LAUNCH-sub-scale: the launch --sub-scale= value as a typed reading

Product work from bridge round 233, packets/dia-20261211-0630/1ns-259. Row
milestone M1. Base pin gorav 1351be55; the product file is NEW (no
LaunchSubScaleReading.swift exists at 1351be55, per the packet's
SYMBOL-ABSENCE.txt: zero occurrences of LaunchSubScaleReading,
LaunchSubScaleRefusal and launchSubScale in the 146-file closure). The file
the card orders is carried whole as base-SubtitleTypography.swift, sha256
937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b, verified
byte-identical to the packet copy. No held Photon/Grain file was read or used.

## What the product adds (new file LaunchSubScaleReading.swift)

- LaunchSubScaleRefusal: exactly four cases (.emptyValue, .notANumber(String),
  .nonFinite, .outOfRange(Double)), CustomStringConvertible naming the field
  and the value in the module's refusal style.
- LaunchSubScaleReading (scale, source) with Source flagAbsent/configured and
  a public memberwise init.
- launchSubScale(configured:): nil -> default as .flagAbsent; trim
  (.whitespaces, the module's own pattern from launchVisibility); checks in
  the carded order empty, not-a-number, non-finite, range; bounds inclusive;
  a refused value carried, never clamped; .notANumber carries the string as
  passed, .outOfRange the parsed value. adjustedScale and its Double?
  contract untouched; no second scale type. All ten check expectations
  reproduced with an independent reimplementation (including 1e1 == maxScale
  inclusive and nan -> .nonFinite).

## Files

- LaunchSubScaleReading.swift    a6992a9f80bae4449d1904ad6976d81a70551698bf00edae6837915927c88f5e  (product, new)
- SUBSCALE-tests.swift           ca5ddba390ba5f63f789030da4613c89c4f28719c0368128f40fd14a17f6d363  (runner, template shape, assertions byte for byte)
- base-SubtitleTypography.swift  937c3bcebf997ff3c3300bfcb14fe90b54af3c8f25f8ecaa8e734728f2eb1c2b  (base export)

## Tests

The runner follows packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift
exactly, module import GorAVSubtitles. 10 top-level check statements, no loop,
so the run must print ALL_CHECKS_PASS n=10.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVSubtitles \
       -o .build/libGorAVSubtitles.so Sources/GorAVSubtitles/*.swift
# with LaunchSubScaleReading.swift sha256 a6992a9f80bae4449d1904ad6976d81a70551698bf00edae6837915927c88f5e inside the module glob
swiftc -parse-as-library -I .build -L .build -lGorAVSubtitles \
       SUBSCALE-tests.swift -o .build/259-tests
LD_LIBRARY_PATH=.build ./.build/259-tests
```

Per the round-213 recipe the glob builds the whole module; per round 220 the
146-file closure at 1351be55 (snapshot d99339ca) compiles on Linux, so both
runs are real receipts on the ops toolchain. Expected: ALL_CHECKS_PASS n=10,
exit 0 (derived from the file before any run and not adjusted after).

## Base run (NOT_RUN here, same prerequisite)

Same test file against the dependency closure of GorAVSubtitles at 1351be55
exactly as captured (LaunchSubScaleReading.swift NOT added).

Predicted red: the closure has no LaunchSubScaleReading, LaunchSubScaleRefusal
or launchSubScale (SYMBOL-ABSENCE.txt), so the test does not compile; the red
names cannot find 'launchSubScale' in scope at the S1 check. Stated per the
base-run rule: base: does not compile, launchSubScale/LaunchSubScaleReading
absent from the 1351be55 closure (snapshot d99339ca).

## gor call-site

Per the card's own definition of done, the call site is named and not faked:
the shell handing its --sub-scale= argument to this reading. No diff is
fabricated; NOT_RUN on macOS, and per bridge round 187 gor tree paths need
ops verification against the delivery tree before any call-site claim.

## LEDGER row line (row LAUNCH-sub-scale)

LAUNCH-sub-scale: counted run used product sha256 a6992a9f80bae4449d1904ad6976d81a70551698bf00edae6837915927c88f5e, run count n=10
(predicted from the file before any run; NOT_RUN here, the ops run confirms
the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-259 since 2026-12-11 03:36 UTC.
