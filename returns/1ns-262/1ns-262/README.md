# 1ns-262 PROP-volume-max: the volume ceiling as a typed reading, and a volume above it reported as clamped

Product work from bridge round 269, packets/dia-20261211-1242/1ns-262. Row
milestone M1. Base pin gorav 1351be55. The product file is NEW (no
VolumeCeilingReading.swift exists at 1351be55, so there is no base export for
it; the packet's SYMBOL-ABSENCE.txt shows zero occurrences of volumeMax,
volumeCeiling, VolumeCeiling and VolumeAgainstCeiling in the 125-file export,
re-verified here over the 146-file closure at 1351be55, snapshot d99339ca: 0
hits). No held Photon/Grain file was read or used; EmbeddedVolumeState is not
changed.

## What the product adds (new file VolumeCeilingReading.swift)

- VolumeCeiling: exactly two cases, .unavailable and .ceiling(Double).
- VolumeCeilingRefusal: exactly four cases (.empty, .notANumber(reported:),
  .notFinite(reported:), .nonPositive(reported:)), CustomStringConvertible
  naming the field and the value in the module's refusal style.
- volumeCeiling(reported:): nil -> .success(.unavailable) (the absent ceiling
  is not a ceiling of zero, which would clamp every volume to silence);
  trim; empty -> .empty; unparseable -> .notANumber as passed; non-finite ->
  .notFinite; zero or below -> .nonPositive, refused not accepted; else
  .success(.ceiling(x)). Check order: empty, parse, finite, positive
  (Double("nan") parses, so a sign check first would misreport nan).
- VolumeAgainstCeiling: exactly three cases, .within(Double),
  .clamped(to: Double), .ceilingUnavailable(Double).
- volumeAgainstCeiling(volume:ceiling:): .unavailable ->
  .ceilingUnavailable(volume), the absence its own answer, not a silent clamp
  and not a pass; volume <= m -> .within(volume); volume > m ->
  .clamped(to: m), the ceiling carried as the value the player would actually
  use.
- All eleven check expectations reproduced with an independent
  reimplementation. No player coupling, no observation registration, no
  shell code, as the card orders.

## Files

- VolumeCeilingReading.swift   fbb4ef21db4e661c51b7c44d7232e936a075b8e60254bdc0baf685bc1287a5f4  (product, new)
- VOLMAX-tests.swift           587627527b654d8f08117d472080eac4fd099028c06f9cbdb840b65f14ea6d4f  (runner; the packet's runner file is carried verbatim with the standard @main wrapper appended)

## Tests

The packet's own counting runner (enum VOLMAXRunner, template shape) is
carried byte for byte with @main struct Main appended as the entry point. 11
top-level check statements (S1-S11), no loop, so the run must print
ALL_CHECKS_PASS n=11; a zero-check green exits 1 by the runner's own guard.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
# with VolumeCeilingReading.swift sha256 fbb4ef21db4e661c51b7c44d7232e936a075b8e60254bdc0baf685bc1287a5f4 inside the module glob, against
# the 146-file dependency closure at 1351be55 (snapshot d99339ca)
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       VOLMAX-tests.swift -o .build/262-tests
LD_LIBRARY_PATH=.build ./.build/262-tests
```

Per the round-213 recipe the glob builds the whole module; per round 220 the
146-file closure at 1351be55 compiles on Linux. Expected: ALL_CHECKS_PASS
n=11, exit 0. The count 11 is derived from the file before any run and is not
adjusted after; it is the predicted count, kept separate from any observed
run.

## Base run (NOT_RUN here, same prerequisite)

Same runner against the 146-file dependency closure of GorAVPlaybackCore at
1351be55 exactly as captured, VolumeCeilingReading.swift NOT added.

Predicted red, naming the two called symbols only (the correction the desk
owes from 1ns-261: a test source that compares against .success/.failure
literals names no type, so the type names do not appear as separate missing
symbols): the runner does not compile; the red names cannot find
'volumeCeiling' in scope at the S1 check and cannot find
'volumeAgainstCeiling' in scope at the S9 check. Base: does not compile,
volumeCeiling/volumeAgainstCeiling absent from the 1351be55 closure (snapshot
d99339ca).

## gor call-site

NOT_RUN on macOS, as the card itself marks it; not faked. Per the card, this
card adds no observation registration and no shell call-site work.

## LEDGER row line (row PROP-volume-max)

PROP-volume-max: counted run used product sha256 fbb4ef21db4e661c51b7c44d7232e936a075b8e60254bdc0baf685bc1287a5f4, run count n=11
(predicted from the file before any run; NOT_RUN here, the ops run confirms
the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-262 since 2026-12-11 09:50 UTC.
