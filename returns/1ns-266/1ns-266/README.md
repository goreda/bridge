# 1ns-266 PROP-container-fps: the container rate as a typed unavailable, so nothing fabricates a frame rate

Product work from bridge round 281, packets/dia-20261211-1357/1ns-266. Row
milestone M1. Base pin gorav 1351be55. One new file and nothing else, as the
card orders: the surface already carries containerFps = "container-fps" at
ObservationSurface.swift:37 (re-verified here against the closure's own
file), so this card adds no property case and ObservationSurface.swift is
NOT edited. The packet's SYMBOL-ABSENCE.txt zero-hit grep
(containerFpsReading, ContainerFpsReading, ContainerFpsRefusal over 119
files) re-verified here over the 146-file closure at 1351be55, snapshot
d99339ca: 0 hits. The desk's line-drift correction is noted: the architect
table names :36, but :36 is dheight and containerFps is :37; the same drift
runs through estimatedVfFps (:38) and decoderFrameDropCount (:40). The
claim that no demuxer stream rate is carried is INHERITED from the
architect table; FFmpegSoftwareDecoder.swift and MediaInventory.swift are
outside the export and were not re-checked. No held Photon/Grain file was
read or used.

## What the product adds (new file ContainerFpsReading.swift)

- ContainerFpsReading: exactly two cases, .unavailable and .rate(Double).
- ContainerFpsRefusal: exactly five cases, .empty, .notANumber(reported:),
  .notFinite(reported:), .nonPositive(reported:), .wrongShape(ObservationValue);
  CustomStringConvertible, description names the field (container-fps) and
  the value.
- containerFpsReading(_:): .none -> .success(.unavailable), the honest
  answer while no demuxer rate is carried, never a fabricated 0, 0.0 or 24;
  .double and .int read directly; a string trimmed first, then parsed;
  empty or whitespace-only -> .empty; unparsable -> .notANumber carrying
  the string as passed; checks run parse, then finite, then positive,
  because Double("nan") parses; non-finite -> .notFinite; zero or below ->
  .nonPositive (a rate of zero describes no frames at all); .bool and
  .stringDict -> .wrongShape, a bool never read as 1 or 0.
- All thirteen check expectations reproduced with an independent
  reimplementation, including S6 (.double(0) reports "0.0"), S10
  ("nan" parses, then refuses as notFinite), S12/S13 (bool and stringDict
  never coerced) and S5 (surrounding whitespace trimmed before the parse).
- No player coupling, no observation registration, no shell code; carrying
  the demuxer stream rate is out of scope and is not claimed.

## Files

- ContainerFpsReading.swift       673bb78668c00a94a597156abcf6c1a4e579a9833c13d01a5ebae5611258889e  (product, new)
- CONTAINERFPS-tests.swift        c5af0d580dfe38125f88d9c1492564ed26e9e2297e45850a0836dd148cb01978  (runner, the packet's own file carried fully verbatim, @main included)
- base-ObservationSurface.swift   0c7a3becba9f56c8b05d5ce819f467d8bff753e8eec8d5e9a3a4e1d523cef1fc  (base export, reference only, NOT edited; byte-identical to the packet copy and the closure's own file)

## Tests

The packet's own counting runner (enum CONTAINERFPSRunner, template shape,
@main struct Main already included in the packet) is carried byte for byte.
13 top-level check statements (S1-S13), no loop, so the run must print
ALL_CHECKS_PASS n=13; a zero-check green exits 1 by the runner's own guard.

## Card run (NOT_RUN here: no Swift toolchain in this lab; Linux Swift 6.0.3 via the ops batch route)

```
mkdir -p .build
swiftc -emit-module -emit-library -module-name GorAVPlaybackCore \
       -o .build/libGorAVPlaybackCore.so Sources/GorAVPlaybackCore/*.swift
# with ContainerFpsReading.swift sha256 673bb78668c00a94a597156abcf6c1a4e579a9833c13d01a5ebae5611258889e inside the module glob,
# against the 146-file dependency closure at 1351be55 (snapshot d99339ca)
swiftc -parse-as-library -I .build -L .build -lGorAVPlaybackCore \
       CONTAINERFPS-tests.swift -o .build/266-tests
LD_LIBRARY_PATH=.build ./.build/266-tests
```

Expected: ALL_CHECKS_PASS n=13, exit 0. The count 13 is derived from the
file before any run and is not adjusted after; it is the predicted count,
kept separate from any observed run.

## Base run (NOT_RUN here, same prerequisite)

Same runner against the 146-file dependency closure at 1351be55 with this
card's new file absent and ObservationSurface.swift exactly as the base
export (sha 0c7a3bec, unedited in both runs).

Predicted red, stated precisely per the card: cannot find
'containerFpsReading' in scope on all thirteen checks, and S6 to S13 add a
member-access error naming ContainerFpsRefusal (has no member
'nonPositive', 'empty', 'notFinite', 'notANumber', 'wrongShape').
ContainerFpsReading should not appear in any error line, because the
success comparisons are inferred from the call's own result type; if it
does, the prediction is wrong and the desk corrects it next round.

## gor call-site and registration

gor call-site NOT_RUN on macOS, as the card marks it; not faked. Carrying
the demuxer stream rate is out of scope per the card and is not claimed.

## LEDGER row line (row PROP-container-fps)

PROP-container-fps: counted run used product sha256 673bb78668c00a94a597156abcf6c1a4e579a9833c13d01a5ebae5611258889e, run count n=13
(predicted from the file before any run; NOT_RUN here, the ops run confirms
the observed count).

Credential scan: clean. The card's standard grep -rniE credential pattern ran
over every returned file; exit 1, no matches. This README stays outside the
scanned glob so documenting the scan does not trip it.

waiting on: 1ns-266 since 2026-12-11 11:02 UTC.
