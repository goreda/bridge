# 1ns-264 PROP-secondary-sid: the secondary track id as a typed reading, with mpv's no as its own case

Product work from bridge rounds 275-276, packets/dia-20261211-1348/1ns-264.
Row milestone M1. Base pin gorav 1351be55. Two changes and nothing else, as
the card orders: one line added to ObservationSurface.swift, one new file
SecondarySidReading.swift. The packet's SYMBOL-ABSENCE.txt zero-hit greps
(secondary-sid/secondarySid/SecondarySid over the 119-file export) were
re-verified here over the 146-file closure at 1351be55, snapshot d99339ca: 0
hits. No held Photon/Grain file was read or used.

## The ObservationSurface.swift change (verified, not asserted)

Base export carried as base-ObservationSurface.swift, sha256
0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc, verified
byte-identical to BOTH the packet copy and the closure's own file at
1351be55. The returned ObservationSurface.swift (sha256 6f09dc5255f34143a007413add2eb3625dc70899a4c82836269c85e9ceeaa2f6) differs from
that base by exactly one line: case secondarySid = "secondary-sid" added
immediately after case sid = "sid" at :44 (now :45), the 21st case. diff
base vs returned: one addition, zero removals, no other line moved. The
desk's pre-cut check stands: no exhaustive switch over ObservationProperty
exists in the export (0 hits), so no switch arm was needed, and the build
here shows none either (ObservationSurface.swift carries no switch).

## What the product adds (new file SecondarySidReading.swift)

- SecondarySidReading: exactly three cases, .unavailable, .noSecondary,
  .track(Int64).
- SecondarySidRefusal: exactly three cases (.notATrack(reported:),
  .zeroOrNegativeTrack(reported:), .wrongShape(ObservationValue)),
  CustomStringConvertible naming the field and the value.
- secondarySidReading(_:): .none -> .success(.unavailable) (never
  published); a string is trimmed, then the exact string "no" ->
  .success(.noSecondary) (mpv's no is a fact: the file has no secondary
  track; not an absence and not track 0); a string parsing to an integer
  above zero -> .success(.track(n)); an integer, parsed or carried, of zero
  or below -> .zeroOrNegativeTrack carrying the digits as passed (an Int64
  its own decimal form); any other string, empty included, -> .notATrack
  carrying the string as passed (empty is NOT .unavailable); .double, .bool
  and .stringDict -> .wrongShape(value), never coerced (coercing 2.0 into a
  track id would invent a shape the publisher did not send).
- All eleven functional check expectations (S1-S11) reproduced with an
  independent reimplementation; S12 (rawValue "secondary-sid", allCases 21)
  holds by construction of the verified one-line add: 20 cases in the base,
  one added, raw value exact.
- Absence is a case, never an error; a wrong shape is never coerced. No
  player coupling, no shell code; registration of the new property at the
  session publication point is out of scope and is not claimed.

## Files

- ObservationSurface.swift      6f09dc5255f34143a007413add2eb3625dc70899a4c82836269c85e9ceeaa2f6  (one line added to the base export)
- SecondarySidReading.swift     2e15b6de3c2bca860d049b52e3e2e09a3f9c7216478e643c06be57fe710c789c  (product, new)
- SECONDARYSID-tests.swift      cad5c9bbb08a0c1007e16613d5ad9dea941ac1b451f24dcd5dd9b759e8edb025  (runner, the packet's own file carried fully verbatim, @main included)
- base-ObservationSurface.swift 0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc  (base export)

## Tests

The packet's own counting runner (enum SECONDARYSIDRunner, template shape,
@main struct Main already included in the packet) is carried byte for byte.
12 top-level check statements (S1-S12), no loop, so the run must print
ALL_CHECKS_PASS n=12; a zero-check green exits 1 by the runner's own guard.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
# with SecondarySidReading.swift sha256 2e15b6de3c2bca860d049b52e3e2e09a3f9c7216478e643c06be57fe710c789c and the one-line-added
# ObservationSurface.swift inside the module glob, against the 146-file
# dependency closure at 1351be55 (snapshot d99339ca)
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       SECONDARYSID-tests.swift -o .build/264-tests
LD_LIBRARY_PATH=.build ./.build/264-tests
```

Expected: ALL_CHECKS_PASS n=12, exit 0. The count 12 is derived from the
file before any run and is not adjusted after; it is the predicted count,
kept separate from any observed run.

## Base run (NOT_RUN here, same prerequisite)

Same runner against the 146-file dependency closure at 1351be55 with this
card's two changes absent: ObservationSurface.swift exactly as the base
export (sha 0c7a3bec), no SecondarySidReading.swift.

Predicted red, stated precisely per the card's own correction of the
two-symbol shape: cannot find 'secondarySidReading' in scope on S1 to S11,
and S12 adds one member-access error naming ObservationProperty (has no
member 'secondarySid'). No other type name is predicted; if the compiler
also names SecondarySidReading or SecondarySidRefusal, the prediction is
wrong and the desk corrects it next round.

## gor call-site and registration

gor call-site NOT_RUN on macOS, as the card marks it; not faked.
Registration of secondarySid at the session publication point is out of
scope per the card and is not claimed. Flagged, not invented: the new
property publishes nothing until that registration exists, so the surface
exposes the case but no session writes it yet.

## LEDGER row line (row PROP-secondary-sid)

PROP-secondary-sid: counted run used product sha256 2e15b6de3c2bca860d049b52e3e2e09a3f9c7216478e643c06be57fe710c789c (plus the verified
one-line ObservationSurface.swift add), run count n=12 (predicted from the
file before any run; NOT_RUN here, the ops run confirms the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-264 since 2026-12-11 10:53 UTC.
