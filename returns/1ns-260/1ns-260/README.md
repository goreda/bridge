# 1ns-260 PROP-speed: the playback rate as a typed reading, with zero and negatives refused

Product work from bridge round 263, packets/dia-20261211-1155/1ns-260. Row
milestone M1. Base pin gorav 1351be55. The product file is NEW (no
SpeedReading.swift exists at 1351be55, so there is no base export for it; the
packet's SYMBOL-ABSENCE.txt shows zero occurrences of playbackSpeed,
SpeedReading, SpeedRefusal and the word speed in the 125-file export, and the
same greps over the 146-file closure at 1351be55, snapshot d99339ca, return 0
here). The packet's files/ObservationSurface.swift (sha256
0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc) was verified
against the packet copy byte for byte; per the card it is reference-only: no
case added to ObservationProperty, the file not edited. No held Photon/Grain
file was read or used.

## What the product adds (new file SpeedReading.swift)

- SpeedReading: exactly two cases, .unavailable and .value(Double).
- SpeedRefusal: exactly four cases (.empty, .notANumber(reported:),
  .notFinite(reported:), .nonPositive(reported:)), CustomStringConvertible
  naming the field and the value in the module's refusal style.
- playbackSpeedReading(reported:): nil -> .success(.unavailable) (absent is
  not a rate of zero, never reported as one); trim (.whitespaces, the
  module's own pattern); empty -> .empty; unparseable -> .notANumber carrying
  the string as passed; parsed non-finite -> .notFinite; parsed zero or below
  -> .nonPositive, refused never clamped; else .success(.value(x)). The check
  order is empty, parse, finite, positive (Double("nan") parses, so a sign
  check first would misreport nan). All nine check expectations reproduced
  with an independent reimplementation.
- No player coupling, no observation registration, no shell code. Pure
  function and values, as the card orders.

## Files

- SpeedReading.swift   c06feabd6c58e0330cfb7f2391f316fe479a1737f7ffd6efc9958b9030d2bf5c  (product, new)
- SPEED-tests.swift    504ffb241a76256028c36fed0c0d95042f3710bcd8e79a0d728c367700428dd4  (runner, template shape, the packet's assertions appear verbatim in the standalone runner)

## Tests

The runner follows packets/dia-20261211-0140/1ns-237/files/RUNNER-TEMPLATE.swift
exactly, module import GorAVPlaybackCore. 9 top-level check statements (S1-S9),
no loop, so the run must print ALL_CHECKS_PASS n=9.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
# with SpeedReading.swift sha256 c06feabd6c58e0330cfb7f2391f316fe479a1737f7ffd6efc9958b9030d2bf5c inside the module glob, against the
# 146-file dependency closure at 1351be55 (snapshot d99339ca)
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       SPEED-tests.swift -o .build/260-tests
LD_LIBRARY_PATH=.build ./.build/260-tests
```

Per the round-213 recipe the glob builds the whole module; per round 220 the
146-file closure at 1351be55 compiles on Linux. Expected: ALL_CHECKS_PASS n=9,
exit 0. The count 9 is derived from the file before any run and is not
adjusted after; it is the predicted count, kept separate from any observed
run.

## Base run (NOT_RUN here, same prerequisite)

Same runner against the 146-file dependency closure of GorAVPlaybackCore at
1351be55 exactly as captured, SpeedReading.swift NOT added.

Predicted red: the closure has no SpeedReading, SpeedRefusal or
playbackSpeedReading (SYMBOL-ABSENCE.txt, re-verified over the closure here),
so the runner does not compile; the red names cannot find
'playbackSpeedReading' in scope at the S1 check. Base: does not compile,
playbackSpeedReading/SpeedReading/SpeedRefusal absent from the 1351be55
closure (snapshot d99339ca).

## gor call-site

NOT_RUN on macOS, as the card itself marks it; not faked. Per the card, this
card adds no observation registration and no shell call-site work.

## LEDGER row line (row PROP-speed)

PROP-speed: counted run used product sha256 c06feabd6c58e0330cfb7f2391f316fe479a1737f7ffd6efc9958b9030d2bf5c, run count n=9 (predicted from
the file before any run; NOT_RUN here, the ops run confirms the observed
count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-260 since 2026-12-11 09:00 UTC.
